import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../services/tkg_settlement_runner.dart';
import '../services/webview_dom_helper.dart';
import '../widgets/config_box_widget.dart';

class HomeBotScreen extends StatefulWidget {
  final String initialUrl;
  const HomeBotScreen({super.key, this.initialUrl = 'https://9k545.com/login'});

  @override
  State<HomeBotScreen> createState() => _HomeBotScreenState();
}

class _HomeBotScreenState extends State<HomeBotScreen> {
  late final WebViewController _webController;
  late final TkgSettlementRunner _runner;
  ConfigBoxValues _config = const ConfigBoxValues(
    intervalKey: 'wingo30sec',
    baseStake: 10.0,
    multiplier: 2.0,
    maxSteps: 5,
    lockMarketDuringRun: true,
  );
  bool _isRunning = false;
  String _status = 'IDLE';

  @override
  void initState() {
    super.initState();
    _webController = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..loadRequest(Uri.parse(widget.initialUrl));

    _runner = TkgSettlementRunner(
      webViewController: _webController,
      fetchCurrentRoundId: () => WebViewDomHelper.readRoundId(_webController),
      fetchSettlement: (settledRoundId) => WebViewDomHelper.readLatestResult(_webController),
      onStatusChange: (statusText, running) {
        if (!mounted) return;
        setState(() {
          _status = statusText;
          _isRunning = running;
        });
      },
    );
  }

  Future<void> _start() async {
    await _runner.startSession(_config.toMap());
  }

  Future<void> _stop() async {
    await _runner.stopSession(reason: 'USER_STOP');
  }

  @override
  void dispose() {
    _runner.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('TKG Futuristic V5 Home'),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Center(child: Text(_status)),
          ),
        ],
      ),
      body: Column(
        children: [
          ConfigBoxWidget(
            initial: _config,
            onChanged: (v) => setState(() => _config = v),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: _isRunning ? null : _start,
                    child: const Text('Start Bot'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _isRunning ? _stop : null,
                    child: const Text('Stop Bot'),
                  ),
                ),
              ],
            ),
          ),
          Expanded(child: WebViewWidget(controller: _webController)),
        ],
      ),
    );
  }
}
