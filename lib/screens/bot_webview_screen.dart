import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../services/tkg_settlement_runner.dart';

class BotWebViewScreen extends StatefulWidget {
  final String initialUrl;
  const BotWebViewScreen({super.key, this.initialUrl = 'https://9k545.com/login'});

  @override
  State<BotWebViewScreen> createState() => _BotWebViewScreenState();
}

class _BotWebViewScreenState extends State<BotWebViewScreen> {
  late final WebViewController _webController;
  late final TkgSettlementRunner _runner;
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
      fetchCurrentRoundId: () async {
        final res = await _webController.runJavaScriptReturningResult(
          "(document.querySelector('.issue-number, .period-id, .timer-card.active, .timer-card')?.innerText || '').trim()",
        );
        final cleaned = res.toString().replaceAll('"', '').trim();
        return cleaned.isEmpty ? null : cleaned;
      },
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
    await _runner.startSession({
      'intervalKey': 'wingo30sec',
      'baseStake': 10.0,
      'multiplier': 2.0,
      'maxSteps': 5,
      'lockMarketDuringRun': true,
    });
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
      appBar: AppBar(title: const Text('TKG Futuristic V5')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(child: Text('Status: $_status', overflow: TextOverflow.ellipsis)),
                ElevatedButton(onPressed: _isRunning ? null : _start, child: const Text('Start')),
                const SizedBox(width: 8),
                ElevatedButton(onPressed: _isRunning ? _stop : null, child: const Text('Stop')),
              ],
            ),
          ),
          Expanded(child: WebViewWidget(controller: _webController)),
        ],
      ),
    );
  }
}
