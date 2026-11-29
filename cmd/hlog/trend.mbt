///|
let trend_panel : String =
  #|<section class="analysis trend">
  #|<div class="section-head"><div><h2>Latency trends</h2><p>Compare individual percentiles over the selected tag's relative-time windows.</p></div>
  #|<div class="trend-controls"><label for="trend-tag">Tag</label><select id="trend-tag"></select><label for="trend-metric">Percentile</label><select id="trend-metric"><option value="0">P50</option><option value="1">P95</option><option value="2" selected>P99</option><option value="3">P99.9</option></select></div></div>
  #|<div class="trend-legend"><span>Baseline</span><span>Candidate</span></div>
  #|<canvas class="trend-chart" id="trend-chart" width="1120" height="270" aria-label="Latency trends over time"></canvas>
  #|<p class="trend-status" id="trend-status" aria-live="polite"></p>
  #|<details class="trend-details"><summary>Exact trend values</summary><div class="table-wrap"><table><thead><tr><th>Window (s)</th><th>Baseline</th><th>Candidate</th></tr></thead><tbody id="trend-values"></tbody></table></div></details>
  #|</section>

///|
let trend_script : String =
  #|<script>
  #|const trendTag = document.getElementById("trend-tag");
  #|const metric = document.getElementById("trend-metric");
  #|const chart = document.getElementById("trend-chart");
  #|const context = chart.getContext("2d");
  #|const trendRows = Array.from(document.querySelectorAll("#window-rows tr"), row => ({
  #|  tag: row.dataset.tag, start: Number(row.dataset.start), end: Number(row.dataset.end),
  #|  startText: row.dataset.start, endText: row.dataset.end,
  #|  baseline: JSON.parse(row.dataset.baseline), candidate: JSON.parse(row.dataset.candidate)
  #|}));
  #|for (const key of new Set(trendRows.map(row => row.tag))) {
  #|  const option = document.createElement("option");
  #|  option.value = key;
  #|  option.textContent = JSON.parse(key) === null ? "(untagged)" : JSON.parse(key);
  #|  trendTag.append(option);
  #|}
  #|const valuesBody = document.getElementById("trend-values");
  #|const trendStatus = document.getElementById("trend-status");
  #|function drawTrend() {
  #|  const rows = trendRows.filter(row => row.tag === trendTag.value).sort((a, b) => a.start - b.start);
  #|  const index = Number(metric.value);
  #|  const points = rows.map(row => ({...row, before: row.baseline[index], after: row.candidate[index]}));
  #|  valuesBody.replaceChildren();
  #|  // Exact values stay visible even when the chart rounds coordinates.
  #|  const fragment = document.createDocumentFragment();
  #|  for (const row of points) {
  #|    const tr = document.createElement("tr");
  #|    for (const value of ["[" + row.startText + ", " + row.endText + ")", row.before ?? "—", row.after ?? "—"]) {
  #|      const cell = document.createElement("td");
  #|      cell.textContent = value;
  #|      tr.append(cell);
  #|    }
  #|    fragment.append(tr);
  #|  }
  #|  valuesBody.append(fragment);
  #|  context.clearRect(0, 0, chart.width, chart.height);
  #|  if (!points.length) {
  #|    trendStatus.textContent = "No comparable windows.";
  #|    chart.hidden = true;
  #|    return;
  #|  }
  #|  chart.hidden = false;
  #|  const left = 124, right = 1090, top = 16, bottom = 222;
  #|  const first = points[0].start, last = points[points.length - 1].start;
  #|  let maximum = 0;
  #|  for (const row of points) {
  #|    maximum = Math.max(maximum, Number(row.before ?? 0), Number(row.after ?? 0));
  #|  }
  #|  const domain = maximum || 1;
  #|  const span = last - first;
  #|  const x = timestamp => first === last ? (left + right) / 2 :
  #|    left + (Number.isFinite(span) ? (timestamp - first) / span :
  #|      (timestamp / 2 - first / 2) / (last / 2 - first / 2)) * (right - left);
  #|  const y = value => bottom - Number(value) / domain * (bottom - top);
  #|  const format = value => Number(value.toPrecision(4)).toLocaleString("en-US", {maximumFractionDigits: 6});
  #|  context.font = "12px system-ui";
  #|  context.textAlign = "right";
  #|  for (let tick = 0; tick <= 4; tick++) {
  #|    const value = domain * tick / 4, position = y(value);
  #|    context.strokeStyle = "#dce3e8";
  #|    context.lineWidth = 1;
  #|    context.beginPath(); context.moveTo(left, position); context.lineTo(right, position); context.stroke();
  #|    context.fillStyle = "#536c7e"; context.fillText(format(value), left - 10, position + 4);
  #|  }
  #|  for (const [field, color] of [["before", "#4679a5"], ["after", "#d76f42"]]) {
  #|    context.strokeStyle = color; context.fillStyle = color; context.lineWidth = 2.5;
  #|    context.setLineDash(field === "before" ? [5, 3] : []);
  #|    let previous = null;
  #|    for (const row of points) {
  #|      if (row[field] === null) { previous = null; continue; }
  #|      const px = x(row.start), py = y(row[field]);
  #|      if (previous && previous.end === row.start) {
  #|        context.beginPath(); context.moveTo(x(previous.start), y(previous[field])); context.lineTo(px, py); context.stroke();
  #|      }
  #|      context.beginPath(); context.arc(px, py, 3.5, 0, Math.PI * 2); context.fill();
  #|      previous = row;
  #|    }
  #|  }
  #|  context.setLineDash([]);
  #|  context.fillStyle = "#536c7e"; context.textAlign = "center";
  #|  const ticks = first === last ? [first] : [first, first / 2 + last / 2, last];
  #|  for (const timestamp of ticks) context.fillText(format(timestamp) + " s", x(timestamp), 245);
  #|  trendStatus.textContent = points.length + " windows · " + metric.selectedOptions[0].textContent +
  #|    " · Missing and nonadjacent windows break lines. Exact values are available below.";
  #|}
  #|trendTag.addEventListener("change", drawTrend);
  #|metric.addEventListener("change", drawTrend);
  #|drawTrend();
  #|</script></body></html>
