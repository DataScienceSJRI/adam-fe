import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../bloc/plan_meal/outside_food_bloc.dart';
import '../../../../core/constants/api_endpoints.dart';
import '../../../../data/models/recipe/recipe_model_unit.dart';
import '../../../../data/repositories/outside_food_repository.dart';
import '../../../../data/repositories/recipe_repository.dart';
import '../../../utils/custom_snackbar.dart';
import '../../dashboard/dashboard_wrapper.dart';

import 'dart:convert';

import 'package:adam/service/api_service.dart';
import 'package:adam/service/token_manager.dart';

class CuisineDish {
  final String recipeCode;
  final String recipeName;
  final String? cuisineType;

  const CuisineDish({
    required this.recipeCode,
    required this.recipeName,
    this.cuisineType,
  });

  factory CuisineDish.fromJson(Map<String, dynamic> json) {
    return CuisineDish(
      recipeCode: (json['recipe_code'] ?? '').toString(),
      recipeName: (json['recipe_name'] ?? '').toString(),
      cuisineType: json['cuisine_type']?.toString(),
    );
  }
}

abstract class CuisineDishRepository {
  Future<List<CuisineDish>> fetchByCuisine(String cuisineType);
}

class ApiCuisineDishRepository implements CuisineDishRepository {
  final ApiService _apiService;
  final TokenManager _tokenManager;

  ApiCuisineDishRepository({ApiService? apiService, TokenManager? tokenManager})
    : _apiService = apiService ?? ApiService(),
      _tokenManager = tokenManager ?? TokenManager();

  @override
  Future<List<CuisineDish>> fetchByCuisine(String cuisineType) async {
    debugPrint('========================================');
    debugPrint('🍽️ [CuisineDishRepository] Fetching dishes from API');
    debugPrint('🍽️ Selected cuisine: $cuisineType');

    try {
      final token = await _tokenManager.getValidAccessToken();

      if (token == null || token.isEmpty) {
        throw Exception('Access token missing. Please login again.');
      }

      final normalizedCuisine = cuisineType.trim();

      final endpoint =
          '${ApiEndpoints.getCuisineApi}'
          '?cuisine_type=${Uri.encodeComponent(normalizedCuisine)}';

      debugPrint('📡 [GET] $endpoint');
      debugPrint('🔐 Authorization: Bearer token attached');
      debugPrint('🍽️ Cuisine query parameter: $normalizedCuisine');

      final response = await _apiService.get(
        endpoint,
        headers: {'Authorization': 'Bearer $token', 'accept': '*/*'},
      );

      debugPrint('📥 API response type: ${response.runtimeType}');
      debugPrint('📥 API response: $response');

      dynamic decodedResponse = response;

      if (response is String) {
        decodedResponse = jsonDecode(response);
      }

      List<dynamic> items;

      if (decodedResponse is List) {
        items = decodedResponse;
      } else if (decodedResponse is Map) {
        final data =
            decodedResponse['data'] ??
            decodedResponse['items'] ??
            decodedResponse['recipes'] ??
            decodedResponse['outside_foods'];

        if (data is! List) {
          throw Exception(
            'Invalid API response: expected a list of outside foods.',
          );
        }

        items = data;
      } else {
        throw Exception('Unexpected outside-food API response format.');
      }

      final dishes = items
          .map((item) {
            if (item is! Map) {
              throw Exception('Invalid outside-food item: $item');
            }

            return CuisineDish.fromJson(Map<String, dynamic>.from(item));
          })
          .where((dish) {
            return dish.recipeCode.isNotEmpty && dish.recipeName.isNotEmpty;
          })
          .toList();

      dishes.sort(
        (a, b) =>
            a.recipeName.toLowerCase().compareTo(b.recipeName.toLowerCase()),
      );

      debugPrint('✅ Total raw items received: ${items.length}');
      debugPrint('✅ Valid dishes: ${dishes.length}');

      for (final dish in dishes) {
        debugPrint(
          '🍴 ${dish.recipeName} | '
          '${dish.recipeCode} | ${dish.cuisineType}',
        );
      }

      debugPrint('========================================');

      return dishes;
    } catch (e, stackTrace) {
      debugPrint('❌ [CuisineDishRepository] API error: $e');
      debugPrint('$stackTrace');
      rethrow;
    }
  }
}

class CuisineDishesScreen extends StatefulWidget {
  final String cuisineType;
  final CuisineDishRepository? repository;

  const CuisineDishesScreen({
    super.key,
    required this.cuisineType,
    this.repository,
  });

  @override
  State<CuisineDishesScreen> createState() => _CuisineDishesScreenState();
}

class _CuisineDishesScreenState extends State<CuisineDishesScreen> {
  static const Color _green = Color(0xFF174C36);
  static const Color _cream = Color(0xFFFAF8F2);
  static const Color _ink = Color(0xFF202820);
  static const Color _muted = Color(0xFF777C73);

  late final CuisineDishRepository _repository;
  final TextEditingController _searchController = TextEditingController();

  List<CuisineDish> _dishes = [];
  bool _isLoading = true;
  String? _errorMessage;
  String _searchQuery = '';
  final RecipeRepository _recipeRepository = RecipeRepository();

  @override
  void initState() {
    super.initState();

    _repository = widget.repository ?? ApiCuisineDishRepository();

    debugPrint('🟢 CuisineDishesScreen initialized');
    debugPrint('🟢 Selected cuisine: ${widget.cuisineType}');

    _loadDishes();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadDishes() async {
    debugPrint('➡️ Loading dishes for ${widget.cuisineType}');

    if (mounted) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final result = await _repository.fetchByCuisine(widget.cuisineType);

      if (!mounted) return;

      setState(() {
        _dishes = result;
        _isLoading = false;
      });

      debugPrint('✅ Screen updated with ${result.length} dishes');
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _errorMessage = 'Unable to load dishes. Please try again.';
      });

      debugPrint('❌ Screen loading error: $e');
    }
  }

  List<CuisineDish> get _filteredDishes {
    final query = _searchQuery.trim().toLowerCase();

    if (query.isEmpty) return _dishes;

    return _dishes.where((dish) {
      return dish.recipeName.toLowerCase().contains(query) ||
          dish.recipeCode.toLowerCase().contains(query);
    }).toList();
  }

  String get _subtitle {
    switch (widget.cuisineType.toLowerCase()) {
      case 'South Indian':
        return 'Dosas, idlis and comforting classics';
      case 'North Indian':
        return 'Curries, rotis and rich flavours';
      case 'Indo Chinese':
        return 'Noodles, rice and spicy favourites';
      case 'Continental':
        return 'Pasta, salads and world favourites';
      default:
        return 'Discover delicious dishes';
    }
  }

  String _imageUrl(String recipeCode) {
    return 'https://datatools.sjri.res.in/static/VD/'
        'food_images_large/$recipeCode.jpg';
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredDishes;

    return Scaffold(
      backgroundColor: _cream,
      appBar: AppBar(
        backgroundColor: _cream,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        title: const Text(
          'GOOD FOOD, GOOD MOOD',
          style: TextStyle(
            color: _green,
            fontSize: 10,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.2,
          ),
        ),
        leadingWidth: 64,
        leading: Padding(
          padding: const EdgeInsets.only(left: 16),
          child: Center(
            child: Material(
              color: Colors.white,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () => Navigator.maybePop(context),
                child: Container(
                  height: 42,
                  width: 42,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: const Color(0xFFE8E8E0)),
                  ),
                  child: const Icon(
                    Icons.arrow_back_rounded,
                    color: _green,
                    size: 21,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE8F1E8),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.restaurant_menu_rounded,
                          size: 15,
                          color: _green,
                        ),
                        SizedBox(width: 6),
                        Text(
                          'EXPLORE YOUR TASTE',
                          style: TextStyle(
                            color: _green,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    widget.cuisineType,
                    style: const TextStyle(
                      color: _green,
                      fontSize: 30,
                      height: 1.15,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.7,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    _subtitle,
                    style: const TextStyle(
                      color: _muted,
                      fontSize: 14,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 22),
                  TextField(
                    controller: _searchController,
                    onChanged: (value) {
                      setState(() => _searchQuery = value);
                    },
                    style: const TextStyle(color: _ink, fontSize: 14),
                    decoration: InputDecoration(
                      hintText: 'Search dishes...',
                      hintStyle: const TextStyle(color: _muted, fontSize: 14),
                      prefixIcon: const Icon(
                        Icons.search_rounded,
                        color: _green,
                      ),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _searchQuery = '');
                              },
                              icon: const Icon(
                                Icons.close_rounded,
                                color: _muted,
                              ),
                            )
                          : null,
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(
                        vertical: 15,
                        horizontal: 16,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: const BorderSide(color: Color(0xFFE9E8DF)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: const BorderSide(color: Color(0xFFE9E8DF)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: const BorderSide(color: _green, width: 1.4),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  if (!_isLoading && _errorMessage == null)
                    Row(
                      children: [
                        const Text(
                          'Your dishes',
                          style: TextStyle(
                            color: _ink,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          '${filtered.length} ${filtered.length == 1 ? 'dish' : 'dishes'}',
                          style: const TextStyle(
                            color: _muted,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  const SizedBox(height: 12),
                ],
              ),
            ),
            Expanded(
              child: _isLoading
                  ? const Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CircularProgressIndicator(
                            color: _green,
                            strokeWidth: 2.5,
                          ),
                          SizedBox(height: 14),
                          Text(
                            'Finding delicious dishes...',
                            style: TextStyle(color: _muted, fontSize: 13),
                          ),
                        ],
                      ),
                    )
                  : _errorMessage != null
                  ? _buildMessageState(
                      icon: Icons.wifi_off_rounded,
                      message: _errorMessage!,
                      buttonText: 'Try again',
                      onPressed: _loadDishes,
                    )
                  : filtered.isEmpty
                  ? _buildMessageState(
                      icon: Icons.no_food_rounded,
                      message: _searchQuery.isNotEmpty
                          ? 'No dishes match your search.'
                          : 'No dishes found for this cuisine yet.',
                      buttonText: _searchQuery.isNotEmpty
                          ? 'Clear search'
                          : 'Refresh',
                      onPressed: _searchQuery.isNotEmpty
                          ? () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            }
                          : _loadDishes,
                    )
                  : GridView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                      physics: const BouncingScrollPhysics(),
                      itemCount: filtered.length,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 14,
                            childAspectRatio: 0.70,
                          ),
                      itemBuilder: (context, index) {
                        final dish = filtered[index];

                        return _DishCard(
                          name: dish.recipeName,
                          recipeCode: dish.recipeCode,
                          imageUrl: _imageUrl(dish.recipeCode),
                          onTap: () => _showMealDialog(dish),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showMealDialog(CuisineDish dish) async {
    DateTime selectedDate = DateTime.now();
    String selectedMealSlot = 'lunch';
    int quantity = 1;

    late final Future<RecipeUnit?> unitFuture = _recipeRepository
        .fetchRecipeUnit(dish.recipeCode);

    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withOpacity(0.5),
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final formattedDate =
                '${selectedDate.year.toString().padLeft(4, '0')}-'
                '${selectedDate.month.toString().padLeft(2, '0')}-'
                '${selectedDate.day.toString().padLeft(2, '0')}';

            final displayDate =
                '${selectedDate.day.toString().padLeft(2, '0')} '
                '${_monthName(selectedDate.month)} '
                '${selectedDate.year}';

            return Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              ),
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
              ),
              child: SafeArea(
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          margin: const EdgeInsets.only(top: 12, bottom: 8),
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: const Color(0xFFE2E8F0),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),

                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 8, 12, 16),
                        child: Row(
                          children: [
                            Container(
                              height: 44,
                              width: 44,
                              decoration: BoxDecoration(
                                color: const Color(0xFFDCFCE7),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: const Icon(
                                Icons.restaurant_menu_rounded,
                                color: Color(0xFF16A34A),
                                size: 22,
                              ),
                            ),
                            const SizedBox(width: 12),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Add to Meal Log',
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF0F172A),
                                      letterSpacing: -0.3,
                                    ),
                                  ),
                                  SizedBox(height: 2),
                                  Text(
                                    'Choose meal date and slot',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Color(0xFF64748B),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              onPressed: () =>
                                  Navigator.pop(dialogContext, false),
                              visualDensity: VisualDensity.compact,
                              icon: const Icon(
                                Icons.close_rounded,
                                color: Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const Divider(height: 1, color: Color(0xFFF1F5F9)),

                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF8FAFC),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: const Color(0xFFE2E8F0),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    height: 44,
                                    width: 44,
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: const Color(0xFFDCFCE7),
                                      ),
                                    ),
                                    child: const Icon(
                                      Icons.lunch_dining_rounded,
                                      color: Color(0xFF16A34A),
                                      size: 22,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Text(
                                          'SELECTED DISH',
                                          style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: 0.8,
                                            color: Color(0xFF16A34A),
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          dish.recipeName,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 14,
                                            height: 1.3,
                                            fontWeight: FontWeight.w700,
                                            color: Color(0xFF0F172A),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(height: 20),

                            const Text(
                              'Meal Date',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                            const SizedBox(height: 8),
                            InkWell(
                              borderRadius: BorderRadius.circular(14),
                              onTap: () async {
                                final now = DateTime.now();

                                final today = DateTime(
                                  now.year,
                                  now.month,
                                  now.day,
                                );

                                final pickedDate = await showDatePicker(
                                  context: dialogContext,
                                  initialDate: selectedDate,
                                  firstDate: today.subtract(
                                    const Duration(days: 7),
                                  ),
                                  lastDate: DateTime.now(),
                                  builder: (context, child) {
                                    return Theme(
                                      data: Theme.of(context).copyWith(
                                        colorScheme: const ColorScheme.light(
                                          primary: Color(0xFF16A34A),
                                          onPrimary: Colors.white,
                                          surface: Colors.white,
                                          onSurface: Color(0xFF0F172A),
                                        ),
                                      ),
                                      child: child!,
                                    );
                                  },
                                );

                                if (pickedDate != null) {
                                  setDialogState(() {
                                    selectedDate = pickedDate;
                                  });
                                }
                              },
                              child: Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 12,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  border: Border.all(
                                    color: const Color(0xFFCBD5E1),
                                  ),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(6),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFDCFCE7),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: const Icon(
                                        Icons.calendar_month_rounded,
                                        color: Color(0xFF16A34A),
                                        size: 18,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            displayDate,
                                            style: const TextStyle(
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w700,
                                              color: Color(0xFF0F172A),
                                            ),
                                          ),
                                          const SizedBox(height: 1),
                                          const Text(
                                            'Tap to modify date',
                                            style: TextStyle(
                                              fontSize: 11,
                                              color: Color(0xFF64748B),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const Icon(
                                      Icons.chevron_right_rounded,
                                      size: 20,
                                      color: Color(0xFF64748B),
                                    ),
                                  ],
                                ),
                              ),
                            ),

                            const SizedBox(height: 20),

                            const Text(
                              'Meal Slot',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                _buildMealSlotTile(
                                  label: 'Breakfast',
                                  icon: Icons.wb_twilight_rounded,
                                  value: 'breakfast',
                                  selectedValue: selectedMealSlot,
                                  onTap: () {
                                    setDialogState(() {
                                      selectedMealSlot = 'breakfast';
                                    });
                                  },
                                ),
                                const SizedBox(width: 8),
                                _buildMealSlotTile(
                                  label: 'Lunch',
                                  icon: Icons.wb_sunny_rounded,
                                  value: 'lunch',
                                  selectedValue: selectedMealSlot,
                                  onTap: () {
                                    setDialogState(() {
                                      selectedMealSlot = 'lunch';
                                    });
                                  },
                                ),
                                const SizedBox(width: 8),
                                _buildMealSlotTile(
                                  label: 'Dinner',
                                  icon: Icons.nights_stay_rounded,
                                  value: 'dinner',
                                  selectedValue: selectedMealSlot,
                                  onTap: () {
                                    setDialogState(() {
                                      selectedMealSlot = 'dinner';
                                    });
                                  },
                                ),
                                const SizedBox(width: 8),
                                _buildMealSlotTile(
                                  label: 'Snacks',
                                  icon: Icons.emoji_food_beverage_rounded,
                                  value: 'snacks',
                                  selectedValue: selectedMealSlot,
                                  onTap: () {
                                    setDialogState(() {
                                      selectedMealSlot = 'snacks';
                                    });
                                  },
                                ),
                              ],
                            ),

                            const SizedBox(height: 28),

                            const Text(
                              'Quantity',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                            const SizedBox(height: 8),
                            // TextFormField(
                            //   initialValue: '1',
                            //   keyboardType: TextInputType.number,
                            //   inputFormatters: [
                            //     FilteringTextInputFormatter.digitsOnly,
                            //   ],
                            //   onChanged: (value) {
                            //     setDialogState(() {
                            //       quantity = int.tryParse(value) ?? 0;
                            //     });
                            //   },
                            //   style: const TextStyle(
                            //     fontSize: 14,
                            //     fontWeight: FontWeight.w600,
                            //     color: Color(0xFF0F172A),
                            //   ),
                            //   decoration: InputDecoration(
                            //     hintText: 'Enter quantity',
                            //     errorText: quantity < 1
                            //         ? 'Enter at least 1'
                            //         : null,
                            //     prefixIcon: const Icon(
                            //       Icons.numbers_rounded,
                            //       color: Color(0xFF16A34A),
                            //       size: 20,
                            //     ),
                            //     contentPadding: const EdgeInsets.symmetric(
                            //       horizontal: 14,
                            //       vertical: 12,
                            //     ),
                            //     border: OutlineInputBorder(
                            //       borderRadius: BorderRadius.circular(14),
                            //       borderSide: const BorderSide(
                            //         color: Color(0xFFCBD5E1),
                            //       ),
                            //     ),
                            //     enabledBorder: OutlineInputBorder(
                            //       borderRadius: BorderRadius.circular(14),
                            //       borderSide: const BorderSide(
                            //         color: Color(0xFFCBD5E1),
                            //       ),
                            //     ),
                            //     focusedBorder: OutlineInputBorder(
                            //       borderRadius: BorderRadius.circular(14),
                            //       borderSide: const BorderSide(
                            //         color: Color(0xFF16A34A),
                            //         width: 1.4,
                            //       ),
                            //     ),
                            //   ),
                            // ),
                            FutureBuilder<RecipeUnit?>(
                              future: unitFuture,
                              builder: (context, snapshot) {
                                final isLoadingUnit =
                                    snapshot.connectionState ==
                                    ConnectionState.waiting;
                                final unitLabel =
                                    snapshot.data?.unit ??
                                    ''; // <-- adjust field name

                                return TextFormField(
                                  initialValue: '1',
                                  keyboardType: TextInputType.number,
                                  inputFormatters: [
                                    FilteringTextInputFormatter.digitsOnly,
                                  ],
                                  onChanged: (value) {
                                    setDialogState(() {
                                      quantity = int.tryParse(value) ?? 0;
                                    });
                                  },
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF0F172A),
                                  ),
                                  decoration: InputDecoration(
                                    hintText: 'Enter quantity',
                                    errorText: quantity < 1
                                        ? 'Enter at least 1'
                                        : null,
                                    // no prefixIcon, so no "#"
                                    suffixIcon: isLoadingUnit
                                        ? const Padding(
                                            padding: EdgeInsets.all(14),
                                            child: SizedBox(
                                              height: 16,
                                              width: 16,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                                color: Color(0xFF16A34A),
                                              ),
                                            ),
                                          )
                                        : null,
                                    suffixText: unitLabel.isEmpty
                                        ? null
                                        : unitLabel,
                                    suffixStyle: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF64748B),
                                    ),
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 12,
                                    ),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(14),
                                      borderSide: const BorderSide(
                                        color: Color(0xFFCBD5E1),
                                      ),
                                    ),
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(14),
                                      borderSide: const BorderSide(
                                        color: Color(0xFFCBD5E1),
                                      ),
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(14),
                                      borderSide: const BorderSide(
                                        color: Color(0xFF16A34A),
                                        width: 1.4,
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                            const SizedBox(height: 20),

                            SizedBox(
                              width: double.infinity,
                              height: 48,
                              child: ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF16A34A),
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                                onPressed: () {
                                  debugPrint(
                                    '📅 Selected date: $formattedDate',
                                  );
                                  debugPrint(
                                    '🍲 Recipe name: ${dish.recipeName}',
                                  );
                                  debugPrint(
                                    '🆔 Recipe code: ${dish.recipeCode}',
                                  );
                                  debugPrint('🥗 Meal slot: $selectedMealSlot');
                                  debugPrint('🔢 Quantity: 1');
                                  debugPrint('🔢 Quantity: $quantity');

                                  Navigator.pop(dialogContext, true);
                                },
                                child: const Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.check_rounded, size: 20),
                                    SizedBox(width: 8),
                                    Text(
                                      'Confirm Meal',
                                      style: TextStyle(
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            SizedBox(
                              width: double.infinity,
                              height: 42,
                              child: TextButton(
                                onPressed: () {
                                  Navigator.pop(dialogContext, false);
                                },
                                style: TextButton.styleFrom(
                                  foregroundColor: const Color(0xFF64748B),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                child: const Text(
                                  'Cancel',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    if (!mounted || result != true) {
      debugPrint('ℹ️ Meal addition cancelled.');
      return;
    }

    final formattedDate =
        '${selectedDate.year.toString().padLeft(4, '0')}-'
        '${selectedDate.month.toString().padLeft(2, '0')}-'
        '${selectedDate.day.toString().padLeft(2, '0')}';

    debugPrint('========================================');
    debugPrint('🚀 Calling swap outside food API');
    debugPrint('📅 Date: $formattedDate');
    debugPrint('🍲 Recipe: ${dish.recipeName}');
    debugPrint('🆔 Recipe code: ${dish.recipeCode}');
    debugPrint('🥗 Meal slot: $selectedMealSlot');
    debugPrint('🔢 Quantity: $quantity');

    try {
      AppSnackBar.show(
        context,
        message: 'Adding meal...',
        type: SnackBarType.info,
      );

      final outsideFoodRepository = OutsideFoodRepository();

      final response = await outsideFoodRepository.addOutsideFood(
        date: formattedDate,
        mealSlot: selectedMealSlot,
        quantity: quantity,
        recipeCodes: [dish.recipeCode],
      );

      if (!mounted) return;

      debugPrint('✅ Swap API response: $response');
      debugPrint('✅ Meal added successfully');
      if (response.message != null) {
        AppSnackBar.show(
          context,
          message: response.message ?? "",
          type: SnackBarType.success,
        );
      } else {
        AppSnackBar.show(
          context,
          message: 'Meal added successfully!',
          type: SnackBarType.success,
        );
      }

      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => BlocProvider(
            create: (_) =>
                OutsideFoodBloc(repository: OutsideFoodRepository())
                  ..add(FetchOutsideFoodsEvent()),
            child: const MainScreenWrapper(initialIndex: 1),
          ),
        ),
      );
    } catch (e, stackTrace) {
      debugPrint('❌ Failed to add meal: $e');
      debugPrint('$stackTrace');

      if (!mounted) return;

      AppSnackBar.show(context, message: '$e', type: SnackBarType.error);
    }

    debugPrint('========================================');
  }

  Widget _buildMealSlotTile({
    required String label,
    required IconData icon,
    required String value,
    required String selectedValue,
    required VoidCallback onTap,
  }) {
    final isSelected = value == selectedValue;

    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isSelected
                ? const Color(0xFF16A34A)
                : const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected
                  ? const Color(0xFF16A34A)
                  : const Color(0xFFE2E8F0),
              width: 1.5,
            ),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: const Color(0xFF16A34A).withOpacity(0.2),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Column(
            children: [
              Icon(
                icon,
                size: 20,
                color: isSelected ? Colors.white : const Color(0xFF64748B),
              ),
              const SizedBox(height: 5),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected ? Colors.white : const Color(0xFF334155),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _monthName(int month) {
    const months = [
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

    return months[month - 1];
  }

  Widget _buildMessageState({
    required IconData icon,
    required String message,
    required String buttonText,
    required VoidCallback onPressed,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              height: 68,
              width: 68,
              decoration: const BoxDecoration(
                color: Color(0xFFE8F1E8),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: _green, size: 30),
            ),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: _ink,
                fontSize: 15,
                height: 1.5,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: onPressed,
              style: OutlinedButton.styleFrom(
                foregroundColor: _green,
                side: const BorderSide(color: _green),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(buttonText),
            ),
          ],
        ),
      ),
    );
  }
}

class _DishCard extends StatelessWidget {
  final String name;
  final String recipeCode;
  final String imageUrl;
  final VoidCallback onTap;

  const _DishCard({
    required this.name,
    required this.recipeCode,
    required this.imageUrl,
    required this.onTap,
  });

  static const Color _green = Color(0xFF174C36);

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.055),
            blurRadius: 16,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Material(
          color: Colors.white,
          child: InkWell(
            onTap: onTap,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.network(
                        imageUrl,
                        fit: BoxFit.cover,
                        loadingBuilder: (context, child, progress) {
                          if (progress == null) return child;

                          return Container(
                            color: const Color(0xFFF0F0E9),
                            child: const Center(
                              child: SizedBox(
                                height: 23,
                                width: 23,
                                child: CircularProgressIndicator(
                                  color: _green,
                                  strokeWidth: 2,
                                ),
                              ),
                            ),
                          );
                        },
                        errorBuilder: (context, error, stackTrace) {
                          debugPrint(
                            '🖼️ Image failed for $recipeCode: $error',
                          );

                          return Container(
                            color: const Color(0xFFF0F0E9),
                            child: const Center(
                              child: Icon(
                                Icons.restaurant_rounded,
                                size: 38,
                                color: Color(0xFFB8C5B8),
                              ),
                            ),
                          );
                        },
                      ),
                      Positioned(
                        top: 10,
                        right: 10,
                        child: Container(
                          height: 34,
                          width: 34,
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.94),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.arrow_outward_rounded,
                            size: 17,
                            color: _green,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 10, 14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Text(
                          name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFF202820),
                            fontSize: 14,
                            height: 1.35,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: _green.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: const Icon(
                          Icons.chevron_right_rounded,
                          color: _green,
                          size: 19,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
