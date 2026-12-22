#!/usr/bin/env bash
# Run from any directory. The two file-picker fixtures are disposable.
set -euo pipefail
cd "$(dirname "$0")/../.."
source scripts/odin_env.sh
work=$(mktemp -d)
cleanup_audit() {
    rm -f -- "$work/entries/a.txt" "$work/entries/b.csv" "$work/probes"
    rmdir -- "$work/entries" "$work"
}
trap cleanup_audit EXIT
mkdir "$work/entries"
printf 'sample\n' > "$work/entries/a.txt"
printf 'value\n1\n' > "$work/entries/b.csv"
"$ODIN" run docs/plan-audit -vet -o:speed -out:"$work/probes" -- "$work/entries"
