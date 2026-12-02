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
  static const String _kAfdSessionUrl = 'afd_saved_game_url';
  static String? _cachedSessionUrl;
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

  Future<void> _restoreAndNavigateSession(dynamic ctrl) async {
    try {
      if (ctrl == null) return;
      if (ctrl == null) return;
      if (_cachedSessionUrl != null && _cachedSessionUrl!.startsWith('http')) {
        await ctrl.loadRequest(Uri.parse(_cachedSessionUrl!));
        return;
      }
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_kAfdSessionUrl);
      if (saved != null && saved.startsWith('http')) {
        _cachedSessionUrl = saved;
        await ctrl.loadRequest(Uri.parse(saved));
      }
    } catch (_) {}
  }


  String _buildAutoBetJs(String target, String amt) {
    final tEsc = target.replaceAll("\\", "\\\\").replaceAll("'", "\\'");
    final aEsc = amt.replaceAll("\\", "\\\\").replaceAll("'", "\\'");
    return '''
(function() {
  const target = '$tEsc'.trim().toUpperCase();
  const amt = '$aEsc'.trim();
  function fireClick(el) {
    if (!el) return false;
    try { el.scrollIntoView({block: 'center', inline: 'center'}); } catch(e) {}
    const rect = el.getBoundingClientRect();
    const cx = rect.left + rect.width / 2;
    const cy = rect.top + rect.height / 2;
    for (const type of ['pointerdown', 'mousedown', 'mouseup', 'click']) {
      el.dispatchEvent(new MouseEvent(type, {
        bubbles: true, cancelable: true, view: window, clientX: cx, clientY: cy
      }));
    }
    try { el.click(); } catch(e) {}
    return true;
  }
  function scanDoc(doc) {
    if (!doc) return false;
    let clicked = false;
    const nodes = Array.from(doc.querySelectorAll('button, div, span, p, a, li, td, label, input'));
    for (const el of nodes) {
      const txt = (el.innerText || el.textContent || el.value || '').trim().toUpperCase();
      if (!txt) continue;
      const matchesTarget =
        (target === 'BIG' && (txt === 'BIG' || txt.startsWith('BIG '))) ||
        (target === 'SMALL' && (txt === 'SMALL' || txt.startsWith('SMALL '))) ||
        (target === 'RED' && (txt === 'RED' || txt.startsWith('RED '))) ||
        (target === 'GREEN' && (txt === 'GREEN' || txt.startsWith('GREEN '))) ||
        (target === 'VIOLET' && (txt === 'VIOLET' || txt.startsWith('VIOLET ')));
      if (matchesTarget && el.offsetParent !== null) {
        if (fireClick(el)) clicked = true;
      }
    }
    if (amt) {
      for (const inp of doc.querySelectorAll('input')) {
        if (inp.type === 'number' || inp.type === 'text' || inp.inputMode === 'numeric') {
          const nativeSetter = Object.getOwnPropertyDescriptor(window.HTMLInputElement.prototype, 'value')?.set;
          if (nativeSetter) nativeSetter.call(inp, amt); else inp.value = amt;
          inp.dispatchEvent(new Event('input', {bubbles: true}));
          inp.dispatchEvent(new Event('change', {bubbles: true}));
        }
      }
      for (const el of nodes) {
        const txt = (el.innerText || el.textContent || '').trim();
        if (txt === amt && el.offsetParent !== null) {
          fireClick(el);
        }
      }
    }
    for (const el of nodes) {
      const txt = (el.innerText || el.textContent || '').trim().toUpperCase();
      if ((txt.includes('CONFIRM') || txt.includes('BET NOW') || txt.includes('PLACE BET') || txt === 'OK') && el.offsetParent !== null) {
        fireClick(el);
      }
    }
    for (const ifr of doc.querySelectorAll('iframe')) {
      try { if (scanDoc(ifr.contentDocument)) clicked = true; } catch(e) {}
    }
    return clicked;
  }
  return scanDoc(document);
})();
''';
  }

  Future<void> _triggerAutoBetNow(dynamic ctrl, String target, String amt) async {
    if (ctrl == null) return;
    try {
      await ctrl.runJavaScript(_buildAutoBetJs(target, amt));
    } catch (_) {}
  }

  Future<void> _persistSessionUrl(String url) async {
    if (!url.startsWith('http')) return;
    _cachedSessionUrl = (_cachedSessionUrl ?? url).isNotEmpty ? url : _cachedSessionUrl;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kAfdSessionUrl, url);
    } catch (_) {}
  }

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

    if (newPeriodDetected || newCycleFromTimer) {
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

      await _clickBetOnPage(prediction: _currentPick, amount: _currentAmount);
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

  Future<void> _clickBetOnPage({required String prediction, required double amount}) async {
    final target = prediction.trim().toUpperCase();
    final amtStr = amount.round().toString();
    final tJson = jsonEncode(target);
    final aJson = jsonEncode(amtStr);
    final js = '''
    (() => {
      const target = $tJson;
      const amtStr = $aJson;
      const visible = (el) => {
      if (!el) return false;
      const r = el.getBoundingClientRect();
      const s = window.getComputedStyle(el);
      return r.width > 0 && r.height > 0 && s.display !== 'none' && s.visibility !== 'hidden' && !el.disabled;
      };
      const tap = (el) => {
      if (!el) return false;
      try { el.scrollIntoView({ behavior: 'instant', block: 'center', inline: 'center' }); } catch (_) {}
      const r = el.getBoundingClientRect();
      const cx = r.left + r.width / 2;
      const cy = r.top + r.height / 2;
      for (const type of ['pointerdown', 'mousedown', 'mouseup', 'click']) {
        el.dispatchEvent(new MouseEvent(type, {
        bubbles: true, cancelable: true, view: window, clientX: cx, clientY: cy
        }));
      }
      try { el.click(); } catch (_) {}
      return true;
      };
      const runDoc = (doc) => {
      if (!doc) return false;
      let hit = false;
      const allEls = Array.from(doc.querySelectorAll('button, div, span, a, p, li, td, label')).filter(visible);
      const pick = allEls.find(el => {
        const t = (el.innerText || el.textContent || '').trim().toUpperCase();
        return t === target || t.startsWith(target + ' ') || t.includes('SELECT ' + target);
      });
      if (pick && tap(pick)) hit = true;
      for (const inp of doc.querySelectorAll('input')) {
        if (inp.type === 'number' || inp.type === 'text' || inp.inputMode === 'numeric') {
        const setter = Object.getOwnPropertyDescriptor(window.HTMLInputElement.prototype, 'value')?.set;
        if (setter) setter.call(inp, amtStr); else inp.value = amtStr;
        inp.dispatchEvent(new Event('input', { bubbles: true }));
        inp.dispatchEvent(new Event('change', { bubbles: true }));
        }
      }
      setTimeout(() => {
        const modalEls = Array.from(doc.querySelectorAll('button, div, span, a')).filter(visible);
        const amtBtn = modalEls.find(el => {
        const t = (el.innerText || el.textContent || '').trim().replace(/^[₹\s]+/, '');
        return t === amtStr;
        });
        if (amtBtn) tap(amtBtn);
        const submitBtn = modalEls.find(el => {
        const t = (el.innerText || el.textContent || '').trim().toUpperCase();
        return t.startsWith('TOTAL AMOUNT') || t.includes('CONFIRM') || t.includes('PLACE BET') || t.includes('SUBMIT') || t === 'BET' || t === 'BET NOW';
        });
        if (submitBtn) tap(submitBtn);
      }, 450);
      for (const ifr of doc.querySelectorAll('iframe')) {
        try { if (runDoc(ifr.contentDocument)) hit = true; } catch (_) {}
      }
      return hit;
      };
      return runDoc(document) ? 'CLICKED' : 'NO_MATCH';
    })();
    ''';
    try {
    await _controller.runJavaScriptReturningResult(js);
    } catch (_) {}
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
