#!/bin/bash
set -e

# ============================================================
# Fuzzes the already-built binaries in bench/binaries/specfuzz/
# (produced once by scripts/build_specfuzz_binaries.sh, which
# needs libsodium -- this script does not). Run inside the
# specfuzz Docker image, from the artifact root:
#   docker run --rm -it -v "$(pwd)":/artifact -w /artifact specfuzz \
#       ./scripts/run_specfuzz.sh
# ============================================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ARTIFACT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

RUN_TIME="${RUN_TIME:-3600}"
THREADS=1

if [ -z "$HONGG_SRC" ]; then
    echo "[!] HONGG_SRC is not set. Run: export HONGG_SRC=/path/to/honggfuzz" >&2
    exit 1
fi

LLVM_SYMBOLIZER=$(llvm-7.0.1-config --bindir)/llvm-symbolizer

BIN_DIR="$ARTIFACT_ROOT/bench/binaries/specfuzz"
WORK_DIR="$ARTIFACT_ROOT/results/specfuzz"
mkdir -p "$WORK_DIR"

BENCHMARKS=("sha512" "secretbox" "poly1305" "salsa" "streamxor" "ed25519" "spectrev1" "spectrev1_masked")

declare -A SEED_SIZES=(
    ["secretbox"]=80 ["poly1305"]=64 ["salsa"]=104
    ["streamxor"]=179 ["sha512"]=200 ["ed25519"]=96
)

SUMMARY_CSV="$WORK_DIR/summary.csv"
echo "binary,total_faults,total_branches" > "$SUMMARY_CSV"

for bench in "${BENCHMARKS[@]}"; do
    echo "=============================="
    echo "[*] Processing $bench"
    echo "=============================="

    FUZZ_BIN="$BIN_DIR/${bench}_fuzz"
    if [ ! -f "$FUZZ_BIN" ]; then
        echo "[!] $FUZZ_BIN not found -- run scripts/build_specfuzz_binaries.sh" \
             "once (needs libsodium) to produce it. Skipping $bench." >&2
        continue
    fi

    BENCH_WORK="$WORK_DIR/$bench"
    rm -rf "$BENCH_WORK"
    mkdir -p "$BENCH_WORK/inputs"
    cd "$BENCH_WORK"

    cp "$FUZZ_BIN" ./fuzz
    chmod +x ./fuzz

    SEED_SIZE=${SEED_SIZES[$bench]:-64}
    head -c "$SEED_SIZE" /dev/zero > "inputs/seed"
    echo "[*] Seed size for $bench: $SEED_SIZE bytes"

    echo "[*] Fuzzing $bench for ${RUN_TIME}s..."
    honggfuzz \
        --run_time "$RUN_TIME" \
        -Q \
        -n "$THREADS" \
        -f "inputs" \
        -l fuzzing.log \
        -- ./fuzz ___FILE___ 2>&1 | \
    analyzer collect \
        -r fuzzing.log \
        -o results.json \
        -b ./fuzz

    analyzer aggregate results.json \
        -s "$LLVM_SYMBOLIZER" \
        -b ./fuzz \
        -o aggregated.json

    FAULTS=$(jq '.faults | length' aggregated.json)
    BRANCHES=$(jq '.branches | length' aggregated.json)
    echo "$bench,$FAULTS,$BRANCHES" >> "$SUMMARY_CSV"
    echo "[*] $bench -> faults=$FAULTS branches=$BRANCHES"

    cd "$ARTIFACT_ROOT"
done

echo "=============================="
echo "[*] Done"
echo "[*] Summary:"
cat "$SUMMARY_CSV"
