#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"

mkdir -p \
  "$ROOT/results/raw" \
  "$ROOT/results/json" \
  "$ROOT/results/tables" \
  "$ROOT/results/figures"

echo "[1/5] Cleaning compiled Oz artifacts"
make -C "$ROOT/sra-mozart" clean >/dev/null

echo "[2/5] Running regression tests"
make -C "$ROOT/sra-mozart" test | tee "$ROOT/results/raw/test_stdout.txt"

echo "[3/5] Running examples"
make -C "$ROOT/sra-mozart" examples | tee "$ROOT/results/raw/examples_stdout.txt"

echo "[4/5] Running benchmarks"
make -C "$ROOT/sra-mozart" benchmarks | tee "$ROOT/results/raw/benchmark_stdout.txt"

echo "[5/5] Materializing tables, figures, and verification summary"
"${PYTHON:-python3}" "$ROOT/scripts/materialize_results.py"

echo "Reproducibility package generated under $ROOT/results"
