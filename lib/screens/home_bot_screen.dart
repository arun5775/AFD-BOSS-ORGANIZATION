import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../services/tkg_settlement_runner.dart';
import '../services/webview_dom_helper.dart';
import '../widgets/config_box_widget.dart';
import 'prediction_panel.dart';
import '../widgets/marked_status_stats_section.dart';
import '../widgets/marked_profile_config_section.dart';

import '../widgets/marked_history_section.dart';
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
      'KGFzeW5jICgpID0+IHsKICBjb25zdCB0YXJnZXQgPSBfX1RBUkdFVF9KU09OX187CiAgY29uc3QgYW10U3RyID0gX19BTVRf'
      'SlNPTl9fOwogIGNvbnN0IHdhaXQgPSAobXMpID0+IG5ldyBQcm9taXNlKHIgPT4gc2V0VGltZW91dChyLCBtcykpOwogIGNv'
      'bnN0IHZpc2libGUgPSAoZWwpID0+IHsKICAgIGlmICghZWwpIHJldHVybiBmYWxzZTsKICAgIGNvbnN0IHIgPSBlbC5nZXRC'
      'b3VuZGluZ0NsaWVudFJlY3QoKTsKICAgIGNvbnN0IHMgPSB3aW5kb3cuZ2V0Q29tcHV0ZWRTdHlsZShlbCk7CiAgICBjb25z'
      'dCBkaXNhYmxlZCA9ICEhKGVsLmRpc2FibGVkIHx8IGVsLmdldEF0dHJpYnV0ZSgnYXJpYS1kaXNhYmxlZCcpID09PSAndHJ1'
      'ZScpOwogICAgcmV0dXJuIHIud2lkdGggPiA0ICYmIHIuaGVpZ2h0ID4gNCAmJiBzLmRpc3BsYXkgIT09ICdub25lJyAmJiBz'
      'LnZpc2liaWxpdHkgIT09ICdoaWRkZW4nICYmICFkaXNhYmxlZDsKICB9OwogIGNvbnN0IHNldElucHV0VmFsID0gKGlucCwg'
      'dmFsKSA9PiB7CiAgICBjb25zdCBzZXR0ZXIgPSBPYmplY3QuZ2V0T3duUHJvcGVydHlEZXNjcmlwdG9yKHdpbmRvdy5IVE1M'
      'SW5wdXRFbGVtZW50LnByb3RvdHlwZSwgJ3ZhbHVlJyk/LnNldDsKICAgIGlmIChzZXR0ZXIpIHNldHRlci5jYWxsKGlucCwg'
      'U3RyaW5nKHZhbCkpOyBlbHNlIGlucC52YWx1ZSA9IFN0cmluZyh2YWwpOwogICAgaW5wLmRpc3BhdGNoRXZlbnQobmV3IEV2'
      'ZW50KCdpbnB1dCcsIHsgYnViYmxlczogdHJ1ZSB9KSk7CiAgICBpbnAuZGlzcGF0Y2hFdmVudChuZXcgRXZlbnQoJ2NoYW5n'
      'ZScsIHsgYnViYmxlczogdHJ1ZSB9KSk7CiAgfTsKICBjb25zdCB0YXAgPSAoZWwpID0+IHsKICAgIGlmICghZWwpIHJldHVy'
      'biBmYWxzZTsKICAgIHRyeSB7IGVsLnNjcm9sbEludG9WaWV3KHsgYmVoYXZpb3I6ICdpbnN0YW50JywgYmxvY2s6ICdjZW50'
      'ZXInLCBpbmxpbmU6ICdjZW50ZXInIH0pOyB9IGNhdGNoIChfKSB7fQogICAgY29uc3QgciA9IGVsLmdldEJvdW5kaW5nQ2xp'
      'ZW50UmVjdCgpOwogICAgY29uc3QgY3ggPSByLmxlZnQgKyByLndpZHRoIC8gMjsKICAgIGNvbnN0IGN5ID0gci50b3AgKyBy'
      'LmhlaWdodCAvIDI7CiAgICBmb3IgKGNvbnN0IGV2IG9mIFsncG9pbnRlcmRvd24nLCAnbW91c2Vkb3duJywgJ21vdXNldXAn'
      'LCAnY2xpY2snXSkgewogICAgICB0cnkgewogICAgICAgIGVsLmRpc3BhdGNoRXZlbnQobmV3IE1vdXNlRXZlbnQoZXYsIHsK'
      'ICAgICAgICAgIGJ1YmJsZXM6IHRydWUsIGNhbmNlbGFibGU6IHRydWUsIHZpZXc6IHdpbmRvdywgY2xpZW50WDogY3gsIGNs'
      'aWVudFk6IGN5CiAgICAgICAgfSkpOwogICAgICB9IGNhdGNoIChfKSB7fQogICAgfQogICAgdHJ5IHsgZWwuY2xpY2soKTsg'
      'fSBjYXRjaCAoXykge30KICAgIHJldHVybiB0cnVlOwogIH07CiAgY29uc3QgZG9jcyA9ICgpID0+IHsKICAgIGNvbnN0IGxp'
      'c3QgPSBbZG9jdW1lbnRdOwogICAgZm9yIChjb25zdCBmIG9mIEFycmF5LmZyb20oZG9jdW1lbnQucXVlcnlTZWxlY3RvckFs'
      'bCgnaWZyYW1lJykpKSB7CiAgICAgIHRyeSB7IGlmIChmLmNvbnRlbnREb2N1bWVudCkgbGlzdC5wdXNoKGYuY29udGVudERv'
      'Y3VtZW50KTsgfSBjYXRjaCAoXykge30KICAgIH0KICAgIHJldHVybiBsaXN0OwogIH07CiAgY29uc3Qgbm9ybSA9IChlbCkg'
      'PT4gKChlbC5pbm5lclRleHQgfHwgZWwudGV4dENvbnRlbnQgfHwgJycpKS5yZXBsYWNlKC9ccysvZywgJyAnKS50cmltKCku'
      'dG9VcHBlckNhc2UoKTsKCiAgbGV0IHBpY2tlZERvYyA9IG51bGw7CiAgbGV0IHBpY2tlZCA9IGZhbHNlOwogIGZvciAoY29u'
      'c3QgZCBvZiBkb2NzKCkpIHsKICAgIGNvbnN0IGNhbmRzID0gQXJyYXkuZnJvbShkLnF1ZXJ5U2VsZWN0b3JBbGwoJ2J1dHRv'
      'biwgZGl2LCBzcGFuLCBhLCBwLCBsaSwgbGFiZWwnKSkuZmlsdGVyKHZpc2libGUpOwogICAgY29uc3QgbWF0Y2hlcyA9IGNh'
      'bmRzLmZpbHRlcihlbCA9PiB7CiAgICAgIGNvbnN0IHQgPSBub3JtKGVsKTsKICAgICAgcmV0dXJuIHQgPT09IHRhcmdldCB8'
      'fCB0LnN0YXJ0c1dpdGgodGFyZ2V0ICsgJyAnKSB8fCB0LmVuZHNXaXRoKCcgJyArIHRhcmdldCkgfHwgdC5pbmNsdWRlcygn'
      'U0VMRUNUICcgKyB0YXJnZXQpOwogICAgfSk7CiAgICBpZiAobWF0Y2hlcy5sZW5ndGggPiAwKSB7CiAgICAgIG1hdGNoZXMu'
      'c29ydCgoYSwgYikgPT4gKGEuZ2V0Qm91bmRpbmdDbGllbnRSZWN0KCkud2lkdGggKiBhLmdldEJvdW5kaW5nQ2xpZW50UmVj'
      'dCgpLmhlaWdodCkgLSAoYi5nZXRCb3VuZGluZ0NsaWVudFJlY3QoKS53aWR0aCAqIGIuZ2V0Qm91bmRpbmdDbGllbnRSZWN0'
      'KCkuaGVpZ2h0KSk7CiAgICAgIGlmICh0YXAobWF0Y2hlc1swXSkpIHsKICAgICAgICBwaWNrZWQgPSB0cnVlOwogICAgICAg'
      'IHBpY2tlZERvYyA9IGQ7CiAgICAgICAgYnJlYWs7CiAgICAgIH0KICAgIH0KICB9CiAgaWYgKCFwaWNrZWQpIHJldHVybiAn'
      'Tk9fTUFUQ0gnOwogIGF3YWl0IHdhaXQoMTIwKTsKCiAgY29uc3Qgc2NhbkRvY3MgPSBwaWNrZWREb2MgPyBbcGlja2VkRG9j'
      'LCAuLi5kb2NzKCkuZmlsdGVyKHggPT4geCAhPT0gcGlja2VkRG9jKV0gOiBkb2NzKCk7CiAgZm9yIChjb25zdCBkIG9mIHNj'
      'YW5Eb2NzKSB7CiAgICBjb25zdCB2aXNJbnB1dHMgPSBBcnJheS5mcm9tKGQucXVlcnlTZWxlY3RvckFsbCgnaW5wdXQnKSku'
      'ZmlsdGVyKGlucCA9PgogICAgICB2aXNpYmxlKGlucCkgJiYgKGlucC50eXBlID09PSAnbnVtYmVyJyB8fCBpbnAudHlwZSA9'
      'PT0gJ3RleHQnIHx8IGlucC5pbnB1dE1vZGUgPT09ICdudW1lcmljJyB8fCBpbnAucGF0dGVybiA9PT0gJ1swLTldKicpCiAg'
      'ICApOwogICAgaWYgKHZpc0lucHV0cy5sZW5ndGggPj0gMSkgewogICAgICBzZXRJbnB1dFZhbCh2aXNJbnB1dHNbMF0sIGFt'
      'dFN0cik7CiAgICB9CiAgICBmb3IgKGxldCBpID0gMTsgaSA8IHZpc0lucHV0cy5sZW5ndGg7IGkrKykgewogICAgICBzZXRJ'
      'bnB1dFZhbCh2aXNJbnB1dHNbaV0sICcxJyk7CiAgICB9CgogICAgY29uc3QgbW9kYWxFbHMgPSBBcnJheS5mcm9tKGQucXVl'
      'cnlTZWxlY3RvckFsbCgnYnV0dG9uLCBkaXYsIHNwYW4sIGEnKSkuZmlsdGVyKHZpc2libGUpOwogICAgY29uc3QgYW10QnRu'
      'ID0gbW9kYWxFbHMuZmluZChlbCA9PiBub3JtKGVsKS5yZXBsYWNlKC9eW+KCuVJTLlxzXSsvLCAnJykgPT09IGFtdFN0cik7'
      'CiAgICBpZiAoYW10QnRuKSB0YXAoYW10QnRuKTsKCiAgICBjb25zdCB4MUJ0biA9IG1vZGFsRWxzLmZpbmQoZWwgPT4gewog'
      'ICAgICBjb25zdCB0ID0gbm9ybShlbCk7CiAgICAgIHJldHVybiB0ID09PSAnWDEnIHx8IHQgPT09ICcxWCc7CiAgICB9KTsK'
      'ICAgIGlmICh4MUJ0bikgdGFwKHgxQnRuKTsKICB9CiAgYXdhaXQgd2FpdCgxMDApOwoKICBmb3IgKGNvbnN0IGQgb2Ygc2Nh'
      'bkRvY3MpIHsKICAgIGNvbnN0IGJ0bnMgPSBBcnJheS5mcm9tKGQucXVlcnlTZWxlY3RvckFsbCgnYnV0dG9uLCBkaXYsIHNw'
      'YW4sIGEnKSkuZmlsdGVyKHZpc2libGUpOwogICAgY29uc3Qgc3VibWl0QnRuID0gYnRucy5maW5kKGVsID0+IHsKICAgICAg'
      'Y29uc3QgdCA9IG5vcm0oZWwpOwogICAgICBjb25zdCByID0gZWwuZ2V0Qm91bmRpbmdDbGllbnRSZWN0KCk7CiAgICAgIHJl'
      'dHVybiAoci53aWR0aCAqIHIuaGVpZ2h0KSA8IDUwMDAwICYmICgKICAgICAgICB0LnN0YXJ0c1dpdGgoJ1RPVEFMIEFNT1VO'
      'VCcpIHx8IHQuaW5jbHVkZXMoJ0NPTkZJUk0nKSB8fCB0LmluY2x1ZGVzKCdQTEFDRSBCRVQnKSB8fAogICAgICAgIHQuaW5j'
      'bHVkZXMoJ1NVQk1JVCcpIHx8IHQgPT09ICdCRVQnIHx8IHQgPT09ICdCRVQgTk9XJyB8fCB0LmluY2x1ZGVzKCdCVVknKQog'
      'ICAgICApOwogICAgfSk7CiAgICBpZiAoc3VibWl0QnRuICYmIHRhcChzdWJtaXRCdG4pKSByZXR1cm4gJ0NMSUNLRURfQ09O'
      'RklSTSc7CiAgfQogIHJldHVybiAnQ0xJQ0tFRF9QSUNLJzsKfSkoKTs=';

  ConfigBoxValues _config = const ConfigBoxValues(
    intervalKey: 'wingo30sec',
    baseStake: 100.0,
    multiplier: 1.5,
    maxSteps: 5,
    lockMarketDuringRun: true,
  );

  final TextEditingController _baseBetCtrl = TextEditingController(text: '100');
  final TextEditingController _multCtrl = TextEditingController(text: '1.5');
  final TextEditingController _targetBalCtrl = TextEditingController(text: '30000');
  final TextEditingController _maxLossCtrl = TextEditingController(text: '5');
  final TextEditingController _stopLossCtrl = TextEditingController(text: '5000');

  int _navTab = 0;
  int _durationSec = 30;
  String _strategyMode = 'COLOR';
  bool _showSafety = true;
  bool _webViewOpen = false;
  bool _isRunning = false;

  String _statusBadge = 'OK';
  String _statusLine = 'READY • STANDBY';
  String _liveSignal = 'STANDBY';
  String _periodLabel = '----';
  int _secLeft = 13;
  double _walletBalance = 100.0;
  double _currentBet = 100.0;
  double _totalProfit = 0.0;
  int _wins = 0;
  int _lossStreak = 0;
  int _totalBets = 0;
  double _accuracy = 0.0;
  int _stepIndex = 0;
  int _runtimeSec = 0;

  Timer? _clockTimer;
  Timer? _autoLoopTimer;
  bool _placingRound = false;
  String _lastBetPeriod = '';

  @override
  void initState() {
    super.initState();
    _currentBet = _config.baseStake;
    _webController = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(NavigationDelegate(onPageFinished: (_) => _syncBalanceFromWebView()))
      ..loadRequest(Uri.parse(widget.initialUrl));

    _runner = TkgSettlementRunner(
      webViewController: _webController,
      fetchCurrentRoundId: () => WebViewDomHelper.readRoundId(_webController),
      fetchSettlement: (settledRoundId) async {
        final res = await WebViewDomHelper.readLatestResult(_webController);
        if (res != null && mounted) {
          setState(() {
            _totalProfit += res.pnlDelta;
            if (res.pnlDelta > 0) {
              _wins += 1;
              _lossStreak = 0;
              _stepIndex = 0;
            } else if (res.pnlDelta < 0) {
              _lossStreak += 1;
              _stepIndex = (_stepIndex + 1).clamp(0, (_config.maxSteps - 1).clamp(0, 20));
            }
            if (_totalBets > 0) {
              _accuracy = (_wins / _totalBets) * 100.0;
            }
            _currentBet = _computeBetAmount();
          });
        }
        return res;
      },
      onStatusChange: (statusText, running) {
        if (!mounted) return;
        setState(() {
          if (!statusText.startsWith('DOM:')) {
            _statusLine = statusText;
          }
          _isRunning = running;
        });
      },
    );

    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        if (_isRunning) _runtimeSec += 1;
        if (_runtimeSec % 2 == 0) { _syncBalanceFromWebView(); }
        if (_secLeft <= 1) {
          _secLeft = _durationSec;
        } else {
          _secLeft -= 1;
        }
      });
    });
  }

  double _computeBetAmount() {
    final base = double.tryParse(_baseBetCtrl.text.trim()) ?? _config.baseStake;
    final mult = double.tryParse(_multCtrl.text.trim()) ?? _config.multiplier;
    final maxSteps = int.tryParse(_maxLossCtrl.text.trim()) ?? _config.maxSteps;
    final safeStep = _stepIndex.clamp(0, (maxSteps - 1).clamp(0, 20));
    double amt = base.clamp(1.0, 100000.0);
    for (int i = 0; i < safeStep; i++) {
      amt *= mult.clamp(1.0, 10.0);
    }
    return double.parse(amt.toStringAsFixed(0));
  }

  Future<String> _fetchLiveSignal() async {
    try {
      final client = HttpClient();
      client.connectionTimeout = const Duration(milliseconds: 2500);
      final url = _durationSec == 60
          ? 'https://draw.ar-lottery01.com/WinGo/WinGo_1M/GetHistoryIssuePage.json?pageNo=1&pageSize=10'
          : 'https://draw.ar-lottery01.com/WinGo/WinGo_30S/GetHistoryIssuePage.json?pageNo=1&pageSize=10';
      final req = await client.getUrl(Uri.parse(url));
      final resp = await req.close().timeout(const Duration(milliseconds: 2500));
      if (resp.statusCode == 200) {
        final body = await resp.transform(utf8.decoder).join();
        final decoded = jsonDecode(body);
        final list = decoded['data']?['list'];
        if (list is List && list.isNotEmpty) {
          final first = list.first as Map;
          final issue = '${first['issueNumber'] ?? ''}'.trim();
          if (issue.isNotEmpty && mounted) {
            setState(() => _periodLabel = issue);
          }
          final numVal = int.tryParse('${first['number'] ?? ''}') ?? 0;
          final colorVal = '${first['color'] ?? ''}'.toLowerCase();
          final m = _strategyMode.toUpperCase();
          if (m == 'BIG/SMALL') return numVal >= 5 ? 'SMALL' : 'BIG';
          if (m == 'COLOR') return colorVal.contains('red') ? 'GREEN' : 'RED';
          return numVal >= 5 ? 'GREEN' : 'RED';
        }
      }
    } catch (_) {}
    final m = _strategyMode.toUpperCase();
    if (m == 'BIG/SMALL') return _stepIndex % 2 == 0 ? 'BIG' : 'SMALL';
    if (m == 'COLOR') return _stepIndex % 2 == 0 ? 'GREEN' : 'RED';
    const pool = ['BIG', 'GREEN', 'SMALL', 'RED'];
    return pool[(_totalBets + _stepIndex + Random().nextInt(2)) % pool.length];
  }

  
  Future<void> _syncBalanceFromWebView() async {
    try {
      const js = r'''(() => {
        const txt = (document.body && document.body.innerText) ? document.body.innerText : '';
        const m = txt.match(/(?:Balance|Wallet|₹|INR)[^\d]{0,16}([\d,]+(?:\.\d{1,2})?)/i);
        return m ? m[1].replace(/,/g, '') : '';
      })();''';
      final raw = await _webController.runJavaScriptReturningResult(js);
      final cleaned = raw.toString().replaceAll('"', '').trim();
      final parsed = double.tryParse(cleaned);
      if (parsed != null && parsed >= 0 && mounted) {
        setState(() => _walletBalance = parsed);
      }
    } catch (_) {}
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

  Future<void> _triggerBetOnce() async {
    if (_placingRound || !_isRunning) return;
    _placingRound = true;
    try {
      final pick = await _fetchLiveSignal();
      final stake = _computeBetAmount();
      final roundKey = '$_periodLabel-$_totalBets-${DateTime.now().millisecondsSinceEpoch ~/ 20000}';
      if (roundKey == _lastBetPeriod) return;
      _lastBetPeriod = roundKey;

      if (mounted) {
        setState(() {
          _liveSignal = pick;
          _currentBet = stake;
          _totalBets += 1;
          _statusLine = 'BETTING $pick ₹${stake.toStringAsFixed(0)}...';
        });
      }

      final domCode = await _executeDirectDomBet(option: pick, amount: stake);
      if (mounted) {
        setState(() {
          _statusBadge = domCode.startsWith('CLICKED') ? 'LIVE' : 'DOM';
          final cleanDom = (domCode.isEmpty || domCode == '{}') ? 'ACTIVE' : domCode;
            _statusLine = '$pick ₹${stake.toStringAsFixed(0)} • $cleanDom';
        });
      }
    } finally {
      _placingRound = false;
    }
  }

  Future<void> _startAutoBot({bool openGame = false}) async {
    final pick = await _fetchLiveSignal();
    final stake = _computeBetAmount();
    if (!mounted) return;
    setState(() {
      _isRunning = true;
      _runtimeSec = 0;
      _liveSignal = pick;
      _currentBet = stake;
      _statusBadge = 'RUN';
      _statusLine = 'STARTING $pick ₹${stake.toStringAsFixed(0)}...';
      if (openGame) _webViewOpen = true;
    });

    await _triggerBetOnce();
    _autoLoopTimer?.cancel();
    _autoLoopTimer = Timer.periodic(const Duration(seconds: 6), (_) {
      if (_isRunning && !_placingRound) {
        _triggerBetOnce();
      }
    });

    final payload = _config.toMap()
      ..['prediction'] = pick
      ..['bet_amount'] = stake
      ..['strategy'] = _strategyMode
      ..['intervalKey'] = _durationSec == 60 ? 'wingo1min' : 'wingo30sec';
    await _runner.startSession(payload);
  }

  Future<void> _stopAutoBot() async {
    _autoLoopTimer?.cancel();
    await _runner.stopSession(reason: 'USER_STOP');
    if (mounted) {
      setState(() {
        _isRunning = false;
        _statusBadge = 'OK';
        _statusLine = 'STANDBY • USER_STOP';
      });
    }
  }

  String _formatRuntime(int sec) {
    final h = (sec ~/ 3600).toString().padLeft(2, '0');
    final m = ((sec % 3600) ~/ 60).toString().padLeft(2, '0');
    final s = (sec % 60).toString().padLeft(2, '0');
    return '$h:$m:$s';
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    _autoLoopTimer?.cancel();
    _baseBetCtrl.dispose();
    _multCtrl.dispose();
    _targetBalCtrl.dispose();
    _maxLossCtrl.dispose();
    _stopLossCtrl.dispose();
    _runner.dispose();
    super.dispose();
  }

  Widget _neonCard({required Widget child, Color border = const Color(0xFF1E3A5F)}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF0A1220),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: border),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF00E5FF).withOpacity((0.05).clamp(0.0, 1.0)),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _neonCtaButton({
    required String label,
    required IconData icon,
    required VoidCallback onPressed,
  }) {
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 18),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFFA8FF1A), Color(0xFF00F0FF)],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF39FF14).withOpacity((0.28).clamp(0.0, 1.0)),
              blurRadius: 16,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: const Color(0xFF051018), size: 20),
            const SizedBox(width: 8),
            Text(
              label,
              style: const TextStyle(
                color: Color(0xFF051018),
                fontSize: 15,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.8,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statBox(String title, String val, Color valColor) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFF080F1B),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFF1A2E47)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(color: Color(0xFF7B93B2), fontSize: 11, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            Text(
              val,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: valColor, fontSize: 17, fontWeight: FontWeight.w800),
            ),
          ],
        ),
      ),
    );
  }

  Widget _fieldBox(String label, TextEditingController ctrl, {String prefix = ''}) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: Color(0xFF8CA4C4),
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: const Color(0xFF060C16),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFF19304C)),
            ),
            child: Row(
              children: [
                if (prefix.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(right: 4),
                    child: Text(
                      prefix,
                      style: const TextStyle(color: Color(0xFF00E5FF), fontWeight: FontWeight.w800),
                    ),
                  ),
                Expanded(
                  child: TextField(
                    controller: ctrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w800),
                    onChanged: (_) => setState(() => _currentBet = _computeBetAmount()),
                    decoration: const InputDecoration(
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: EdgeInsets.symmetric(vertical: 11),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _durationChip(String label, int sec, {bool locked = false}) {
    final active = !locked && _durationSec == sec;
    return Expanded(
      child: GestureDetector(
        onTap: locked
            ? null
            : () => setState(() {
                  _durationSec = sec;
                  _secLeft = sec;
                }),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
          decoration: BoxDecoration(
            color: active
                ? const Color(0xFF8CFF1A).withOpacity((0.14).clamp(0.0, 1.0))
                : const Color(0xFF070E1A),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: active ? const Color(0xFF8CFF1A) : const Color(0xFF192B42),
            ),
          ),
          child: Column(
            children: [
              Text(
                label,
                style: TextStyle(
                  color: locked
                      ? const Color(0xFF566982)
                      : (active ? const Color(0xFF8CFF1A) : Colors.white),
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                locked ? 'LOCKED' : (active ? 'SELECTED' : 'AVAILABLE'),
                style: TextStyle(
                  color: locked
                      ? const Color(0xFF47586E)
                      : (active ? const Color(0xFF8CFF1A) : const Color(0xFF7B93B2)),
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _strategyTab(String label) {
    final selected = _strategyMode == label;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _strategyMode = label),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 11),
          decoration: BoxDecoration(
            color: selected ? const Color(0xFF9EFF1A) : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              color: selected ? const Color(0xFF051018) : const Color(0xFF9BB0CC),
              fontSize: 12,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHomeDashboard() {
    final pct = (_secLeft / max(1, _durationSec)).clamp(0.0, 1.0);
    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 18),
      children: [
        _neonCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'SELECT WINGO DURATION',
                style: TextStyle(color: Color(0xFF8CA4C4), fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 0.7),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  _durationChip('30 sec', 30),
                  const SizedBox(width: 6),
                  _durationChip('1 Min', 60),
                  const SizedBox(width: 6),
                  _durationChip('3 Min', 180, locked: true),
                  const SizedBox(width: 6),
                  _durationChip('5 Min', 300, locked: true),
                ],
              ),
              const SizedBox(height: 8),
              const Text(
                'AUTO-BET LOCKS TO THE SELECTED LIVE GAME',
                style: TextStyle(color: Color(0xFF7B93B2), fontSize: 10, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF101D38), Color(0xFF1B123A), Color(0xFF091628)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFF2B5488)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF081224),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFF00E5FF).withOpacity((0.4).clamp(0.0, 1.0))),
                ),
                child: const Text(
                  'NEURAL ARENA',
                  style: TextStyle(color: Color(0xFF00E5FF), fontSize: 10, fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(height: 36),
              const Text(
                'PREDICTION ENGINE',
                style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900, letterSpacing: 0.6),
              ),
              const SizedBox(height: 4),
              const Text(
                'NEURAL INTELLIGENCE • LIVE',
                style: TextStyle(color: Color(0xFFA7C2E4), fontSize: 11, fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _neonCard(
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Text(
                          'LIVE ROUND',
                          style: TextStyle(color: Color(0xFF8CA4C4), fontSize: 11, fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFF142238),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            _isRunning ? 'ACTIVE' : 'WAITING',
                            style: const TextStyle(color: Color(0xFF9BB0CC), fontSize: 10, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '00:${_secLeft.toString().padLeft(2, '0')}',
                      style: const TextStyle(color: Color(0xFF9EFF1A), fontSize: 32, fontWeight: FontWeight.w900),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'PERIOD • $_periodLabel',
                      style: const TextStyle(color: Color(0xFF7B93B2), fontSize: 11, fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
              SizedBox(
                width: 78,
                height: 78,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 78,
                      height: 78,
                      child: CircularProgressIndicator(
                        value: pct,
                        strokeWidth: 6,
                        backgroundColor: const Color(0xFF13243B),
                        valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF00E5FF)),
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${(pct * 100).round()}%',
                          style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w900),
                        ),
                        const Text(
                          'TIME LEFT',
                          style: TextStyle(color: Color(0xFF7B93B2), fontSize: 8, fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _neonCard(
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'AI SIGNAL',
                      style: TextStyle(color: Color(0xFF8CA4C4), fontSize: 11, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _liveSignal,
                      style: const TextStyle(color: Color(0xFF00E5FF), fontSize: 24, fontWeight: FontWeight.w900),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _statusLine,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Color(0xFF8CA4C4), fontSize: 11, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.auto_awesome, color: Color(0xFF7C4DFF), size: 36),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _neonCtaButton(
          label: _webViewOpen ? 'HIDE GAME VIEW' : 'OPEN GAME >>',
          icon: Icons.play_arrow_rounded,
          onPressed: () => setState(() => _webViewOpen = !_webViewOpen),
        ),
        const SizedBox(height: 12),
        _neonCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: const [
                  Text('QUICK CONFIG', style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w800)),
                  Text('BOT STRATEGY', style: TextStyle(color: Color(0xFF7B93B2), fontSize: 10, fontWeight: FontWeight.w800)),
                ],
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: const Color(0xFF060C16),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFF182A42)),
                ),
                child: Row(
                  children: [
                    _strategyTab('COLOR'),
                    _strategyTab('BIG/SMALL'),
                    _strategyTab('MIXED'),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  _fieldBox('BASE BET', _baseBetCtrl, prefix: '₹'),
                  const SizedBox(width: 10),
                  _fieldBox('MULTIPLIER', _multCtrl, prefix: 'x'),
                ],
              ),
              const SizedBox(height: 10),
              GestureDetector(
                onTap: () => setState(() => _showSafety = !_showSafety),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      _showSafety ? 'HIDE SAFETY SETTINGS' : 'SHOW SAFETY SETTINGS',
                      style: const TextStyle(color: Color(0xFF8CA4C4), fontSize: 11, fontWeight: FontWeight.w800),
                    ),
                    Icon(
                      _showSafety ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                      color: const Color(0xFF8CA4C4),
                    ),
                  ],
                ),
              ),
              if (_showSafety) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    _fieldBox('TARGET BALANCE', _targetBalCtrl, prefix: '₹'),
                    const SizedBox(width: 10),
                    _fieldBox('MAX LOSSES', _maxLossCtrl, prefix: '#'),
                  ],
                ),
                const SizedBox(height: 10),
                _fieldBox('CAPITAL FLOOR / STOP LOSS', _stopLossCtrl, prefix: '₹'),
              ],
              const SizedBox(height: 14),
              _neonCtaButton(
                label: _isRunning ? 'STOP AUTO BOT' : 'START AUTO BOT',
                icon: _isRunning ? Icons.stop_rounded : Icons.bolt_rounded,
                onPressed: () => _isRunning ? _stopAutoBot() : _startAutoBot(openGame: false),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            _statBox('BALANCE', '₹${_walletBalance.toStringAsFixed(0)}', Colors.white),
            const SizedBox(width: 10),
            _statBox('BOT', _isRunning ? 'RUNNING' : 'STANDBY', const Color(0xFF9EFF1A)),
          ],
        ),
        const SizedBox(height: 10),
        _neonCard(
          border: const Color(0xFF64DD17),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Account Balance', style: TextStyle(color: Color(0xFF9BB0CC), fontSize: 12)),
                  const SizedBox(height: 4),
                  Text(
                    '₹${_walletBalance.toStringAsFixed(0)}',
                    style: const TextStyle(color: Color(0xFF9EFF1A), fontSize: 22, fontWeight: FontWeight.w900),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFF142818),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFF64DD17)),
                ),
                child: Text(
                  _statusBadge,
                  style: const TextStyle(color: Color(0xFF9EFF1A), fontSize: 12, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            _statBox('Current Bet', '₹${_currentBet.toStringAsFixed(0)}', const Color(0xFF00E5FF)),
            const SizedBox(width: 10),
            _statBox('Total Profit', '₹${_totalProfit.toStringAsFixed(0)}', const Color(0xFF9EFF1A)),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            _statBox('Wins', '$_wins', Colors.white),
            const SizedBox(width: 10),
            _statBox(
              'Loss Streak',
              '$_lossStreak/${_maxLossCtrl.text.trim().isEmpty ? 5 : _maxLossCtrl.text.trim()}',
              const Color(0xFFFF5252),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            _statBox('Total Bets', '$_totalBets', Colors.white),
            const SizedBox(width: 10),
            _statBox('Accuracy', '${_accuracy.toStringAsFixed(0)}%', const Color(0xFF00E5FF)),
          ],
        ),
        const SizedBox(height: 10),
        _neonCard(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.timer_outlined, color: Color(0xFF9EFF1A), size: 18),
              const SizedBox(width: 8),
              Text(
                'RUNTIME: ${_formatRuntime(_runtimeSec)}',
                style: const TextStyle(
                  color: Color(0xFF9EFF1A),
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.8,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildGameOrAutoTab({required bool autoStart}) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          color: const Color(0xFF08101D),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  '$_liveSignal ₹${_currentBet.toStringAsFixed(0)} • $_statusLine',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Color(0xFF00E5FF), fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF9EFF1A),
                  foregroundColor: const Color(0xFF051018),
                ),
                onPressed: () => _isRunning ? _stopAutoBot() : _startAutoBot(openGame: false),
                child: Text(_isRunning ? 'STOP' : (autoStart ? 'RUN BOT' : 'BET NOW'),
                    style: const TextStyle(fontWeight: FontWeight.w900)),
              ),
            ],
          ),
        ),
        Expanded(child: WebViewWidget(controller: _webController)),
      ],
    );
  }

  Widget _buildStatsOrHistoryTab(bool isHistory) {
    final rows = <String>[
      'Last Round: $_periodLabel • $_liveSignal • ₹${_currentBet.toStringAsFixed(0)}',
      'Status: $_statusLine',
    ];
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        if (isHistory)
          MarkedHistorySection(
            latestStatus: _statusLine,
            period: _periodLabel,
            signal: _liveSignal,
            stake: _currentBet,
            totalBets: _totalBets,
            wins: _wins,
            profit: _totalProfit,
            entries: rows,
          )
        else
          MarkedStatusStatsSection(
            latestStatus: _statusLine,
            period: _periodLabel,
            signal: _liveSignal,
            stake: _currentBet,
            totalBets: _totalBets,
            wins: _wins,
            profit: _totalProfit,
          ),
      ],
    );
  }

  Widget _buildProfileTab() {
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        MarkedProfileConfigSection(
          onConfigChanged: (cfg) {
            setState(() {
              final intervalStr = '${cfg['interval'] ?? 'WinGo 30s'}';
              final nextDur = intervalStr.contains('1m') ? 60 : 30;
              final nextBase = (cfg['baseStake'] as double?) ?? _config.baseStake;
              final nextMult = (cfg['multiplier'] as double?) ?? _config.multiplier;
              final nextSteps = (cfg['maxSteps'] as int?) ?? _config.maxSteps;
              _config = ConfigBoxValues(
                intervalKey: nextDur == 60 ? 'wingo1min' : 'wingo30sec',
                baseStake: nextBase,
                multiplier: nextMult,
                maxSteps: nextSteps,
                lockMarketDuringRun: (cfg['lockMarketDuringRun'] as bool?) ?? true,
              );
              _durationSec = nextDur;
              _baseBetCtrl.text = nextBase.toStringAsFixed(0);
              _multCtrl.text = nextMult.toString();
              _currentBet = _computeBetAmount();
            });
          },
          onOpenPredictionPanel: () async {
            await Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => PredictionPanel(onPredictionComplete: (_) {})),
            );
          },
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final bodies = [
      _buildHomeDashboard(),
      _buildGameOrAutoTab(autoStart: false),
      _buildStatsOrHistoryTab(true),
      _buildStatsOrHistoryTab(false),
      _buildGameOrAutoTab(autoStart: true),
      _buildProfileTab(),
    ];

    return Scaffold(
      backgroundColor: const Color(0xFF050A14),
      appBar: AppBar(
        backgroundColor: const Color(0xFF050A14),
        elevation: 0,
        leading: Container(
          margin: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: const Color(0xFF00E5FF)),
            color: const Color(0xFF0D1B30),
          ),
          child: const Icon(Icons.bolt, color: Color(0xFF9EFF1A), size: 20),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: const [
            Text(
              'TKG // FUTURISTIC BOT V5',
              style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w900, letterSpacing: 0.4),
            ),
            Text(
              'AI PREDICTION PLATFORM',
              style: TextStyle(color: Color(0xFF7B93B2), fontSize: 9, fontWeight: FontWeight.w800, letterSpacing: 0.8),
            ),
          ],
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 12),
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF0C182B),
              border: Border.all(color: const Color(0xFF1C3554)),
            ),
            child: const Icon(Icons.notifications_none, color: Color(0xFF9BB0CC), size: 18),
          ),
        ],
      ),
      body: Stack(
        children: [
          bodies[_navTab],
          if (_webViewOpen && _navTab == 0)
            Positioned.fill(
              child: Container(
                color: const Color(0xFF050A14),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      color: const Color(0xFF0A1424),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              '$_liveSignal ₹${_currentBet.toStringAsFixed(0)} • $_statusLine',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: Color(0xFF9EFF1A), fontSize: 12, fontWeight: FontWeight.w800),
                            ),
                          ),
                          TextButton(
                            onPressed: () => setState(() => _webViewOpen = false),
                            child: const Text('DASHBOARD', style: TextStyle(color: Color(0xFF00E5FF), fontWeight: FontWeight.w800)),
                          ),
                        ],
                      ),
                    ),
                    Expanded(child: WebViewWidget(controller: _webController)),
                  ],
                ),
              ),
            ),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _navTab,
        type: BottomNavigationBarType.fixed,
        backgroundColor: const Color(0xFF060C17),
        selectedItemColor: const Color(0xFF00E5FF),
        unselectedItemColor: const Color(0xFF6F85A3),
        selectedFontSize: 10,
        unselectedFontSize: 10,
        onTap: (idx) => setState(() => _navTab = idx),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home_rounded), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.sports_esports_rounded), label: 'Game'),
          BottomNavigationBarItem(icon: Icon(Icons.receipt_long_rounded), label: 'History'),
          BottomNavigationBarItem(icon: Icon(Icons.show_chart_rounded), label: 'Stats'),
          BottomNavigationBarItem(icon: Icon(Icons.smart_toy_rounded), label: 'Auto'),
          BottomNavigationBarItem(icon: Icon(Icons.person_rounded), label: 'Profile'),
        ],
      ),
    );
  }
}
