import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../services/tkg_bot_session_runner.dart';

class BotWebViewScreen extends StatefulWidget {
  final String initialUrl;
  const BotWebViewScreen({super.key, this.initialUrl = 'https://example.com'});

  @override
  State<BotWebViewScreen> createState() => _BotWebViewScreenState();
}

class _BotWebViewScreenState extends State<BotWebViewScreen> {
  late final WebViewController _webController;
  late final TkgBotSessionRunner _runner;
  bool _isRunning = false;
  String _lastStatus = 'IDLE';

  @override
  void initState() {
    super.initState();
    _webController = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..loadRequest(Uri.parse(widget.initialUrl));

    _runner = TkgBotSessionRunner(
      webViewController: _webController,
      fetchCurrentRoundId: () async {
        final res = await _webController.runJavaScriptReturningResult(
          "(document.querySelector('.timer-card.active,.timer-card')?.innerText || '').trim()",
        );
        final cleaned = res.toString().replaceAll('"', '').trim();
        return cleaned.isEmpty ? null : cleaned;
      },
    );
  }

  Future<void> _startBot() async {
    final cfg = <String, dynamic>{
      'intervalKey': 'wingo30sec',
      'baseStake': 10.0,
      'multiplier': 2.0,
      'maxSteps': 5,
      'lockMarketDuringRun': true,
    };
    await _runner.startSession(cfg);
    if (!mounted) return;
    setState(() {
      _isRunning = _runner.botController.isRunning;
      _lastStatus = _isRunning ? 'RUNNING' : 'STOPPED';
    });
  }

  Future<void> _stopBot() async {
    await _runner.stopSession(reason: 'USER_STOP');
    if (!mounted) return;
    setState(() {
      _isRunning = false;
      _lastStatus = 'USER_STOP';
    });
  }

  @override
  void dispose() {
    _runner.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('TKG Futuristic V5')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Status: \$_lastStatus'),
                Row(
                  children: [
                    ElevatedButton(
                      onPressed: _isRunning ? null : _startBot,
                      child: const Text('Start'),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      onPressed: _isRunning ? _stopBot : null,
                      child: const Text('Stop'),
                    ),
                  ],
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
