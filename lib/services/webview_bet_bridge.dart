import 'dart:convert';

class WebViewBetBridge {
  String buildBetExecutionJs({
    required String intervalKey,
    required String option,
    required double amount,
    required String roundId,
    required bool lockMarket,
  }) {
    final safeInterval = jsonEncode(intervalKey.trim());
    final safeRound = jsonEncode(roundId.trim());
    final safeOption = jsonEncode(option.trim().toUpperCase());
    final amountNum = amount <= 0 ? 1 : amount.round();
    final safeAmount = jsonEncode(amountNum.toString());
    final lockFlag = lockMarket ? 'true' : 'false';

    return '''
(function() {
  try {
    const lockMarket = $lockFlag;
    const lockedInterval = $safeInterval;
    const expectedRound = $safeRound;
    const targetOptionText = $safeOption;
    const targetAmountStr = $safeAmount;

    if (lockMarket) {
      window.__tkgBotLockedMarket = lockedInterval;
      window.__tkgBotBotMarketLock = true;
      window.__tkgBotMarketGuardInstalled = true;
    }

    const activeTimer = document.querySelector('.timer-card.active') || document.querySelector('.timer-card');
    if (!activeTimer) {
      return 'TKG_BOT_GAME_REJECTED';
    }

    const roundText = (activeTimer.innerText || '').trim();
    if (expectedRound.length > 0 && roundText.length > 0 && !roundText.includes(expectedRound)) {
      return 'TKG_BOT_ROUND_MISMATCH';
    }

    const isVisible = (el) => {
      if (!el) return false;
      const rect = el.getBoundingClientRect();
      const style = window.getComputedStyle(el);
      return rect.width > 4 && rect.height > 4 && style.display !== 'none' && style.visibility !== 'hidden';
    };

    const optionNodes = Array.from(document.querySelectorAll('button, [role="button"], div, span')).filter(isVisible);
    const targetOption = optionNodes.find((el) => {
      const txt = (el.textContent || '').trim().toUpperCase();
      return txt === targetOptionText;
    });

    if (!targetOption) {
      return 'TKG_BOT_BET_OPTION_MISSING';
    }
    targetOption.click();

    const amountInput = document.querySelector('input[type="number"], input[type="tel"], input');
    if (!amountInput || !isVisible(amountInput)) {
      return 'TKG_BOT_AMOUNT_INPUT_MISSING';
    }

    const valueSetter = Object.getOwnPropertyDescriptor(window.HTMLInputElement.prototype, 'value')?.set;
    amountInput.focus();
    if (valueSetter) {
      valueSetter.call(amountInput, targetAmountStr);
    } else {
      amountInput.value = targetAmountStr;
    }
    amountInput.dispatchEvent(new Event('input', { bubbles: true }));
    amountInput.dispatchEvent(new Event('change', { bubbles: true }));

    if (String(amountInput.value).trim() !== targetAmountStr) {
      return 'TKG_BOT_AMOUNT_REJECTED';
    }

    const confirmBtn = Array.from(document.querySelectorAll('button, [role="button"]'))
      .filter(isVisible)
      .find((btn) => {
        const t = (btn.textContent || '').trim().toLowerCase();
        return t === 'confirm' ||
          t === 'place bet' ||
          t === 'submit' ||
          t === 'ok' ||
          t.includes('confirm') ||
          t.includes('place bet');
      });

    if (!confirmBtn) {
      return 'TKG_BOT_CONFIRM_BUTTON_MISSING';
    }
    confirmBtn.click();

    return 'TKG_BOT_ORDER_ACCEPTED';
  } catch (e) {
    return 'TKG_BOT_ORDER_UNVERIFIED';
  }
})();
''';
  }
}
