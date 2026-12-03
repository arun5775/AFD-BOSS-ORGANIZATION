(function() {
  const roundEl = document.querySelector(".issue-number, .period-id, .timer-card.active, .timer-card");
  const amountInput = document.querySelector("input[type=number], input.bet-amount, input[placeholder*=amount i]");
  const confirmBtn = Array.from(document.querySelectorAll("button, .btn, [role=button]")).find(el =>
    /confirm|bet|submit|ok|place/i.test((el.innerText || "").trim())
  );

  return JSON.stringify({
    roundId: roundEl ? (roundEl.innerText || "").trim() : "",
    hasAmountInput: Boolean(amountInput),
    hasConfirmBtn: Boolean(confirmBtn),
    confirmText: confirmBtn ? (confirmBtn.innerText || "").trim() : ""
  });
})();
