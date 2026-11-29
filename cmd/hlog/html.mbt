///|
struct ReportRow {
  tag : String?
  start : Double
  end : Double
  baseline : @hloglib.Histogram?
  candidate : @hloglib.Histogram?
  decision : GateDecision
}

///|
fn html_escape(text : String) -> String {
  let result = StringBuilder()
  for character in text {
    match character {
      '&' => result.write_string("&amp;")
      '<' => result.write_string("&lt;")
      '>' => result.write_string("&gt;")
      '"' => result.write_string("&quot;")
      '\'' => result.write_string("&#39;")
      _ => result.write_char(character)
    }
  }
  result.to_string()
}

///|
fn check_report_paths(options : Options) -> Unit raise @hloglib.HlogError {
  if options.html_path is Some(path) && @fs.path_exists(path) {
    raise @hloglib.Invalid("HTML output already exists; choose a new path")
  }
  if options.markdown_path is Some(path) && @fs.path_exists(path) {
    raise @hloglib.Invalid("Markdown output already exists; choose a new path")
  }
  if options.html_path is Some(path) && options.markdown_path == Some(path) {
    raise @hloglib.Invalid("HTML and Markdown outputs must be different paths")
  }
}

///|
fn outcome_title(outcome : String) -> String {
  match outcome {
    "pass" => "Passed"
    "regression" => "Regression detected"
    "insufficient_data" => "Insufficient data"
    "incomparable" => "Incomparable input"
    _ => "Not evaluated"
  }
}

///|
fn value_text(value : Int64?) -> String {
  match value {
    Some(n) => n.to_string()
    None => "—"
  }
}

///|
fn sample_text(value : @hloglib.Histogram?) -> String {
  match value {
    Some(histogram) => histogram.count().to_string()
    None => "—"
  }
}

///|
fn p99_bar(value : Int64?, scale : Double, kind : String) -> String {
  match value {
    None => "<span class=\"missing\">No samples</span>"
    Some(n) => {
      let width = if scale > 0.0 { n.to_double() * 100.0 / scale } else { 0.0 }
      "<div class=\"bar-track\"><div class=\"bar \{kind}\" style=\"width:\{width}%\"></div></div>"
    }
  }
}

///|
// JSON strings preserve exact Int64 values for chart labels and data tables.
fn trend_values(histogram : @hloglib.Histogram?) -> String {
  let values : Array[String] = []
  for bp in [5000, 9500, 9900, 9990] {
    let value = match histogram {
      Some(h) => h.percentile(bp)
      None => None
    }
    values.push(
      match value {
        Some(n) => Json::string(n.to_string()).stringify()
        None => "null"
      },
    )
  }
  "[\{values.join(",")}]"
}

///|
fn render_html_row(row : ReportRow, output : StringBuilder) -> Unit {
  let outcome = row.decision.outcome.label()
  let tag_key = html_escape(
    match row.tag {
      Some(value) => Json::string(value).stringify()
      None => "null"
    },
  )
  let before_values = html_escape(trend_values(row.baseline))
  let after_values = html_escape(trend_values(row.candidate))
  let tag = match row.tag {
    Some(value) => html_escape(value)
    None => "(untagged)"
  }
  let scale = row.decision.baseline_p99
    .unwrap_or(0L)
    .to_double()
    .max(row.decision.candidate_p99.unwrap_or(0L).to_double())
  let change = match row.decision.change {
    Some(percent) => "\{percent}%"
    None => "—"
  }
  let old_value = value_text(row.decision.baseline_p99)
  let new_value = value_text(row.decision.candidate_p99)
  let old_bar = p99_bar(row.decision.baseline_p99, scale, "baseline")
  let new_bar = p99_bar(row.decision.candidate_p99, scale, "candidate")
  let old_count = sample_text(row.baseline)
  let new_count = sample_text(row.candidate)
  output.write_string(
    "<tr data-outcome=\"\{outcome}\" data-tag=\"\{tag_key}\" data-start=\"\{row.start}\" data-end=\"\{row.end}\" data-baseline=\"\{before_values}\" data-candidate=\"\{after_values}\"><td class=\"tag\">\{tag}</td><td class=\"mono\">[\{row.start}, \{row.end})</td><td><div class=\"value mono\">\{old_value}</div>\{old_bar}</td><td><div class=\"value mono\">\{new_value}</div>\{new_bar}</td><td class=\"mono\">\{change}</td><td class=\"mono\">\{old_count} / \{new_count}</td><td><span class=\"pill \{outcome}\">\{outcome_title(outcome)}</span><div class=\"reason mono\">\{html_escape(row.decision.reason)}</div></td></tr>",
  )
}

///|
fn render_report_html(
  options : Options,
  baseline : String,
  candidate : String,
  outcome : String,
  reason : String,
  failed : Bool,
  rows : Array[ReportRow],
  stats : (ReadStats, ReadStats)?,
) -> String {
  let output = StringBuilder()
  output.write_string(html_header)
  let old_name = html_escape(baseline)
  let new_name = html_escape(candidate)
  let unit = match (options.baseline_unit, options.candidate_unit) {
    (Some(a), Some(b)) if a != b => "\{a} / \{b}"
    (Some(a), _) => a
    _ => "Producer units"
  }
  let size = match options.window {
    Some(seconds) => "\{seconds} s"
    None => "—"
  }
  let minimum = match options.min_samples {
    Some(n) => n.to_string()
    None => "Disabled"
  }
  let threshold = match options.max_increase {
    Some(v) => "\{v}%"
    None => "Disabled"
  }
  let selected_tag = html_escape(options.tag.unwrap_or("All tags"))
  let lower = options.from.map(n => n.to_string()).unwrap_or("Unbounded")
  let upper = options.until.map(n => n.to_string()).unwrap_or("Unbounded")
  let mut passed = 0
  let mut regressed = 0
  let mut insufficient = 0
  for row in rows {
    match row.decision.outcome {
      Pass => passed += 1
      Regression => regressed += 1
      InsufficientData => insufficient += 1
      NotEvaluated => ()
    }
  }
  let gate = if failed {
    "Blocked"
  } else if outcome == "pass" {
    "Passed"
  } else {
    "Not blocked"
  }
  output.write_string(
    "<main><header><div class=\"eyebrow\">MOONHLOG / LATENCY REPORT</div><h1>Performance regression report</h1><div class=\"files\"><div><span>Baseline</span><strong>\{old_name}</strong></div><div><span>Candidate</span><strong>\{new_name}</strong></div></div></header><section class=\"verdict \{outcome}\"><div><span class=\"eyebrow\">Gate result · \{gate}</span><h2>\{outcome_title(outcome)}</h2><div class=\"mono reason\">\{html_escape(reason)}</div></div><div class=\"policy\"><div><span>Window</span><strong>\{size}</strong></div><div><span>Minimum samples</span><strong>\{minimum}</strong></div><div><span>P99 threshold</span><strong>\{threshold}</strong></div><div><span>Latency unit</span><strong>\{unit}</strong></div></div></section>",
  )
  output.write_string(
    "<div class=\"scope\"><strong>Selection</strong><span>Tag: \{selected_tag}</span><span>Relative time: \{lower} to \{upper} s</span></div>",
  )
  output.write_string(
    "<section class=\"cards\"><div><span>Windows</span><strong>\{rows.length()}</strong></div><div><span>Passed</span><strong>\{passed}</strong></div><div><span>Regressions</span><strong class=\"red\">\{regressed}</strong></div><div><span>Insufficient data</span><strong class=\"amber\">\{insufficient}</strong></div></section>",
  )
  if stats is Some((old_stats, new_stats)) {
    let validation_mode = if options.selected_only {
      "Selected payloads"
    } else {
      "Strict validation"
    }
    output.write_string(
      "<div class=\"validation\"><strong>\{validation_mode}</strong> <span>Baseline: \{old_stats.checked} checked · \{old_stats.skipped} skipped</span><span>Candidate: \{new_stats.checked} checked · \{new_stats.skipped} skipped</span></div>",
    )
  }
  output.write_string(trend_panel)
  output.write_string(
    "<section class=\"analysis\"><div class=\"section-head\"><div><h2>Window comparison</h2><p>Relative start time in seconds. Bars compare P99 within each row.</p></div><div class=\"filters\"><label for=\"tag-filter\">Tag</label><input id=\"tag-filter\" type=\"search\" placeholder=\"Find tag\"><label for=\"outcome-filter\">Outcome</label><select id=\"outcome-filter\"><option value=\"all\">All windows</option><option value=\"regression\">Regressions</option><option value=\"insufficient_data\">Insufficient data</option><option value=\"pass\">Passed</option><option value=\"not_evaluated\">Not evaluated</option></select></div></div><div id=\"filter-count\" aria-live=\"polite\">\{rows.length()} windows</div><div class=\"table-wrap\"><table><thead><tr><th>Tag</th><th>Window (s)</th><th>Baseline P99</th><th>Candidate P99</th><th>P99 change</th><th>Samples (B / C)</th><th>Outcome</th></tr></thead><tbody id=\"window-rows\">",
  )
  for row in rows {
    render_html_row(row, output)
  }
  output.write_string("</tbody></table></div>")
  if rows.is_empty() {
    output.write_string(
      "<p class=\"empty\">No comparable windows to display.</p>",
    )
  }
  output.write_string(
    "</section><footer>Generated locally by MoonHlog · Histogram bucket counts are merged before percentile calculation.</footer></main>",
  )
  output.write_string(html_footer)
  output.write_string(trend_script)
  output.to_string()
}

///|
async fn write_reports(
  options : Options,
  baseline : String,
  candidate : String,
  outcome : String,
  reason : String,
  failed : Bool,
  rows : Array[ReportRow],
  stats : (ReadStats, ReadStats)?,
) -> Unit raise @hloglib.HlogError {
  if options.html_path is Some(path) {
    let document = render_report_html(
      options, baseline, candidate, outcome, reason, failed, rows, stats,
    )
    @asyncfs.write_file(path[:], document, create_mode=CreateNew) catch {
      _ => raise @hloglib.Invalid("cannot write HTML report")
    }
  }
  if options.markdown_path is Some(path) {
    let document = render_report_markdown(
      options, baseline, candidate, outcome, reason, failed, rows, stats,
    )
    @asyncfs.write_file(path[:], document, create_mode=CreateNew) catch {
      _ => raise @hloglib.Invalid("cannot write Markdown report")
    }
  }
}
