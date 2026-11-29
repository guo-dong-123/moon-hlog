# Distributed workload evidence

GitHub-hosted Ubuntu runners executed two independent jobs, each measuring actual SHA-256 operations on 16 KiB inputs for three one-second phases after warmup.

- Workflow commit 9ea18f10cf0f22eb2f9fd0233f604015964587e6.
- [Workflow run 46273247010](https://github.com/guo-dong-123/moon-hlog/actions/runs/46273247010)
- [Worker 1](https://github.com/guo-dong-123/moon-hlog/actions/runs/46273247010/job/141378658730) and [Worker 2](https://github.com/guo-dong-123/moon-hlog/actions/runs/46273247010/job/141378658430)
- [Merge and oracle verification](https://github.com/guo-dong-123/moon-hlog/actions/runs/46273247010/job/141378727836)

The captured shards contained 264,985 and 243,383 samples. Java HdrHistogram merged all 508,368 samples independently. Both MoonHlog alignment modes matched the Java P50, P95, P99 and P99.9 results. Absolute alignment preserved every interval timestamp and bucket count. Relative alignment preserved tags and counts while aligning the start of each workload timeline. Merged P99 was 16,415 ns.

The workflow uses independent runners running the same workload. It measures CPU operation latency on those runners. The original artifact includes both captured and both merged logs.
