///|
/// Descriptive spread of per-run P99 measurements, equally weighting runs.
/// A positive range with zero median has an undefined percentage.
pub struct P99Spread {
  minimum : Int64
  median : Double
  maximum : Int64
  spread_pct : Double?
}

///|
/// Calculates (maximum - minimum) / median * 100 across independent runs.
/// Empty input and negative latency values are invalid.
pub fn p99_spread(values : Array[Int64]) -> P99Spread raise HlogError {
  if values.is_empty() {
    raise Invalid("P99 spread requires at least one value")
  }
  let ordered = values.copy()
  ordered.sort()
  let minimum = ordered[0]
  let maximum = ordered[ordered.length() - 1]
  if minimum < 0L {
    raise Invalid("P99 values must be nonnegative")
  }
  let middle = ordered.length() / 2
  let median = if ordered.length() % 2 == 0 {
    ordered[middle - 1].to_double() / 2.0 + ordered[middle].to_double() / 2.0
  } else {
    ordered[middle].to_double()
  }
  let spread_pct = if median > 0.0 {
    Some((maximum - minimum).to_double() * 100.0 / median)
  } else if maximum == 0L {
    Some(0.0)
  } else {
    None
  }
  { minimum, median, maximum, spread_pct, }
}
