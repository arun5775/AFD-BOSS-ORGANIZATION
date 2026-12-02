class AutoBotEngine {
  bool isRunning = false;
  int lossCount = 0;
  int roundIndex = 0;

  void startBot() {
    isRunning = true;
    lossCount = 0;
    roundIndex = 0;
  }

  void stopBot({String reason = 'STOPPED'}) {
    isRunning = false;
  }

  String nextPrediction({
    required String strategy,
    List<int> recentNumbers = const [],
  }) {
    roundIndex += 1;
    final mode = strategy.trim().toUpperCase();
    final seed = recentNumbers.isNotEmpty
        ? (recentNumbers.last + roundIndex)
        : (DateTime.now().second + roundIndex);

    if (mode == 'BIG/SMALL') {
      return (seed % 2 == 0) ? 'BIG' : 'SMALL';
    }

    if (mode == 'MIXED') {
      const mixedPool = ['GREEN', 'BIG', 'RED', 'SMALL', 'VIOLET', 'BIG', 'GREEN', 'SMALL'];
      return mixedPool[seed % mixedPool.length];
    }

    // COLOR mode across GREEN, RED, VIOLET
    const colorPool = ['GREEN', 'RED', 'VIOLET', 'GREEN', 'RED'];
    return colorPool[seed % colorPool.length];
  }

  String? stopReason({
    required double currentBalance,
    required double targetBalance,
    required double stopLossBalance,
    required int maxLosses,
  }) {
    if (!isRunning) return 'MANUAL_STOP';
    if (targetBalance > 0 && currentBalance >= targetBalance) return 'TARGET_REACHED';
    if (stopLossBalance > 0 && currentBalance <= stopLossBalance) return 'STOP_LOSS_REACHED';
    if (maxLosses > 0 && lossCount >= maxLosses) return 'MAX_LOSSES_REACHED';
    return null;
  }

  bool shouldContinueLoop({
    required double currentBalance,
    required double targetBalance,
    required double stopLossBalance,
    required int maxLosses,
  }) {
    final reason = stopReason(
      currentBalance: currentBalance,
      targetBalance: targetBalance,
      stopLossBalance: stopLossBalance,
      maxLosses: maxLosses,
    );
    if (reason != null && reason != 'MANUAL_STOP') {
      isRunning = false;
      return false;
    }
    return isRunning;
  }

  void onRoundSettled({required bool won}) {
    if (won) {
      lossCount = 0;
    } else {
      lossCount += 1;
    }
  }
}
