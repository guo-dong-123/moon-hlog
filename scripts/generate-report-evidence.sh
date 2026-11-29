#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 2 || ! -x "$1" || ! -d "$2" ]]; then
    echo "Usage: $0 HLOG_EXECUTABLE EMPTY_OUTPUT_DIRECTORY" >&2
    exit 2
fi

hlog="$1"
output="$2"
for name in regression.html regression.json regression.md jhiccup.html jhiccup.json jhiccup.md merged.hlog merged-summary.json stability.json; do
    if [[ -e "$output/$name" || -L "$output/$name" ]]; then
        echo "Evidence output already exists: $output/$name" >&2
        exit 2
    fi
done
flags=(--window 1 --min-samples 100 --max-p99-increase-pct 5 --baseline-unit ns --candidate-unit ns --json)
fixture=tests/fixtures

status=0
"$hlog" report "$fixture/baseline.hlog" "$fixture/candidate.hlog" "${flags[@]}" \
    --html "$output/regression.html" --markdown "$output/regression.md" > "$output/regression.json" || status=$?
if [[ "$status" != 1 ]]; then
    echo "Expected regression gate exit 1, got $status" >&2
    exit 1
fi
"$hlog" report "$fixture/jhiccup-2.0.10.hlog" "$fixture/jhiccup-2.0.10.hlog" "${flags[@]}" \
    --html "$output/jhiccup.html" --markdown "$output/jhiccup.md" > "$output/jhiccup.json"


"$hlog" merge "$output/merged.hlog" "$fixture/baseline.hlog" "$fixture/candidate.hlog" --align relative --unit ns
"$hlog" summary "$output/merged.hlog" --tag read --json > "$output/merged-summary.json"
"$hlog" stability "$fixture"/multirun/run-*.hlog --unit ns --min-samples 100 --max-p99-spread-pct 20 --json > "$output/stability.json"
