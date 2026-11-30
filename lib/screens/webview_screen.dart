import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../services/bot_service.dart';

class WebViewScreen extends StatefulWidget {
  const WebViewScreen({super.key, this.initialUrl});

  final String? initialUrl;

  @override
  State<WebViewScreen> createState() => _WebViewScreenState();
}

class _WebViewScreenState extends State<WebViewScreen> {
  late final WebViewController _controller;
  late final TextEditingController _urlController;

  @override
  void initState() {
    super.initState();
    _urlController = TextEditingController(
      text: widget.initialUrl ?? 'https://AFD.AFD.online',
    );
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setUserAgent('Mozilla/5.0 (Linux; Android 13; Mobile) AppleWebKit/537.36')
      ..loadRequest(Uri.parse('https://AFD.AFD.online'));
  }

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('AFD BOSS'),
        actions: [
          IconButton(
            icon: const Icon(Icons.share),
            onPressed: () {},
          ),
        ],
      ),
      body: Stack(
        children: [
          WebViewWidget(controller: _controller),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: TextField(
                controller: _urlController,
                decoration: InputDecoration(
                  filled: true,
                  fillColor: const Color(0xFF14141C),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(20),
                    borderSide: BorderSide.none,
                  ),
                  hintText: 'URL',
                  hintStyle: const TextStyle(color: Color(0xFF9E9E9E)),
                ),
                onSubmitted: (value) {
                  final uri = Uri.tryParse(value.trim());
                    if (uri != null && uri.hasScheme) {
                      _controller.loadRequest(uri);
                    } else if (value.trim().isNotEmpty) {
                      _controller.loadRequest(Uri.parse('https://${value.trim()}'));
                    }
                },
              ),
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
                  onPressed: () async {
                    final success = await BotService().placeBet({
                      'url': _urlController.text,
                      'action': 'bet',
                    });
                    if (success && mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('AFD_BET_EXECUTED'),
                          backgroundColor: Color(0xFF00E676),
                        ),
                      );
                    }
                  },
                  child: const Text('BET'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
