
class OutsideFoodModel {
  final String recipeCode;
  final String recipeName;
  final String cuisineType;
  final String unit;

  const OutsideFoodModel({
    required this.recipeCode,
    required this.recipeName,
    required this.cuisineType,
    required this.unit,
  });

  factory OutsideFoodModel.fromJson(Map<String, dynamic> json) {
    return OutsideFoodModel(
      recipeCode: json['recipe_code']?.toString() ?? '',
      recipeName: json['recipe_name']?.toString() ?? '',
      cuisineType: json['cuisine_type']?.toString() ?? '',
      unit: json['unit']?.toString() ?? '',
    );
  }
}
