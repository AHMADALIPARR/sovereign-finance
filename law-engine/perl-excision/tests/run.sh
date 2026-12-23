#!/bin/sh
# SPDX-License-Identifier: AGPL-3.0-only
set -u
cd "$(dirname "$0")/.." || exit 2
b=$(mktemp -d)
ghc -O0 -o "$b/counter" haskell/Counterexamples.hs >/dev/null 2>&1; echo "ghc_counter exit=$?"
"$b/counter"; echo "counter exit=$?"
timeout 30 swipl -q prolog/classifier.pl; echo "prolog exit=$?"
ghc -O0 -o "$b/validate" haskell/ValidatePosting.hs >/dev/null 2>&1; echo "ghc_validate exit=$?"
printf 'a 100 0\nb 0 100\n' | "$b/validate"; echo "sf_balanced exit=$?"
printf 'a 100 0\nb 0 99\n' | "$b/validate"; echo "sf_unbalanced exit=$?"
printf 'a 1.5 0\n' | "$b/validate"; echo "sf_float exit=$?"
mkdir -p "$b/clean" "$b/dirty/apl-ledger"; : > "$b/clean/Makefile"; : > "$b/dirty/Makefile"; : > "$b/dirty/apl-ledger/ledger.pl"
regina rexx/production-gate.rexx "$b/clean" active155.tsv; echo "gate_clean exit=$?"
regina rexx/production-gate.rexx "$b/dirty" active155.tsv | tail -2; echo "gate_dirty_pipe exit=$?"
regina rexx/replacement-runner.rexx REXX ok; echo "runner exit=$?"
regina rexx/replacement-runner.rexx PERL x; echo "runner_perl exit=$?"
cp cobol/journal-commit.cob "$b/"; cd "$b" || exit 2
cobc -x -free journal-commit.cob -o journal-commit; echo "cobc exit=$?"
printf '%-32s%015d%015d\n' a 100 0 > postings.txt; printf '%-32s%015d%015d\n' b 0 100 >> postings.txt
./journal-commit; echo "cobol_balanced exit=$?"
printf '%-32s%015d%015d\n' b 0 99 >> postings.txt; ./journal-commit; echo "cobol_unbalanced exit=$?"
