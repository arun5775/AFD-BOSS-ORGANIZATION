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
            if (widget.autoTriggerPayload != null) {
              await runAutoBetOnPage(widget.autoTriggerPayload!);
            }
          },
        ),
      );

    _loadInitialPage();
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

  Future<bool> runAutoBetOnPage(Map<String, dynamic> payload) async {
    await _syncBalanceFromPage();
    final strategy = (payload['strategy'] ?? 'COLOR').toString().toUpperCase();
    final amount = (payload['bet_amount'] ?? '').toString();

    try {
      final raw = await _controller.runJavaScriptReturningResult('''
        (() => {
          const allEls = Array.from(document.querySelectorAll('button, div, span, a'));
          const targetWord = "$strategy".includes("BIG") ? "BIG" : ("$strategy".includes("SMALL") ? "SMALL" : "GREEN");
          const pick = allEls.find(el => {
            const t = (el.innerText || '').trim().toUpperCase();
            return t === targetWord || t.includes('SELECT ' + targetWord);
          });
          if (pick) { pick.click(); }

          if ("$amount".length > 0) {
            const amtNum = Number("$amount");
            if (!isNaN(amtNum) && amtNum > 0) {
              const amtBtn = allEls.find(el => (el.innerText || '').trim() === String(Math.round(amtNum)));
              if (amtBtn) amtBtn.click();
              const inputs = Array.from(document.querySelectorAll('input[type="number"], input[type="text"]'));
              const amtInput = inputs.find(i => !i.disabled && i.offsetParent !== null);
              if (amtInput) {
                amtInput.value = String(amtNum);
                amtInput.dispatchEvent(new Event('input', { bubbles: true }));
                amtInput.dispatchEvent(new Event('change', { bubbles: true }));
              }
            }
          }

          setTimeout(() => {
            const btns = Array.from(document.querySelectorAll('button, div, span, a'));
            const confirmBtn = btns.find(el => {
              const t = (el.innerText || '').trim().toUpperCase();
              return t.includes('CONFIRM') || t.includes('PLACE BET') || t.includes('SUBMIT') || t === 'BET' || t.includes('AGREE');
            });
            if (confirmBtn) confirmBtn.click();
          }, 350);

          return pick ? 'BET_FLOW_' + targetWord : 'NO_TARGET';
        })();
      ''');
      final res = raw.toString().replaceAll('"', '');
      return res.startsWith('BET_FLOW_');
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
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFA3E635),
              foregroundColor: const Color(0xFF061018),
            ),
            onPressed: () async {
              await _syncBalanceFromPage();
              final jsHit = await runAutoBetOnPage({
                'strategy': widget.autoTriggerPayload?['strategy'] ?? 'COLOR',
                'bet_amount': widget.autoTriggerPayload?['bet_amount'] ?? 100,
              });
              bool apiHit = false;
              try {
                apiHit = await BotService().placeBet({
                  'action': 'bet',
                  'strategy': widget.autoTriggerPayload?['strategy'] ?? 'COLOR',
                });
              } catch (_) {}
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(jsHit || apiHit ? 'AUTO BET TRIGGERED' : 'SENT TO GAME'),
                  backgroundColor: const Color(0xFF00E676),
                ),
              );
            },
            child: const Text('AUTO BET', style: TextStyle(fontWeight: FontWeight.w800)),
          ),
        ),
      ),
    );
  }
}
