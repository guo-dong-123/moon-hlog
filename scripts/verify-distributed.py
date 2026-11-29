#!/usr/bin/env python3
"""Verify disjoint measured worker shards against Java HdrHistogram."""
import argparse
import json
from pathlib import Path
import subprocess


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("hlog", type=Path)
    parser.add_argument("classpath")
    parser.add_argument("output", type=Path)
    parser.add_argument("shards", type=Path, nargs="+")
    args = parser.parse_args()
    args.output.mkdir(parents=True, exist_ok=True)
    binary = args.hlog.resolve()

    def oracle(*command):
        return subprocess.check_output(
            ["java", "-cp", args.classpath, "Oracle", *map(str, command)], text=True)

    def hlog(*command):
        return subprocess.check_output([str(binary), *map(str, command)], text=True)

    expected = json.loads(oracle("summary-many", *args.shards))
    workers = []
    for shard in args.shards:
        stats = json.loads(oracle("summary", shard))
        assert stats["samples"] > 0
        workers.append({"file": shard.name, **stats})
    assert expected["samples"] == sum(worker["samples"] for worker in workers)
    source_rows = [row for shard in args.shards for row in oracle("intervals", shard).splitlines()]
    outcomes = {}
    for alignment in ("absolute", "relative"):
        merged = args.output / f"merged-{alignment}.hlog"
        hlog("merge", merged, *args.shards, "--align", alignment, "--unit", "ns")
        actual = json.loads(hlog("summary", merged, "--json"))
        assert actual == expected == json.loads(oracle("summary", merged))
        rows = oracle("intervals", merged).splitlines()
        assert len(rows) == len(source_rows)
        if alignment == "absolute":
            assert sorted(rows) == sorted(source_rows)
        else:
            # Relative alignment changes timestamps. Preserve tags, counts and every bucket.
            def counts(line):
                return [field for i, field in enumerate(line.split("\t")) if i not in (1, 2)]
            assert sorted(map(counts, rows)) == sorted(map(counts, source_rows))
        outcomes[alignment] = {"intervals": len(rows), "summary": actual}
    result = {"workers": workers, "java_aggregate": expected, "merge": outcomes,
              "unit": "ns", "workload": "SHA-256, 16 KiB input, three one-second phases"}
    (args.output / "distributed.json").write_text(json.dumps(result, indent=2) + "\n")
    print(json.dumps(result, indent=2))


if __name__ == "__main__":
    main()
