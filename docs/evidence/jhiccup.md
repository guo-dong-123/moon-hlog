# MoonHlog performance regression report

- Baseline: tests/fixtures/jhiccup-2.0.10.hlog
- Candidate: tests/fixtures/jhiccup-2.0.10.hlog
- Outcome: **Passed** (thresholds_met)
- Gate blocked: false
- Window (s): 1
- Minimum samples: 100
- Max P99 increase (%): 5
- Units (baseline / candidate): ns / ns
- Selection: All tags, from null until null s
- Validation (strict): baseline 4 checked, 0 skipped; candidate 4 checked, 0 skipped

## Window comparison

| Tag | Window (s) | Baseline P99 | Candidate P99 | Change (%) | Samples (B / C) | Outcome | Reason |
| --- | --- | ---: | ---: | ---: | --- | --- | --- |
| &#40;untagged&#41; | [0, 1) | 3227647 | 3227647 | 0 | 792 / 792 | pass | thresholds_met |
| &#40;untagged&#41; | [1, 2) | 3440639 | 3440639 | 0 | 784 / 784 | pass | thresholds_met |
| &#40;untagged&#41; | [2, 3) | 3063807 | 3063807 | 0 | 770 / 770 | pass | thresholds_met |
| &#40;untagged&#41; | [3, 4) | 1802239 | 1802239 | 0 | 763 / 763 | pass | thresholds_met |
