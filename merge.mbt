///|
/// How independent log shards are aligned before their intervals are combined.
pub(all) enum TimeAlignment {
  Absolute
  Relative
} derive(Eq)

///|
pub extend TimeAlignment with Eq::{not_equal, equal}

///|
/// Combines intervals from independent shards with matching producer units.
/// Absolute alignment preserves epoch coordinates. Relative alignment assumes
/// all shards represent the same workload timeline and aligns their starts.
/// The caller must ensure that samples are disjoint. Overlapping intervals
/// from different workers are retained and merged by subsequent queries.
pub fn merge_logs(
  logs : Array[Log],
  alignment : TimeAlignment,
) -> Log raise HlogError {
  if logs.length() < 2 {
    raise Invalid("merge requires at least two logs")
  }
  let mut origin = logs[0].start_time
  for log in logs {
    if log.entries.is_empty() {
      raise Invalid("merge requires nonempty logs")
    }
    origin = origin.min(log.start_time)
  }
  let entries : Array[Interval] = []
  for log in logs {
    for entry in log.entries {
      let relative = match alignment {
        Relative => entry.relative_start
        Absolute =>
          relative_seconds(entry.relative_start, origin, log.start_time)
      }
      let absolute = origin + relative
      if !finite(relative) || !finite(absolute + entry.duration) {
        raise Invalid("merged interval time is out of range")
      }
      entries.push({
        tag: entry.tag,
        relative_start: relative,
        absolute_start: absolute,
        duration: entry.duration,
        histogram: entry.histogram,
        timestamp: relative,
        peak_text: entry.peak_text,
      })
    }
  }
  entries.sort_by((a, b) => {
    let by_time = a.relative_start.compare(b.relative_start)
    if by_time == 0 {
      Option::compare(a.tag, b.tag)
    } else {
      by_time
    }
  })
  { entries, start_time: origin, base_time: origin, }
}
