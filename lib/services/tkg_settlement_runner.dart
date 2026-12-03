import 'dart:async';
import 'dart:convert';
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
    SettlementExtractor? fetchSettlement,
    this.onStatusChange,
  })  : fetchSettlement = fetchSettlement ?? ((roundId) => defaultExtractSettlement(webViewController, roundId)) {
    botController = AppBotController(
      runJs: (jsCode) async {
        final raw = await webViewController.runJavaScriptReturningResult(jsCode);
        return _unwrapJsString(raw.toString());
      },
    );
  }

  static String _unwrapJsString(String raw) {
    var s = raw.trim();
    if (s.length >= 2 && s.startsWith('"') && s.endsWith('"')) {
      s = s.substring(1, s.length - 1);
    }
    return s.replaceAll('\\"', '"').replaceAll('\\\\', '\\');
  }

  static Future<({String outcome, double pnlDelta})?> defaultExtractSettlement(
    WebViewController controller,
    String settledRoundId,
  ) async {
    const js = r"""
(function() {
  const row = document.querySelector(".history-row, .record-row, table tbody tr");
  const text = (row ? row.innerText : document.body.innerText || "");
  let outcome = "";
  if (/\bBIG\b/i.test(text)) outcome = "BIG";
  else if (/\bSMALL\b/i.test(text)) outcome = "SMALL";
  else if (/\bRED\b/i.test(text)) outcome = "RED";
  else if (/\bGREEN\b/i.test(text)) outcome = "GREEN";
  else if (/\bVIOLET\b/i.test(text)) outcome = "VIOLET";

  const pnlMatch = text.match(/([+-]?\d+(?:\.\d{1,2})?)\s*(?:USDT|INR|₹|\$)?/i);
  const pnlDelta = pnlMatch ? parseFloat(pnlMatch[1]) : 0.0;
  return JSON.stringify({
    outcome: outcome,
    pnlDelta: Number.isNaN(pnlDelta) ? 0.0 : pnlDelta
  });
})();
""";
    final raw = await controller.runJavaScriptReturningResult(js);
    final decodedText = _unwrapJsString(raw.toString());
    try {
      final map = jsonDecode(decodedText);
      if (map is Map<String, dynamic>) {
        final outcome = (map['outcome'] ?? '').toString().trim().toUpperCase();
        final pnlRaw = map['pnlDelta'];
        final pnlDelta = pnlRaw is num ? pnlRaw.toDouble() : (double.tryParse(pnlRaw.toString()) ?? 0.0);
        if (outcome.isNotEmpty) {
          return (outcome: outcome, pnlDelta: pnlDelta);
        }
      }
    } catch (_) {}
    return null;
  }

  Future<void> startSession(
    Map<String, dynamic> rawConfig, {
    Duration pollInterval = const Duration(seconds: 2),
  }) async {
    await botController.startFromConfigBox(rawConfig);
    onStatusChange?.call(botController.isRunning ? 'RUNNING' : 'STOPPED', botController.isRunning);
    if (!botController.isRunning) return;

    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(pollInterval, (_) => _onPollTick());
    await _onPollTick();
  }

  Future<void> _onPollTick() async {
    if (_busy) return;
    if (!botController.isRunning) {
      _pollTimer?.cancel();
      onStatusChange?.call('STOPPED', false);
      return;
    }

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
            onStatusChange?.call('SETTLED:${settled.outcome} (${settled.pnlDelta})', botController.isRunning);
          }
        }
      }

      if (!botController.isRunning) {
        _pollTimer?.cancel();
        onStatusChange?.call('STOPPED', false);
        return;
      }

      if (_lastProcessedRoundId != roundId) {
        _lastProcessedRoundId = roundId;
        final status = await botController.tickRound(roundId);
        if (status == 'TKG_BOT_ORDER_ACCEPTED') {
          _lastBetRoundId = roundId;
        }
        onStatusChange?.call('$roundId -> $status', botController.isRunning);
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
