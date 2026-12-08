class RecipeUnit {
  final String unit;
  final num portion;
  final double portionWeightG;

  RecipeUnit({
    required this.unit,
    required this.portion,
    required this.portionWeightG,
  });

  factory RecipeUnit.fromJson(Map<String, dynamic> json) {
    return RecipeUnit(
      unit: (json['unit'] ?? '').toString(),
      portion: num.tryParse(json['portion'].toString()) ?? 1,
      portionWeightG: double.tryParse(json['portion_weight_g'].toString()) ?? 0,
    );
  }

  String get label {
    final p = portion % 1 == 0
        ? portion.toInt().toString()
        : portion.toString();
    final w = portionWeightG % 1 == 0
        ? portionWeightG.toInt().toString()
        : portionWeightG.toStringAsFixed(1);
    return portionWeightG > 0 ? '$p $unit ($w g)' : '$p $unit';
  }
}
