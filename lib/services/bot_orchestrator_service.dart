import 'dart:async';
import '../models/bot_config_model.dart';
import '../utils/prediction_engine.dart';
import 'runtime_bridge_service.dart';

typedef ExecuteBetCallback = Future<String> Function({
  required String intervalKey,
  required String option,
  required double amount,
  required String roundId,
});

class BotOrchestratorService {
  final PredictionEngine _engine;
  final RuntimeBridgeService _runtimeBridge;
  final ExecuteBetCallback _executeBet;

  StreamSubscription<void>? _stopSub;
  StreamSubscription<void>? _endSub;

  bool _isRunning = false;
  final int _lossStreak = 0;
  double _sessionPnl = 0.0;
  String _lastStopReason = 'IDLE';
  final List<String> _history = [];

  BotOrchestratorService({
    PredictionEngine? engine,
    required RuntimeBridgeService runtimeBridge,
    required ExecuteBetCallback executeBet,
  })  : _engine = engine ?? PredictionEngine(),
        _runtimeBridge = runtimeBridge,
        _executeBet = executeBet {
    _stopSub = _runtimeBridge.onStopRequested.listen((_) {
      stopBot(reason: 'STOP_REQUESTED_FROM_NATIVE');
    });
    _endSub = _runtimeBridge.onRuntimeEnded.listen((_) {
      stopBot(reason: 'FOREGROUND_RUNTIME_ENDED');
    });
  }

  bool get isRunning => _isRunning;
  double get sessionPnl => _sessionPnl;
  String get lastStopReason => _lastStopReason;

  Future<void> startBot(BotConfigModel config) async {
    if (_isRunning || !config.isValid) return;

    _isRunning = true;
    _lossStreak = 0;
    _sessionPnl = 0.0;
    _lastStopReason = 'RUNNING';

    await _runtimeBridge.startForeground(
      intervalKey: config.intervalKey,
      statusText: 'BOT_STARTED:${config.intervalKey}',
    );
  }

  Future<String> runSingleTick({
    required BotConfigModel config,
    required String roundId,
  }) async {
    if (!_isRunning) return 'BOT_STOPPED';

    if (config.targetProfit != null && _sessionPnl >= config.targetProfit!) {
      await stopBot(reason: 'TARGET_PROFIT_REACHED');
      return 'TARGET_REACHED';
    }
    if (config.stopLoss != null && _sessionPnl <= -config.stopLoss!.abs()) {
      await stopBot(reason: 'STOP_LOSS_REACHED');
      return 'STOP_LOSS_REACHED';
    }

    final signal = _engine.computeNextSignal(
      config: config,
      recentOutcomes: _history,
      lossStreak: _lossStreak,
    );

    await _runtimeBridge.updateStatus(
      'BET:${signal.option} ${signal.stakeAmount} (Step ${signal.stepIndex})',
    );

    final statusCode = await _executeBet(
      intervalKey: signal.intervalKey,
      option: signal.option,
      amount: signal.stakeAmount,
      roundId: roundId,
    );

    await _runtimeBridge.updateStatus('STATUS:$statusCode');
    return statusCode;
  }

  void recordSettlement({required String outcome, required double pnlDelta}) {
    _history.add(outcome.toUpperCase());
    if (_history.length > 50) {
      _history.removeAt(0);
    }
    _sessionPnl += pnlDelta;
    if (pnlDelta < 0) {
      _lossStreak += 1;
    } else if (pnlDelta > 0) {
      _lossStreak = 0;
    }
  }

  Future<void> stopBot({String reason = 'USER_STOP'}) async {
    if (!_isRunning) return;
    _isRunning = false;
    _lastStopReason = reason;
    await _runtimeBridge.updateStatus('BOT_STOPPED:$reason');
    await _runtimeBridge.stopForeground();
  }

  void dispose() {
    _stopSub?.cancel();
    _endSub?.cancel();
  }
}
