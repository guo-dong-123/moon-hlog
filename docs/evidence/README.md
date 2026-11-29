# Report evidence

The HTML files are standalone reports produced by the CLI. Download and open them locally in a browser. Their JSON counterparts contain the same numerical gate decisions.

| Report | Data | Expected result |
| --- | --- | --- |
| [regression.html](regression.html) ([JSON](regression.json)) | Deliberately regressed baseline and candidate fixtures | Exit 1, two regressions, one insufficient-data window |
| [jhiccup.html](jhiccup.html) ([JSON](jhiccup.json)) | Recorded jHiccup 2.0.10 capture compared with itself | Exit 0, four passing windows, 3,109 samples per side |

Reproduce from the repository root using an empty output directory:

```sh
moon build --target native --release --deny-warn
scripts/generate-report-evidence.sh _build/native/release/build/cmd/hlog/hlog.exe "$(mktemp -d)"
```

Both reports use 1-second windows, a minimum of 100 samples on each side, a maximum P99 increase of 5%, and nanosecond units. The jHiccup self-comparison verifies that a real capture can be decoded, compared and reported consistently.

![Regression report preview](report-preview.png)
