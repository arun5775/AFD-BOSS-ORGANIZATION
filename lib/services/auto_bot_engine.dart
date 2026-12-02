class AutoBotEngine {
  bool isRunning = false;
  int lossCount = 0;
  int roundIndex = 0;

  // Trend sequence derived from the provided TKG 91 CLUB trend sheets
  static const List<String> _tkgTrendSequence = [
    'SMALL', 'BIG', 'BIG', 'SMALL', 'SMALL', 'SMALL', 'SMALL',
    'BIG', 'SMALL', 'SMALL', 'BIG', 'BIG', 'BIG', 'BIG',
  ];

  void startFromConfig({
    required bool userClickedStartButton,
  }) {
    if (!userClickedStartButton) return;
    isRunning = true;
    lossCount = 0;
    roundIndex = 0;
  }

  void stopBot() {
    isRunning = false;
  }

  String nextPrediction({
    required String strategy,
    List<int> recentNumbers = const [],
  }) {
    final mode = strategy.trim().toUpperCase();
    final trendPick = _tkgTrendSequence[roundIndex % _tkgTrendSequence.length];
    roundIndex += 1;

    if (mode == 'BIG/SMALL') {
      return trendPick;
    }

    if (mode == 'MIXED') {
      final lastNum = recentNumbers.isNotEmpty ? recentNumbers.last : roundIndex;
      if (lastNum == 0 || lastNum == 5) return 'VIOLET';
      return trendPick;
    }

    // COLOR mode mapped cleanly without stuck repeat
    final lastNum = recentNumbers.isNotEmpty ? recentNumbers.last : roundIndex;
    if (lastNum == 0 || lastNum == 5) return 'VIOLET';
    return trendPick == 'BIG' ? 'GREEN' : 'RED';
  }

  double nextBetAmount({
    required double baseBet,
    required double multiplier,
  }) {
    final safeBase = baseBet > 0 ? baseBet : 100.0;
    final safeMult = multiplier >= 1.0 ? multiplier : 1.0;
    if (lossCount <= 0) return safeBase;
    return safeBase * (safeMult * lossCount);
  }

  String? evaluateStopCondition({
    required double currentBalance,
    required double targetBalance,
    required double stopLossBalance,
    required int maxLosses,
  }) {
    if (!isRunning) return 'NOT_STARTED';
    if (targetBalance > 0 && currentBalance >= targetBalance) return 'TARGET_REACHED';
    if (stopLossBalance > 0 && currentBalance <= stopLossBalance) return 'STOP_LOSS_REACHED';
    if (maxLosses > 0 && lossCount >= maxLosses) return 'MAX_LOSSES_REACHED';
    return null;
  }

  bool canRunAutoBet({
    required bool openGameOnly,
    required double currentBalance,
    required double targetBalance,
    required double stopLossBalance,
    required int maxLosses,
  }) {
    if (openGameOnly || !isRunning) return false;
    final stopReason = evaluateStopCondition(
      currentBalance: currentBalance,
      targetBalance: targetBalance,
      stopLossBalance: stopLossBalance,
      maxLosses: maxLosses,
    );
    if (stopReason != null) {
      isRunning = false;
      return false;
    }
    return true;
  }

  void recordOutcome({required bool won}) {
    if (won) {
      lossCount = 0;
    } else {
      lossCount += 1;
    }
  }
}
