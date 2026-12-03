import 'dart:async';
import 'package:webview_flutter/webview_flutter.dart';
import 'app_bot_controller.dart';

typedef RoundProvider = Future<String?> Function();
typedef SettlementExtractor = Future<({String outcome, double pnlDelta})?> Function(String settledRoundId);
typedef StatusListener = void Function(String statusText, bool isRunning);

class TkgSettlementRunner {
  final WebViewController webViewController;
  final RoundProvider fetchCurrentRoundId;
  final SettlementExtractor? fetchSettlement;
  final StatusListener? onStatusChange;
  late final AppBotController botController;

  Timer? _pollTimer;
  String? _lastProcessedRoundId;
  String? _lastBetRoundId;
  bool _busy = false;

  TkgSettlementRunner({
    required this.webViewController,
    required this.fetchCurrentRoundId,
    this.fetchSettlement,
    this.onStatusChange,
  }) {
    botController = AppBotController(
      runJs: (jsCode) async {
        final raw = await webViewController.runJavaScriptReturningResult(jsCode);
        final s = raw.toString();
        if (s.length >= 2 && s.startsWith('"') && s.endsWith('"')) {
          return s.substring(1, s.length - 1);
        }
        return s;
      },
    );
  }

  Future<void> startSession(Map<String, dynamic> rawConfig, {Duration pollInterval = const Duration(seconds: 2)}) async {
    await botController.startFromConfigBox(rawConfig);
    onStatusChange?.call(botController.isRunning ? 'RUNNING' : 'STOPPED', botController.isRunning);
    if (!botController.isRunning) return;

    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(pollInterval, (_) => _onPollTick());
    await _onPollTick();
  }

  Future<void> _onPollTick() async {
    if (_busy || !botController.isRunning) return;
    _busy = true;
    try {
      final roundId = (await fetchCurrentRoundId())?.trim();
      if (roundId == null || roundId.isEmpty) return;

      if (_lastBetRoundId != null && _lastBetRoundId != roundId) {
        final settledRound = _lastBetRoundId!;
        _lastBetRoundId = null;
        if (fetchSettlement != null) {
          final settled = await fetchSettlement!(settledRound);
          if (settled != null) {
            botController.onRoundResult(
              outcome: settled.outcome,
              pnlDelta: settled.pnlDelta,
            );
            onStatusChange?.call('SETTLED:\${settled.outcome} (\${settled.pnlDelta})', botController.isRunning);
          }
        }
      }

      if (_lastProcessedRoundId != roundId) {
        _lastProcessedRoundId = roundId;
        final status = await botController.tickRound(roundId);
        if (status == 'TKG_BOT_ORDER_ACCEPTED') {
          _lastBetRoundId = roundId;
        }
        onStatusChange?.call('\$roundId -> \$status', botController.isRunning);
      }
    } finally {
      _busy = false;
    }
  }

  Future<void> stopSession({String reason = 'USER_STOP'}) async {
    _pollTimer?.cancel();
    _pollTimer = null;
    await botController.stop(reason: reason);
    onStatusChange?.call(reason, false);
  }

  void dispose() {
    _pollTimer?.cancel();
    botController.dispose();
  }
}
