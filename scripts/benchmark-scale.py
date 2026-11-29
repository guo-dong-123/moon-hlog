#!/usr/bin/env python3
"""Measure narrow and broad queries on logs with real recorded payloads."""
import argparse
import json
from pathlib import Path
import platform
import re
import statistics
import subprocess
import tempfile
import sys


def measure(binary, arguments):
    mac = platform.system() == "Darwin"
    timer = ["/usr/bin/time", "-l"] if mac else ["/usr/bin/time", "-f", "%e %M"]
    result = subprocess.run([*timer, str(binary), *arguments], check=True,
                            capture_output=True, text=True)
    if mac:
        elapsed = float(re.search(r"([0-9.]+) real", result.stderr).group(1))
        memory = int(re.search(r"([0-9]+)  maximum resident set size", result.stderr).group(1)) / 1048576
    else:
        elapsed, memory = map(float, result.stderr.strip().splitlines()[-1].split())
        memory /= 1024
    return json.loads(result.stdout), elapsed, memory


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("hlog", type=Path)
    parser.add_argument("--rows", nargs="+", type=int, default=[100000, 500000])
    parser.add_argument("--repeats", type=int, default=3)
    args = parser.parse_args()
    if min(args.rows + [args.repeats]) < 1:
        parser.error("row counts and repeats must be positive")
    binary = args.hlog.resolve()
    fixture_root = Path(__file__).resolve().parents[1] / "tests/fixtures/multirun"
    payloads = []
    for fixture in sorted(fixture_root.glob("run-*.hlog")):
        payloads.extend(line.rsplit(",", 1)[1] for line in fixture.read_text().splitlines()
                        if line and not line.startswith(("#", '"')))
    result = {"platform": platform.platform(), "binary_description": subprocess.check_output(["file", str(binary)], text=True).strip().split(": ", 1)[-1], "payloads": len(payloads),
              "tags": 8, "repeats": args.repeats, "results": []}
    with tempfile.TemporaryDirectory(prefix="moonhlog-scale-") as folder:
        path = Path(folder) / "scale.hlog"
        counts = []
        for payload in payloads:
            path.write_text(f"Tag=worker-0,0.25,1,0,{payload}\n")
            stats, _, _ = measure(binary, ["summary", str(path), "--json"])
            counts.append(stats["samples"])
        for rows in args.rows:
            with path.open("w") as stream:
                stream.write("#[StartTime: 0 (seconds since epoch)]\n")
                for index in range(rows):
                    stream.write(f"Tag=worker-{index % 8},{index}.25,1,0,{payloads[index % len(payloads)]}\n")
            input_size = path.stat().st_size
            expected_samples = sum(counts) * (rows // len(counts)) + sum(counts[:rows % len(counts)])
            narrow = ["report", str(path), str(path), "--window", "1",
                      "--tag", "worker-0", "--from", "0", "--until", "1", "--json"]
            reference = None
            for scenario, command in (
                ("narrow-strict", narrow),
                ("narrow-selected", [*narrow, "--selected-only"]),
                ("broad-summary", ["summary", str(path), "--json"]),
            ):
                elapsed, memory = [], []
                for _ in range(args.repeats):
                    stats, seconds, rss = measure(binary, command)
                    if scenario == "broad-summary":
                        assert stats["samples"] == expected_samples
                    else:
                        if scenario == "narrow-selected":
                            checked = stats.pop("validation")
                            assert checked["baseline"] == checked["candidate"] == {
                                "checked_payloads": 1, "skipped_payloads": rows - 1}
                        assert len(stats["rows"]) == 1
                        assert stats["rows"][0]["baseline"]["samples"] == counts[0]
                        assert stats["rows"][0]["baseline"] == stats["rows"][0]["candidate"]
                        if reference is None:
                            reference = stats
                        assert reference == stats
                    elapsed.append(seconds)
                    memory.append(rss)
                result["results"].append({
                    "rows_per_file": rows, "bytes_per_file": input_size, "scenario": scenario,
                    "median_seconds": round(statistics.median(elapsed), 3),
                    "median_peak_rss_mib": round(statistics.median(memory), 3),
                    "samples_checked": expected_samples if scenario == "broad-summary" else counts[0],
                })
                print(f"{rows}: {scenario} verified", file=sys.stderr, flush=True)
    print(json.dumps(result, indent=2))


if __name__ == "__main__":
    main()
