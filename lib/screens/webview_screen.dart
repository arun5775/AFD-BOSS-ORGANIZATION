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
  });

  final String? initialUrl;
  final ValueChanged<double>? onBalanceDetected;
  final Map<String, dynamic>? autoTriggerPayload;

  @override
  State<WebViewScreen> createState() => _WebViewScreenState();
}

class _WebViewScreenState extends State<WebViewScreen> {
  late final WebViewController _controller;
  static const String defaultGameUrl = 'https://9k545.com/login';
  static const String _lastUrlKey = 'afd_last_game_url';

  Timer? _autoLoop;
  bool _loopRunning = false;

  @override
  void initState() {
    super.initState();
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
              _startAutoLoop();
            }
          },
        ),
      );

    _loadInitialPage();
  }

  @override
  void dispose() {
    _autoLoop?.cancel();
    super.dispose();
  }

  void _startAutoLoop() {
    _autoLoop?.cancel();
    setState(() => _loopRunning = true);
    _runSingleBetStep();
    _autoLoop = Timer.periodic(const Duration(seconds: 6), (_) async {
      if (!mounted || !_loopRunning) return;
      await _runSingleBetStep();
    });
  }

  void _stopAutoLoop() {
    _autoLoop?.cancel();
    if (mounted) {
      setState(() => _loopRunning = false);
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

  Future<bool> _runSingleBetStep() async {
    await _syncBalanceFromPage();
    final strategy = (widget.autoTriggerPayload?['strategy'] ?? 'COLOR').toString().toUpperCase();
    final amount = (widget.autoTriggerPayload?['bet_amount'] ?? '100').toString();

    try {
      final raw = await _controller.runJavaScriptReturningResult('''
        (() => {
          const visible = (el) => {
            if (!el) return false;
            const r = el.getBoundingClientRect();
            const s = window.getComputedStyle(el);
            return r.width > 0 && r.height > 0 && s.display !== 'none' && s.visibility !== 'hidden';
          };

          const allEls = Array.from(document.querySelectorAll('button, div, span, a')).filter(visible);
          const targetWord = "$strategy".includes("BIG") ? "BIG" : ("$strategy".includes("SMALL") ? "SMALL" : "GREEN");

          const hasModal = allEls.some(el => {
            const t = (el.innerText || '').toUpperCase();
            return t.includes('SELECT BIG') || t.includes('SELECT SMALL') || t.includes('SELECT GREEN') || t.includes('SELECT RED');
          });

          if (!hasModal) {
            const pick = allEls.find(el => {
              const t = (el.innerText || '').trim().toUpperCase();
              return t === targetWord || t.includes('SELECT ' + targetWord);
            });
            if (pick) {
              pick.scrollIntoView({ behavior: 'instant', block: 'center' });
              pick.click();
            }
          }

          const amtNum = Number("$amount");
          if (!isNaN(amtNum) && amtNum > 0) {
            const amtBtn = allEls.find(el => (el.innerText || '').trim() === String(Math.round(amtNum)));
            if (amtBtn) amtBtn.click();
          }

          setTimeout(() => {
            const btns = Array.from(document.querySelectorAll('button, div, span, a')).filter(el => {
              const r = el.getBoundingClientRect();
              const s = window.getComputedStyle(el);
              return r.width > 40 && r.height >= 28 && s.display !== 'none' && s.visibility !== 'hidden';
            });

            const submitBtn = btns.find(el => {
              const t = (el.innerText || '').trim().toUpperCase();
              return t.startsWith('TOTAL AMOUNT') || t.includes('CONFIRM') || t.includes('PLACE BET') || t.includes('SUBMIT') || t === 'BET' || t === 'BET NOW';
            });

            if (submitBtn) {
              submitBtn.scrollIntoView({ behavior: 'instant', block: 'end' });
              submitBtn.click();
            }
          }, 450);

          return hasModal ? 'MODAL_SUBMIT_' + targetWord : 'OPENED_' + targetWord;
        })();
      ''');
      final res = raw.toString().replaceAll('"', '');
      return res.startsWith('MODAL_SUBMIT_') || res.startsWith('OPENED_');
    } catch (_) {
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF050A12),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0A1320),
        title: const Text('AFD BOSS GAME'),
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
                  onPressed: () async {
                    if (_loopRunning) {
                      _stopAutoLoop();
                      return;
                    }
                    _startAutoLoop();
                    try {
                      await BotService().placeBet({'action': 'auto_bet_start'});
                    } catch (_) {}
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
