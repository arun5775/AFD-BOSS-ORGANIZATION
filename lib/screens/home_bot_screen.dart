import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../services/tkg_settlement_runner.dart';
import '../services/webview_dom_helper.dart';
import '../widgets/config_box_widget.dart';
import 'prediction_panel.dart';

class HomeBotScreen extends StatefulWidget {
  final String initialUrl;
  const HomeBotScreen({super.key, this.initialUrl = 'https://9k545.com/login'});

  @override
  State<HomeBotScreen> createState() => _HomeBotScreenState();
}

class _HomeBotScreenState extends State<HomeBotScreen> {
  late final WebViewController _webController;
  late final TkgSettlementRunner _runner;

  static const String _betClickerB64 =
      'Cihhc3luYyAoKSA9PiB7CiAgY29uc3QgdGFyZ2V0ID0gX19UQVJHRVRfSlNPTl9fOwogIGNvbnN0IGFtdFN0ciA9IF9fQU1UX0pTT05fXzsKICBjb25zdCB3YWl0ID0gKG1zKSA9PiBuZXcgUHJvbWlzZShyID0+IHNldFRpbWVvdXQociwgbXMpKTsKICBjb25zdCB2aXNpYmxlID0gKGVsKSA9PiB7CiAgICBpZiAoIWVsKSByZXR1cm4gZmFsc2U7CiAgICBjb25zdCByID0gZWwuZ2V0Qm91bmRpbmdDbGllbnRSZWN0KCk7CiAgICBjb25zdCBzID0gd2luZG93LmdldENvbXB1dGVkU3R5bGUoZWwpOwogICAgY29uc3QgZGlzYWJsZWQgPSAhIShlbC5kaXNhYmxlZCB8fCBlbC5nZXRBdHRyaWJ1dGUoJ2FyaWEtZGlzYWJsZWQnKSA9PT0gJ3RydWUnKTsKICAgIHJldHVybiByLndpZHRoID4gNCAmJiByLmhlaWdodCA+IDQgJiYgcy5kaXNwbGF5ICE9PSAnbm9uZScgJiYgcy52aXNpYmlsaXR5ICE9PSAnaGlkZGVuJyAmJiAhZGlzYWJsZWQ7CiAgfTsKICBjb25zdCB0YXAgPSAoZWwpID0+IHsKICAgIGlmICghZWwpIHJldHVybiBmYWxzZTsKICAgIHRyeSB7IGVsLnNjcm9sbEludG9WaWV3KHsgYmVoYXZpb3I6ICdpbnN0YW50JywgYmxvY2s6ICdjZW50ZXInLCBpbmxpbmU6ICdjZW50ZXInIH0pOyB9IGNhdGNoIChfKSB7fQogICAgY29uc3QgciA9IGVsLmdldEJvdW5kaW5nQ2xpZW50UmVjdCgpOwogICAgY29uc3QgY3ggPSByLmxlZnQgKyByLndpZHRoIC8gMjsKICAgIGNvbnN0IGN5ID0gci50b3AgKyByLmhlaWdodCAvIDI7CiAgICBmb3IgKGNvbnN0IGV2IG9mIFsncG9pbnRlcmRvd24nLCAnbW91c2Vkb3duJywgJ21vdXNldXAnLCAnY2xpY2snXSkgewogICAgICB0cnkgewogICAgICAgIGVsLmRpc3BhdGNoRXZlbnQobmV3IE1vdXNlRXZlbnQoZXYsIHsKICAgICAgICAgIGJ1YmJsZXM6IHRydWUsIGNhbmNlbGFibGU6IHRydWUsIHZpZXc6IHdpbmRvdywgY2xpZW50WDogY3gsIGNsaWVudFk6IGN5CiAgICAgICAgfSkpOwogICAgICB9IGNhdGNoIChfKSB7fQogICAgfQogICAgdHJ5IHsgZWwuY2xpY2soKTsgfSBjYXRjaCAoXykge30KICAgIHJldHVybiB0cnVlOwogIH07CiAgY29uc3QgZG9jcyA9ICgpID0+IHsKICAgIGNvbnN0IGxpc3QgPSBbZG9jdW1lbnRdOwogICAgZm9yIChjb25zdCBmIG9mIEFycmF5LmZyb20oZG9jdW1lbnQucXVlcnlTZWxlY3RvckFsbCgnaWZyYW1lJykpKSB7CiAgICAgIHRyeSB7IGlmIChmLmNvbnRlbnREb2N1bWVudCkgbGlzdC5wdXNoKGYuY29udGVudERvY3VtZW50KTsgfSBjYXRjaCAoXykge30KICAgIH0KICAgIHJldHVybiBsaXN0OwogIH07CiAgY29uc3Qgbm9ybSA9IChlbCkgPT4gKChlbC5pbm5lclRleHQgfHwgZWwudGV4dENvbnRlbnQgfHwgJycpKS5yZXBsYWNlKC9ccysvZywgJyAnKS50cmltKCkudG9VcHBlckNhc2UoKTsKCiAgbGV0IHBpY2tlZERvYyA9IG51bGw7CiAgbGV0IHBpY2tlZCA9IGZhbHNlOwogIGZvciAoY29uc3QgZCBvZiBkb2NzKCkpIHsKICAgIGNvbnN0IGNhbmRzID0gQXJyYXkuZnJvbShkLnF1ZXJ5U2VsZWN0b3JBbGwoJ2J1dHRvbiwgZGl2LCBzcGFuLCBhLCBwLCBsaSwgbGFiZWwnKSkuZmlsdGVyKHZpc2libGUpOwogICAgY29uc3QgbWF0Y2hlcyA9IGNhbmRzLmZpbHRlcihlbCA9PiB7CiAgICAgIGNvbnN0IHQgPSBub3JtKGVsKTsKICAgICAgcmV0dXJuIHQgPT09IHRhcmdldCB8fCB0LnN0YXJ0c1dpdGgodGFyZ2V0ICsgJyAnKSB8fCB0LmVuZHNXaXRoKCcgJyArIHRhcmdldCkgfHwgdC5pbmNsdWRlcygnU0VMRUNUICcgKyB0YXJnZXQpOwogICAgfSk7CiAgICBpZiAobWF0Y2hlcy5sZW5ndGggPiAwKSB7CiAgICAgIG1hdGNoZXMuc29ydCgoYSwgYikgPT4gKGEuZ2V0Qm91bmRpbmdDbGllbnRSZWN0KCkud2lkdGggKiBhLmdldEJvdW5kaW5nQ2xpZW50UmVjdCgpLmhlaWdodCkgLSAoYi5nZXRCb3VuZGluZ0NsaWVudFJlY3QoKS53aWR0aCAqIGIuZ2V0Qm91bmRpbmdDbGllbnRSZWN0KCkuaGVpZ2h0KSk7CiAgICAgIGlmICh0YXAobWF0Y2hlc1swXSkpIHsKICAgICAgICBwaWNrZWQgPSB0cnVlOwogICAgICAgIHBpY2tlZERvYyA9IGQ7CiAgICAgICAgYnJlYWs7CiAgICAgIH0KICAgIH0KICB9CiAgaWYgKCFwaWNrZWQpIHJldHVybiAnTk9fTUFUQ0gnOwogIGF3YWl0IHdhaXQoMzUwKTsKCiAgY29uc3Qgc2NhbkRvY3MgPSBwaWNrZWREb2MgPyBbcGlja2VkRG9jLCAuLi5kb2NzKCkuZmlsdGVyKHggPT4geCAhPT0gcGlja2VkRG9jKV0gOiBkb2NzKCk7CiAgZm9yIChjb25zdCBkIG9mIHNjYW5Eb2NzKSB7CiAgICBmb3IgKGNvbnN0IGlucCBvZiBkLnF1ZXJ5U2VsZWN0b3JBbGwoJ2lucHV0JykpIHsKICAgICAgaWYgKCF2aXNpYmxlKGlucCkpIGNvbnRpbnVlOwogICAgICBpZiAoaW5wLnR5cGUgPT09ICdudW1iZXInIHx8IGlucC50eXBlID09PSAndGV4dCcgfHwgaW5wLmlucHV0TW9kZSA9PT0gJ251bWVyaWMnIHx8IGlucC5wYXR0ZXJuID09PSAnWzAtOV0qJykgewogICAgICAgIGNvbnN0IHNldHRlciA9IE9iamVjdC5nZXRPd25Qcm9wZXJ0eURlc2NyaXB0b3Iod2luZG93LkhUTUxJbnB1dEVsZW1lbnQucHJvdG90eXBlLCAndmFsdWUnKT8uc2V0OwogICAgICAgIGlmIChzZXR0ZXIpIHNldHRlci5jYWxsKGlucCwgYW10U3RyKTsgZWxzZSBpbnAudmFsdWUgPSBhbXRTdHI7CiAgICAgICAgaW5wLmRpc3BhdGNoRXZlbnQobmV3IEV2ZW50KCdpbnB1dCcsIHsgYnViYmxlczogdHJ1ZSB9KSk7CiAgICAgICAgaW5wLmRpc3BhdGNoRXZlbnQobmV3IEV2ZW50KCdjaGFuZ2UnLCB7IGJ1YmJsZXM6IHRydWUgfSkpOwogICAgICB9CiAgICB9CiAgICBjb25zdCBtb2RhbEVscyA9IEFycmF5LmZyb20oZC5xdWVyeVNlbGVjdG9yQWxsKCdidXR0b24sIGRpdiwgc3BhbiwgYScpKS5maWx0ZXIodmlzaWJsZSk7CiAgICBjb25zdCBhbXRCdG4gPSBtb2RhbEVscy5maW5kKGVsID0+IG5vcm0oZWwpLnJlcGxhY2UoL15b4oK5UlMuXHNdKy8sICcnKSA9PT0gYW10U3RyKTsKICAgIGlmIChhbXRCdG4pIHRhcChhbXRCdG4pOwogIH0KICBhd2FpdCB3YWl0KDMwMCk7CgogIGZvciAoY29uc3QgZCBvZiBzY2FuRG9jcykgewogICAgY29uc3QgYnRucyA9IEFycmF5LmZyb20oZC5xdWVyeVNlbGVjdG9yQWxsKCdidXR0b24sIGRpdiwgc3BhbiwgYScpKS5maWx0ZXIodmlzaWJsZSk7CiAgICBjb25zdCBzdWJtaXRCdG4gPSBidG5zLmZpbmQoZWwgPT4gewogICAgICBjb25zdCB0ID0gbm9ybShlbCk7CiAgICAgIGNvbnN0IHIgPSBlbC5nZXRCb3VuZGluZ0NsaWVudFJlY3QoKTsKICAgICAgcmV0dXJuIChyLndpZHRoICogci5oZWlnaHQpIDwgNTAwMDAgJiYgKAogICAgICAgIHQuc3RhcnRzV2l0aCgnVE9UQUwgQU1PVU5UJykgfHwgdC5pbmNsdWRlcygnQ09ORklSTScpIHx8IHQuaW5jbHVkZXMoJ1BMQUNFIEJFVCcpIHx8CiAgICAgICAgdC5pbmNsdWRlcygnU1VCTUlUJykgfHwgdCA9PT0gJ0JFVCcgfHwgdCA9PT0gJ0JFVCBOT1cnIHx8IHQuaW5jbHVkZXMoJ0JVWScpCiAgICAgICk7CiAgICB9KTsKICAgIGlmIChzdWJtaXRCdG4gJiYgdGFwKHN1Ym1pdEJ0bikpIHJldHVybiAnQ0xJQ0tFRF9DT05GSVJNJzsKICB9CiAgcmV0dXJuICdDTElDS0VEX1BJQ0snOwp9KSgpOwo=';

  ConfigBoxValues _config = const ConfigBoxValues(
    intervalKey: 'wingo30sec',
    baseStake: 10.0,
    multiplier: 2.0,
    maxSteps: 5,
    lockMarketDuringRun: true,
  );

  String _strategyMode = 'MIXED';
  bool _isRunning = false;
  bool _panelExpanded = true;
  String _status = 'IDLE • READY';
  String _livePick = 'BIG';
  double _currentStake = 10.0;
  int _stepIndex = 0;
  double _sessionPnl = 0.0;

  static const List<String> _trendPool = [
    'SMALL', 'BIG', 'BIG', 'SMALL', 'SMALL', 'SMALL', 'SMALL',
    'BIG', 'SMALL', 'SMALL', 'BIG', 'BIG', 'BIG', 'BIG',
  ];

  @override
  void initState() {
    super.initState();
    _currentStake = _config.baseStake;
    _livePick = _mapTrendToStrategy(0);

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
            _sessionPnl += res.pnlDelta;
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
          if (!statusText.startsWith('DOM:')) {
            _status = statusText;
          }
          _isRunning = running;
          _sessionPnl = _runner.botController.sessionPnl;
        });
      },
    );
  }

  Future<String> _executeDirectDomBet({required String option, required double amount}) async {
    final tJson = jsonEncode(option.trim().toUpperCase());
    final aJson = jsonEncode(amount.round().toString());
    final rawJs = utf8.decode(base64Decode(_betClickerB64));
    final js = rawJs.replaceAll('__TARGET_JSON__', tJson).replaceAll('__AMT_JSON__', aJson);
    try {
      final rawRes = await _webController.runJavaScriptReturningResult(js);
      final cleaned = rawRes.toString().replaceAll('"', '').trim();
      return cleaned.isEmpty ? 'NO_MATCH' : cleaned;
    } catch (_) {
      return 'JS_ERR';
    }
  }

  String _mapTrendToStrategy(int idx) {
    final base = _trendPool[idx.abs() % _trendPool.length];
    final m = _strategyMode.toUpperCase();
    if (m == 'BIG/SMALL') return base;
    if (m == 'COLOR') return base == 'BIG' ? 'GREEN' : 'RED';
    return idx % 2 == 0 ? base : (base == 'BIG' ? 'GREEN' : 'RED');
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
          final colorVal = '${first['color'] ?? ''}'.toLowerCase();
          final m = _strategyMode.toUpperCase();
          if (m == 'BIG/SMALL') return numVal >= 5 ? 'SMALL' : 'BIG';
          if (m == 'COLOR') return colorVal.contains('red') ? 'GREEN' : 'RED';
          return numVal >= 5 ? 'GREEN' : 'RED';
        }
      }
    } catch (_) {}
    return _mapTrendToStrategy(_stepIndex);
  }

  Future<void> _start() async {
    final pick = await _refreshLivePick();
    if (!mounted) return;
    final stake = _computeStake();
    setState(() {
      _livePick = pick;
      _currentStake = stake;
      _isRunning = true;
      _panelExpanded = false;
      _status = 'CLICKING $pick ₹${stake.toStringAsFixed(0)}...';
    });

    final domCode = await _executeDirectDomBet(option: pick, amount: stake);
    if (mounted) {
      setState(() => _status = 'DOM: $domCode');
    }

    final payload = _config.toMap()
      ..['prediction'] = pick
      ..['bet_amount'] = stake
      ..['strategy'] = _strategyMode;
    await _runner.startSession(payload);
  }

  Future<void> _stop() async {
    await _runner.stopSession(reason: 'USER_STOP');
    if (mounted) {
      setState(() {
        _isRunning = false;
        _panelExpanded = true;
        _status = 'STOPPED';
      });
    }
  }

  Future<void> _openPredictionPanel() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PredictionPanel(
          onPredictionComplete: (res) {
            if (!mounted || res.numbers.isEmpty) return;
            final last = res.numbers.last;
            final mapped = _strategyMode == 'COLOR'
                ? (last % 2 == 0 ? 'GREEN' : 'RED')
                : (last >= 30 ? 'BIG' : 'SMALL');
            setState(() {
              _livePick = mapped;
              _status = 'PANEL PICK: $mapped';
            });
          },
        ),
      ),
    );
  }

  @override
  void dispose() {
    _runner.dispose();
    super.dispose();
  }

  Widget _metricTile(String label, String value, Color accent) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: const Color(0xFF0E0D14),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFF232130)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 10, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: accent, fontSize: 13, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D0C10),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0D0C10),
        elevation: 0,
        title: const Text(
          'TKG FUTURISTIC V5',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, letterSpacing: 0.6),
        ),
        actions: [
          IconButton(
            tooltip: _panelExpanded ? 'Compact View' : 'Expand Config',
            onPressed: () => setState(() => _panelExpanded = !_panelExpanded),
            icon: Icon(
              _panelExpanded ? Icons.unfold_less : Icons.unfold_more,
              color: const Color(0xFFA78BFA),
            ),
          ),
          IconButton(
            tooltip: 'Prediction Panel',
            onPressed: _openPredictionPanel,
            icon: const Icon(Icons.auto_graph, color: Color(0xFF38BDF8)),
          ),
          Container(
            margin: const EdgeInsets.only(right: 12),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: _isRunning
                  ? const Color(0xFF4ADE80).withValues(alpha: 0.16)
                  : const Color(0xFF1F1D2B),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              _isRunning ? 'RUNNING' : 'IDLE',
              style: TextStyle(
                color: _isRunning ? const Color(0xFF4ADE80) : const Color(0xFFD1D5DB),
                fontSize: 11,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            margin: const EdgeInsets.fromLTRB(10, 4, 10, 6),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF1A1826), Color(0xFF121118)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFF2D2A3E)),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(child: _metricTile('PICK', _livePick, const Color(0xFFA3E635))),
                    const SizedBox(width: 6),
                    Expanded(child: _metricTile('STAKE', '₹${_currentStake.toStringAsFixed(0)}', Colors.white)),
                    const SizedBox(width: 6),
                    Expanded(child: _metricTile('PNL', _sessionPnl.toStringAsFixed(1), const Color(0xFF38BDF8))),
                  ],
                ),
                if (_panelExpanded) ...[
                  const SizedBox(height: 8),
                  ConfigBoxWidget(
                    initial: _config,
                    onChanged: (v) => setState(() {
                      _config = v;
                      _currentStake = _computeStake();
                    }),
                  ),
                ],
                const SizedBox(height: 8),
                Row(
                  children: [
                    SizedBox(
                      width: 118,
                      child: DropdownButtonFormField<String>(
                        value: _strategyMode,
                        dropdownColor: const Color(0xFF1D1B26),
                        style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700),
                        decoration: InputDecoration(
                          isDense: true,
                          labelText: 'Strategy',
                          labelStyle: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 10),
                          filled: true,
                          fillColor: const Color(0xFF1D1B26),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: BorderSide.none,
                          ),
                        ),
                        items: const [
                          DropdownMenuItem(value: 'MIXED', child: Text('MIXED')),
                          DropdownMenuItem(value: 'COLOR', child: Text('COLOR')),
                          DropdownMenuItem(value: 'BIG/SMALL', child: Text('BIG/SMALL')),
                        ],
                        onChanged: (v) {
                          if (v != null) {
                            setState(() {
                              _strategyMode = v;
                              _livePick = _mapTrendToStrategy(_stepIndex);
                            });
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _status,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Color(0xFF38BDF8), fontSize: 11, fontWeight: FontWeight.w700),
                      ),
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFA3E635),
                        foregroundColor: const Color(0xFF061018),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      ),
                      onPressed: _isRunning ? null : _start,
                      child: const Text('Start Bot', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
                    ),
                    const SizedBox(width: 6),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF242130),
                        foregroundColor: const Color(0xFFF87171),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      ),
                      onPressed: _isRunning ? _stop : null,
                      child: const Text('Stop Bot', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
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
