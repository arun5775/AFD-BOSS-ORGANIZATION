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
    String strategy = 'MIXED',
  }) {
    final maxIdx = (config.maxSteps - 1).clamp(0, 20);
    final clampedStep = lossStreak.clamp(0, maxIdx);
    double stake = config.baseStake;
    for (int i = 0; i < clampedStep; i++) {
      stake *= config.multiplier;
    }

    final mode = strategy.trim().toUpperCase();
    final lastRaw = recentOutcomes.isNotEmpty
        ? recentOutcomes.last.trim().toUpperCase()
        : '';

    String baseDirection = 'BIG';
    String reason = 'Default initial signal';

    if (lastRaw.isNotEmpty) {
      final isSmall = lastRaw == 'SMALL' || lastRaw == 'RED';
      if (lossStreak > 0) {
        baseDirection = isSmall ? 'BIG' : 'SMALL';
        reason = 'Recovery flip after $lossStreak loss(es)';
      } else {
        baseDirection = isSmall ? 'SMALL' : 'BIG';
        reason = 'Trend follow from last outcome ($lastRaw)';
      }
    }

    String option = baseDirection;
    if (mode == 'COLOR') {
      option = baseDirection == 'BIG' ? 'GREEN' : 'RED';
    } else if (mode == 'MIXED') {
      option = (recentOutcomes.length + lossStreak) % 2 == 0
          ? baseDirection
          : (baseDirection == 'BIG' ? 'GREEN' : 'RED');
    }

    return PredictionSignal(
      intervalKey: config.intervalKey,
      option: option,
      stakeAmount: double.parse(stake.toStringAsFixed(2)),
      stepIndex: clampedStep + 1,
      reason: '$reason [$mode]',
    );
  }
}
