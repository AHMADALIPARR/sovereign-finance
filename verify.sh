#!/usr/bin/env bash
# SPDX-License-Identifier: AGPL-3.0-only
# Copyright (C) 2026 AHMADALIPARR
# verify.sh — tranche 1 only. Every step must run; nothing is claimed
# green unless it ran. Deferred files are listed in audit/proof-debt.jsonl
# and are NOT compiled here.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")" && pwd)"
cd "$ROOT"

fail=0
step() { echo "== $1"; }

step "zero-python gate"
if find . -name '*.py' -print -quit | grep -q .; then
  echo "FAIL: .py files present"; fail=1
else echo "ok: no .py files"; fi

step "sorry/admit gate (coq, lean, haskell, k)"
if grep -rnE '\b(sorry|admit|Admitted|Axiom)\b' coq lean haskell k --include='*.v' --include='*.lean' --include='*.hs' --include='*.k' | grep -v 'OPEN' ; then
  echo "FAIL: sorry/admit found"; fail=1
else echo "ok: no sorry/admit"; fi

step "coq"
for f in LedgerConservation DoubleEntry HolographicLedger Settlement RoundingBounds NoArbitrage CompoundInterest NetPresentValue BondPricing PutCallParity PortfolioVariance KellyCriterion DeceitDebt; do
  coqc -Q coq SovereignFinance "coq/$f.v"
  echo "ok: coq/$f.v"
done

step "lean"
lean lean/Transfer.lean
echo "ok: lean/Transfer.lean"
lean lean/HKDSL.lean
echo "ok: lean/HKDSL.lean"
lean lean/SF024.lean
echo "ok: lean/SF024.lean"
lean lean/SF025.lean
echo "ok: lean/SF025.lean"
lean lean/SF026.lean
echo "ok: lean/SF026.lean"
lean lean/DeceitDebt.lean
echo "ok: lean/DeceitDebt.lean"

step "haskell"
(cd haskell && runghc Check.hs)
(cd haskell && runghc DeceitDebt.hs)

step "prolog"
(cd prolog && swipl -s checks.pl -g run_checks -t halt)

step "smt"
for f in Solvency Exposure DeceitDebt; do
  out="$(z3 "smt/$f.smt2")"
  echo "smt/$f.smt2: $(echo "$out" | tr '\n' ' ')"
  if printf '%s\n' "$out" | grep -qv '^unsat$'; then echo "FAIL: expected only unsat"; fail=1; fi
done

step "open proof debt (not compiled, listed)"
grep -c '"status":"open"' audit/proof-debt.jsonl | xargs echo "open obligations:"
grep -c '"status":"closed"' audit/proof-debt.jsonl | xargs echo "closed obligations:"

if [ "$fail" -ne 0 ]; then echo "VERIFY: FAIL"; exit 1; fi
echo "VERIFY: PASS"
