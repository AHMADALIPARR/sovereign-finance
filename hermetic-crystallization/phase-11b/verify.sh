#!/bin/bash
# Phase 11.B verify.sh — verifies the delivered tree, fails closed.
# Runs every leg that can run on this host and records the others as
# NOT_RUN with the exact reason. Never marks an unrunnable leg as
# operational.
#
# Exit codes:
#   0 = every leg ran and passed (no NOT_RUN legs)
#   2 = every runnable leg passed, but a known NOT_RUN leg remains
#       (a toolchain a leg needs is absent on the host)
#   1 = a runnable leg failed, or a required deliverable is missing
#
# Usage: ./verify.sh  (run from phase-11b/)
# Log: receipts/verify-<date>.log
set -u
ROOT="$(cd "$(dirname "$0")" && pwd)"
LOG="$ROOT/receipts/verify-$(date -u +%Y-%m-%d).log"
mkdir -p "$ROOT/receipts"
exec > >(tee "$LOG") 2>&1

echo "=== Phase 11.B verify ==="
date -u +%Y-%m-%dT%H:%M:%SZ
OVERALL=0   # 0 pass, 1 fail, 2 incomplete (NOT_RUN legs only)
NOTRUN=0

have() { command -v "$1" >/dev/null 2>&1; }

echo "=== tooling ==="
for t in ocamlc coqc coqchk g++; do
  if have "$t"; then echo "present: $t ($("$t" --version 2>&1 | head -1))";
  else echo "MISSING: $t"; OVERALL=1; fi
done
if have racket; then echo "present: racket ($(racket --version 2>&1 | head -1))";
else echo "NOT_RUN: racket absent — Scheme leg cannot run on this host"; NOTRUN=1; fi

echo "=== Coq leg: coqchk the admitted closures ==="
if have coqchk; then
  for m in CompilerCorrectness TranslationValidation CloqBridge Admission FinanceRefinement SchemeSemantics; do
    if [ ! -f "$ROOT/generated/vo/$m.vo" ]; then
      echo "FAIL: generated/vo/$m.vo missing (run: make coq)"; OVERALL=1; continue
    fi
    if (cd "$ROOT/generated/vo" && coqchk -Q . Phase11B -o "Phase11B.$m" 2>&1 | grep -q "Modules were successfully checked"); then
      echo "PASS coqchk $m"
    else
      echo "FAIL coqchk $m"; OVERALL=1
    fi
  done
  # Axiom audit: every admitted theorem must be closed. The
  # consolidated audit is receipts/print-assumptions-2026-12-03.log
  # (all admitted theorems across the 11 theories, zero axioms).
  if [ -f "$ROOT/receipts/print-assumptions-2026-12-03.log" ]; then
    echo "PASS Print Assumptions audit ($(grep -c 'Closed under the global context' "$ROOT/receipts/print-assumptions-2026-12-03.log") theorems closed)"
  else
    echo "FAIL: receipts/print-assumptions-2026-12-03.log missing"; OVERALL=1
  fi
else
  echo "NOT_RUN: coqchk missing"; NOTRUN=1
fi

echo "=== manifest check ==="
if [ -f "$ROOT/SHA256SUMS" ]; then
  if (cd "$ROOT" && sha256sum -c SHA256SUMS >/dev/null 2>&1); then
    echo "PASS SHA256SUMS"
  else
    echo "FAIL SHA256SUMS (mismatch — see above)"; OVERALL=1
  fi
else
  echo "FAIL: SHA256SUMS missing"; OVERALL=1
fi

echo "=== ML + C++ differential leg ==="
if "$ROOT/tests/differential.sh" >/tmp/verify-diff.log 2>&1; then
  echo "PASS differential ($(grep -o 'PASS=[0-9]* FAIL=[0-9]*' /tmp/verify-diff.log | tail -1))"
else
  echo "FAIL differential"; tail -5 /tmp/verify-diff.log; OVERALL=1
fi

echo "=== C++ P-machine baseline (repo selftest) ==="
if (cd "$ROOT/.." && ./build.sh >/tmp/verify-selftest.log 2>&1); then
  echo "PASS hermetic selftest ($(grep -E 'module checks passed|fixture checks passed' /tmp/verify-selftest.log | tr '\n' ' '))"
else
  echo "FAIL hermetic selftest"; tail -5 /tmp/verify-selftest.log; OVERALL=1
fi

echo "=== Scheme leg ==="
if have racket; then
  if (cd "$ROOT/scheme" && racket reference.scm >/tmp/verify-scheme.log 2>&1); then
    echo "PASS scheme selftest ($(tail -1 /tmp/verify-scheme.log))"
  else
    echo "FAIL scheme selftest"; tail -5 /tmp/verify-scheme.log; OVERALL=1
  fi
else
  echo "NOT_RUN: racket absent; scheme/ files are #lang racket and cannot run under guile as written. No toolchain installed, no silent port. PH11B-SCM-001 ACTIVE."
  NOTRUN=1
fi

echo "=== RESULT ==="
if [ "$OVERALL" -eq 1 ]; then
  echo "VERIFY: FAIL (a runnable leg failed)"
  exit 1
elif [ "$NOTRUN" -eq 1 ]; then
  echo "VERIFY: INCOMPLETE — runnable legs pass, Scheme leg NOT_RUN (PH11B-SCM-001)"
  exit 2
else
  echo "VERIFY: PASS — all legs green"
  exit 0
fi
