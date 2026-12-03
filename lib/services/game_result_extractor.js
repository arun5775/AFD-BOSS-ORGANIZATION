(function() {
  const latestRow = document.querySelector(".history-row, .record-row, table tbody tr");
  const cells = latestRow ? Array.from(latestRow.querySelectorAll("td, .cell, span")).map(el => (el.innerText || "").trim()) : [];
  const rawText = (latestRow ? latestRow.innerText : document.body.innerText || "").trim();

  let outcome = "";
  if (/\bBIG\b/i.test(rawText)) outcome = "BIG";
  else if (/\bSMALL\b/i.test(rawText)) outcome = "SMALL";
  else if (/\bRED\b/i.test(rawText)) outcome = "RED";
  else if (/\bGREEN\b/i.test(rawText)) outcome = "GREEN";
  else if (/\bVIOLET\b/i.test(rawText)) outcome = "VIOLET";

  const pnlMatch = rawText.match(/([+-]?\d+(?:\.\d{1,2})?)\s*(?:USDT|INR|₹|\$)?/i);
  const pnlDelta = pnlMatch ? parseFloat(pnlMatch[1]) : 0.0;

  return JSON.stringify({
    cells: cells,
    outcome: outcome,
    pnlDelta: Number.isNaN(pnlDelta) ? 0.0 : pnlDelta
  });
})();
