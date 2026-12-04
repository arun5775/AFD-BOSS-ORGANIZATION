import 'dart:async';
import 'dart:convert';
import 'dart:io';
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
  String _livePick = 'GREEN';
  double _currentStake = 10.0;
  int _stepIndex = 0;

  static const List<String> _trendPool = [
    'SMALL', 'BIG', 'BIG', 'SMALL', 'SMALL', 'SMALL', 'SMALL',
    'BIG', 'SMALL', 'SMALL', 'BIG', 'BIG', 'BIG', 'BIG',
  ];

  @override
  void initState() {
    super.initState();
    _currentStake = _config.baseStake;
    _webController = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..loadRequest(Uri.parse(widget.initialUrl));

    _runner = TkgSettlementRunner(
      webViewController: _webController,
      fetchCurrentRoundId: () => WebViewDomHelper.readRoundId(_webController),
      fetchSettlement: (settledRoundId) async {
        final res = await WebViewDomHelper.readLatestResult(_webController);
        if (res != null && mounted) {
          setState(() {
            if (res.pnlDelta < 0) {
              _stepIndex = (_stepIndex + 1).clamp(0, (_config.maxSteps - 1).clamp(0, 20));
            } else if (res.pnlDelta > 0) {
              _stepIndex = 0;
            }
            _currentStake = _computeStake();
          });
        }
        return res;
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

  double _computeStake() {
    final safeStep = _stepIndex.clamp(0, (_config.maxSteps - 1).clamp(0, 20));
    double amt = _config.baseStake;
    for (int i = 0; i < safeStep; i++) {
      amt *= _config.multiplier;
    }
    return amt;
  }

  Future<String> _refreshLivePick() async {
    try {
      final client = HttpClient();
      client.connectionTimeout = const Duration(seconds: 4);
      final req = await client.getUrl(Uri.parse(
        'https://draw.ar-lottery01.com/WinGo/WinGo_30S/GetHistoryIssuePage.json?pageNo=1&pageSize=20',
      ));
      final resp = await req.close().timeout(const Duration(seconds: 4));
      if (resp.statusCode == 200) {
        final body = await resp.transform(utf8.decoder).join();
        final decoded = jsonDecode(body);
        final list = decoded['data']?['list'];
        if (list is List && list.isNotEmpty) {
          final first = list.first as Map;
          final numVal = int.tryParse('${first['number'] ?? ''}') ?? 0;
          return numVal >= 5 ? 'SMALL' : 'BIG';
        }
      }
    } catch (_) {}
    return _trendPool[_stepIndex.abs() % _trendPool.length];
  }

  Future<void> _start() async {
    final pick = await _refreshLivePick();
    if (!mounted) return;
    setState(() {
      _livePick = pick;
      _currentStake = _computeStake();
    });
    final payload = _config.toMap()
      ..['prediction'] = _livePick
      ..['bet_amount'] = _currentStake;
    await _runner.startSession(payload);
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
            onChanged: (v) => setState(() {
              _config = v;
              _currentStake = _computeStake();
            }),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Pick: $_livePick • Stake: ${_currentStake.toStringAsFixed(1)}',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                ElevatedButton(
                  onPressed: _isRunning ? null : _start,
                  child: const Text('Start Bot'),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: _isRunning ? _stop : null,
                  child: const Text('Stop Bot'),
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
