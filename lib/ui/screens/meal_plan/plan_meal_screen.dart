import 'dart:convert';
import 'package:adam/bloc/plan_meal/plan_meal_bloc.dart';
import 'package:adam/data/models/plan_meal_model.dart';
import 'package:adam/data/repositories/log_diet_recall_repository.dart';
import 'package:adam/data/repositories/plan_meal_repository.dart';
import 'package:adam/ui/screens/meal_plan/cuisine/cuisine_screen.dart';
import 'package:adam/ui/utils/custom_snackbar.dart';
import 'package:adam/ui/utils/shimmer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../shared_widgets/animated_svg.dart';

class MealPlanScreen extends StatefulWidget {
  const MealPlanScreen({super.key});

  @override
  State<MealPlanScreen> createState() => MealPlanScreenState();
}

class MealPlanScreenState extends State<MealPlanScreen> {
  int selectedDay = 0;
  late DateTime selectedDate;
  final DietRecallRepository _dietRepo = DietRecallRepository();
  List<Map<String, dynamic>> days = [];
  late DateTime weekStartDate;
  final List<String> allMealSlots = ['breakfast', 'lunch', 'dinner', 'snacks'];
  List<dynamic> recallItems = [];
  final MealPlanRepository mealPlanRepository = MealPlanRepository();
  final now = DateTime.now();
  final formattedDate =
      "${DateTime.now().year}-${DateTime.now().month.toString().padLeft(2, '0')}-${DateTime.now().day.toString().padLeft(2, '0')}";
  Map<String, dynamic> mealReactions = {};
  String? currentPlanId;
  List<MealPlanModel> savedMeals = [];
  bool useSavedMeals = false;

  final Map<String, String?> _comboOverrides = {};
  final Map<String, String?> _itemOverrides = {};

  String get _dateStr =>
      "${selectedDate.year}-${selectedDate.month.toString().padLeft(2, '0')}-${selectedDate.day.toString().padLeft(2, '0')}";

  String _comboKey(String slot) => '$_dateStr|${slot.toLowerCase()}';

  String _itemKey(String slot, String recipeCode) =>
      '$_dateStr|${slot.toLowerCase()}|$recipeCode';

  @override
  void initState() {
    super.initState();
    selectedDate = DateTime.now();
    _generateWeek(selectedDate);
    selectedDay = selectedDate.weekday - 1;
    _loadAllReactions();
    _fetchRecall(selectedDate);
    savedMealPlan();
  }

  Future<void> savedMealPlan() async {
    final prefs = await SharedPreferences.getInstance();
    final mealPlanData = prefs.getString('meal_plan_data');
    if (mealPlanData != null) {
      final List decoded = jsonDecode(mealPlanData);
      savedMeals = decoded.map((e) => MealPlanModel.fromJson(e)).toList();
      useSavedMeals = true;
      setState(() {});
    }
  }

  Future<void> _loadAllReactions() async {
    for (final slot in allMealSlots) {
      await _fetchMealReaction(mealSlot: slot);
    }
  }

  Future<void> _fetchMealReaction({required String mealSlot}) async {
    if (currentPlanId == null) return;

    final response = await mealPlanRepository.getMealReaction(
      planId: currentPlanId!,
    );

    setState(() {
      mealReactions[mealSlot] = response;
    });
  }

  Future<void> _reactToMeal({
    required String mealSlot,
    required String planId,
    required List<String> recipeCodes,
    required String reaction,
    required String? previous,
  }) async {
    final key = _comboKey(mealSlot);
    final date = _dateStr;
    final slot = mealSlot.toLowerCase();

    final hasPrevious = previous == 'like' || previous == 'dislike';
    final isToggleOff = previous == reaction;
    final newValue = isToggleOff ? null : reaction;

    // Snapshot item overrides so we can roll back on failure
    final itemKeys = recipeCodes.map((c) => _itemKey(mealSlot, c)).toList();
    final hadKey = {for (final k in itemKeys) k: _itemOverrides.containsKey(k)};
    final oldItemValues = {for (final k in itemKeys) k: _itemOverrides[k]};

    // Optimistic UI: update the combo AND every recipe inside it
    setState(() {
      _comboOverrides[key] = newValue;
      for (final k in itemKeys) {
        _itemOverrides[k] = newValue;
      }
    });

    AppSnackBar.show(
      context,
      message: isToggleOff
          ? '$mealSlot reaction removed'
          : '$mealSlot ${reaction == "like" ? "liked" : "disliked"}',
      type: isToggleOff
          ? SnackBarType.success
          : (reaction == "like" ? SnackBarType.success : SnackBarType.error),
    );

    try {
      if (hasPrevious) {
        await MealPlanRepository().resetMealReaction(
          date: date,
          mealSlot: slot,
          planId: planId,
          recipeCodes: recipeCodes,
        );
      }

      if (!isToggleOff) {
        await MealPlanRepository().sendMealReaction(
          date: date,
          mealSlot: slot,
          planId: planId,
          reaction: reaction,
          recipeCodes: recipeCodes,
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _comboOverrides[key] = previous;
        for (final k in itemKeys) {
          if (hadKey[k] == true) {
            _itemOverrides[k] = oldItemValues[k];
          } else {
            _itemOverrides.remove(k); // fall back to server value
          }
        }
      });
      AppSnackBar.show(
        context,
        message: 'Failed to save reaction',
        type: SnackBarType.error,
      );
    }
  }

  // Future<void> _reactToRecipe({
  //   required String mealSlot,
  //   required String planId,
  //   required String recipeCode,
  //   required String title,
  //   required String reaction,
  //   required String? previous,
  // }) async {
  //   final key = _itemKey(mealSlot, recipeCode);
  //   final date = _dateStr;
  //
  //   setState(() => _itemOverrides[key] = reaction);
  //
  //   AppSnackBar.show(
  //     context,
  //     message: '$title ${reaction == "like" ? "liked" : "disliked"}',
  //     type: reaction == "like" ? SnackBarType.success : SnackBarType.error,
  //   );
  //
  //   try {
  //     await MealPlanRepository().sendRecipeMealReaction(
  //       date: date,
  //       mealSlot: mealSlot.toLowerCase(),
  //       planId: planId,
  //       reaction: reaction,
  //       recipeCodes: recipeCode,
  //     );
  //   } catch (e) {
  //     if (!mounted) return;
  //     setState(() => _itemOverrides[key] = previous);
  //     AppSnackBar.show(
  //       context,
  //       message: 'Failed to save reaction',
  //       type: SnackBarType.error,
  //     );
  //   }
  // }
  Future<void> _reactToRecipe({
    required String mealSlot,
    required String planId,
    required String recipeCode,
    required String title,
    required String reaction,
    required String? previous,
  }) async {
    final key = _itemKey(mealSlot, recipeCode);
    final date = _dateStr;

    final hasPrevious = previous == 'like' || previous == 'dislike';
    final isToggleOff = previous == reaction;

    setState(() => _itemOverrides[key] = isToggleOff ? null : reaction);

    AppSnackBar.show(
      context,
      message: isToggleOff
          ? '$title reaction removed'
          : '$title ${reaction == "like" ? "liked" : "disliked"}',
      type: isToggleOff
          ? SnackBarType.success
          : (reaction == "like" ? SnackBarType.success : SnackBarType.error),
    );

    try {
      if (hasPrevious) {
        await MealPlanRepository().resetRecipeMealReaction(
          recipeCodes: recipeCode,
        );
      }

      if (!isToggleOff) {
        await MealPlanRepository().sendRecipeMealReaction(
          date: date,
          mealSlot: mealSlot.toLowerCase(),
          planId: planId,
          reaction: reaction,
          recipeCodes: recipeCode,
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _itemOverrides[key] = previous);
      AppSnackBar.show(
        context,
        message: 'Failed to save reaction',
        type: SnackBarType.error,
      );
    }
  }

  Future<void> _fetchRecall(DateTime date) async {
    try {
      final String formattedDate = DateFormat(
        'yyyy-MM-dd',
      ).format(selectedDate);

      final response = await _dietRepo.getRecall(date: formattedDate);

      if (!mounted) return;

      setState(() {
        recallItems = response['items'] ?? [];
      });

      print("✅ RECALL ITEMS ===== $recallItems");
    } catch (e) {
      print("❌ RECALL ERROR ===== $e");
    }
  }

  void _generateWeek(DateTime referenceDate) {
    final monday = referenceDate.subtract(
      Duration(days: referenceDate.weekday - 1),
    );

    weekStartDate = monday;

    days = List.generate(7, (index) {
      final date = monday.add(Duration(days: index));

      return {
        "day": _getDayLetter(date.weekday),
        "date": date.day.toString(),
        "fullDate": date,
      };
    });
  }

  bool _isMealLogged(String mealSlot) {
    return recallItems.any(
      (e) => e['meal_slot'].toString().toLowerCase() == mealSlot.toLowerCase(),
    );
  }

  String _getDayLetter(int weekday) {
    switch (weekday) {
      case DateTime.monday:
        return "M";

      case DateTime.tuesday:
        return "T";

      case DateTime.wednesday:
        return "W";

      case DateTime.thursday:
        return "T";

      case DateTime.friday:
        return "F";

      case DateTime.saturday:
        return "S";

      case DateTime.sunday:
        return "S";

      default:
        return "";
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          MealPlanBloc(repository: MealPlanRepository())
            ..add(FetchMealPlanEvent(date: formattedDate)),

      child: Scaffold(
        backgroundColor: const Color(0xFFF7F7F7),
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          toolbarHeight: 60,
          automaticallyImplyLeading: false,
          centerTitle: true,
          title: Text(
            'MEAL PLAN',
            style: TextStyle(
              color: Color(0xFF006B52),
              fontWeight: FontWeight.bold,
              fontSize: 24,
            ),
          ),

          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(1),
            child: Container(height: 1, color: const Color(0xFFDADADA)),
          ),
        ),

        body: BlocBuilder<MealPlanBloc, MealPlanState>(
          builder: (context, state) {
            if (state is MealPlanLoading) {
              return Center(child: Shimmer.list());
            }

            if (state is MealPlanFailure) {
              return Center(child: Text(state.message));
            }

            if (state is MealPlanLoaded) {
              final List<MealPlanModel> meals = state.meals;
              if (meals.isNotEmpty) {
                currentPlanId = meals.first.planId;
              }

              final breakfastMeals = meals
                  .where((e) => e.mealType.toLowerCase() == 'breakfast')
                  .toList();

              final lunchMeals = meals
                  .where((e) => e.mealType.toLowerCase() == 'lunch')
                  .toList();

              final dinnerMeals = meals
                  .where((e) => e.mealType.toLowerCase() == 'dinner')
                  .toList();

              final snacksMeals = meals
                  .where((e) => e.mealType.toLowerCase() == 'snacks')
                  .toList();

              return RefreshIndicator(
                color: const Color(0xFF007A50),
                onRefresh: () async {
                  final targetDateString =
                      "${selectedDate.year}-${selectedDate.month.toString().padLeft(2, '0')}-${selectedDate.day.toString().padLeft(2, '0')}";

                  BlocProvider.of<MealPlanBloc>(
                    context,
                  ).add(FetchMealPlanEvent(date: targetDateString));
                  await context.read<MealPlanBloc>().stream.firstWhere(
                    (state) =>
                        state is MealPlanLoaded || state is MealPlanFailure,
                  );
                },
                child: SingleChildScrollView(
                  physics: AlwaysScrollableScrollPhysics(),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              _getMonthName(selectedDate.month),
                              style: const TextStyle(
                                fontSize: 15,
                                color: Colors.black87,
                              ),
                            ),

                            const Spacer(),

                            IconButton(
                              onPressed: () {
                                setState(() {
                                  weekStartDate = weekStartDate.subtract(
                                    const Duration(days: 7),
                                  );
                                  _generateWeek(weekStartDate);
                                  selectedDay = 0;
                                  selectedDate = days[0]['fullDate'];
                                });
                                final targetDateString =
                                    "${selectedDate.year}-${selectedDate.month.toString().padLeft(2, '0')}-${selectedDate.day.toString().padLeft(2, '0')}";

                                context.read<MealPlanBloc>().add(
                                  FetchMealPlanEvent(date: targetDateString),
                                );
                                _fetchRecall(selectedDate);
                              },
                              icon: const Icon(Icons.chevron_left, size: 20),
                            ),

                            IconButton(
                              onPressed: () {
                                setState(() {
                                  weekStartDate = weekStartDate.add(
                                    const Duration(days: 7),
                                  );

                                  _generateWeek(weekStartDate);

                                  selectedDay = 0;
                                  selectedDate = days[0]['fullDate'];
                                });
                                final targetDateString =
                                    "${selectedDate.year}-${selectedDate.month.toString().padLeft(2, '0')}-${selectedDate.day.toString().padLeft(2, '0')}";

                                context.read<MealPlanBloc>().add(
                                  FetchMealPlanEvent(date: targetDateString),
                                );
                                _fetchRecall(selectedDate);
                              },
                              icon: const Icon(Icons.chevron_right, size: 20),
                            ),
                          ],
                        ),

                        const SizedBox(height: 6),

                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: List.generate(days.length, (index) {
                            final item = days[index];

                            final isSelected = selectedDay == index;

                            return GestureDetector(
                              onTap: () {
                                final clickedDate =
                                    item['fullDate'] as DateTime;

                                final targetDateString =
                                    "${clickedDate.year}-${clickedDate.month.toString().padLeft(2, '0')}-${clickedDate.day.toString().padLeft(2, '0')}";

                                setState(() {
                                  selectedDay = index;
                                  selectedDate = clickedDate;
                                });

                                BlocProvider.of<MealPlanBloc>(context).add(
                                  FetchMealPlanEvent(date: targetDateString),
                                );
                                _fetchRecall(selectedDate);
                              },
                              child: Container(
                                width: 38,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? const Color(0xFFDDF4EB)
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(10),
                                  border: isSelected
                                      ? Border.all(
                                          color: const Color(0xFF008C5E),
                                        )
                                      : null,
                                ),
                                child: Column(
                                  children: [
                                    Text(
                                      item['day'],
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: Colors.black54,
                                      ),
                                    ),

                                    const SizedBox(height: 6),

                                    Text(
                                      item['date'],
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                        color: isSelected
                                            ? const Color(0xFF008C5E)
                                            : Colors.black,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }),
                        ),

                        const SizedBox(height: 20),
                        const SizedBox(height: 16),

                        Material(
                          color: const Color(0xFFE1F8ED),
                          borderRadius: BorderRadius.circular(16),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      const CuisineSelectionScreen(),
                                ),
                              );
                            },
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 16,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: const Color(0xFFBAE6FD),
                                  width: 1,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(
                                      0xFF0284C7,
                                    ).withValues(alpha: 0.08),
                                    blurRadius: 8,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 46,
                                    height: 46,
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    alignment: Alignment.center,
                                    child: const AnimatedActionSvg(),
                                  ),

                                  const SizedBox(width: 14),

                                  const Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Eating Out? Choose Mindfully',
                                          style: TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                            color: Color(0xFF006B52),
                                          ),
                                        ),
                                        SizedBox(height: 4),
                                        Text(
                                          'Explore restaurant options and select meals that support better glucose control.',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Color(0xFF476B5B),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),

                                  const Icon(
                                    Icons.arrow_forward_ios_rounded,
                                    size: 17,
                                    color: Color(0xFF006B52),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 20),
                        if (meals.isEmpty)
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              vertical: 50,
                              horizontal: 20,
                            ),
                            child: Column(
                              children: [
                                Icon(
                                  Icons.no_meals_outlined,
                                  size: 70,
                                  color: Colors.grey.shade400,
                                ),

                                const SizedBox(height: 16),

                                const Text(
                                  "No meal plan found",
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),

                                const SizedBox(height: 8),

                                Text(
                                  "No meals are available for the selected day.",
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                              ],
                            ),
                          )
                        else ...[
                          if (breakfastMeals.isNotEmpty)
                            _buildMealSection(
                              context,
                              title: "Breakfast",
                              mealSlot: "breakfast",
                              meals: breakfastMeals,
                              icon: Icons.breakfast_dining,
                              iconColor: Colors.green,
                            ),

                          const SizedBox(height: 16),

                          if (lunchMeals.isNotEmpty)
                            _buildMealSection(
                              context,
                              title: "Lunch",
                              mealSlot: "lunch",
                              meals: lunchMeals,
                              icon: Icons.lunch_dining,
                              iconColor: Colors.orange,
                            ),

                          const SizedBox(height: 16),

                          if (dinnerMeals.isNotEmpty)
                            _buildMealSection(
                              context,
                              title: "Dinner",
                              mealSlot: "dinner",
                              meals: dinnerMeals,
                              icon: Icons.dinner_dining,
                              iconColor: Colors.blue,
                            ),

                          const SizedBox(height: 16),

                          if (snacksMeals.isNotEmpty)
                            _buildMealSection(
                              context,
                              title: "Snacks",
                              mealSlot: "snacks",
                              meals: snacksMeals,
                              icon: Icons.fastfood,
                              iconColor: Colors.red,
                            ),
                        ],
                      ],
                    ),
                  ),
                ),
              );
            }

            return const SizedBox();
          },
        ),
      ),
    );
  }

  Widget _buildMealSection(
    BuildContext context, {
    required String title,
    required String mealSlot,
    required List<MealPlanModel> meals,
    required IconData icon,
    required Color iconColor,
  }) {
    final isLogged = _isMealLogged(mealSlot);
    final hasOutside = meals.any((m) => m.isOutsideFood);
    final cardLocked = isLogged && !hasOutside;

    return _mealCard(
      context,
      context,
      mealTitle: title,
      time: meals.first.mealTime,
      meals: meals,
      icon: icon,
      iconColor: iconColor,
      isLogged: cardLocked,
      child: Column(
        children: [
          // ...meals.map((meal) {
          //   final itemLocked = isLogged && !meal.isOutsideFood;
          //
          //   return Padding(
          //     padding: const EdgeInsets.only(bottom: 10),
          //     child: GestureDetector(
          //       onLongPress: () async {
          //         if (!itemLocked) {
          //           showDialog(
          //             context: context,
          //             barrierDismissible: false,
          //             builder: (_) => Center(
          //               child: CircularProgressIndicator(
          //                 color: const Color(0xFF007A50),
          //               ),
          //             ),
          //           );
          //
          //           try {
          //             final formattedDate =
          //                 "${selectedDate.year}-${selectedDate.month.toString().padLeft(2, '0')}-${selectedDate.day.toString().padLeft(2, '0')}";
          //
          //             final response = await MealPlanRepository()
          //                 .getPlanReplacement(
          //                   date: formattedDate,
          //                   day: "1",
          //                   mealSlot: mealSlot,
          //                   recipeCode: meal.recipeCode,
          //                   quantity: meal.quantity,
          //                 );
          //
          //             if (context.mounted) {
          //               Navigator.pop(context);
          //             }
          //
          //             final sameCategoryReplacements =
          //                 response['same_category'] ?? [];
          //             final sameSubCategory = response['new_mapping'] ?? [];
          //
          //             showSwapFoodBottomSheet(
          //               context,
          //               currentMeal: meal,
          //               sameCategory: sameCategoryReplacements,
          //               newCategory: sameSubCategory,
          //             );
          //           } catch (e) {
          //             if (context.mounted) {
          //               Navigator.pop(context);
          //               AppSnackBar.show(
          //                 context,
          //                 message: "Failed to fetch alternatives",
          //                 type: SnackBarType.error,
          //               );
          //             }
          //           }
          //         }
          //       },
          //       child: _foodItem(
          //         context,
          //         mealTitle: meal.mealType,
          //         recipeCode: meal.recipeCode.toString(),
          //         planId: meals.isNotEmpty ? meals.first.planId.toString() : "",
          //         image: meal.imageUrl,
          //         title: meal.foodName,
          //         subtitle:
          //             '${meal.quantityGram} Grams • ${meal.quantity} ${meal.quantityUnit} \n${meal.calories.toStringAsFixed(0)} kcal • ${meal.glValue?.toStringAsFixed(2)} GL',
          //         reaction: meal.reaction,
          //         isLogged: itemLocked,
          //         dim: itemLocked && hasOutside,
          //         isOutsideFood: meal.isOutsideFood,
          //       ),
          //     ),
          //   );
          // }),
          ...meals.map((meal) {
            final itemLocked = isLogged && !meal.isOutsideFood;

            Future<void> onSwap() async {
              if (itemLocked) return;

              showDialog(
                context: context,
                barrierDismissible: false,
                builder: (_) => const Center(
                  child: CircularProgressIndicator(color: Color(0xFF007A50)),
                ),
              );

              try {
                final formattedDate =
                    "${selectedDate.year}-${selectedDate.month.toString().padLeft(2, '0')}-${selectedDate.day.toString().padLeft(2, '0')}";

                final response = await MealPlanRepository().getPlanReplacement(
                  date: formattedDate,
                  day: "1",
                  mealSlot: mealSlot,
                  recipeCode: meal.recipeCode,
                  quantity: meal.quantity,
                );

                if (context.mounted) {
                  Navigator.pop(context);
                }

                final sameCategoryReplacements =
                    response['same_category'] ?? [];
                final sameSubCategory = response['new_mapping'] ?? [];

                showSwapFoodBottomSheet(
                  context,
                  currentMeal: meal,
                  sameCategory: sameCategoryReplacements,
                  newCategory: sameSubCategory,
                );
              } catch (e) {
                if (context.mounted) {
                  Navigator.pop(context);
                  AppSnackBar.show(
                    context,
                    message: "Failed to fetch alternatives",
                    type: SnackBarType.error,
                  );
                }
              }
            }

            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: GestureDetector(
                onLongPress: () async {
                  if (!itemLocked) {
                    showDialog(
                      context: context,
                      barrierDismissible: false,
                      builder: (_) => Center(
                        child: CircularProgressIndicator(
                          color: const Color(0xFF007A50),
                        ),
                      ),
                    );

                    try {
                      final formattedDate =
                          "${selectedDate.year}-${selectedDate.month.toString().padLeft(2, '0')}-${selectedDate.day.toString().padLeft(2, '0')}";

                      final response = await MealPlanRepository()
                          .getPlanReplacement(
                            date: formattedDate,
                            day: "1",
                            mealSlot: mealSlot,
                            recipeCode: meal.recipeCode,
                            quantity: meal.quantity,
                          );

                      if (context.mounted) {
                        Navigator.pop(context);
                      }

                      final sameCategoryReplacements =
                          response['same_category'] ?? [];
                      final sameSubCategory = response['new_mapping'] ?? [];

                      showSwapFoodBottomSheet(
                        context,
                        currentMeal: meal,
                        sameCategory: sameCategoryReplacements,
                        newCategory: sameSubCategory,
                      );
                    } catch (e) {
                      if (context.mounted) {
                        Navigator.pop(context);
                        AppSnackBar.show(
                          context,
                          message: "Failed to fetch alternatives",
                          type: SnackBarType.error,
                        );
                      }
                    }
                  }
                },
                child: _foodItem(
                  context,
                  mealTitle: meal.mealType,
                  recipeCode: meal.recipeCode.toString(),
                  planId: meals.isNotEmpty ? meals.first.planId.toString() : "",
                  image: meal.imageUrl,
                  title: meal.foodName,
                  subtitle:
                      '${meal.quantityGram} Grams • ${meal.quantity} ${meal.quantityUnit} \n${meal.calories.toStringAsFixed(0)} kcal • ${meal.glValue?.toStringAsFixed(2)} GL',
                  reaction: meal.reaction,
                  isLogged: itemLocked,
                  dim: itemLocked && hasOutside,
                  isOutsideFood: meal.isOutsideFood,
                  onSwap: itemLocked ? null : onSwap,
                ),
              ),
            );
          }),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  String _getMonthName(int month) {
    const months = [
      '',
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];

    return months[month];
  }

  Widget _mealCard(
    BuildContext context,
    BuildContext parentContext, {
    required String mealTitle,
    required String time,
    required IconData icon,
    required Color iconColor,
    required List<MealPlanModel> meals,
    required Widget child,
    required bool isLogged,
  }) {
    final comboKey = _comboKey(mealTitle);
    final comboReaction = _comboOverrides.containsKey(comboKey)
        ? _comboOverrides[comboKey]
        : (meals.isNotEmpty ? meals.first.comboReaction : null);
    // final comboReaction =
    //     _comboOverrides[_comboKey(mealTitle)] ??
    //     (meals.isNotEmpty ? meals.first.comboReaction : null);
    final comboPlanId = meals.isNotEmpty ? meals.first.planId.toString() : "";
    final comboRecipeCodes = meals.map((e) => e.recipeCode.toString()).toList();

    return Opacity(
      opacity: isLogged ? 0.5 : 1,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE2E2E2)),
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
              child: Row(
                children: [
                  Icon(icon, size: 18, color: iconColor),

                  const SizedBox(width: 8),

                  Text(
                    mealTitle,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),

                  const Spacer(),

                  GestureDetector(
                    onTap: isLogged
                        ? null
                        : () => _reactToMeal(
                            mealSlot: mealTitle,
                            planId: comboPlanId,
                            recipeCodes: comboRecipeCodes,
                            reaction: "like",
                            previous: comboReaction,
                          ),
                    child: Icon(
                      comboReaction == "like"
                          ? Icons.thumb_up_alt
                          : Icons.thumb_up_alt_outlined,
                      size: 18,
                      color: comboReaction == "like"
                          ? Colors.green
                          : Colors.black54,
                    ),
                  ),

                  const SizedBox(width: 12),

                  GestureDetector(
                    onTap: isLogged
                        ? null
                        : () => _reactToMeal(
                            mealSlot: mealTitle,
                            planId: comboPlanId,
                            recipeCodes: comboRecipeCodes,
                            reaction: "dislike",
                            previous: comboReaction,
                          ),
                    child: Icon(
                      comboReaction == "dislike"
                          ? Icons.thumb_down_alt
                          : Icons.thumb_down_alt_outlined,
                      size: 18,
                      color: comboReaction == "dislike"
                          ? Colors.red
                          : Colors.black54,
                    ),
                  ),

                  const SizedBox(width: 14),

                  Text(
                    time,
                    style: const TextStyle(fontSize: 12, color: Colors.black54),
                  ),
                ],
              ),
            ),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: child,
            ),
          ],
        ),
      ),
    );
  }

  Widget _foodItem(
    BuildContext parentContext, {
    required String image,
    required String title,
    required String subtitle,
    required String mealTitle,
    required String planId,
    required String recipeCode,
    required String? reaction,
    required bool isLogged,
    required bool dim,
    required bool isOutsideFood,
    VoidCallback? onSwap,
  }) {
    // final currentReaction =
    //     _itemOverrides[_itemKey(mealTitle, recipeCode)] ?? reaction;
    final overrideKey = _itemKey(mealTitle, recipeCode);
    final currentReaction = _itemOverrides.containsKey(overrideKey)
        ? _itemOverrides[overrideKey]
        : reaction;
    return Opacity(
      opacity: dim ? 0.5 : 1,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: const Color(0xFFF6F6F6),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.network(
                'https://datatools.sjri.res.in/static/VD/food_images_large/$recipeCode.jpg',
                width: 44,
                height: 44,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  width: 44,
                  height: 44,
                  color: Colors.grey.shade300,
                  child: const Icon(Icons.fastfood),
                ),
              ),
            ),

            const SizedBox(width: 12),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),

                  if (isOutsideFood) ...[
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF1E0),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.restaurant,
                            size: 12,
                            color: Color(0xFFB56A4B),
                          ),
                          SizedBox(width: 4),
                          Text(
                            'Outside food',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFFB56A4B),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 4),

                  Text(
                    subtitle,
                    style: const TextStyle(fontSize: 12, color: Colors.black54),
                  ),
                ],
              ),
            ),

            Row(
              children: [
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: isLogged ? null : onSwap,
                  child: const Padding(
                    padding: EdgeInsets.all(4),
                    child: Icon(
                      Icons.swap_horiz,
                      size: 24,
                      color: Colors.lightGreen,
                    ),
                  ),
                ),
                SizedBox(width: 12),

                GestureDetector(
                  onTap: isLogged
                      ? null
                      : () => _reactToRecipe(
                          mealSlot: mealTitle,
                          planId: planId,
                          recipeCode: recipeCode,
                          title: title,
                          reaction: "like",
                          previous: currentReaction,
                        ),
                  child: Icon(
                    currentReaction == "like"
                        ? Icons.thumb_up_alt
                        : Icons.thumb_up_alt_outlined,
                    size: 18,
                    color: currentReaction == "like"
                        ? Colors.green
                        : Colors.black54,
                  ),
                ),

                const SizedBox(width: 12),

                GestureDetector(
                  onTap: isLogged
                      ? null
                      : () => _reactToRecipe(
                          mealSlot: mealTitle,
                          planId: planId,
                          recipeCode: recipeCode,
                          title: title,
                          reaction: "dislike",
                          previous: currentReaction,
                        ),
                  child: Icon(
                    currentReaction == "dislike"
                        ? Icons.thumb_down_alt
                        : Icons.thumb_down_alt_outlined,
                    size: 18,
                    color: currentReaction == "dislike"
                        ? Colors.red
                        : Colors.black54,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void showSwapFoodBottomSheet(
    BuildContext parentContext, {
    required MealPlanModel currentMeal,
    required List<dynamic> sameCategory,
    required List<dynamic> newCategory,
    VoidCallback? onTap,
  }) {
    int selectedIndex = -1;
    int selectedTabIndex = 0;
    bool isLoading = false;

    showModalBottomSheet(
      context: parentContext,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final activeList = selectedTabIndex == 0
                ? sameCategory
                : newCategory;

            return GestureDetector(
              onTap: onTap,
              child: Container(
                height: MediaQuery.of(context).size.height * 0.85,
                decoration: const BoxDecoration(
                  color: Color(0xFFF7F7F7),
                  borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                ),
                child: Column(
                  children: [
                    const SizedBox(height: 10),

                    Container(
                      width: 46,
                      height: 5,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade400,
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),

                    const SizedBox(height: 16),

                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Row(
                        children: [
                          const Text(
                            'Swap food item',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const Spacer(),
                          IconButton(
                            onPressed: isLoading
                                ? null
                                : () => Navigator.pop(context),
                            icon: const Icon(Icons.close),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 12),

                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              "CURRENTLY PLANNED",
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: Colors.black54,
                              ),
                            ),

                            const SizedBox(height: 12),

                            _foodTile(
                              image: currentMeal.imageUrl,
                              title: currentMeal.foodName,
                              kcal:
                                  "${currentMeal.calories.toStringAsFixed(0)} kcal",
                              tag: currentMeal.quantity.toString(),
                              selected: false,
                              glValue: currentMeal.glValue,
                            ),

                            const SizedBox(height: 24),

                            const Text(
                              "CHOOSE AN ALTERNATIVE",
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: Colors.black54,
                              ),
                            ),

                            const SizedBox(height: 12),

                            Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: const Color(0xFFEFEFEF),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Row(
                                children: [
                                  _buildTabItem(
                                    title: "Category",
                                    badgeCount: sameCategory.length,
                                    isSelected: selectedTabIndex == 0,
                                    onTap: isLoading
                                        ? () {}
                                        : () {
                                            setModalState(() {
                                              selectedTabIndex = 0;
                                              selectedIndex = -1;
                                            });
                                          },
                                  ),
                                  _buildTabItem(
                                    title: "Overall",
                                    badgeCount: newCategory.length,
                                    isSelected: selectedTabIndex == 1,
                                    onTap: isLoading
                                        ? () {}
                                        : () {
                                            setModalState(() {
                                              selectedTabIndex = 1;
                                              selectedIndex = -1;
                                            });
                                          },
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(height: 16),

                            if (activeList.isEmpty)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 36,
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  "No options available in this section",
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                              )
                            else
                              ...activeList.asMap().entries.map((entry) {
                                final index = entry.key;
                                final group = entry.value;
                                final item = group[0];

                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: GestureDetector(
                                    onTap: isLoading
                                        ? null
                                        : () {
                                            setModalState(() {
                                              selectedIndex = index;
                                            });
                                          },
                                    child: _foodTile(
                                      image:
                                          'https://datatools.sjri.res.in/static/VD/food_images_large/${item['recipe_code']}.jpg',
                                      title: item['recipe_name'] ?? '',
                                      kcal:
                                          "${item['quantity']} ${item['unit']}",
                                      tag: item['recipe_code'],
                                      glValue: item['gl'],
                                      selected: selectedIndex == index,
                                    ),
                                  ),
                                );
                              }),

                            const SizedBox(height: 120),
                          ],
                        ),
                      ),
                    ),

                    Container(
                      padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(18),
                        ),
                      ),
                      child: SizedBox(
                        width: double.infinity,
                        height: 56,
                        child: ElevatedButton(
                          onPressed: (selectedIndex == -1 || isLoading)
                              ? null
                              : () async {
                                  setModalState(() {
                                    isLoading = true;
                                  });

                                  try {
                                    final selectedItem =
                                        activeList[selectedIndex][0];
                                    final targetDateString =
                                        "${selectedDate.year}-${selectedDate.month.toString().padLeft(2, '0')}-${selectedDate.day.toString().padLeft(2, '0')}";

                                    final response = await MealPlanRepository()
                                        .sendSwapRequest(
                                          date: targetDateString,
                                          mealSlot: currentMeal.mealType
                                              .toLowerCase(),
                                          recipeCodes: [
                                            selectedItem['recipe_code'],
                                          ],
                                          orignalRecipeCodes: [
                                            currentMeal.recipeCode ?? "",
                                          ],
                                        );

                                    final isPossible =
                                        response['possible'] ?? false;

                                    if (isPossible) {
                                      if (!context.mounted) return;
                                      Navigator.pop(context);
                                      AppSnackBar.show(
                                        context,
                                        message:
                                            "Swap request sent successfully",
                                        type: SnackBarType.success,
                                      );
                                      BlocProvider.of<MealPlanBloc>(
                                        parentContext,
                                      ).add(
                                        FetchMealPlanEvent(
                                          date: targetDateString,
                                          forceRefresh: true,
                                        ),
                                      );
                                    } else {
                                      if (!context.mounted) return;
                                      Navigator.pop(context);
                                      AppSnackBar.show(
                                        context,
                                        message: "Not able to swap this item",
                                        type: SnackBarType.error,
                                      );
                                    }
                                  } catch (e) {
                                    print("❌ SEND SWAP ERROR ===== $e");
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        SnackBar(content: Text(e.toString())),
                                      );
                                    }
                                  } finally {
                                    if (context.mounted) {
                                      setModalState(() {
                                        isLoading = false;
                                      });
                                    }
                                  }
                                },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF007A50),
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: isLoading
                              ? const SizedBox(
                                  height: 24,
                                  width: 24,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2.5,
                                  ),
                                )
                              : const Text(
                                  'Send swap request',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                  ),
                                ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildTabItem({
    required String title,
    required int badgeCount,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : [],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected
                      ? const Color(0xFF007A50)
                      : Colors.grey.shade700,
                ),
              ),
              if (badgeCount > 0) ...[
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? const Color(0xFF007A50).withOpacity(0.12)
                        : Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '$badgeCount',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: isSelected
                          ? const Color(0xFF007A50)
                          : Colors.grey.shade800,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _foodTile({
    required String image,
    required String title,
    required String kcal,
    required String tag,
    required bool selected,
    double? glValue,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: selected ? const Color(0xFFDDF1EA) : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: selected ? const Color(0xFF007A50) : const Color(0xFFD6D6D6),
        ),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Image.network(
              image,
              width: 54,
              height: 54,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return Container(
                  width: 54,
                  height: 54,
                  color: Colors.grey.shade200,
                  child: const Icon(Icons.fastfood),
                );
              },
            ),
          ),

          const SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),

                const SizedBox(height: 6),

                Wrap(
                  spacing: 5,
                  runSpacing: 4,
                  children: [
                    _foodInfoBadge(kcal),

                    if (glValue != null)
                      _foodInfoBadge("${glValue.toStringAsFixed(1)} GL"),
                  ],
                ),
              ],
            ),
          ),

          if (selected) ...[
            const SizedBox(width: 8),
            const CircleAvatar(
              radius: 11,
              backgroundColor: Color(0xFF007A50),
              child: Icon(Icons.check, size: 14, color: Colors.white),
            ),
          ],
        ],
      ),
    );
  }

  Widget _foodInfoBadge(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.grey.shade200,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500),
      ),
    );
  }

  //
  // Widget _foodTile({
  //   required String image,
  //   required String title,
  //   required String kcal,
  //   required String tag,
  //   required bool selected,
  //   double? glValue,
  // }) {
  //   return Container(
  //     padding: const EdgeInsets.all(10),
  //     decoration: BoxDecoration(
  //       color: selected ? const Color(0xFFDDF1EA) : Colors.white,
  //       borderRadius: BorderRadius.circular(14),
  //       border: Border.all(
  //         color: selected ? const Color(0xFF007A50) : const Color(0xFFD6D6D6),
  //       ),
  //     ),
  //     child: Row(
  //       children: [
  //         ClipRRect(
  //           borderRadius: BorderRadius.circular(10),
  //           child: Image.network(
  //             image,
  //             width: 54,
  //             height: 54,
  //             fit: BoxFit.cover,
  //           ),
  //         ),
  //
  //         const SizedBox(width: 12),
  //
  //         Expanded(
  //           child: Column(
  //             crossAxisAlignment: CrossAxisAlignment.start,
  //             children: [
  //               Text(
  //                 title,
  //                 style: const TextStyle(
  //                   fontSize: 15,
  //                   fontWeight: FontWeight.w600,
  //                 ),
  //               ),
  //
  //               const SizedBox(height: 6),
  //
  //               Row(
  //                 children: [
  //                   Container(
  //                     padding: const EdgeInsets.symmetric(
  //                       horizontal: 8,
  //                       vertical: 4,
  //                     ),
  //                     decoration: BoxDecoration(
  //                       color: Colors.grey.shade200,
  //                       borderRadius: BorderRadius.circular(20),
  //                     ),
  //                     child: Text(
  //                       kcal,
  //                       style: const TextStyle(
  //                         fontSize: 11,
  //                         fontWeight: FontWeight.w500,
  //                       ),
  //                     ),
  //                   ),
  //                   SizedBox(width: 5),
  //                   Container(
  //                     padding: const EdgeInsets.symmetric(
  //                       horizontal: 8,
  //                       vertical: 4,
  //                     ),
  //                     decoration: BoxDecoration(
  //                       color: Colors.grey.shade200,
  //                       borderRadius: BorderRadius.circular(20),
  //                     ),
  //                     child: Text(
  //                       "${glValue?.toStringAsFixed(1)} GL",
  //                       style: const TextStyle(
  //                         fontSize: 11,
  //                         fontWeight: FontWeight.w500,
  //                       ),
  //                     ),
  //                   ),
  //
  //                   const SizedBox(width: 8),
  //                 ],
  //               ),
  //             ],
  //           ),
  //         ),
  //
  //         if (selected)
  //           const CircleAvatar(
  //             radius: 11,
  //             backgroundColor: Color(0xFF007A50),
  //             child: Icon(Icons.check, size: 14, color: Colors.white),
  //           ),
  //       ],
  //     ),
  //   );
  // }
}
