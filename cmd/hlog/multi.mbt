///|
fn file_args_end(args : ArrayView[String]) -> Int {
  for i in 0..<args.length() {
    if args[i].has_prefix("--") {
      return i
    }
  }
  args.length()
}

///|
fn read_input(path : String) -> String raise @hloglib.HlogError {
  @fs.read_file_to_string(path) catch {
    _ => raise @hloglib.Invalid("cannot read \{path}")
  }
}

///|
async fn merge_files(
  output : String,
  paths : ArrayView[String],
  options : Options,
) -> Int raise @hloglib.HlogError {
  guard options.align is Some(alignment) else {
    raise @hloglib.Invalid("merge requires --align absolute or relative")
  }
  guard options.unit is Some(unit) else {
    raise @hloglib.Invalid("merge requires a common --unit")
  }
  if paths.length() < 2 {
    raise @hloglib.Invalid("merge requires at least two input logs")
  }
  if @fs.path_exists(output) {
    raise @hloglib.Invalid("merge output already exists")
  }
  let seen : Map[String, String] = Map([])
  let logs : Array[@hloglib.Log] = []
  for path in paths {
    let text = read_input(path)
    if seen.get(text) is Some(prior) {
      raise @hloglib.Invalid("duplicate shard content: \{prior} and \{path}")
    }
    seen[text] = path
    logs.push(
      @hloglib.parse_log(text[:]) catch {
        @hloglib.Invalid(reason) => raise @hloglib.Invalid("\{path}: \{reason}")
        @hloglib.Unsupported(reason) =>
          raise @hloglib.Unsupported("\{path}: \{reason}")
        error => raise error
      },
    )
  }
  let merged = @hloglib.merge_logs(logs, alignment)
  let encoded = merged.encode()
  @asyncfs.write_file(output[:], encoded, create_mode=CreateNew) catch {
    _ => raise @hloglib.Invalid("cannot write merged log")
  }
  println(
    "Merged \{paths.length()} independent shards, \{merged.intervals().length()} intervals (\{unit}).",
  )
  0
}

///|
async fn stability(
  paths : ArrayView[String],
  options : Options,
) -> Int raise @hloglib.HlogError {
  guard options.unit is Some(unit) else {
    raise @hloglib.Invalid("stability requires a common --unit")
  }
  if paths.length() == 0 {
    raise @hloglib.Invalid("stability requires input logs")
  }
  let minimum = options.min_samples.unwrap_or(1L)
  let seen : Map[String, Unit] = Map([])
  let values : Array[Int64] = []
  let runs : Array[String] = []
  for path in paths {
    let resolved = @asyncfs.realpath(path[:]) catch {
      _ => raise @hloglib.Invalid("cannot resolve \{path}")
    }
    if seen.contains(resolved) {
      raise @hloglib.Invalid("duplicate run path: \{path}")
    }
    seen[resolved] = ()
    let input = selected_histogram(path, options)
    let enough = sample_count(input.histogram) >= minimum
    if enough && p99(input.histogram) is Some(value) {
      values.push(value)
    }
    if options.json {
      let source = Json::string(path).stringify()
      let histogram = histogram_json(input.histogram)
      runs.push(
        "{\"path\":\{source},\"summary\":\{histogram},\"eligible\":\{enough},\"validation\":\{stats_json(input.stats)}}",
      )
    } else {
      println(
        "\{path}  samples=\{sample_count(input.histogram)}  P99=\{value_text(p99(input.histogram))}  eligible=\{enough}",
      )
      if options.selected_only {
        explain_validation(path, input.stats)
      }
    }
  }
  let spread = if values.is_empty() {
    None
  } else {
    Some(@hloglib.p99_spread(values))
  }
  let (outcome, reason) = if paths.length() < 3 {
    ("insufficient_data", "fewer_than_three_runs")
  } else if values.length() != paths.length() {
    ("insufficient_data", "run_below_min_samples")
  } else if options.max_spread is Some(limit) && spread is Some(result) {
    match result.spread_pct {
      Some(percent) if percent <= limit => ("pass", "spread_within_threshold")
      _ => ("unstable", "spread_threshold_exceeded")
    }
  } else {
    ("not_evaluated", "no_spread_threshold")
  }
  let failed = outcome == "unstable" || outcome == "insufficient_data"
  let stats = match spread {
    Some(result) =>
      "{\"min_p99\":\{result.minimum},\"median_p99\":\{result.median},\"max_p99\":\{result.maximum},\"spread_pct\":\{json_number(result.spread_pct)}}"
    None => "null"
  }
  if options.json {
    let rows = runs.join(",")
    println(
      "{\"unit\":\"\{unit}\",\"min_samples\":\{minimum},\"min_runs\":3,\"eligible_runs\":\{values.length()},\"max_p99_spread_pct\":\{json_number(options.max_spread)},\"runs\":[\{rows}],\"eligible_run_statistics\":\{stats},\"outcome\":\"\{outcome}\",\"reason\":\"\{reason}\",\"gate_failed\":\{failed}}",
    )
  } else {
    if spread is Some(result) {
      println(
        "Eligible runs: \{values.length()}/\{paths.length()}  P99 min/median/max=\{result.minimum}/\{result.median}/\{result.maximum} \{unit}",
      )
      println("P99 spread: \{json_number(result.spread_pct)}%")
    }
    println("\{outcome}: \{reason}")
  }
  if failed {
    1
  } else {
    0
  }
}
