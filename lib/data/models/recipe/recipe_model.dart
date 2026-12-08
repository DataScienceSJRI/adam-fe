class Recipe {
  final String recipeCode;
  final String recipeName;
  final String recipeCategory;

  Recipe({
    required this.recipeCode,
    required this.recipeName,
    required this.recipeCategory,
  });

  factory Recipe.fromJson(Map<String, dynamic> json) {
    return Recipe(
      recipeCode: json['Recipe_Code'] ?? '',

      recipeName: json['Recipe_Name'] ?? '',

      recipeCategory: json['Recipe_Category'] ?? '',
    );
  }
}
