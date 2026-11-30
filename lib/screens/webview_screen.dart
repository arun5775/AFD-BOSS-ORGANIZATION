import 'package:flutter/material.dart';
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
  late final TextEditingController _urlController;
  String _statusMsg = 'Connecting to game...';

  static const String defaultGameUrl = 'https://9k545.com/login';

  @override
  void initState() {
    super.initState();
    final startUrl = (widget.initialUrl != null && widget.initialUrl!.isNotEmpty)
        ? widget.initialUrl!
        : defaultGameUrl;

    _urlController = TextEditingController(text: startUrl);
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setUserAgent('Mozilla/5.0 (Linux; Android 13; Mobile) AppleWebKit/537.36')
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (url) async {
            if (!mounted) return;
            setState(() {
              _urlController.text = url;
              _statusMsg = 'Loaded: $url';
            });
            await _syncBalanceFromPage();
            if (widget.autoTriggerPayload != null) {
              await runAutoBetOnPage(widget.autoTriggerPayload!);
            }
          },
        ),
      )
      ..loadRequest(Uri.parse(startUrl));
  }

  Future<void> _syncBalanceFromPage() async {
    try {
      final raw = await _controller.runJavaScriptReturningResult('''
        (() => {
          const text = document.body ? document.body.innerText : '';
          const match = text.match(/(?:₹|INR|Balance|Wallet)[^0-9\\n]*([0-9]+(?:\\.[0-9]{1,2})?)/i);
          return match ? match[1] : '';
        })();
      ''');
      final cleaned = raw.toString().replaceAll('"', '').trim();
      final parsed = double.tryParse(cleaned);
      if (parsed != null && parsed >= 0) {
        widget.onBalanceDetected?.call(parsed);
        if (mounted) {
          setState(() => _statusMsg = 'Synced Balance: ₹$parsed');
        }
      }
    } catch (_) {}
  }

  Future<bool> runAutoBetOnPage(Map<String, dynamic> payload) async {
    await _syncBalanceFromPage();
    final strategy = (payload['strategy'] ?? 'COLOR').toString().toUpperCase();
    try {
      final raw = await _controller.runJavaScriptReturningResult('''
        (() => {
          const labels = Array.from(document.querySelectorAll('button, div, span, a'));
          const targetWord = "$strategy".includes("BIG") ? "BIG" : ("$strategy".includes("SMALL") ? "SMALL" : "GREEN");
          const pick = labels.find(el => (el.innerText || '').trim().toUpperCase() === targetWord);
          if (pick) { pick.click(); return 'CLICKED_' + targetWord; }
          return 'NO_MATCH';
        })();
      ''');
      final res = raw.toString().replaceAll('"', '');
      if (mounted) {
        setState(() => _statusMsg = 'AutoBot JS: $res');
      }
      return res.startsWith('CLICKED_');
    } catch (_) {
      return false;
    }
  }

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF050A12),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0A1320),
        title: const Text('AFD GAME BRIDGE'),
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
      body: Column(
        children: [
          Container(
            width: double.infinity,
            color: const Color(0xFF0D1726),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Text(
              _statusMsg,
              style: const TextStyle(color: Color(0xFFA3E635), fontSize: 11),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Expanded(
            child: Stack(
              children: [
                WebViewWidget(controller: _controller),
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: TextField(
                      controller: _urlController,
                      style: const TextStyle(color: Colors.white, fontSize: 12),
                      decoration: InputDecoration(
                        isDense: true,
                        filled: true,
                        fillColor: const Color(0xFF141E30),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(20),
                          borderSide: BorderSide.none,
                        ),
                        hintText: 'Game URL',
                        hintStyle: const TextStyle(color: Color(0xFF94A3B8)),
                      ),
                      onSubmitted: (value) {
                        final trimmed = value.trim();
                        if (trimmed.isEmpty) return;
                        final uri = Uri.tryParse(trimmed);
                        if (uri != null && uri.hasScheme) {
                          _controller.loadRequest(uri);
                        } else {
                          _controller.loadRequest(Uri.parse('https://$trimmed'));
                        }
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(12),
        color: const Color(0xFF0A0A0F),
        child: SafeArea(
          child: Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFA3E635),
                    foregroundColor: const Color(0xFF061018),
                  ),
                  onPressed: () async {
                    await _syncBalanceFromPage();
                    final jsHit = await runAutoBetOnPage({
                      'url': _urlController.text,
                      'strategy': 'COLOR',
                    });
                    bool apiHit = false;
                    try {
                      apiHit = await BotService().placeBet({
                        'url': _urlController.text,
                        'action': 'bet',
                      });
                    } catch (_) {}
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          jsHit
                              ? 'GAME_UI_BET_CLICKED'
                              : (apiHit ? 'AFD_BET_EXECUTED' : 'BET_SENT_CHECK_GAME_PAGE'),
                        ),
                        backgroundColor: const Color(0xFF00E676),
                      ),
                    );
                  },
                  child: const Text('BET NOW', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
