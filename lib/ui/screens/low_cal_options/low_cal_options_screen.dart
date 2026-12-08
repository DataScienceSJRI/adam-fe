import 'package:adam/data/repositories/log_diet_recall_repository.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../data/models/recipe/recipe_model_unit.dart';
import '../../../data/repositories/low_cal_options_repository.dart';
import '../../../data/repositories/plan_meal_repository.dart';
import '../../../data/repositories/recipe_repository.dart';

class LowCalOptionsScreen extends StatefulWidget {
  const LowCalOptionsScreen({super.key});

  @override
  State<LowCalOptionsScreen> createState() => _LowCalOptionsScreenState();
}

class _LowCalOptionsScreenState extends State<LowCalOptionsScreen> {
  final DietRecallRepository _dietRecallRepository = DietRecallRepository();
  final LowCalRepository _lowCalRepository = LowCalRepository();
  final RecipeRepository _recipeRepository = RecipeRepository();
  final TextEditingController _searchController = TextEditingController();

  List<Map<String, dynamic>> _recipes = [];
  bool _isLoading = true;
  bool _isSaving = false;
  String? _error;
  String _searchQuery = '';

  static const Color _green = Color(0xFF166534);
  static const Color _greenDark = Color(0xFF14532D);
  static const Color _greenLight = Color(0xFFF0FDF4);
  static const Color _greenBorder = Color(0xFFDCFCE7);
  static const Color _background = Color(0xFFF8FAF8);
  static const Color _text = Color(0xFF0F172A);
  static const Color _muted = Color(0xFF64748B);
  static const Color _border = Color(0xFFE2E8F0);
  static const Color _blue = Color(0xFF3B82F6);
  static const Color _yellow = Color(0xFFEAB308);
  static const Color _red = Color(0xFFEF4444);
  String? planId;
  final MealPlanRepository mealPlanRepository = MealPlanRepository();

  @override
  void initState() {
    super.initState();
    _fetchRecipes();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchRecipes() async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      debugPrint('🥗 Fetching low-calorie recipes');

      final recipes = await _lowCalRepository.fetchOptions();
      recipes.sort(
        (a, b) => _name(a).toLowerCase().compareTo(_name(b).toLowerCase()),
      );

      debugPrint('✅ Loaded ${recipes.length} recipes');

      if (!mounted) return;
      setState(() {
        _recipes = recipes;
        _isLoading = false;
      });
    } catch (e, st) {
      debugPrint('❌ Low-calorie recipes error: $e');
      debugPrint('$st');

      if (!mounted) return;
      setState(() {
        _error = 'Unable to load recipes. Please try again.';
        _isLoading = false;
      });
    }
  }

  Future<void> _fetchPlanId(DateTime selectedDate) async {
    setState(() => _isLoading = true);

    try {
      final String date = DateFormat('yyyy-MM-dd').format(selectedDate);

      final response = await mealPlanRepository.fetchMealPlan(date: date);

      final Map<String, String> tempPlanIds = {};

      for (var meal in response) {
        final slot = meal.mealType.trim().toLowerCase();

        if (slot.isNotEmpty && meal.planId.isNotEmpty) {
          tempPlanIds[slot] = meal.planId;
        }
      }

      setState(() {
        _isLoading = false;
        planId = response[0].planId;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  String _string(dynamic value) => value?.toString().trim() ?? '';

  bool _has(dynamic value) => _string(value).isNotEmpty;

  double _number(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(_string(value)) ?? 0;
  }

  String _format(dynamic value) {
    final number = _number(value);
    return number == number.roundToDouble()
        ? number.toInt().toString()
        : number.toStringAsFixed(1);
  }

  String _name(Map<String, dynamic> recipe) {
    final name = _string(recipe['Recipe_Name']);
    return name.isEmpty ? 'Unnamed recipe' : name;
  }

  String _imageUrl(String recipeCode) =>
      'https://datatools.sjri.res.in/static/VD/food_images_large/$recipeCode.jpg';

  String _servingsLabel(dynamic servings) {
    final n = _number(servings);
    if (n <= 0) return '';
    return '${_format(servings)} serving${n == 1 ? '' : 's'}';
  }

  bool _hasMacros(Map<String, dynamic> r) =>
      _has(r['Protein_PROTCNT_g']) ||
      _has(r['Carbohydrate_g']) ||
      _has(r['TotalFat_FATCE_g']);

  List<Map<String, dynamic>> get _filteredRecipes {
    final query = _searchQuery.toLowerCase().trim();
    if (query.isEmpty) return _recipes;

    return _recipes.where((recipe) {
      return _name(recipe).toLowerCase().contains(query) ||
          _string(recipe['Recipe_Code']).toLowerCase().contains(query) ||
          _string(recipe['Recipe_Category']).toLowerCase().contains(query);
    }).toList();
  }

  BoxDecoration _cardDecoration({double radius = 18}) => BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: _border.withOpacity(0.8)),
    boxShadow: [
      BoxShadow(
        color: Colors.black.withOpacity(0.02),
        blurRadius: 8,
        offset: const Offset(0, 3),
      ),
    ],
  );

  InputDecoration _inputDecoration({String? hint, String? errorText}) {
    OutlineInputBorder border(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: color, width: width),
        );

    return InputDecoration(
      filled: true,
      fillColor: _background,
      hintText: hint,
      errorText: errorText,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: border(_border),
      enabledBorder: border(_border),
      focusedBorder: border(_green, 1.5),
      errorBorder: border(_red),
      focusedErrorBorder: border(_red, 1.5),
    );
  }

  @override
  Widget build(BuildContext context) {
    final recipes = _filteredRecipes;

    return Scaffold(
      backgroundColor: _background,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            if (!_isLoading && _error == null && _recipes.isNotEmpty) ...[
              _buildSearch(),
              Card(
                elevation: 0,
                color: Colors.green.withOpacity(0.1),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Align(
                    alignment: Alignment.center,
                    child: Text(
                      'Feeling hungry between meals? Choose a lighter snack.',
                      style: TextStyle(
                        color: Colors.black,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              ),

              _buildSummary(recipes.length),
              Align(
                alignment: Alignment.topLeft,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: Text(
                    'Click on card for more details',
                    style: TextStyle(color: _muted, fontSize: 12),
                  ),
                ),
              ),
            ],
            Expanded(
              child: _isLoading
                  ? _buildLoading()
                  : _error != null
                  ? _buildError()
                  : _recipes.isEmpty
                  ? _buildEmpty(
                      Icons.restaurant_menu_rounded,
                      'No recipes available',
                      'Low-calorie recipes will appear here.',
                    )
                  : recipes.isEmpty
                  ? _buildEmpty(
                      Icons.search_off_rounded,
                      'No matching recipes',
                      'Try another recipe name or category.',
                    )
                  : RefreshIndicator(
                      color: _green,
                      onRefresh: _fetchRecipes,
                      child: ListView.builder(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                        itemCount: recipes.length,
                        itemBuilder: (context, index) =>
                            _buildRecipeCard(recipes[index]),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 14, 14),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: _greenLight,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _greenBorder),
            ),
            child: const Icon(Icons.eco_rounded, color: _green, size: 24),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Low-Calorie Foods',
                  style: TextStyle(
                    color: _greenDark,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Simple choices, balanced nutrition',
                  style: TextStyle(color: _muted, fontSize: 12),
                ),
              ],
            ),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            tooltip: 'Refresh',
            onPressed: _isLoading ? null : _fetchRecipes,
            icon: const Icon(Icons.refresh_rounded),
            color: _green,
          ),
        ],
      ),
    );
  }

  Widget _buildSearch() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: SizedBox(
        height: 48,
        child: TextField(
          controller: _searchController,
          onChanged: (value) => setState(() => _searchQuery = value),
          style: const TextStyle(color: _text, fontSize: 13.5),
          decoration: _inputDecoration(hint: 'Search recipes or categories...')
              .copyWith(
                fillColor: Colors.white,
                hintStyle: TextStyle(
                  color: _muted.withOpacity(0.8),
                  fontSize: 13,
                ),
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  color: _green,
                  size: 22,
                ),
                prefixIconConstraints: const BoxConstraints(minWidth: 44),
                suffixIcon: _searchQuery.isEmpty
                    ? null
                    : IconButton(
                        visualDensity: VisualDensity.compact,
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        },
                        icon: const Icon(Icons.close_rounded, size: 18),
                      ),
              ),
        ),
      ),
    );
  }

  Widget _buildSummary(int count) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
      child: Row(
        children: [
          const Text(
            'Available options',
            style: TextStyle(
              color: _text,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: _greenLight,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: _greenBorder),
            ),
            child: Text(
              '$count items',
              style: const TextStyle(
                color: _green,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _chip(
    String text, {
    IconData? icon,
    Color background = const Color(0xFFF1F5F9),
    Color foreground = _text,
    FontWeight weight = FontWeight.w600,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: foreground),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              text,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: foreground,
                fontSize: 11,
                fontWeight: weight,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecipeCard(Map<String, dynamic> recipe) {
    final code = _string(recipe['Recipe_Code']);
    final kcal = _format(recipe['Energy Kcals']);
    final recommendServing = _string(recipe['Recommended_Servings']);
    final unit = _string(recipe['description']);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: _cardDecoration().copyWith(
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _showRecipeDetails(recipe),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: _buildRecipeImage(code, width: 72, height: 72),
                ),

                const SizedBox(width: 10),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        _name(recipe),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: _text,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          height: 1.25,
                        ),
                      ),

                      const SizedBox(height: 8),

                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          _chip(
                            '$kcal kcal',
                            icon: Icons.local_fire_department_rounded,
                            background: _greenLight,
                            foreground: _greenDark,
                            weight: FontWeight.w700,
                          ),

                          _chip(
                            'Serving- $recommendServing $unit',
                            icon: Icons.recommend,
                            background: _greenLight,
                            foreground: _greenDark,
                            weight: FontWeight.w700,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(width: 6),

                Material(
                  color: _green,
                  borderRadius: BorderRadius.circular(10),
                  child: InkWell(
                    onTap: () => _showLogMealDialog(recipe),
                    borderRadius: BorderRadius.circular(10),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 9, vertical: 9),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.add_rounded,
                            size: 16,
                            color: Colors.white,
                          ),
                          SizedBox(width: 3),
                          Text(
                            'Log',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRecipeImage(
    String recipeCode, {
    double width = 80,
    double height = 80,
  }) {
    if (recipeCode.trim().isEmpty) {
      return _imagePlaceholder(width: width, height: height);
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: Image.network(
        _imageUrl(recipeCode.trim()),
        width: width,
        height: height,
        fit: BoxFit.cover,
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return Container(
            width: width,
            height: height,
            color: _greenLight,
            alignment: Alignment.center,
            child: const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2, color: _green),
            ),
          );
        },
        errorBuilder: (_, __, ___) =>
            _imagePlaceholder(width: width, height: height),
      ),
    );
  }

  Widget _imagePlaceholder({double width = 80, double height = 80}) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: _greenLight,
        borderRadius: BorderRadius.circular(14),
      ),
      child: const Icon(Icons.restaurant_rounded, color: _green, size: 28),
    );
  }

  Future<void> _showLogMealDialog(Map<String, dynamic> recipe) async {
    DateTime selectedDate = DateTime.now();
    final quantityController = TextEditingController(text: '1.0');

    final String recipeCode = _string(recipe['Recipe_Code']);
    final String energyText = '${_format(recipe['Energy Kcals'])} kcal';

    List<String> units = ['g'];
    String selectedUnit = 'g';
    RecipeUnit? recipeUnit;
    bool unitRequested = false;
    String? quantityError;
    String? saveError;
    _fetchPlanId(selectedDate);

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            if (!unitRequested) {
              unitRequested = true;
              _recipeRepository.fetchRecipeUnit(recipeCode).then((u) {
                if (!dialogContext.mounted) return;
                setDialogState(() {
                  if (u != null && u.unit.isNotEmpty) {
                    recipeUnit = u;
                    units = [u.unit];
                    selectedUnit = u.unit;
                  }
                });
              });
            }

            Future<void> submit() async {
              final entered = quantityController.text.trim();
              final qty = double.tryParse(entered);
              if (qty == null || qty <= 0) {
                setDialogState(
                  () => quantityError = 'Enter a quantity greater than 0',
                );
                return;
              }

              setDialogState(() {
                quantityError = null;
                saveError = null;
                _isSaving = true;
              });

              try {
                final date =
                    "${selectedDate.year}-${selectedDate.month.toString().padLeft(2, '0')}-${selectedDate.day.toString().padLeft(2, '0')}";

                await _dietRecallRepository.logViaSearchChoose(
                  recipeCode: recipeCode,
                  mealSlot: "Snacks",
                  quantity: entered,
                  planId: planId ?? "",
                  date: date,
                  unit: selectedUnit,
                );

                debugPrint('🎉 Meal logged successfully');

                if (dialogContext.mounted) Navigator.pop(dialogContext);
                if (!mounted) return;

                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('${_name(recipe)} logged'),
                    backgroundColor: _green,
                  ),
                );
              } catch (e, st) {
                debugPrint('❌ ERROR LOGGING MEAL: $e');
                debugPrint('$st');
                if (dialogContext.mounted) {
                  setDialogState(
                    () => saveError = 'Could not save. Please try again.',
                  );
                }
              } finally {
                if (mounted) setState(() => _isSaving = false);
                if (dialogContext.mounted) {
                  setDialogState(() => _isSaving = false);
                }
              }
            }

            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
              backgroundColor: Colors.white,
              elevation: 8,
              titlePadding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
              contentPadding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
              actionsPadding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              title: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: _greenLight,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.restaurant_rounded,
                      color: _green,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _name(recipe),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: _greenDark,
                            height: 1.2,
                          ),
                        ),
                        const SizedBox(height: 6),
                        _chip(
                          energyText,
                          icon: Icons.local_fire_department_rounded,
                          background: _greenLight,
                          foreground: _greenDark,
                          weight: FontWeight.w800,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 18),
                    _fieldLabel('Date'),
                    InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: selectedDate,
                          firstDate: DateTime(2023),
                          lastDate: DateTime(2030),
                          builder: (context, child) => Theme(
                            data: Theme.of(context).copyWith(
                              colorScheme: const ColorScheme.light(
                                primary: _green,
                                onPrimary: Colors.white,
                                surface: Colors.white,
                                onSurface: _text,
                              ),
                            ),
                            child: child!,
                          ),
                        );
                        if (picked != null) {
                          setDialogState(() => selectedDate = picked);
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12.5,
                        ),
                        decoration: BoxDecoration(
                          color: _background,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: _border),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.calendar_today_rounded,
                              size: 18,
                              color: _green,
                            ),
                            const SizedBox(width: 10),
                            Text(
                              '${selectedDate.year}-${selectedDate.month.toString().padLeft(2, '0')}-${selectedDate.day.toString().padLeft(2, '0')}',
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: _text,
                              ),
                            ),
                            const Spacer(),
                            const Icon(
                              Icons.edit_calendar_rounded,
                              size: 16,
                              color: _muted,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    _fieldLabel('Quantity & Unit'),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 3,
                          child: TextField(
                            controller: quantityController,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            onChanged: (_) {
                              if (quantityError != null) {
                                setDialogState(() => quantityError = null);
                              }
                            },
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: _text,
                            ),
                            decoration: _inputDecoration(
                              hint: '1.0',
                              errorText: quantityError,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          flex: 2,
                          child: Container(
                            height: 48,
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            decoration: BoxDecoration(
                              color: _background,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: _border),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                value: selectedUnit,
                                isExpanded: true,
                                icon: const Icon(
                                  Icons.keyboard_arrow_down_rounded,
                                  color: _green,
                                  size: 20,
                                ),
                                items: units
                                    .map(
                                      (unit) => DropdownMenuItem(
                                        value: unit,
                                        child: Text(
                                          unit,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600,
                                            color: _text,
                                          ),
                                        ),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (val) {
                                  if (val != null) {
                                    setDialogState(() => selectedUnit = val);
                                  }
                                },
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    // if (recipeUnit != null) ...[
                    //   const SizedBox(height: 8),
                    //   Text(
                    //     'Serving: ${recipeUnit!.label}',
                    //     style: const TextStyle(color: _muted, fontSize: 11.5),
                    //   ),
                    // ],
                    if (saveError != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        saveError!,
                        style: const TextStyle(
                          color: _red,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: _muted,
                          side: const BorderSide(color: _border),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: _isSaving
                            ? null
                            : () => Navigator.pop(dialogContext),
                        child: const Text(
                          'Cancel',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _green,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: _isSaving ? null : submit,
                        child: _isSaving
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text(
                                'Log Meal',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
        );
      },
    );

    // quantityController.dispose();
  }

  Widget _fieldLabel(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      text,
      style: const TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w700,
        color: _text,
      ),
    ),
  );

  void _showRecipeDetails(Map<String, dynamic> recipe) {
    final code = _string(recipe['Recipe_Code']);

    final Future<Map<String, dynamic>> detailsFuture = _lowCalRepository
        .fetchDetails(code)
        .catchError((_) => <String, dynamic>{});
    final Future<List<Map<String, dynamic>>> ingredientsFuture =
        _recipeRepository.fetchIngredients(code);

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(sheetContext).size.height * 0.88,
          ),
          decoration: const BoxDecoration(
            color: _background,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            children: [
              const SizedBox(height: 12),
              Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 16, 12),
                child: Row(
                  children: [
                    _buildRecipeImage(code, width: 62, height: 62),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _name(recipe),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: _greenDark,
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              height: 1.2,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      onPressed: () => Navigator.pop(sheetContext),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, color: _border),
              Expanded(
                child: FutureBuilder<List<dynamic>>(
                  future: Future.wait<dynamic>([
                    detailsFuture,
                    ingredientsFuture,
                  ]),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return _buildLoading(message: 'Loading details...');
                    }
                    if (snapshot.hasError || snapshot.data == null) {
                      return _buildEmpty(
                        Icons.cloud_off_rounded,
                        'Could not load details',
                        'Please close and try again.',
                      );
                    }

                    final details = snapshot.data![0] as Map<String, dynamic>;
                    final ingredients =
                        snapshot.data![1] as List<Map<String, dynamic>>;
                    final data = {...recipe, ...details};
                    final nutrients = _buildNutrients(data);

                    return ListView(
                      padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
                      children: [
                        _energyBanner(data),
                        if (_hasMacros(data)) ...[
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              _macroGauge(
                                'Protein',
                                '${_format(data['Protein_PROTCNT_g'])}g',
                                _blue,
                              ),
                              const SizedBox(width: 8),
                              _macroGauge(
                                'Carbs',
                                '${_format(data['Carbohydrate_g'])}g',
                                _yellow,
                              ),
                              const SizedBox(width: 8),
                              _macroGauge(
                                'Fat',
                                '${_format(data['TotalFat_FATCE_g'])}g',
                                _red,
                              ),
                            ],
                          ),
                        ],
                        if (ingredients.isNotEmpty) ...[
                          _sectionTitle('Ingredients'),
                          ...ingredients.map((ing) {
                            final name = _string(ing['Ingredients']);
                            final label = name.isEmpty
                                ? 'Unknown ingredient'
                                : '${name[0].toUpperCase()}${name.substring(1)}';
                            return _listRow(
                              label,
                              '${_format(ing['Ing_raw_amounts_g'])} g',
                            );
                          }),
                        ],
                        if (nutrients.isNotEmpty) ...[
                          _sectionTitle('Detailed Micronutrients'),
                          ...nutrients.map((n) => _listRow(n.key, n.value)),
                        ],
                        if (details.isEmpty && ingredients.isEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 24),
                            child: Text(
                              'No extra details available for this recipe.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: _muted.withOpacity(0.9),
                                fontSize: 12.5,
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _energyBanner(Map<String, dynamic> data) {
    final servings = _servingsLabel(data['Servings']);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [_greenDark, _green],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: _green.withOpacity(0.3),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.local_fire_department_rounded,
              color: Colors.white,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Energy',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (servings.isNotEmpty)
                  Text(
                    'per $servings',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.8),
                      fontSize: 11,
                    ),
                  ),
              ],
            ),
          ),
          Text(
            '${_format(data['Energy Kcals'])} kcal',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title) => Padding(
    padding: const EdgeInsets.only(top: 22, bottom: 12),
    child: Text(
      title,
      style: const TextStyle(
        color: _greenDark,
        fontSize: 15,
        fontWeight: FontWeight.w800,
      ),
    ),
  );

  Widget _listRow(String label, String value) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: _text,
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            value,
            style: const TextStyle(
              color: _greenDark,
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  List<MapEntry<String, String>> _buildNutrients(Map<String, dynamic> r) {
    final defs = <(String, String, String)>[
      ('Dietary Fibre', 'TotalDietaryFibre_FIBTG_g', 'g'),
      ('Calcium', 'CalciumCa_CA_mg', 'mg'),
      ('Iron', 'IronFe_FE_mg', 'mg'),
      ('Zinc', 'ZincZn_ZN_mg', 'mg'),
      ('Magnesium', 'MagnesiumMg_MG_mg', 'mg'),
      ('Sodium', 'Sodium_mg', 'mg'),
      ('Potassium', 'PotassiumK_mg', 'mg'),
      ('Phosphorus', 'PhosphorusP_mg', 'mg'),
      ('Cholesterol', 'Cholesterol_mg', 'mg'),
      ('Vitamin A', 'VA_RAE_mcg', 'mcg'),
      ('Vitamin B12', 'VB12_mcg', 'mcg'),
      ('Vitamin C', 'TotalAscorbicAcid_VITC_mg', 'mg'),
      ('Vitamin E', 'VITE_mg', 'mg'),
      ('Thiamine (B1)', 'ThiamineB1_THIA_mg', 'mg'),
      ('Riboflavin (B2)', 'RiboflavinB2_RIBF_mg', 'mg'),
      ('Niacin (B3)', 'NiacinB3_NIA_mg', 'mg'),
      ('Vitamin B6', 'TotalB6A_VITB6A_mg', 'mg'),
      ('Folate (B9)', 'TotalFolatesB9_FOLSUM_mcg', 'mcg'),
    ];

    return [
      for (final d in defs)
        if (_has(r[d.$2])) MapEntry(d.$1, '${_format(r[d.$2])} ${d.$3}'),
    ];
  }

  Widget _macroGauge(String label, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _border),
        ),
        child: Column(
          children: [
            Text(
              label,
              style: const TextStyle(
                color: _muted,
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: TextStyle(
                color: color,
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoading({String message = 'Loading recipes...'}) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(
            width: 32,
            height: 32,
            child: CircularProgressIndicator(strokeWidth: 2.5, color: _green),
          ),
          const SizedBox(height: 14),
          Text(message, style: const TextStyle(color: _muted, fontSize: 12.5)),
        ],
      ),
    );
  }

  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_rounded, color: _green, size: 44),
            const SizedBox(height: 12),
            const Text(
              'Could not load recipes',
              style: TextStyle(
                color: _greenDark,
                fontWeight: FontWeight.w800,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              _error ?? 'Something went wrong.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: _muted, fontSize: 12),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _fetchRecipes,
              style: FilledButton.styleFrom(
                backgroundColor: _green,
                foregroundColor: Colors.white,
                visualDensity: VisualDensity.compact,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmpty(IconData icon, String title, String subtitle) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: _green, size: 44),
            const SizedBox(height: 12),
            Text(
              title,
              style: const TextStyle(
                color: _greenDark,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(color: _muted, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}
