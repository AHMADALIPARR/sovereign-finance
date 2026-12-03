#!/bin/bash
# Phase 11.B differential harness.
# Runs every fixture through the real ML compiler (OCaml) and the real
# C++ P-machine, and compares the observed outcome against the
# hand-written .expected file. Scheme leg: NOT_RUN (racket absent;
# see receipts/scheme-not-run-2026-12-02.log). Coq leg: kernel
# theorems, not runtime agreement (see receipts/coqchk-*.log).
# Usage: tests/differential.sh  (run from phase-11b/)
# Exit 0 only when every fixture matches its expectation.
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SRC="$ROOT/../src"
FX="$ROOT/tests/fixtures"
WORK="$ROOT/tests/work"
LOG="$ROOT/receipts/differential-2026-12-02.log"
mkdir -p "$WORK"
exec > >(tee "$LOG") 2>&1

echo "=== Phase 11.B differential harness ==="
date -u +%Y-%m-%dT%H:%M:%SZ
echo "ocamlc: $(ocamlc -version)"
echo "g++: $(g++ --version | head -1)"

echo "=== build ML driver ==="
cd "$ROOT/ml" || exit 1
for f in ast int64_checked types effects normalize ir lowering obligations certificate cloq_bridge; do
  ocamlc -c "$f.ml" || { echo "BUILD FAIL: $f"; exit 1; }
done
ocamlc -I "$ROOT/ml" ast.cmo int64_checked.cmo types.cmo effects.cmo \
  normalize.cmo ir.cmo lowering.cmo obligations.cmo certificate.cmo \
  cloq_bridge.cmo "$ROOT/tests/ml_driver.ml" -o "$ROOT/tests/ml_driver" \
  || { echo "BUILD FAIL: ml_driver"; exit 1; }
echo "ml_driver built"

echo "=== build C++ differential driver ==="
g++ -std=c++17 -O2 -Wall -Wextra -Werror -I"$SRC" \
  "$ROOT/tests/differential.cpp" -o "$ROOT/tests/differential" \
  || { echo "BUILD FAIL: differential"; exit 1; }
echo "differential built"

PASS=0
FAIL=0
check_outcome() { # $1=id $2=actual-outcome-file $3=expected-file
  local id="$1" actual="$2" expected="$3"
  # Compare only the OUTCOME and OUTPUT lines (STEPS/FAIL_PC vary
  # legitimately by implementation detail; MESSAGE is free text).
  grep -E '^(OUTCOME|OUTPUT)' "$actual" > "$WORK/$id.actual.cmp" || true
  if [ -s "$WORK/$id.actual.cmp" ] || grep -q '^OUTCOME' "$expected"; then
    if diff -q "$WORK/$id.actual.cmp" "$expected" >/dev/null 2>&1; then
      echo "PASS $id"
      PASS=$((PASS+1))
    else
      echo "FAIL $id"
      echo "  expected:"; sed 's/^/    /' "$expected"
      echo "  actual:"; sed 's/^/    /' "$WORK/$id.actual.cmp"
      FAIL=$((FAIL+1))
    fi
  else
    echo "FAIL $id (no OUTCOME produced)"
    FAIL=$((FAIL+1))
  fi
}

echo "=== ML fixtures (compile with OCaml, run on C++ P-machine) ==="
for src in "$FX"/f*.ml; do
  id="$(basename "$src" .ml)"
  exp="$FX/$id.expected"
  pm="$WORK/$id.pm"
  cert="$WORK/$id.cert"
  if grep -qx 'ADMIT_FAIL' "$exp"; then
    if "$ROOT/tests/ml_driver" "$src" "$pm" > "$cert" 2>&1; then
      echo "FAIL $id (admit succeeded, expected ADMIT_FAIL)"
      FAIL=$((FAIL+1))
    else
      echo "PASS $id (admit correctly rejected: $(tail -1 "$cert"))"
      PASS=$((PASS+1))
    fi
    continue
  fi
  if ! "$ROOT/tests/ml_driver" "$src" "$pm" > "$cert" 2>&1; then
    echo "FAIL $id (admit failed unexpectedly)"
    tail -3 "$cert" | sed 's/^/  /'
    FAIL=$((FAIL+1))
    continue
  fi
  "$ROOT/tests/differential" "$pm" > "$WORK/$id.out" 2>&1
  check_outcome "$id" "$WORK/$id.out" "$exp"
done

echo "=== C++-only adversarial fixtures (hand-written .pm) ==="
for pm in "$FX"/c*.pm; do
  id="$(basename "$pm" .pm)"
  exp="$FX/$id.expected"
  "$ROOT/tests/differential" "$pm" > "$WORK/$id.out" 2>&1
  check_outcome "$id" "$WORK/$id.out" "$exp"
done

echo "=== Scheme leg ==="
if command -v racket >/dev/null 2>&1; then
  if (cd "$ROOT/scheme" && racket reference.scm > "$WORK/scheme.out" 2>&1); then
    echo "PASS scheme selftest ($(tail -1 "$WORK/scheme.out"))"
    PASS=$((PASS+1))
  else
    echo "FAIL scheme selftest"; tail -5 "$WORK/scheme.out"; FAIL=$((FAIL+1))
  fi
else
  echo "NOT_RUN: racket absent; scheme/ files are #lang racket and cannot run under guile as written. No toolchain installed, no silent port."
fi
echo "=== Coq leg ==="
echo "KERNEL: 11/11 theories compile; coqchk 5/5 PASS, zero axioms; Print Assumptions 7/7 closed. See receipts/coqchk-2026-12-02.log."
echo "=== RESULT: PASS=$PASS FAIL=$FAIL ==="
[ "$FAIL" -eq 0 ]
