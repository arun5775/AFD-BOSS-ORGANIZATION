import 'package:webview_flutter/webview_flutter.dart';

class WebViewDomHelper {
  static Future<String?> readRoundId(WebViewController controller) async {
    const js = r'''
    (function() {
      const el = document.querySelector(".issue-number, .period-id, .timer-card.active, .timer-card");
      return el ? (el.innerText || "").trim() : "";
    })();
    ''';
    final raw = await controller.runJavaScriptReturningResult(js);
    final cleaned = raw.toString().replaceAll('"', '').trim();
    if (cleaned.isEmpty || cleaned == 'null') return null;
    return cleaned;
  }

  static Future<({String outcome, double pnlDelta})?> readLatestResult(WebViewController controller) async {
    const js = r'''
    (function() {
      const row = document.querySelector(".history-row, .record-row, table tbody tr");
      const text = (row ? row.innerText : document.body.innerText || "").toUpperCase();
      let outcome = "";
      if (/\bBIG\b/.test(text)) outcome = "BIG";
      else if (/\bSMALL\b/.test(text)) outcome = "SMALL";
      else if (/\bRED\b/.test(text)) outcome = "RED";
      else if (/\bGREEN\b/.test(text)) outcome = "GREEN";
      else if (/\bVIOLET\b/.test(text)) outcome = "VIOLET";
      const m = text.match(/([+-]?\d+(?:\.\d{1,2})?)/);
      const pnlDelta = m ? parseFloat(m[1]) : 0.0;
      return JSON.stringify({ outcome, pnlDelta: Number.isNaN(pnlDelta) ? 0.0 : pnlDelta });
    })();
    ''';
    final raw = await controller.runJavaScriptReturningResult(js);
    final s = raw.toString().toUpperCase();
    for (final tag in ['BIG', 'SMALL', 'RED', 'GREEN', 'VIOLET']) {
      if (s.contains(tag)) {
        return (outcome: tag, pnlDelta: 0.0);
      }
    }
    return null;
  }
}
