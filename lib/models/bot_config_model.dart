class BotConfigModel {
  final String intervalKey;
  final double baseStake;
  final double multiplier;
  final int maxSteps;
  final double? targetProfit;
  final double? stopLoss;
  final bool lockMarketDuringRun;

  const BotConfigModel({
    required this.intervalKey,
    required this.baseStake,
    this.multiplier = 2.0,
    this.maxSteps = 5,
    this.targetProfit,
    this.stopLoss,
    this.lockMarketDuringRun = true,
  });

  bool get isValid =>
      intervalKey.trim().isNotEmpty &&
      baseStake > 0 &&
      multiplier >= 1.0 &&
      maxSteps > 0;

  BotConfigModel copyWith({
    String? intervalKey,
    double? baseStake,
    double? multiplier,
    int? maxSteps,
    double? targetProfit,
    double? stopLoss,
    bool? lockMarketDuringRun,
  }) {
    return BotConfigModel(
      intervalKey: intervalKey ?? this.intervalKey,
      baseStake: baseStake ?? this.baseStake,
      multiplier: multiplier ?? this.multiplier,
      maxSteps: maxSteps ?? this.maxSteps,
      targetProfit: targetProfit ?? this.targetProfit,
      stopLoss: stopLoss ?? this.stopLoss,
      lockMarketDuringRun: lockMarketDuringRun ?? this.lockMarketDuringRun,
    );
  }
}
