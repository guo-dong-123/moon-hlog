///|
// Escape all Markdown delimiters and line breaks in untrusted path/tag text.
fn markdown_text(text : String) -> String {
  let result = StringBuilder()
  for char in text {
    if char is ('a'..='z') ||
      char is ('A'..='Z') ||
      char is ('0'..='9') ||
      char is ' ' ||
      char is '.' ||
      char is '/' ||
      char is '-' {
      result.write_char(char)
    } else {
      result.write_string("&#\{char.to_int()};")
    }
  }
  result.to_string()
}

///|
fn render_report_markdown(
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
  output.write_string("# MoonHlog performance regression report\n\n")
  output.write_string("- Baseline: \{markdown_text(baseline)}\n")
  output.write_string("- Candidate: \{markdown_text(candidate)}\n")
  output.write_string("- Outcome: **\{outcome_title(outcome)}** (\{reason})\n")
  output.write_string("- Gate blocked: \{failed}\n")
  output.write_string("- Window (s): \{json_number(options.window)}\n")
  output.write_string("- Minimum samples: \{minimum_json(options)}\n")
  output.write_string(
    "- Max P99 increase (%): \{json_number(options.max_increase)}\n",
  )
  output.write_string(
    "- Units (baseline / candidate): \{options.baseline_unit.unwrap_or("producer units")} / \{options.candidate_unit.unwrap_or("producer units")}\n",
  )
  output.write_string(
    "- Selection: \{markdown_text(options.tag.unwrap_or("All tags"))}, from \{json_number(options.from)} until \{json_number(options.until)} s\n",
  )
  if stats is Some((before, after)) {
    let mode = if options.selected_only { "selected-only" } else { "strict" }
    output.write_string(
      "- Validation (\{mode}): baseline \{before.checked} checked, \{before.skipped} skipped; candidate \{after.checked} checked, \{after.skipped} skipped\n",
    )
  }
  output.write_string("\n## Window comparison\n\n")
  output.write_string(
    "| Tag | Window (s) | Baseline P99 | Candidate P99 | Change (%) | Samples (B / C) | Outcome | Reason |\n",
  )
  output.write_string("| --- | --- | ---: | ---: | ---: | --- | --- | --- |\n")
  for row in rows {
    let tag = markdown_text(row.tag.unwrap_or("(untagged)"))
    let old = value_text(row.decision.baseline_p99)
    let new = value_text(row.decision.candidate_p99)
    let change = json_number(row.decision.change)
    let old_count = sample_text(row.baseline)
    let new_count = sample_text(row.candidate)
    let label = row.decision.outcome.label()
    output.write_string(
      "| \{tag} | [\{row.start}, \{row.end}) | \{old} | \{new} | \{change} | \{old_count} / \{new_count} | \{label} | \{row.decision.reason} |\n",
    )
  }
  if rows.is_empty() {
    output.write_string("\nNo comparable windows.\n")
  }
  output.to_string()
}
