import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:webview_flutter/webview_flutter.dart';

class WebViewScreen extends StatefulWidget {
  const WebViewScreen({
    super.key,
    this.initialUrl,
    this.onBalanceDetected,
    this.autoTriggerPayload,
    this.onRoundBetTriggered,
    this.onAutoBetStopped,
  });

  final String? initialUrl;
  final ValueChanged<double>? onBalanceDetected;
  final Map<String, dynamic>? autoTriggerPayload;
  final VoidCallback? onAutoBetStopped;
  final Future<Map<String, dynamic>> Function()? onRoundBetTriggered;

  @override
  State<WebViewScreen> createState() => _WebViewScreenState();
}

class _WebViewScreenState extends State<WebViewScreen> {
  late final WebViewController _controller;
  static const String defaultGameUrl = 'https://9k545.com/login';
  static const String _lastUrlKey = 'afd_last_game_url';

  Timer? _pollTimer;
  bool _loopRunning = false;
  int _roundDuration = 30;
  String _currentPick = 'GREEN';
  double _currentAmount = 100;
  bool _placingNow = false;
  String _lastBetPeriod = '';
  int? _lastSeenSec;
  String _liveStatus = 'WAITING FOR GAME';


  @override
  void initState() {
    super.initState();
    final durText = (widget.autoTriggerPayload?['duration'] ?? '30 sec').toString();
    _roundDuration = durText.contains('1 Min') ? 60 : 30;
    _currentPick = (widget.autoTriggerPayload?['prediction'] ?? 'GREEN').toString().toUpperCase();
    _currentAmount = double.tryParse((widget.autoTriggerPayload?['bet_amount'] ?? 100).toString()) ?? 100;

    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setUserAgent('Mozilla/5.0 (Linux; Android 13; Mobile) AppleWebKit/537.36')
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (url) async {
            if (!mounted) return;
            final prefs = await SharedPreferences.getInstance();
            if (url.startsWith('http') && !url.contains('/login')) {
              await prefs.setString(_lastUrlKey, url);
            }
            await _syncBalanceFromPage();
            if (widget.autoTriggerPayload != null && widget.onRoundBetTriggered != null && !_loopRunning) {
              _startRoundLoop();
            }
          },
        ),
      );

    _loadInitialPage();
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  void _startRoundLoop() {
    _pollTimer?.cancel();
    _lastBetPeriod = '';
    _lastSeenSec = null;
    setState(() {
      _loopRunning = true;
      _liveStatus = 'SCANNING $_roundDuration s GAME...';
    });

    _pollGameAndMaybeBet();

    _pollTimer = Timer.periodic(const Duration(milliseconds: 1500), (_) async {
      if (!mounted || !_loopRunning || _placingNow) return;
      await _pollGameAndMaybeBet();
    });
  }

  void _stopRoundLoop() {
    _pollTimer?.cancel();
    if (mounted) {
      setState(() {
        _loopRunning = false;
        _liveStatus = 'STOPPED';
      });
    }
    widget.onAutoBetStopped?.call();
  }

  Future<Map<String, dynamic>> _readGameStateFromPage() async {
    try {
      final raw = await _controller.runJavaScriptReturningResult(r'''
        (() => {
          const text = document.body ? (document.body.innerText || '') : '';
          const lines = text.split(/\r?\n/).map(s => s.trim()).filter(Boolean);

          let period = '';
          for (let i = 0; i < lines.length; i++) {
            const m = lines[i].match(/\b(202\d{6,14}|\d{9,16})\b/);
            if (m && !/^[0-9]{1,2}:[0-9]{2}$/.test(lines[i])) {
              period = m[1];
              break;
            }
          }

          let secLeft = null;
          const clockMatch = text.match(/\b0?0\s*:\s*([0-5]\d)\b/);
          if (clockMatch) {
            secLeft = parseInt(clockMatch[1], 10);
          } else {
            const digits = lines.filter(l => /^0?[0-5]?\d$/.test(l)).map(Number);
            if (digits.length >= 2) {
              secLeft = digits[digits.length - 1];
            }
          }

          const locked = /00:0[0-5]|locked|closed|settlement|calculating/i.test(text);
          return JSON.stringify({ period, secLeft, locked });
        })();
      ''');

      var str = raw.toString().trim();
      if (str.startsWith('"') && str.endsWith('"')) {
        str = jsonDecode(str).toString();
      }
      if (str.isEmpty) return {};
      final decoded = jsonDecode(str);
      if (decoded is Map) {
        return {
          'period': (decoded['period'] ?? '').toString(),
          'secLeft': decoded['secLeft'] is int
              ? decoded['secLeft']
              : int.tryParse((decoded['secLeft'] ?? '').toString()),
          'locked': decoded['locked'] == true,
        };
      }
      return {};
    } catch (_) {
      return {};
    }
  }

  Future<void> _pollGameAndMaybeBet() async {
    if (!_loopRunning || _placingNow) return;
    final state = await _readGameStateFromPage();
    final period = (state['period'] ?? '').toString();
    final int? secLeft = state['secLeft'] as int?;
    final bool locked = state['locked'] == true;

    if (locked || (secLeft != null && secLeft <= 5)) {
      if (mounted) {
        setState(() => _liveStatus = secLeft != null ? 'LOCKED (${secLeft}s)' : 'ROUND LOCKED');
      }
      if (secLeft != null && secLeft <= 3) {
        _lastSeenSec = secLeft;
      }
      return;
    }

    final bool newPeriodDetected = period.isNotEmpty && period != _lastBetPeriod;
    final bool newCycleFromTimer =
        period.isEmpty && secLeft != null && (_lastSeenSec == null || secLeft > _lastSeenSec!);

    if (secLeft != null) {
      _lastSeenSec = secLeft;
    }

    final bool firstTickAfterStart = _lastBetPeriod.isEmpty && !locked && (secLeft == null || secLeft > 5);
    if (firstTickAfterStart || newPeriodDetected || newCycleFromTimer) {
      final roundKey = period.isNotEmpty
          ? period
          : 'cycle_${DateTime.now().millisecondsSinceEpoch ~/ 25000}';
      if (roundKey == _lastBetPeriod) return;
      _lastBetPeriod = roundKey;
      await _triggerRoundBet(roundLabel: period.isNotEmpty ? period : '${secLeft ?? _roundDuration}s');
    } else if (mounted) {
      setState(() {
        _liveStatus = period.isNotEmpty
            ? 'PERIOD $period • ${secLeft ?? _roundDuration}s'
            : 'WAITING NEXT ROUND (${secLeft ?? _roundDuration}s)';
      });
    }
  }

  Future<void> _triggerRoundBet({String roundLabel = ''}) async {
    if (_placingNow) return;
    _placingNow = true;
    try {
      await _syncBalanceFromPage();
      if (widget.onRoundBetTriggered != null) {
        final nextPlan = await widget.onRoundBetTriggered!.call();
        if (nextPlan['stop'] == true) {
          _stopRoundLoop();
          return;
        }
        if (nextPlan['prediction'] != null) {
          _currentPick = nextPlan['prediction'].toString().toUpperCase();
        }
        if (nextPlan['bet_amount'] != null) {
          _currentAmount = double.tryParse(nextPlan['bet_amount'].toString()) ?? _currentAmount;
        }
      }

      if (mounted) {
        setState(() {
          _liveStatus = 'BET $_currentPick ₹${_currentAmount.toStringAsFixed(0)}${roundLabel.isNotEmpty ? ' • $roundLabel' : ''}';
        });
      }

      final clickRes = await _clickBetOnPage(prediction: _currentPick, amount: _currentAmount);
      if (mounted) {
        setState(() {
          _liveStatus = '$clickRes • $_currentPick ₹${_currentAmount.toStringAsFixed(0)}';
        });
      }
    } finally {
      _placingNow = false;
    }
  }

  Future<void> _loadInitialPage() async {
    final prefs = await SharedPreferences.getInstance();
    final savedUrl = prefs.getString(_lastUrlKey);
    final targetUrl = (widget.initialUrl != null && widget.initialUrl!.isNotEmpty)
        ? ((savedUrl != null && savedUrl.isNotEmpty) ? savedUrl : widget.initialUrl!)
        : (savedUrl ?? defaultGameUrl);
    await _controller.loadRequest(Uri.parse(targetUrl));
  }

  Future<void> _syncBalanceFromPage() async {
    try {
      final raw = await _controller.runJavaScriptReturningResult(r'''
        (() => {
          const text = document.body ? document.body.innerText : '';
          const match = text.match(/(?:₹|INR|Balance|Wallet)[^0-9\n]*([0-9]+(?:,[0-9]{2,3})*(?:\.[0-9]{1,2})?)/i);
          return match ? match[1].replace(/,/g, '') : '';
        })();
      ''');
      final cleaned = raw.toString().replaceAll('"', '').trim();
      final parsed = double.tryParse(cleaned);
      if (parsed != null && parsed >= 0) {
        widget.onBalanceDetected?.call(parsed);
      }
    } catch (_) {}
  }

  Future<String> _clickBetOnPage({required String prediction, required double amount}) async {
    final target = prediction.trim().toUpperCase();
    final amtStr = amount.round().toString();
    final tJson = jsonEncode(target);
    final aJson = jsonEncode(amtStr);
    final rawJs = utf8.decode(base64Decode('Cihhc3luYyAoKSA9PiB7CiAgY29uc3QgdGFyZ2V0ID0gX19UQVJHRVRfSlNPTl9fOwogIGNvbnN0IGFtdFN0ciA9IF9fQU1UX0pTT05fXzsKICBjb25zdCB3YWl0ID0gKG1zKSA9PiBuZXcgUHJvbWlzZShyID0+IHNldFRpbWVvdXQociwgbXMpKTsKICBjb25zdCB2aXNpYmxlID0gKGVsKSA9PiB7CiAgICBpZiAoIWVsKSByZXR1cm4gZmFsc2U7CiAgICBjb25zdCByID0gZWwuZ2V0Qm91bmRpbmdDbGllbnRSZWN0KCk7CiAgICBjb25zdCBzID0gd2luZG93LmdldENvbXB1dGVkU3R5bGUoZWwpOwogICAgY29uc3QgZGlzYWJsZWQgPSAhIShlbC5kaXNhYmxlZCB8fCBlbC5nZXRBdHRyaWJ1dGUoJ2FyaWEtZGlzYWJsZWQnKSA9PT0gJ3RydWUnKTsKICAgIHJldHVybiByLndpZHRoID4gNCAmJiByLmhlaWdodCA+IDQgJiYgcy5kaXNwbGF5ICE9PSAnbm9uZScgJiYgcy52aXNpYmlsaXR5ICE9PSAnaGlkZGVuJyAmJiAhZGlzYWJsZWQ7CiAgfTsKICBjb25zdCB0YXAgPSAoZWwpID0+IHsKICAgIGlmICghZWwpIHJldHVybiBmYWxzZTsKICAgIHRyeSB7IGVsLnNjcm9sbEludG9WaWV3KHsgYmVoYXZpb3I6ICdpbnN0YW50JywgYmxvY2s6ICdjZW50ZXInLCBpbmxpbmU6ICdjZW50ZXInIH0pOyB9IGNhdGNoIChfKSB7fQogICAgY29uc3QgciA9IGVsLmdldEJvdW5kaW5nQ2xpZW50UmVjdCgpOwogICAgY29uc3QgY3ggPSByLmxlZnQgKyByLndpZHRoIC8gMjsKICAgIGNvbnN0IGN5ID0gci50b3AgKyByLmhlaWdodCAvIDI7CiAgICBmb3IgKGNvbnN0IGV2IG9mIFsncG9pbnRlcmRvd24nLCAnbW91c2Vkb3duJywgJ21vdXNldXAnLCAnY2xpY2snXSkgewogICAgICB0cnkgewogICAgICAgIGVsLmRpc3BhdGNoRXZlbnQobmV3IE1vdXNlRXZlbnQoZXYsIHsKICAgICAgICAgIGJ1YmJsZXM6IHRydWUsIGNhbmNlbGFibGU6IHRydWUsIHZpZXc6IHdpbmRvdywgY2xpZW50WDogY3gsIGNsaWVudFk6IGN5CiAgICAgICAgfSkpOwogICAgICB9IGNhdGNoIChfKSB7fQogICAgfQogICAgdHJ5IHsgZWwuY2xpY2soKTsgfSBjYXRjaCAoXykge30KICAgIHJldHVybiB0cnVlOwogIH07CiAgY29uc3QgZG9jcyA9ICgpID0+IHsKICAgIGNvbnN0IGxpc3QgPSBbZG9jdW1lbnRdOwogICAgZm9yIChjb25zdCBmIG9mIEFycmF5LmZyb20oZG9jdW1lbnQucXVlcnlTZWxlY3RvckFsbCgnaWZyYW1lJykpKSB7CiAgICAgIHRyeSB7IGlmIChmLmNvbnRlbnREb2N1bWVudCkgbGlzdC5wdXNoKGYuY29udGVudERvY3VtZW50KTsgfSBjYXRjaCAoXykge30KICAgIH0KICAgIHJldHVybiBsaXN0OwogIH07CiAgY29uc3Qgbm9ybSA9IChlbCkgPT4gKChlbC5pbm5lclRleHQgfHwgZWwudGV4dENvbnRlbnQgfHwgJycpKS5yZXBsYWNlKC9ccysvZywgJyAnKS50cmltKCkudG9VcHBlckNhc2UoKTsKCiAgbGV0IHBpY2tlZERvYyA9IG51bGw7CiAgbGV0IHBpY2tlZCA9IGZhbHNlOwogIGZvciAoY29uc3QgZCBvZiBkb2NzKCkpIHsKICAgIGNvbnN0IGNhbmRzID0gQXJyYXkuZnJvbShkLnF1ZXJ5U2VsZWN0b3JBbGwoJ2J1dHRvbiwgZGl2LCBzcGFuLCBhLCBwLCBsaSwgbGFiZWwnKSkuZmlsdGVyKHZpc2libGUpOwogICAgY29uc3QgbWF0Y2hlcyA9IGNhbmRzLmZpbHRlcihlbCA9PiB7CiAgICAgIGNvbnN0IHQgPSBub3JtKGVsKTsKICAgICAgcmV0dXJuIHQgPT09IHRhcmdldCB8fCB0LnN0YXJ0c1dpdGgodGFyZ2V0ICsgJyAnKSB8fCB0LmVuZHNXaXRoKCcgJyArIHRhcmdldCkgfHwgdC5pbmNsdWRlcygnU0VMRUNUICcgKyB0YXJnZXQpOwogICAgfSk7CiAgICBpZiAobWF0Y2hlcy5sZW5ndGggPiAwKSB7CiAgICAgIG1hdGNoZXMuc29ydCgoYSwgYikgPT4gKGEuZ2V0Qm91bmRpbmdDbGllbnRSZWN0KCkud2lkdGggKiBhLmdldEJvdW5kaW5nQ2xpZW50UmVjdCgpLmhlaWdodCkgLSAoYi5nZXRCb3VuZGluZ0NsaWVudFJlY3QoKS53aWR0aCAqIGIuZ2V0Qm91bmRpbmdDbGllbnRSZWN0KCkuaGVpZ2h0KSk7CiAgICAgIGlmICh0YXAobWF0Y2hlc1swXSkpIHsKICAgICAgICBwaWNrZWQgPSB0cnVlOwogICAgICAgIHBpY2tlZERvYyA9IGQ7CiAgICAgICAgYnJlYWs7CiAgICAgIH0KICAgIH0KICB9CiAgaWYgKCFwaWNrZWQpIHJldHVybiAnTk9fTUFUQ0gnOwoKICBhd2FpdCB3YWl0KDM1MCk7CgogIGNvbnN0IHNjYW5Eb2NzID0gcGlja2VkRG9jID8gW3BpY2tlZERvYywgLi4uZG9jcygpLmZpbHRlcih4ID0+IHggIT09IHBpY2tlZERvYyldIDogZG9jcygpOwogIGZvciAoY29uc3QgZCBvZiBzY2FuRG9jcykgewogICAgZm9yIChjb25zdCBpbnAgb2YgZC5xdWVyeVNlbGVjdG9yQWxsKCdpbnB1dCcpKSB7CiAgICAgIGlmICghdmlzaWJsZShpbnApKSBjb250aW51ZTsKICAgICAgaWYgKGlucC50eXBlID09PSAnbnVtYmVyJyB8fCBpbnAudHlwZSA9PT0gJ3RleHQnIHx8IGlucC5pbnB1dE1vZGUgPT09ICdudW1lcmljJyB8fCBpbnAucGF0dGVybiA9PT0gJ1swLTldKicpIHsKICAgICAgICBjb25zdCBzZXR0ZXIgPSBPYmplY3QuZ2V0T3duUHJvcGVydHlEZXNjcmlwdG9yKHdpbmRvdy5IVE1MSW5wdXRFbGVtZW50LnByb3RvdHlwZSwgJ3ZhbHVlJyk/LnNldDsKICAgICAgICBpZiAoc2V0dGVyKSBzZXR0ZXIuY2FsbChpbnAsIGFtdFN0cik7IGVsc2UgaW5wLnZhbHVlID0gYW10U3RyOwogICAgICAgIGlucC5kaXNwYXRjaEV2ZW50KG5ldyBFdmVudCgnaW5wdXQnLCB7IGJ1YmJsZXM6IHRydWUgfSkpOwogICAgICAgIGlucC5kaXNwYXRjaEV2ZW50KG5ldyBFdmVudCgnY2hhbmdlJywgeyBidWJibGVzOiB0cnVlIH0pKTsKICAgICAgfQogICAgfQogICAgY29uc3QgbW9kYWxFbHMgPSBBcnJheS5mcm9tKGQucXVlcnlTZWxlY3RvckFsbCgnYnV0dG9uLCBkaXYsIHNwYW4sIGEnKSkuZmlsdGVyKHZpc2libGUpOwogICAgY29uc3QgYW10QnRuID0gbW9kYWxFbHMuZmluZChlbCA9PiBub3JtKGVsKS5yZXBsYWNlKC9eW+KCuVJTLlxzXSsvLCAnJykgPT09IGFtdFN0cik7CiAgICBpZiAoYW10QnRuKSB0YXAoYW10QnRuKTsKICB9CgogIGF3YWl0IHdhaXQoMzAwKTsKCiAgZm9yIChjb25zdCBkIG9mIHNjYW5Eb2NzKSB7CiAgICBjb25zdCBidG5zID0gQXJyYXkuZnJvbShkLnF1ZXJ5U2VsZWN0b3JBbGwoJ2J1dHRvbiwgZGl2LCBzcGFuLCBhJykpLmZpbHRlcih2aXNpYmxlKTsKICAgIGNvbnN0IHN1Ym1pdEJ0biA9IGJ0bnMuZmluZChlbCA9PiB7CiAgICAgIGNvbnN0IHQgPSBub3JtKGVsKTsKICAgICAgY29uc3QgciA9IGVsLmdldEJvdW5kaW5nQ2xpZW50UmVjdCgpOwogICAgICByZXR1cm4gKHIud2lkdGggKiByLmhlaWdodCkgPCA1MDAwMCAmJiAoCiAgICAgICAgdC5zdGFydHNXaXRoKCdUT1RBTCBBTU9VTlQnKSB8fCB0LmluY2x1ZGVzKCdDT05GSVJNJykgfHwgdC5pbmNsdWRlcygnUExBQ0UgQkVUJykgfHwKICAgICAgICB0LmluY2x1ZGVzKCdTVUJNSVQnKSB8fCB0ID09PSAnQkVUJyB8fCB0ID09PSAnQkVUIE5PVycgfHwgdC5pbmNsdWRlcygnQlVZJykKICAgICAgKTsKICAgIH0pOwogICAgaWYgKHN1Ym1pdEJ0biAmJiB0YXAoc3VibWl0QnRuKSkgewogICAgICByZXR1cm4gJ0NMSUNLRURfQ09ORklSTSc7CiAgICB9CiAgfQogIHJldHVybiAnQ0xJQ0tFRF9QSUNLJzsKfSkoKTsK'));
    final js = rawJs.replaceAll('__TARGET_JSON__', tJson).replaceAll('__AMT_JSON__', aJson);
    try {
      final rawRes = await _controller.runJavaScriptReturningResult(js);
      final cleaned = rawRes.toString().replaceAll('"', '').trim();
      return cleaned.isEmpty ? 'NO_MATCH' : cleaned;
    } catch (e) {
      return 'JS_ERR';
    }
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF050A12),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0A1320),
        title: Text(
          _loopRunning
              ? 'BOSS BOT • $_currentPick ₹${_currentAmount.toStringAsFixed(0)} • $_liveStatus'
              : 'AFD BOSS GAME',
          style: const TextStyle(fontSize: 14),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.account_balance_wallet),
            onPressed: _syncBalanceFromPage,
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => _controller.reload(),
          ),
        ],
      ),
      body: WebViewWidget(controller: _controller),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(10),
        color: const Color(0xFF0A0A0F),
        child: SafeArea(
          child: Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor:
                        _loopRunning ? const Color(0xFFEF4444) : const Color(0xFFA3E635),
                    foregroundColor: _loopRunning ? Colors.white : const Color(0xFF061018),
                  ),
                  onPressed: () {
                    if (_loopRunning) {
                      _stopRoundLoop();
                    } else {
                      _startRoundLoop();
                    }
                  },
                  child: Text(
                    _loopRunning ? 'STOP AUTO BET' : 'AUTO BET',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
