# MoonHlog performance regression report

- Baseline: tests/fixtures/baseline.hlog
- Candidate: tests/fixtures/candidate.hlog
- Outcome: **Regression detected** (window_regression)
- Gate blocked: true
- Window (s): 1
- Minimum samples: 100
- Max P99 increase (%): 5
- Units (baseline / candidate): ns / ns
- Selection: All tags, from null until null s
- Validation (strict): baseline 3 checked, 0 skipped; candidate 3 checked, 0 skipped

## Window comparison

| Tag | Window (s) | Baseline P99 | Candidate P99 | Change (%) | Samples (B / C) | Outcome | Reason |
| --- | --- | ---: | ---: | ---: | --- | --- | --- |
| read | [0, 1) | 10007 | 12007 | 19.9860097931448 | 1000 / 1000 | regression | p99_threshold_exceeded |
| read | [1, 2) | 10007 | 180095 | 1699.6902168482063 | 100 / 100 | regression | p99_threshold_exceeded |
| write | [2, 3) | 75007 | 75007 | 0 | 30 / 30 | insufficient_data | below_min_samples |
