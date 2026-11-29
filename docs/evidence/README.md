# Report evidence

Open the standalone HTML files locally. The HTML, Markdown and JSON reports share the CLI's gate decisions and numerical data.

| Report | Data | Expected result |
| --- | --- | --- |
| [Regression HTML](regression.html) · [Markdown](regression.md) · [JSON](regression.json) | Deliberately regressed fixtures | Exit 1, two regressions, one insufficient-data window |
| [jHiccup HTML](jhiccup.html) · [Markdown](jhiccup.md) · [JSON](jhiccup.json) | Recorded jHiccup 2.0.10 capture compared with itself | Exit 0, four passing windows, 3,109 samples per side |
| [Merged log](merged.hlog) · [Summary](merged-summary.json) | Two synthetic fixtures treated as independent worker shards | 2,200 read samples after merging |
| [Stability JSON](stability.json) | [Three sequential jHiccup recordings](../../tests/fixtures/multirun/README.md) | 3 eligible runs, P99 spread 6.04%, exit 0 at 20% limit |

Reproduce from the repository root using an empty output directory.

```sh
moon build --target native --release --deny-warn
scripts/generate-report-evidence.sh _build/native/release/build/cmd/hlog/hlog.exe "$(mktemp -d)"
```

The window reports use 1-second windows, a minimum of 100 samples on each side, a maximum P99 increase of 5%, and nanosecond units. The jHiccup self-comparison verifies the capture-to-report workflow. The stability example uses three independent recordings of platform scheduling latency on the same local host.

![Regression report preview](report-preview.png)

## Engineering acceptance

- [Two independent runner captures](distributed/README.md)
- [Scale benchmark JSON](scale-benchmark.json)
- [Native core coverage](core-coverage.txt)
