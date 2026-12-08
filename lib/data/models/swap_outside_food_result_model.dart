class SwapResult {
  final bool possible;
  final String? reason;
  final int weekCount;
  final int weekLimit;
  final double gl;
  final double energyKcal;
  final String message;

  const SwapResult({
    required this.possible,
    this.reason,
    required this.weekCount,
    required this.weekLimit,
    required this.gl,
    required this.energyKcal,
    required this.message,
  });

  factory SwapResult.fromJson(Map<String, dynamic> j) => SwapResult(
    possible: j['possible'] == true,
    reason: j['reason']?.toString(),
    weekCount: (j['week_count'] as num?)?.toInt() ?? 0,
    weekLimit: (j['week_limit'] as num?)?.toInt() ?? 0,
    gl: (j['gl'] as num?)?.toDouble() ?? 0,
    energyKcal: (j['energy_kcal'] as num?)?.toDouble() ?? 0,
    message: j['message']?.toString() ?? "",
  );
}
