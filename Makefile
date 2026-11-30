# SPDX-License-Identifier: AGPL-3.0-only
# Copyright (C) 2026 AHMADALIPARR

.PHONY: verify coq lean haskell smt clean

verify: coq lean haskell smt

coq:
	coqc -Q coq SovereignFinance coq/LedgerConservation.v
	coqc -Q coq SovereignFinance coq/DoubleEntry.v
	coqc -Q coq SovereignFinance coq/Settlement.v
	coqc -Q coq SovereignFinance coq/RoundingBounds.v
	coqc -Q coq SovereignFinance coq/NoArbitrage.v

lean:
	lean lean/Transfer.lean

haskell:
	cd haskell && runghc Check.hs

smt:
	z3 smt/Solvency.smt2
	z3 smt/Exposure.smt2

clean:
	rm -f coq/*.vo coq/*.vos coq/*.vok coq/*.glob coq/.??*.aux
