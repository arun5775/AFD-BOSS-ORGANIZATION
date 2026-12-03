import '../models/bot_config_model.dart';

class PredictionSignal {
  final String intervalKey;
  final String option;
  final double stakeAmount;
  final int stepIndex;
  final String reason;

  const PredictionSignal({
    required this.intervalKey,
    required this.option,
    required this.stakeAmount,
    required this.stepIndex,
    required this.reason,
  });
}

class PredictionEngine {
  PredictionSignal computeNextSignal({
    required BotConfigModel config,
    required List<String> recentOutcomes,
    required int lossStreak,
  }) {
    final clampedStep = lossStreak.clamp(0, config.maxSteps - 1);
    double stake = config.baseStake;
    for (int i = 0; i < clampedStep; i++) {
      stake *= config.multiplier;
    }

    String nextOption = 'BIG';
    String reason = 'Default initial signal';

    if (recentOutcomes.isNotEmpty) {
      final last = recentOutcomes.last.toUpperCase();
      if (lossStreak > 0) {
        nextOption = (last == 'BIG') ? 'SMALL' : 'BIG';
        reason = 'Recovery flip after \$lossStreak loss(es)';
      } else {
        nextOption = (last == 'BIG' || last == 'SMALL') ? last : 'BIG';
        reason = 'Trend follow from last outcome (\$last)';
      }
    }

    return PredictionSignal(
      intervalKey: config.intervalKey,
      option: nextOption,
      stakeAmount: double.parse(stake.toStringAsFixed(2)),
      stepIndex: clampedStep + 1,
      reason: reason,
    );
  }
}
