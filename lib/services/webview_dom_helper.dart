import 'dart:convert';
import 'package:webview_flutter/webview_flutter.dart';

class WebViewDomHelper {
  static String _unwrap(String raw) {
    var s = raw.trim();
    if (s.length >= 2 && s.startsWith('"') && s.endsWith('"')) {
      s = s.substring(1, s.length - 1);
    }
    return s.replaceAll('\\"', '"').replaceAll('\\\\', '\\');
  }

  static Future<String?> readRoundId(WebViewController controller) async {
    const js = r'''
    (function() {
      const docs = [document];
      for (const f of Array.from(document.querySelectorAll('iframe'))) {
        try { if (f.contentDocument) docs.push(f.contentDocument); } catch (_) {}
      }
      for (const d of docs) {
        const el = d.querySelector('.issue-number, .period-id, .timer-card.active, .timer-card');
        if (el && (el.innerText || '').trim().length > 0) {
          return (el.innerText || '').trim();
        }
        const bodyText = (d.body && d.body.innerText) ? d.body.innerText : '';
        const lines = bodyText.split(/\r?\n/).map(x => x.trim()).filter(Boolean);
        for (const line of lines) {
          const m = line.match(/\b(202\d{8,16}|\d{10,18})\b/);
          if (m && !/^\d{1,2}:\d{2}$/.test(line)) {
            return m[1];
          }
        }
      }
      return '';
    })();
    ''';
    try {
      final raw = await controller.runJavaScriptReturningResult(js);
      final cleaned = _unwrap(raw.toString()).trim();
      if (cleaned.isEmpty || cleaned.toLowerCase() == 'null') return null;
      return cleaned;
    } catch (_) {
      return null;
    }
  }

  static Future<({String outcome, double pnlDelta})?> readLatestResult(WebViewController controller) async {
    const js = r'''
    (function() {
      const docs = [document];
      for (const f of Array.from(document.querySelectorAll('iframe'))) {
        try { if (f.contentDocument) docs.push(f.contentDocument); } catch (_) {}
      }
      for (const d of docs) {
        const row = d.querySelector('.history-row, .record-row, table tbody tr');
        const text = ((row ? row.innerText : (d.body ? d.body.innerText : '')) || '').toUpperCase();
        let outcome = '';
        if (/\bBIG\b/.test(text)) outcome = 'BIG';
        else if (/\bSMALL\b/.test(text)) outcome = 'SMALL';
        else if (/\bRED\b/.test(text)) outcome = 'RED';
        else if (/\bGREEN\b/.test(text)) outcome = 'GREEN';
        else if (/\bVIOLET\b/.test(text)) outcome = 'VIOLET';
        if (outcome) {
          const m = text.match(/([+-]?\d+(?:\.\d{1,2})?)/);
          const pnlDelta = m ? parseFloat(m[1]) : 0.0;
          return JSON.stringify({ outcome, pnlDelta: Number.isNaN(pnlDelta) ? 0.0 : pnlDelta });
        }
      }
      return '';
    })();
    ''';
    try {
      final raw = await controller.runJavaScriptReturningResult(js);
      final decodedText = _unwrap(raw.toString()).trim();
      if (decodedText.isEmpty) return null;
      final map = jsonDecode(decodedText);
      if (map is Map<String, dynamic>) {
        final outcome = (map['outcome'] ?? '').toString().trim().toUpperCase();
        final pnlRaw = map['pnlDelta'];
        final pnlDelta = pnlRaw is num ? pnlRaw.toDouble() : (double.tryParse(pnlRaw.toString()) ?? 0.0);
        if (outcome.isNotEmpty) {
          return (outcome: outcome, pnlDelta: pnlDelta);
        }
      }
    } catch (_) {}
    return null;
  }
}
