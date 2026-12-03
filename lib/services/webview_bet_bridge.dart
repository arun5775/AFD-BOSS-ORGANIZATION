class WebViewBetBridge {
  String buildBetExecutionJs({
    required String intervalKey,
    required String option,
    required double amount,
    required String roundId,
    required bool lockMarket,
  }) {
    final safeOption = option.replaceAll("'", "\\'");
    final safeAmount = amount.toString();
    final safeRound = roundId.replaceAll("'", "\\'");
    final safeInterval = intervalKey.replaceAll("'", "\\'");

    return """(function() {
  try {
    if (\$lockMarket) {
      window.__tkgBotLockedMarket = '\$safeInterval';
      window.__tkgBotBotMarketLock = true;
      window.__tkgBotMarketGuardInstalled = true;
    }

    const activeTimer = document.querySelector('.timer-card.active') || document.querySelector('.timer-card');
    if (!activeTimer) {
      return 'TKG_BOT_GAME_REJECTED';
    }

    const roundText = (activeTimer.innerText || '').trim();
    if ('\$safeRound'.length > 0 && roundText.length > 0 && !roundText.includes('\$safeRound')) {
      return 'TKG_BOT_ROUND_MISMATCH';
    }

    const optionNodes = Array.from(document.querySelectorAll('button, [role="button"], div, span'));
    const targetOption = optionNodes.find((el) => {
      const txt = (el.textContent || '').trim().toUpperCase();
      return txt === '\$safeOption';
    });

    if (!targetOption) {
      return 'TKG_BOT_BET_OPTION_MISSING';
    }
    targetOption.click();

    const amountInput = document.querySelector('input[type="number"], input[type="tel"], input');
    if (!amountInput) {
      return 'TKG_BOT_AMOUNT_INPUT_MISSING';
    }

    amountInput.focus();
    amountInput.value = '\$safeAmount';
    amountInput.dispatchEvent(new Event('input', { bubbles: true }));
    amountInput.dispatchEvent(new Event('change', { bubbles: true }));

    if (String(amountInput.value) !== '\$safeAmount') {
      return 'TKG_BOT_AMOUNT_REJECTED';
    }

    const confirmBtn = Array.from(document.querySelectorAll('button, [role="button"]')).find((btn) => {
      const t = (btn.textContent || '').trim().toLowerCase();
      return t.includes('confirm') || t.includes('bet') || t.includes('submit') || t.includes('ok');
    });

    if (!confirmBtn) {
      return 'TKG_BOT_CONFIRM_BUTTON_MISSING';
    }
    confirmBtn.click();

    return 'TKG_BOT_ORDER_ACCEPTED';
  } catch (e) {
    return 'TKG_BOT_ORDER_UNVERIFIED';
  }
})();""";
  }
}
