import 'package:adam/core/constants/api_endpoints.dart';
import 'package:adam/data/models/preference_model.dart';
import 'package:adam/data/repositories/preference_repository.dart';
import 'package:adam/ui/screens/dashboard/dashboard_wrapper.dart';
import 'package:adam/ui/screens/preference/progress_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../bloc/preference/preference_bloc.dart';
import '../../../data/repositories/profile_repository.dart';
import 'food_tile.dart';

class PreferenceScreen extends StatelessWidget {
  const PreferenceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => PreferenceBloc(repository: PreferenceRepository()),
      child: const _PreferenceView(),
    );
  }
}

class _PreferenceView extends StatefulWidget {
  const _PreferenceView();

  @override
  State<_PreferenceView> createState() => _PreferenceViewState();
}

class _PreferenceViewState extends State<_PreferenceView> {
  static const int _dietSteps = 1;
  static const int _mealSteps = 8;

  int currentStep = 1;
  final int totalSteps = _dietSteps + _mealSteps;

  bool _isLoading = true;
  bool _isSaving = false;

  final List<PreferenceModel> breakfastOptions = [];
  final List<PreferenceModel> beverageOptions = [];
  final List<PreferenceModel> sideDishBreakfastOptions = [];
  final List<PreferenceModel> lunchOptions = [];
  final List<PreferenceModel> sideDishLunchOptions = [];
  final List<PreferenceModel> dinnerOptions = [];
  final List<PreferenceModel> sideDishDinnerOptions = [];
  final List<PreferenceModel> snackOptions = [];

  String? selectedDietaryIds;
  final Set<String> selectedBreakfastIds = {};
  final Set<String> selectedBeverageIds = {};
  final Set<String> selectedBreakfastSideIds = {};
  final Set<String> selectedLunchIds = {};
  final Set<String> selectedLunchSideIds = {};
  final Set<String> selectedDinnerIds = {};
  final Set<String> selectedDinnerSideIds = {};
  final Set<String> selectedSnackIds = {};

  final Set<String> selectedNonVegDays = {};
  final Set<String> selectedNonVegPrefs = {};
  bool preferMillet = false;

  static const List<String> _weekDays = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];
  static const List<String> _nonVegItems = [
    'Chicken',
    'Beef',
    'Pork',
    'Fish',
    'Goat',
    'Sheep',
    'Egg',
  ];

  bool showClock = false;
  late final SupabaseClient _supabase;
  final ScrollController _scrollController = ScrollController();
  int selectedHour = 8;
  int selectedMinute = 0;
  String selectedPeriod = 'AM';
  TimeOfDay? breakfastTime;
  TimeOfDay? lunchTime;
  TimeOfDay? dinnerTime;
  int tempHour = 8;
  int tempMinute = 0;
  bool tempIsAm = true;
  bool takeThirdSideLunch = false;
  bool takeBeverage = false;
  bool takeBreakfastSide = false;
  bool takeLunchSide = false;
  bool takeDinnerSide = false;
  bool snackEnabled = false;
  bool isSnackLoading = false;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  bool isActivityLoading = false;
  String? selectedActivityLevel;
  String? selectedGender;

  final List<PreferenceModel> dietaryOptions = [
    PreferenceModel(id: 'Veg', title: 'Veg', icon: Icons.eco),
    PreferenceModel(id: 'Non Veg', title: 'Non Veg', icon: Icons.set_meal),
    PreferenceModel(id: 'Eggtarian', title: 'Eggtarian', icon: Icons.egg),
    PreferenceModel(id: 'Vegan', title: 'Vegan', icon: Icons.grass),
    PreferenceModel(id: 'Ovo Veg', title: 'Ovo Veg', icon: Icons.grass),
  ];

  String get _userId {
    final email = _supabase.auth.currentUser?.email ?? '';
    return email.split('@').first.toUpperCase();
  }

  @override
  void initState() {
    super.initState();
    _supabase = Supabase.instance.client;
    _isLoading = true;

    context.read<PreferenceBloc>().add(LoadPreferencesEvent());

    _loadExistingData();
    _loadProfile();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _clearSearch() {
    _searchController.clear();
    _searchQuery = '';
  }

  Future<void> _loadProfile() async {
    try {
      final data = await PreferenceRepository().getProfile();
      if (data.isEmpty) {
        await _loadExistingData();
        return;
      }

      String norm(dynamic v) =>
          v.toString().toLowerCase().replaceAll(RegExp(r'[\s\-_]'), '');

      final type = data['dietary_type'];
      selectedDietaryIds = type == null
          ? null
          : dietaryOptions
                .where((o) => norm(o.id) == norm(type))
                .map((o) => o.id)
                .firstOrNull;

      Set<String> toChips(dynamic raw, List<String> labels) {
        if (raw is! List) return {};
        return raw
            .map((e) => labels.where((l) => norm(l) == norm(e)).firstOrNull)
            .whereType<String>()
            .toSet();
      }

      selectedNonVegDays
        ..clear()
        ..addAll(toChips(data['non_veg_days'], _weekDays));

      selectedNonVegPrefs
        ..clear()
        ..addAll(toChips(data['non_veg_types'], _nonVegItems));

      preferMillet = data['millets_preferred'] == true;

      if (mounted) setState(() {});
    } catch (e) {
      debugPrint("❌ Profile load error: $e");
      await _loadExistingData();
    }
  }

  Set<String> _splitCsv(dynamic raw) {
    if (raw == null) return {};
    return raw
        .toString()
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toSet();
  }

  Future<void> _loadExistingData() async {
    try {
      final response = await _supabase
          .from('BE_Preference_onboarding_details')
          .select()
          .eq('user_id', _userId)
          .order('created_at', ascending: false)
          .limit(1);

      if (response.isEmpty) return;

      final data = response.first;

      selectedDietaryIds = data['dietary_type'];

      selectedNonVegDays
        ..clear()
        ..addAll(_splitCsv(data['non_veg_days']));

      selectedNonVegPrefs
        ..clear()
        ..addAll(_splitCsv(data['non_veg_preferences']));

      preferMillet = data['prefer_millet'] == true;

      if (data['breakfast_time'] != null) {
        final dt = DateTime.parse(data['breakfast_time']);
        breakfastTime = TimeOfDay(hour: dt.hour, minute: dt.minute);
      }
      if (data['lunch_time'] != null) {
        final dt = DateTime.parse(data['lunch_time']);
        lunchTime = TimeOfDay(hour: dt.hour, minute: dt.minute);
      }
      if (data['dinner_time'] != null) {
        final dt = DateTime.parse(data['dinner_time']);
        dinnerTime = TimeOfDay(hour: dt.hour, minute: dt.minute);
      }

      if (mounted) setState(() {});
    } catch (e) {
      debugPrint("❌ Load error: $e");
    }
  }

  void _applyOptions(Map<String, List<dynamic>> byCategory) {
    List<PreferenceModel> build(String category) {
      return (byCategory[category] ?? []).map<PreferenceModel>((raw) {
        final item = raw as Map;
        final name = (item['sub_category'] ?? item['name'] ?? '').toString();
        final code = (item['code'] ?? name).toString();
        final apiImage = item['image_url']?.toString();
        return PreferenceModel(
          id: code,
          title: name,
          code: code,
          imageUrl: (apiImage != null && apiImage.isNotEmpty) ? apiImage : null,
        );
      }).toList();
    }

    breakfastOptions
      ..clear()
      ..addAll(build('breakfast'));
    beverageOptions
      ..clear()
      ..addAll(build('beverage'));
    sideDishBreakfastOptions
      ..clear()
      ..addAll(build('side_dish_breakfast'));
    lunchOptions
      ..clear()
      ..addAll(build('lunch'));
    sideDishLunchOptions
      ..clear()
      ..addAll(build('side_dish_lunch'));
    dinnerOptions
      ..clear()
      ..addAll(build('dinner'));
    sideDishDinnerOptions
      ..clear()
      ..addAll(build('side_dish_dinner'));
    snackOptions
      ..clear()
      ..addAll(build('snacks'));
  }

  void _applySelected(List<dynamic> rows) {
    selectedBreakfastIds.clear();
    selectedBeverageIds.clear();
    selectedBreakfastSideIds.clear();
    selectedLunchIds.clear();
    selectedLunchSideIds.clear();
    selectedDinnerIds.clear();
    selectedDinnerSideIds.clear();
    selectedSnackIds.clear();

    String norm(dynamic v) => v.toString().trim().toLowerCase();

    PreferenceModel? find(List<PreferenceModel> list, String v) {
      final n = norm(v);
      for (final e in list) {
        if (norm(e.code ?? '') == n || norm(e.id) == n || norm(e.title) == n) {
          return e;
        }
      }
      return null;
    }

    for (final raw in rows) {
      if (raw is! Map) continue;
      final row = raw;

      final reaction = norm(row['reaction'] ?? 'liked');
      if (reaction != 'liked' && reaction != 'like') continue;

      final val = (row['sub_category'] ?? row['code'] ?? '').toString();
      if (val.isEmpty) continue;

      switch (norm(row['meal_time'] ?? '')) {
        case 'breakfast':
          final main = find(breakfastOptions, val);
          final bev = find(beverageOptions, val);
          final side = find(sideDishBreakfastOptions, val);
          if (main != null) {
            selectedBreakfastIds.add(main.id);
          } else if (bev != null) {
            selectedBeverageIds.add(bev.id);
            takeBeverage = true;
          } else if (side != null) {
            selectedBreakfastSideIds.add(side.id);
            takeBreakfastSide = true;
          }
          break;
        case 'lunch':
          final main = find(lunchOptions, val);
          final side = find(sideDishLunchOptions, val);
          if (main != null) {
            selectedLunchIds.add(main.id);
          } else if (side != null) {
            selectedLunchSideIds.add(side.id);
            takeLunchSide = true;
          }
          break;
        case 'dinner':
          final main = find(dinnerOptions, val);
          final side = find(sideDishDinnerOptions, val);
          if (main != null) {
            selectedDinnerIds.add(main.id);
          } else if (side != null) {
            selectedDinnerSideIds.add(side.id);
            takeDinnerSide = true;
          }
          break;
        case 'snacks':
        case 'snack':
          final s = find(snackOptions, val);
          if (s != null) {
            selectedSnackIds.add(s.id);
            snackEnabled = true;
          }
          break;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<PreferenceBloc, PreferenceState>(
      listener: (context, state) {
        if (state is PreferenceLoaded) {
          setState(() {
            _applyOptions(state.options);
            _applySelected(state.selected);
            _isLoading = false;
          });
        } else if (state is PreferenceSaved) {
          _isSaving = false;
          if (currentStep == totalSteps) {
            _showSnackSuccessDialog(context);
          } else {
            setState(() => currentStep++);
            _clearSearch();
            _scrollToTop();
          }
        } else if (state is PreferenceFailure) {
          setState(() {
            _isLoading = false;
            _isSaving = false;
          });
          _showError('Something went wrong. Please try again.');
        }
      },
      child: Scaffold(
        backgroundColor: const Color(0xffE8F5E9),
        appBar: AppBar(
          title: const Text("Meal Preferences"),
          centerTitle: true,
        ),
        body: SafeArea(
          child: Column(
            children: [
              ProgressStoryBar(current: currentStep, total: totalSteps),
              Expanded(
                child: SingleChildScrollView(
                  controller: _scrollController,
                  child: _buildStep(),
                ),
              ),
              FooterNav(
                currentStep: currentStep,
                totalSteps: totalSteps,
                onNext: _next,
                onBack: _back,
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showSnackSuccessDialog(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 24,
            vertical: 20,
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                radius: 32,
                backgroundColor: Colors.green.shade100,
                child: Icon(
                  Icons.check_rounded,
                  size: 40,
                  color: Colors.green.shade700,
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                "You're All Set 🎉",
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              const Text(
                "Your meal preferences have been saved successfully.\nLet’s start your healthy journey!",
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, height: 1.4),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 45,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => MainScreenWrapper()),
                    );
                  },
                  child: const Text(
                    "Let’s Eat 🍽",
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStep() {
    if (currentStep == 1) return _dietaryTypeStep();

    switch (currentStep - _dietSteps) {
      case 1:
        return _mealStep(
          title: 'Breakfast',
          subtitle: 'What do you usually eat? (Select min 3)',
          options: breakfastOptions,
          selectedIds: selectedBreakfastIds,
        );
      case 2:
        return _sideDishSection(
          title: "Beverage",
          options: beverageOptions,
          selectedIds: selectedBeverageIds,
          switchValue: takeBeverage,
          onSwitchChanged: (v) {
            setState(() {
              takeBeverage = v;
              if (!v) selectedBeverageIds.clear();
            });
          },
        );
      case 3:
        return _sideDishSection(
          title: "Breakfast",
          options: sideDishBreakfastOptions,
          selectedIds: selectedBreakfastSideIds,
          switchValue: takeBreakfastSide,
          onSwitchChanged: (v) {
            setState(() {
              takeBreakfastSide = v;
              if (!v) selectedBreakfastSideIds.clear();
            });
          },
        );
      case 4:
        return _mealStep(
          title: 'Lunch',
          subtitle: 'Your mid-day fuel.',
          options: lunchOptions,
          selectedIds: selectedLunchIds,
        );
      case 5:
        return _sideDishSection(
          title: "Lunch",
          options: sideDishLunchOptions,
          selectedIds: selectedLunchSideIds,
          switchValue: takeLunchSide,
          onSwitchChanged: (v) {
            setState(() {
              takeLunchSide = v;
              if (!v) selectedLunchSideIds.clear();
            });
          },
        );
      case 6:
        return _mealStep(
          title: 'Dinner',
          subtitle: 'Wrapping up the day.',
          options: dinnerOptions,
          selectedIds: selectedDinnerIds,
        );
      case 7:
        return _sideDishSection(
          title: "Dinner",
          options: sideDishDinnerOptions,
          selectedIds: selectedDinnerSideIds,
          switchValue: takeDinnerSide,
          onSwitchChanged: (v) {
            setState(() {
              takeDinnerSide = v;
              if (!v) selectedDinnerSideIds.clear();
            });
          },
        );
      case 8:
        return _mealStep(
          title: 'Snacks',
          subtitle: 'Be honest, we all do it!',
          options: snackOptions,
          selectedIds: selectedSnackIds,
        );
      default:
        return const SizedBox();
    }
  }

  Widget _dietaryTypeStep() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFF008C5E)),
      );
    }

    final isNonVeg = selectedDietaryIds == 'Non Veg';

    final validValue = dietaryOptions.any((o) => o.id == selectedDietaryIds)
        ? selectedDietaryIds
        : null;

    return StepWrapper(
      title: 'Dietary Type',
      subtitle: 'Tell us how you eat.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label('Dietary Type'),

          DropdownButtonFormField<String>(
            value: validValue,
            hint: const Text(
              'Select dietary type',
              style: TextStyle(color: Color(0xFF64748B)),
            ),
            dropdownColor: Colors.white,
            icon: const Icon(
              Icons.keyboard_arrow_down_rounded,
              color: Color(0xFF008C5E),
            ),
            decoration: InputDecoration(
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 16,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(
                  color: Color(0xFFBAE6D1),
                  width: 1.2,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(
                  color: Color(0xFF008C5E),
                  width: 1.5,
                ),
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            style: const TextStyle(
              color: Color(0xFF0F5132),
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
            items: dietaryOptions.map((o) {
              return DropdownMenuItem(value: o.id, child: Text(o.title));
            }).toList(),
            onChanged: (v) => setState(() {
              selectedDietaryIds = v;

              if (v != 'Non Veg') {
                selectedNonVegDays.clear();
                selectedNonVegPrefs.clear();
              }
            }),
          ),

          if (isNonVeg) ...[
            const SizedBox(height: 20),

            _label('Preferred Non-Veg Days'),

            _chipGroup(_weekDays, selectedNonVegDays),

            const SizedBox(height: 20),

            _label('Non-Veg Preferences'),

            _chipGroup(_nonVegItems, selectedNonVegPrefs),
          ],

          const SizedBox(height: 20),

          _label('Do you prefer millet recipes?'),

          Row(
            children: [
              Expanded(
                child: _yesNoButton(
                  'Yes',
                  preferMillet,
                  () => setState(() => preferMillet = true),
                ),
              ),

              const SizedBox(width: 12),

              Expanded(
                child: _yesNoButton(
                  'No',
                  !preferMillet,
                  () => setState(() => preferMillet = false),
                ),
              ),
            ],
          ),

          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      text,
      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
    ),
  );

  Widget _chipGroup(List<String> items, Set<String> selected) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: items.map((name) {
        final isOn = selected.contains(name);

        return ChoiceChip(
          label: Text(name),
          selected: isOn,
          showCheckmark: false,
          selectedColor: const Color(0xFF008C5E),
          backgroundColor: Colors.white,
          elevation: isOn ? 2 : 0,
          pressElevation: 2,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(
              color: isOn ? const Color(0xFF008C5E) : const Color(0xFFBAE6D1),
              width: 1.2,
            ),
          ),
          labelStyle: TextStyle(
            color: isOn ? Colors.white : const Color(0xFF0F5132),
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
          onSelected: (_) => setState(() {
            isOn ? selected.remove(name) : selected.add(name);
          }),
        );
      }).toList(),
    );
  }

  Widget _yesNoButton(String title, bool isSelected, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 15),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF008C5E) : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected
                ? const Color(0xFF008C5E)
                : const Color(0xFFBAE6D1),
            width: 1.2,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: const Color(0xFF008C5E).withValues(alpha: 0.15),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ]
              : [],
        ),
        child: Center(
          child: Text(
            title,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: isSelected ? Colors.white : const Color(0xFF0F5132),
            ),
          ),
        ),
      ),
    );
  }

  Widget _mealStep({
    required String title,
    required String subtitle,
    required List<PreferenceModel> options,
    required Set<String> selectedIds,
  }) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final filtered = _filteredOptions(options);

    return StepWrapper(
      title: title,
      subtitle: subtitle,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 24),
        child: Column(
          children: [
            if (title == 'Snacks')
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xffEAFBE3).withOpacity(0.9),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Do you snack between meals?',
                      style: TextStyle(
                        color: Theme.of(context).primaryColorDark,
                      ),
                    ),
                    Theme(
                      data: Theme.of(context).copyWith(
                        switchTheme: SwitchThemeData(
                          trackOutlineColor: MaterialStateProperty.all(
                            Colors.transparent,
                          ),
                          trackOutlineWidth: MaterialStateProperty.all(0),
                        ),
                      ),
                      child: Switch(
                        value: snackEnabled,
                        activeColor: Theme.of(context).primaryColorDark,
                        inactiveThumbColor: Colors.grey.shade400,
                        inactiveTrackColor: Colors.grey.shade300,
                        onChanged: (v) {
                          setState(() => snackEnabled = v);
                          if (!v) selectedSnackIds.clear();
                        },
                      ),
                    ),
                  ],
                ),
              ),
            if (title != 'Snacks' || snackEnabled) _buildSearchBar(),
            if (title != 'Snacks' || snackEnabled)
              filtered.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.only(top: 20),
                      child: Center(child: Text("No items found")),
                    )
                  : GridView.count(
                      crossAxisCount: 2,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      children: filtered
                          .map((e) => _tile(e, selectedIds))
                          .toList(),
                    ),
          ],
        ),
      ),
    );
  }

  Widget _sideDishSection({
    required String title,
    required List<PreferenceModel> options,
    required Set<String> selectedIds,
    required bool switchValue,
    required Function(bool) onSwitchChanged,
  }) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final filtered = _filteredOptions(options);

    return StepWrapper(
      title: title == "Beverage" ? "Beverage" : "$title Side Dish",
      subtitle: title == "Beverage"
          ? "Would you like to add a beverage?"
          : "Do you take a side dish with $title?",
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: const Color(0xffEAFBE3).withOpacity(0.9),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  title == "Beverage" ? "Add Beverage?" : "Add Side Dish?",
                  style: TextStyle(
                    color: Theme.of(context).primaryColorDark,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Theme(
                  data: Theme.of(context).copyWith(
                    switchTheme: SwitchThemeData(
                      trackOutlineColor: MaterialStateProperty.all(
                        Colors.transparent,
                      ),
                      trackOutlineWidth: MaterialStateProperty.all(0),
                    ),
                  ),
                  child: Switch(
                    value: switchValue,
                    activeColor: Theme.of(context).primaryColorDark,
                    inactiveThumbColor: Colors.grey.shade400,
                    inactiveTrackColor: Colors.grey.shade300,
                    onChanged: onSwitchChanged,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (switchValue) _buildSearchBar(),
          if (switchValue)
            filtered.isEmpty
                ? const Padding(
                    padding: EdgeInsets.only(top: 20),
                    child: Center(child: Text("No items found")),
                  )
                : GridView.count(
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    children: filtered
                        .map((e) => _tile(e, selectedIds))
                        .toList(),
                  ),
        ],
      ),
    );
  }

  Widget _tile(PreferenceModel item, Set<String> selectedIds) {
    final imagePath =
        item.imageUrl ??
        '${ApiEndpoints.preferenceOnboardingImage}${item.code}.jpg';
    return FoodTile(
      item: item,
      imageUrl: imagePath,
      isSelected: selectedIds.contains(item.id),
      onTap: () {
        selectedIds.contains(item.id)
            ? selectedIds.remove(item.id)
            : selectedIds.add(item.id);
        setState(() {});
      },
    );
  }

  void _scrollToTop() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.green),
    );
  }

  Future<bool> _saveDetails() async {
    final isNonVeg = selectedDietaryIds == 'Non Veg';
    try {
      await ProfileRepository().updateDietPreferences(
        dietaryType: selectedDietaryIds,
        nonVegDays: isNonVeg ? selectedNonVegDays.toList() : [],
        nonVegTypes: isNonVeg ? selectedNonVegPrefs.toList() : [],
        milletsPreferred: preferMillet,
      );
      return true;
    } catch (e) {
      debugPrint("❌ Profile save error: $e");
      if (mounted) _showError('Could not save. Please try again.');
      return false;
    }
  }

  void _submit(String mealTime, Set<String> ids) {
    final all = [
      ...breakfastOptions,
      ...beverageOptions,
      ...sideDishBreakfastOptions,
      ...lunchOptions,
      ...sideDishLunchOptions,
      ...dinnerOptions,
      ...sideDishDinnerOptions,
      ...snackOptions,
    ];

    final codes = ids
        .map((id) => all.where((o) => o.id == id).firstOrNull?.code)
        .whereType<String>()
        .toSet();

    _isSaving = true;
    context.read<PreferenceBloc>().add(
      SavePreferencesEvent(mealTime: mealTime, subCategories: codes),
    );
  }

  Future<void> _next() async {
    if (_isLoading || _isSaving) return;

    if (currentStep <= _dietSteps) {
      if (selectedDietaryIds == null) {
        _showError('Please select your dietary type.');
        return;
      }
      if (selectedDietaryIds == 'Non Veg' &&
          (selectedNonVegDays.isEmpty || selectedNonVegPrefs.isEmpty)) {
        _showError('Please select your non-veg days and preferences.');
        return;
      }
      await _saveDetails();
      if (!mounted) return;
      setState(() => currentStep++);
      _clearSearch();
      _scrollToTop();
      return;
    }

    switch (currentStep - _dietSteps) {
      case 1:
        if (selectedBreakfastIds.length < 3) {
          _showError('Please select at least 3 breakfast items.');
          return;
        }
        _submit("Breakfast", selectedBreakfastIds);
        break;
      case 2:
        _submit("Breakfast", selectedBeverageIds);
        break;
      case 3:
        _submit("Breakfast", selectedBreakfastSideIds);
        break;
      case 4:
        if (selectedLunchIds.isEmpty) {
          _showError('Please select at least 1');
          return;
        }
        _submit("Lunch", selectedLunchIds);
        break;
      case 5:
        _submit("Lunch", selectedLunchSideIds);
        break;
      case 6:
        if (selectedDinnerIds.isEmpty) {
          _showError('Please select at least 1');
          return;
        }
        _submit("Dinner", selectedDinnerIds);
        break;
      case 7:
        _submit("Dinner", selectedDinnerSideIds);
        break;
      case 8:
        await _saveDetails();
        if (!mounted) return;
        _submit("Snacks", selectedSnackIds);
        break;
    }
  }

  void _back() {
    if (currentStep > 1 && !_isSaving) {
      setState(() => currentStep--);
      _clearSearch();
      _scrollToTop();
    }
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: TextField(
        controller: _searchController,
        onChanged: (value) {
          setState(() => _searchQuery = value.toLowerCase());
        },
        decoration: InputDecoration(
          hintText: "Search food...",
          prefixIcon: const Icon(Icons.search),
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(vertical: 0),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }

  List<PreferenceModel> _filteredOptions(List<PreferenceModel> options) {
    if (_searchQuery.isEmpty) return options;

    return options
        .where((item) => item.title.toLowerCase().contains(_searchQuery))
        .toList();
  }

  Future<void> showWheelTimePicker({
    required BuildContext context,
    required TimeOfDay initialTime,
    required ValueChanged<TimeOfDay> onSelected,
  }) async {}
}
