import 'dart:async';
import '../models/bot_config_model.dart';
import '../utils/prediction_engine.dart';
import 'config_box_bridge.dart';
import 'runtime_bridge_service.dart';
import 'bot_orchestrator_service.dart';
import 'webview_bet_bridge.dart';

typedef RunJsCallback = Future<String?> Function(String jsCode);

class AppBotController {
  final ConfigBoxBridge _configBridge;
  final RuntimeBridgeService _runtimeBridge;
  final WebViewBetBridge _webviewBridge;
  final RunJsCallback _runJs;
  late final BotOrchestratorService _orchestrator;

  BotConfigModel _currentConfig = const BotConfigModel(
    intervalKey: 'wingo30sec',
    baseStake: 10.0,
  );

  AppBotController({
    ConfigBoxBridge? configBridge,
    RuntimeBridgeService? runtimeBridge,
    WebViewBetBridge? webviewBridge,
    required RunJsCallback runJs,
  })  : _configBridge = configBridge ?? ConfigBoxBridge(),
        _runtimeBridge = runtimeBridge ?? RuntimeBridgeService(),
        _webviewBridge = webviewBridge ?? WebViewBetBridge(),
        _runJs = runJs {
    _orchestrator = BotOrchestratorService(
      engine: PredictionEngine(),
      runtimeBridge: _runtimeBridge,
      executeBet: ({
        required String intervalKey,
        required String option,
        required double amount,
        required String roundId,
      }) async {
        final js = _webviewBridge.buildBetExecutionJs(
          intervalKey: intervalKey,
          option: option,
          amount: amount,
          roundId: roundId,
          lockMarket: _currentConfig.lockMarketDuringRun,
        );
        final result = await _runJs(js);
        return (result == null || result.trim().isEmpty)
            ? 'TKG_BOT_WEBVIEW_UNAVAILABLE'
            : result.trim();
      },
    );
  }

  bool get isRunning => _orchestrator.isRunning;
  double get sessionPnl => _orchestrator.sessionPnl;
  BotConfigModel get currentConfig => _currentConfig;

  Future<void> startFromConfigBox(Map<String, dynamic> rawConfig) async {
    _currentConfig = _configBridge.fromMap(rawConfig);
    if (!_currentConfig.isValid) return;
    await _orchestrator.startBot(_currentConfig);
  }

  Future<String> tickRound(String roundId) async {
    return _orchestrator.runSingleTick(
      config: _currentConfig,
      roundId: roundId,
    );
  }

  void onRoundResult({required String outcome, required double pnlDelta}) {
    _orchestrator.recordSettlement(outcome: outcome, pnlDelta: pnlDelta);
  }

  Future<void> stop({String reason = 'USER_STOP'}) async {
    await _orchestrator.stopBot(reason: reason);
  }

  void dispose() {
    _orchestrator.dispose();
    _runtimeBridge.dispose();
  }
}
