Future<({String outcome, double pnlDelta})?> extractSettlementFromWebView(
  dynamic webViewController,
  String settledRoundId,
) async {
  const js = r"""
  (function() {
    const row = document.querySelector(".history-row, .record-row, table tbody tr");
    const text = (row ? row.innerText : document.body.innerText || "");
    const upper = text.toUpperCase();
    let outcome = "";
    if (upper.includes("BIG")) outcome = "BIG";
    else if (upper.includes("SMALL")) outcome = "SMALL";
    else if (upper.includes("RED")) outcome = "RED";
    else if (upper.includes("GREEN")) outcome = "GREEN";
    const numMatch = text.match(/([+-]?\d+(?:\.\d+)?)/);
    const pnl = numMatch ? parseFloat(numMatch[1]) : 0.0;
    return JSON.stringify({ outcome, pnlDelta: Number.isNaN(pnl) ? 0.0 : pnl });
  })();
  """;
  final raw = await webViewController.runJavaScriptReturningResult(js);
  final s = raw.toString();
  if (s.contains("BIG")) return (outcome: "BIG", pnlDelta: 0.0);
  if (s.contains("SMALL")) return (outcome: "SMALL", pnlDelta: 0.0);
  return null;
}
