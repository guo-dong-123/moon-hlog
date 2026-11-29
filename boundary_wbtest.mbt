///|
fn small_histogram(count : Int64, index : Int) -> Histogram raise HlogError {
  let layout = make_layout(1L, 1000L, 3)
  {
    layout,
    buckets: if count == 0L {
      []
    } else {
      [{ index, count, }]
    },
    total: count,
  }
}

///|
fn check_invalid(
  operation : () -> Unit raise HlogError,
  message : String,
) -> Unit raise Error {
  try operation() catch {
    Invalid(reason) => assert_eq(reason, message)
    _ => fail("unexpected error variant")
  } noraise {
    _ => fail("invalid input accepted")
  }
}

///|
test "empty histogram round trip and undefined percentiles" {
  let empty = small_histogram(0L, 0)
  let decoded = decode_histogram(empty.encode()[:])
  assert_eq(decoded.count(), 0L)
  for bp in [0, 5000, 9900, 10000] {
    assert_eq(decoded.percentile(bp), None)
  }
  let full = small_histogram(4L, 100)
  assert_eq(empty.merge(full).count(), 4L)
  assert_eq(full.merge(empty).percentile(10000), Some(100L))
}

///|
test "percentile limits and exact rank at Int64 maximum" {
  let layout = make_layout(1L, 1000L, 3)
  let histogram : Histogram = {
    layout,
    total: 9223372036854775807L,
    buckets: [
      { index: 1, count: 9223372036854775806L, },
      { index: 2, count: 1L, },
    ],
  }
  assert_eq(histogram.percentile(-1), None)
  assert_eq(histogram.percentile(10001), None)
  assert_eq(histogram.percentile(0), Some(1L))
  assert_eq(histogram.percentile(9999), Some(1L))
  assert_eq(histogram.percentile(10000), Some(2L))
  assert_eq(decode_histogram(histogram.encode()[:]).count(), histogram.count())
}

///|
test "merge supports range extension and disjoint bucket ordering" {
  let a = small_histogram(5L, 100)
  let b : Histogram = {
    layout: make_layout(1L, 1000000L, 3),
    buckets: [{ index: 50, count: 3L, }, { index: 200, count: 2L, }],
    total: 5L,
  }
  let merged = a.merge(b)
  assert_eq(merged.count(), 10L)
  assert_eq(merged.percentile(3000), Some(50L))
  assert_eq(merged.percentile(8000), Some(100L))
  assert_eq(merged.percentile(10000), Some(200L))
  assert_eq(b.merge(a).encode(), merged.encode())
}

///|
test "histograms with distinct precision or magnitude cannot merge" {
  let a = small_histogram(1L, 10)
  for layout in [make_layout(1L, 1000L, 2), make_layout(2L, 1000L, 3)] {
    let b : Histogram = {
      layout,
      buckets: [{ index: 10, count: 1L, }],
      total: 1L,
    }
    try a.merge(b) catch {
      Incompatible(_) => ()
      _ => fail("unexpected error variant")
    } noraise {
      _ => fail("incompatible histogram accepted")
    }
  }
}

///|
test "invalid histogram layouts are rejected" {
  for item in [(0L, 1000L, 3), (500L, 999L, 3), (1L, 1000L, -1), (1L, 1000L, 6)] {
    let (lowest, highest, digits) = item
    check_invalid(
      () => ignore(make_layout(lowest, highest, digits)),
      "invalid histogram precision or value range",
    )
  }
}

///|
test "base64 and header length failures are explicit" {
  check_invalid(
    () => ignore(decode_histogram("?")),
    "invalid base64 histogram payload",
  )
  check_invalid(
    () => ignore(decode_histogram("AA==")),
    "truncated outer histogram header",
  )
  let output = @buffer.Buffer()
  output.write_int_be(compressed_cookie)
  output.write_int_be(1)
  let payload = @base64.encode(output.to_bytes()[:])
  check_invalid(
    () => ignore(decode_histogram(payload[:])),
    "compressed histogram length mismatch",
  )
}

///|
test "unsupported histogram encoding is distinguished from invalid syntax" {
  let output = @buffer.Buffer()
  output.write_int_be(0)
  output.write_int_be(0)
  let payload = @base64.encode(output.to_bytes()[:])
  try decode_histogram(payload[:]) catch {
    Unsupported(_) => ()
    _ => fail("unexpected error variant")
  } noraise {
    _ => fail("unknown histogram encoding accepted")
  }
}

///|
test "blank lines and CRLF preserve parser coordinates" {
  let payload = small_histogram(2L, 10).encode()
  let log = parse_log(
    "# comment\r\n\r\nTag=read,1.25,1,10,\{payload}\r\nTag=write,2.25,1,10,\{payload}\r\n"[:],
  )
  let entries = log.intervals()
  assert_eq(entries.length(), 2)
  assert_eq(entries[0].relative_start, 0.0)
  assert_eq(entries[1].relative_start, 1.0)
  assert_eq(log.aggregate(Default::default()).unwrap().count(), 4L)
}

///|
test "malformed row length and negative duration or peak are rejected" {
  check_invalid(
    () => ignore(parse_log("1,2,3")),
    "line 1: expected timestamp, duration, peak, and histogram payload",
  )
  let payload = small_histogram(1L, 10).encode()
  for row in ["1,-1,10,\{payload}", "1,1,-1,\{payload}"] {
    check_invalid(
      () => ignore(parse_log(row[:])),
      "line 1: negative duration or peak",
    )
  }
}

///|
test "headers cannot change the time base after a data row" {
  let payload = small_histogram(1L, 10).encode()
  let parser = LogParser()
  ignore(parser.push("0,1,10,\{payload}"[:]))
  check_invalid(
    () => ignore(parser.push("#[BaseTime: 2 (seconds since epoch)]")),
    "line 2: BaseTime must precede data",
  )
}

///|
test "window selection is inclusive at the start and exclusive at the end" {
  let payload = small_histogram(1L, 10).encode()
  let log = parse_log(
    "#[StartTime: 0 (seconds since epoch)]\n0,1,10,\{payload}\n1,1,10,\{payload}\n2,1,10,\{payload}"[:],
  )
  let selection : Selection = { tag: None, from: Some(1.0), until: Some(2.0), }
  assert_eq(log.aggregate(selection).unwrap().count(), 1L)
  assert_eq(log.windows(selection, 1.0)[0].index, 1L)
}

///|
test "window accumulators must share selection and size" {
  let a = WindowAccumulator(Default::default(), 1.0)
  let b = WindowAccumulator(Default::default(), 2.0)
  try a.compare(b) catch {
    Incompatible(_) => ()
    _ => fail("unexpected error variant")
  } noraise {
    _ => fail("different window sizes accepted")
  }
}

///|
test "invalid merge inputs cannot create an empty aggregate" {
  let empty = parse_log("")
  check_invalid(
    () => ignore(merge_logs([empty], Relative)),
    "merge requires at least two logs",
  )
  check_invalid(
    () => ignore(merge_logs([empty, empty], Absolute)),
    "merge requires nonempty logs",
  )
}

///|
test "odd and single-run P99 spread" {
  let odd = p99_spread([110L, 100L, 120L])
  assert_eq(odd.minimum, 100L)
  assert_eq(odd.median, 110.0)
  assert_eq(odd.maximum, 120L)
  assert_eq(p99_spread([5L]).spread_pct, Some(0.0))
}
