import 'dart:async';
import 'package:webview_flutter/webview_flutter.dart';
import 'app_bot_controller.dart';

typedef RoundProvider = Future<String?> Function();
typedef SettlementExtractor = Future<({String outcome, double pnlDelta})?> Function(String lastRoundId);

class TkgBotSessionRunner {
  final WebViewController webViewController;
  final RoundProvider fetchCurrentRoundId;
  final SettlementExtractor? fetchSettlement;
  late final AppBotController botController;

  Timer? _pollTimer;
  String? _lastProcessedRoundId;
  String? _lastBetRoundId;
  bool _busy = false;

  TkgBotSessionRunner({
    required this.webViewController,
    required this.fetchCurrentRoundId,
    this.fetchSettlement,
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

  Duration _intervalDuration(String intervalKey) {
    final k = intervalKey.toLowerCase();
    if (k.contains('30')) return const Duration(seconds: 30);
    if (k.contains('3')) return const Duration(minutes: 3);
    if (k.contains('5')) return const Duration(minutes: 5);
    return const Duration(seconds: 60);
  }

  Future<void> startSession(Map<String, dynamic> rawConfig) async {
    await botController.startFromConfigBox(rawConfig);
    if (!botController.isRunning) return;

    final interval = botController.currentConfig.intervalKey;
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(const Duration(seconds: 2), (_) => _onPollTick());
    await _onPollTick();
  }

  Future<void> _onPollTick() async {
    if (_busy || !botController.isRunning) return;
    _busy = true;
    try {
      final roundId = (await fetchCurrentRoundId())?.trim();
      if (roundId == null || roundId.isEmpty) return;

      if (_lastBetRoundId != null && _lastBetRoundId != roundId && fetchSettlement != null) {
        final settled = await fetchSettlement!(_lastBetRoundId!);
        if (settled != null) {
          botController.onRoundResult(
            outcome: settled.outcome,
            pnlDelta: settled.pnlDelta,
          );
        }
        _lastBetRoundId = null;
      }

      if (_lastProcessedRoundId != roundId) {
        _lastProcessedRoundId = roundId;
        final status = await botController.tickRound(roundId);
        if (status == 'TKG_BOT_ORDER_ACCEPTED') {
          _lastBetRoundId = roundId;
        }
      }
    } finally {
      _busy = false;
    }
  }

  Future<void> stopSession({String reason = 'USER_STOP'}) async {
    _pollTimer?.cancel();
    _pollTimer = null;
    await botController.stop(reason: reason);
  }

  void dispose() {
    _pollTimer?.cancel();
    botController.dispose();
  }
}
