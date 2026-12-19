#!/bin/bash
# Run Pitchfork on the benchmark suite, with speculative execution on
# (--spec; without it Pitchfork finds no Spectre violations).
#
#   bash ./scripts/run_pitchfork.sh            all benchmarks (hours: up to
#                                              TIMEOUT s per benchmark)
#   bash ./scripts/run_pitchfork.sh --quick    one litmus case (~10 s), to check
#                                              that the setup works
#
# Environment: TIMEOUT=<seconds per benchmark> (default 3600, as in the paper)
# Results:     results/pitchfork/run-<timestamp>/pitchfork_results.csv
#
# Run from anywhere; the script moves to the artifact root itself because
# Pitchfork loads bench/binaries/... by relative path.
set -e

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

PF="$ROOT/tools/pitchfork/pitchfork"
if [ ! -f "$PF/venv/bin/activate" ]; then
    echo "[!] Pitchfork is not set up. Run: (cd tools/pitchfork && bash ./setup.sh)" >&2
    exit 1
fi
# shellcheck disable=SC1091
source "$PF/venv/bin/activate"
export PYTHONPATH="$PF"

TIMEOUT="${TIMEOUT:-3600}"
OUT="results/pitchfork/run-$(date +%Y%m%d-%H%M%S)"
mkdir -p "$OUT"

if [ "${1:-}" = "--quick" ]; then
    pypy3 scripts/run_pitchfork.py --spec spectrev1 --case case_1
    mv -f bench_analysis_results.csv "$OUT/quick_results.csv"
    echo "[+] Quick check done: $OUT/quick_results.csv (expect 1 violation, 0x400bac)"
    exit 0
fi

# run_pitchfork.py appends to ./pitchfork_results.csv; set an old one aside
[ -f pitchfork_results.csv ] && mv pitchfork_results.csv "$OUT/previous_pitchfork_results.csv"

pypy3 scripts/run_pitchfork.py --spec --auto --timeout "$TIMEOUT"

[ -f pitchfork_results.csv ] && mv pitchfork_results.csv "$OUT/pitchfork_results.csv"
echo "[+] Results: $OUT/pitchfork_results.csv"
