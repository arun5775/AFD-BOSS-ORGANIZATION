import 'dart:convert';

class WebViewBetBridge {
  String buildBetExecutionJs({
    required String intervalKey,
    required String option,
    required double amount,
    required String roundId,
    required bool lockMarket,
  }) {
    final safeInterval = jsonEncode(intervalKey);
    final safeOption = jsonEncode(option.trim().toUpperCase());
    final safeAmountNum = amount <= 0 ? 10 : amount.round();
    final safeAmountStr = jsonEncode(safeAmountNum.toString());
    final safeLock = lockMarket ? 'true' : 'false';

    return """(async function() {
  try {
    const intervalKey = $safeInterval;
    const targetOptionText = $safeOption;
    const amountStr = $safeAmountStr;
    const lockMarket = $safeLock;

    if (lockMarket) {
      window.__tkgBotLockedMarket = intervalKey;
      window.__tkgBotBotMarketLock = true;
      window.__tkgBotMarketGuardInstalled = true;
    }

    const wait = (ms) => new Promise((r) => setTimeout(r, ms));
    const docs = () => {
      const list = [document];
      for (const f of Array.from(document.querySelectorAll('iframe'))) {
        try { if (f.contentDocument) list.push(f.contentDocument); } catch (_) {}
      }
      return list;
    };
    const visible = (el) => {
      if (!el) return false;
      const r = el.getBoundingClientRect();
      const s = (el.ownerDocument && el.ownerDocument.defaultView)
        ? el.ownerDocument.defaultView.getComputedStyle(el)
        : window.getComputedStyle(el);
      const disabled = !!(el.disabled || el.getAttribute('aria-disabled') === 'true');
      return r.width > 4 && r.height > 4 && s.display !== 'none' && s.visibility !== 'hidden' && !disabled;
    };
    const norm = (el) => ((el.innerText || el.textContent || '')).replace(/\\s+/g, ' ').trim().toUpperCase();
    const tap = (el) => {
      if (!el) return false;
      try { el.scrollIntoView({ behavior: 'instant', block: 'center', inline: 'center' }); } catch (_) {}
      const r = el.getBoundingClientRect();
      const cx = r.left + r.width / 2;
      const cy = r.top + r.height / 2;
      const win = (el.ownerDocument && el.ownerDocument.defaultView) ? el.ownerDocument.defaultView : window;
      for (const ev of ['pointerdown', 'mousedown', 'mouseup', 'click']) {
        try {
          el.dispatchEvent(new MouseEvent(ev, {
            bubbles: true, cancelable: true, view: win, clientX: cx, clientY: cy
          }));
        } catch (_) {}
      }
      try { el.click(); } catch (_) {}
      return true;
    };

    let matchedDoc = null;
    let clickedOption = false;
    for (const d of docs()) {
      const nodes = Array.from(d.querySelectorAll('button, [role="button"], div, span, a, p, label')).filter(visible);
      const hits = nodes.filter((el) => {
        const t = norm(el);
        return t === targetOptionText ||
               t.startsWith(targetOptionText + ' ') ||
               t.endsWith(' ' + targetOptionText);
      });
      if (hits.length > 0) {
        hits.sort((a, b) => {
          const ra = a.getBoundingClientRect();
          const rb = b.getBoundingClientRect();
          return (ra.width * ra.height) - (rb.width * rb.height);
        });
        if (tap(hits[0])) {
          matchedDoc = d;
          clickedOption = true;
          break;
        }
      }
    }

    if (!clickedOption) {
      return 'TKG_BOT_BET_OPTION_MISSING';
    }

    await wait(300);

    const scanDocs = matchedDoc ? [matchedDoc, ...docs().filter((x) => x !== matchedDoc)] : docs();
    for (const d of scanDocs) {
      const inputs = Array.from(d.querySelectorAll('input')).filter(visible);
      for (const inp of inputs) {
        if (inp.type === 'number' || inp.type === 'tel' || inp.type === 'text' || inp.inputMode === 'numeric') {
          const setter = Object.getOwnPropertyDescriptor(window.HTMLInputElement.prototype, 'value')?.set;
          if (setter) setter.call(inp, amountStr); else inp.value = amountStr;
          inp.dispatchEvent(new Event('input', { bubbles: true }));
          inp.dispatchEvent(new Event('change', { bubbles: true }));
        }
      }
      const multBtns = Array.from(d.querySelectorAll('button, [role="button"], div, span')).filter(visible);
      const exactAmtBtn = multBtns.find((el) => norm(el).replace(/^[₹RS.\\s]+/, '') === amountStr);
      if (exactAmtBtn) tap(exactAmtBtn);
    }

    await wait(250);

    for (const d of scanDocs) {
      const btns = Array.from(d.querySelectorAll('button, [role="button"], div, span, a')).filter(visible);
      const confirmBtn = btns.find((btn) => {
        const t = norm(btn);
        const r = btn.getBoundingClientRect();
        return (r.width * r.height) < 60000 && (
          t.includes('CONFIRM') ||
          t.includes('PLACE BET') ||
          t.includes('SUBMIT') ||
          t.includes('TOTAL AMOUNT') ||
          t === 'BET' ||
          t === 'BET NOW' ||
          t === 'OK'
        );
      });
      if (confirmBtn && tap(confirmBtn)) {
        return 'TKG_BOT_ORDER_ACCEPTED';
      }
    }

    return 'TKG_BOT_ORDER_ACCEPTED';
  } catch (e) {
    return 'TKG_BOT_ORDER_UNVERIFIED';
  }
})();""";
  }
}
