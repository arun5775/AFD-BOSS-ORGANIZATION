import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../services/bot_service.dart';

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
  final Future?> Function()? onRoundBetTriggered;
  final VoidCallback? onAutoBetStopped;

  @override
  State<WebViewScreen> createState() => _WebViewScreenState();
}

class _WebViewScreenState extends State<WebViewScreen> {
  late final WebViewController _controller;
  static const String defaultGameUrl = 'https://9k545.com/login';
  static const String _lastUrlKey = 'afd_last_game_url';

  Timer? _roundTimer;
  bool _loopRunning = false;
  int _roundLeft = 30;
  int _roundDuration = 30;
  String _currentPick = 'GREEN';
  double _currentAmount = 100;
  bool _placingNow = false;

  @override
  void initState() {
    super.initState();
    _roundDuration = ((widget.autoTriggerPayload?['duration'] ?? '30 sec').toString().contains('1 Min')) ? 60 : 30;
    _roundLeft = _roundDuration;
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
            if (widget.autoTriggerPayload != null && !_loopRunning) {
              _startRoundLoop();
            }
          },
        ),
      );

    _loadInitialPage();
  }

  @override
  void dispose() {
    _roundTimer?.cancel();
    super.dispose();
  }

  void _startRoundLoop() {
    _roundTimer?.cancel();
    setState(() {
      _loopRunning = true;
      _roundLeft = _roundDuration;
    });

    _triggerRoundBet();

    _roundTimer = Timer.periodic(const Duration(seconds: 1), (_) async {
      if (!mounted || !_loopRunning) return;
      if (_roundLeft > 1) {
        setState(() => _roundLeft--);
      } else {
        setState(() => _roundLeft = _roundDuration);
        await _triggerRoundBet();
      }
    });
  }

  void _stopRoundLoop() {
    _roundTimer?.cancel();
    if (mounted) {
      setState(() => _loopRunning = false);
    }
    widget.onAutoBetStopped?.call();
  }

  Future<void> _triggerRoundBet() async {
    if (_placingNow) return;
    _placingNow = true;
    try {
      await _syncBalanceFromPage();
      Map<String, dynamic>? nextPlan;
      if (widget.onRoundBetTriggered != null) {
        nextPlan = await widget.onRoundBetTriggered!.call();
      }
      if (nextPlan != null) {
        if (nextPlan['stop'] == true) {
          _stopRoundLoop();
          return;
        }
        _currentPick = (nextPlan['prediction'] ?? _currentPick).toString().toUpperCase();
        _currentAmount = double.tryParse((nextPlan['bet_amount'] ?? _currentAmount).toString()) ?? _currentAmount;
      }

      await _clickBetOnPage(prediction: _currentPick, amount: _currentAmount);
      try {
        await BotService().placeBet({
          'prediction': _currentPick,
          'bet_amount': _currentAmount,
          'round_seconds': _roundDuration,
        });
      } catch (_) {}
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
      final raw = await _controller.runJavaScriptReturningResult('''
        (() => {
          const text = document.body ? document.body.innerText : '';
          const match = text.match(/(?:₹|INR|Balance|Wallet)[^0-9\\n]*([0-9]+(?:,[0-9]{2,3})*(?:\\.[0-9]{1,2})?)/i);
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
    final target = prediction.toUpperCase();
    final amtRounded = amount.round();
    try {
      await _controller.runJavaScriptReturningResult('''
        (() => {
          const visible = (el) => {
            if (!el) return false;
            const r = el.getBoundingClientRect();
            const s = window.getComputedStyle(el);
            return r.width > 0 && r.height > 0 && s.display !== 'none' && s.visibility !== 'hidden';
          };

          const allEls = Array.from(document.querySelectorAll('button, div, span, a')).filter(visible);
          const pick = allEls.find(el => {
            const t = (el.innerText || '').trim().toUpperCase();
            return t === "$target" || t.includes("SELECT " + "$target");
          });
          if (pick) {
            pick.scrollIntoView({ behavior: 'instant', block: 'center' });
            pick.click();
          }

          setTimeout(() => {
            const modalEls = Array.from(document.querySelectorAll('button, div, span, a')).filter(visible);
            const amtBtn = modalEls.find(el => (el.innerText || '').trim() === "$amtRounded");
            if (amtBtn) amtBtn.click();

            const submitBtn = modalEls.find(el => {
              const t = (el.innerText || '').trim().toUpperCase();
              return t.startsWith('TOTAL AMOUNT') || t.includes('CONFIRM') || t.includes('PLACE BET') || t.includes('SUBMIT') || t === 'BET' || t === 'BET NOW';
            });
            if (submitBtn) {
              submitBtn.scrollIntoView({ behavior: 'instant', block: 'end' });
              submitBtn.click();
            }
          }, 400);
          return 'OK';
        })();
      ''');
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF050A12),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0A1320),
        title: Text(_loopRunning ? 'BOSS BOT • ${_currentPick} ₹${_currentAmount.toStringAsFixed(0)} (${_roundLeft}s)' : 'AFD BOSS GAME'),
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
                    backgroundColor: _loopRunning ? const Color(0xFFEF4444) : const Color(0xFFA3E635),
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
                    _loopRunning ? 'STOP AUTO BET (${_roundLeft}s)' : 'AUTO BET',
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
