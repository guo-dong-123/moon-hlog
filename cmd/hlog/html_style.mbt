///|
let html_header : String =
  #|<!doctype html>
  #|<html lang="en">
  #|<head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
  #|<meta http-equiv="Content-Security-Policy" content="default-src 'none'; style-src 'unsafe-inline'; script-src 'unsafe-inline'">
  #|<title>MoonHlog performance report</title>
  #|<style>
  #|:root {color:#192c3c;background:#f4f6f8;font-family:Inter,-apple-system,BlinkMacSystemFont,"Segoe UI",sans-serif;font-size:14px}
  #|*{box-sizing:border-box} body{margin:0} main{max-width:1240px;margin:auto;padding:38px 32px 24px}
  #|header{margin-bottom:24px} .eyebrow{font-size:11px;letter-spacing:.12em;text-transform:uppercase;font-weight:750;color:#547086}
  #|h1{font-size:34px;line-height:1.1;letter-spacing:-.035em;margin:10px 0 18px} h2{font-size:23px;letter-spacing:-.025em;margin:8px 0}
  #|.files{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:24px}.files div{display:flex;flex-direction:column;gap:5px}
  #|.files span,.policy span,.cards span{font-size:12px;color:#567083;font-weight:550}.files strong{overflow-wrap:anywhere;font-weight:600}
  #|.verdict{border-left:4px solid #75879a;background:#fff;padding:23px 24px;display:grid;grid-template-columns:1fr 1.15fr;gap:26px;border-radius:6px;box-shadow:0 1px 2px #142d4012}
  #|.verdict.regression{border-color:#c43c38}.verdict.insufficient_data{border-color:#b97712}.verdict.pass{border-color:#188366}.verdict.incomparable{border-color:#b97712}
  #|.policy{display:grid;grid-template-columns:repeat(2,1fr);gap:17px}.policy div{display:flex;flex-direction:column;gap:5px}.policy strong{font-size:18px}
  #|.cards{margin:18px 0;display:grid;grid-template-columns:repeat(4,1fr);gap:12px}.cards div{background:#fff;border:1px solid #dce3e8;border-radius:6px;padding:17px 19px;display:flex;flex-direction:column;gap:8px}.cards strong{font-size:27px;letter-spacing:-.04em}.red{color:#bd3936}.amber{color:#a36716}
  #|.validation{display:flex;flex-wrap:wrap;align-items:center;gap:9px 22px;padding:13px 18px;background:#eaf2f7;border-radius:6px;margin-bottom:18px;color:#3d596d}
  #|.analysis{background:#fff;border:1px solid #dce3e8;border-radius:8px;overflow:hidden}.section-head{display:flex;align-items:center;justify-content:space-between;gap:15px;padding:22px 22px 11px}.section-head h2{margin:0 0 6px}.section-head p{margin:0;color:#607181;font-size:13px}
  #|.scope{display:flex;flex-wrap:wrap;gap:8px 20px;padding:12px 4px 0;color:#3d596d;font-size:12px}.filters{display:flex;flex-wrap:wrap;gap:8px;align-items:center}select,input{font:inherit;padding:8px 12px;border:1px solid #b9c7d1;border-radius:5px;background:white;color:inherit}input{max-width:130px} #filter-count{color:#63788a;font-size:12px;padding:0 22px 13px}
  #|.table-wrap{overflow-x:auto}table{width:100%;border-collapse:collapse;min-width:900px}th{font-size:12px;color:#536c7e;text-align:left;font-weight:700;background:#eff3f6;white-space:nowrap}th,td{padding:13px 12px;border-top:1px solid #e1e8ec;vertical-align:middle}td:first-child,th:first-child{padding-left:22px}td:last-child,th:last-child{padding-right:22px}td.tag{font-weight:700;max-width:200px;overflow-wrap:anywhere} tr[hidden]{display:none}.mono{font-family:"IBM Plex Mono",ui-monospace,SFMono-Regular,Menlo,monospace;font-size:12px;overflow-wrap:anywhere}.value{font-weight:600;margin-bottom:7px}
  #|.bar-track{height:6px;background:#edf1f4;border-radius:4px;min-width:70px}.bar{height:6px;border-radius:4px}.bar.baseline{background:#4679a5}.bar.candidate{background:#d76f42}.pill{font-size:11px;font-weight:650;display:inline-block;padding:5px 8px;border-radius:4px;background:#e9eef3;white-space:nowrap}.pill.regression{background:#fce7e6;color:#ad3833}.pill.insufficient_data{background:#fff0d5;color:#925a0f}.pill.pass{background:#ddf1e9;color:#21664e}.reason{color:#697f8d;margin-top:6px}.missing{color:#7d8e98;font-size:11px}.empty{padding:18px 22px;color:#6d8494}footer{font-size:12px;color:#698292;margin-top:22px}
  #|.trend{margin-bottom:18px}.trend-chart[hidden]{display:none}.trend-chart{display:block;width:100%;height:auto;min-height:160px}.trend-controls{display:flex;gap:8px;align-items:center;flex-wrap:wrap}.trend-legend{display:flex;gap:18px;margin:4px 22px 8px;color:#536c7e;font-size:12px}.trend-legend span:before{content:"";display:inline-block;width:14px;height:3px;vertical-align:middle;margin-right:5px;background:#4679a5}.trend-legend span+span:before{background:#d76f42}.trend-details{margin:8px 22px 18px;color:#3d596d}.trend-details table{min-width:360px}.trend-details summary{cursor:pointer}.trend-status{padding:0 22px;color:#607181}
  #|@media(max-width:720px){main{padding:22px 14px}.verdict{grid-template-columns:1fr}.files{grid-template-columns:1fr;gap:12px}.cards{grid-template-columns:repeat(2,1fr)}.section-head{align-items:flex-start;flex-direction:column}h1{font-size:28px}}
  #|@media print{body,main{background:white}.filters{display:none}main{padding:0}.table-wrap{overflow:visible}table{min-width:0}th,td{padding:7px 4px}.cards,.verdict{break-inside:avoid}}
  #|</style></head><body>

///|
let html_footer : String =
  #|<script>
  #|const filter = document.getElementById("outcome-filter");
  #|const rows = Array.from(document.querySelectorAll("#window-rows tr"));
  #|const tagFilter = document.getElementById("tag-filter");
  #|function applyFilters() {
  #|  let visible = 0;
  #|  for (const row of rows) {
  #|    const matchesOutcome = filter.value === "all" || row.dataset.outcome === filter.value;
  #|    const matchesTag = row.cells[0].textContent.toLowerCase().includes(tagFilter.value.trim().toLowerCase());
  #|    row.hidden = !(matchesOutcome && matchesTag);
  #|    if (!row.hidden) visible++;
  #|  }
  #|  document.getElementById("filter-count").textContent = visible + " of " + rows.length + " windows";
  #|}
  #|filter.addEventListener("change", applyFilters);
  #|tagFilter.addEventListener("input", applyFilters);
  #|</script>
  #|
