; SPDX-License-Identifier: AGPL-3.0-only
; Copyright (C) 2026 AHMADALIPARR
; Solvency.smt2 — Z3 constraint checks (QF_LRA) for transfer.
; unsat = no counterexample to the stated implication.
; This is a constraint-consistency check, not a formal proof;
; the proofs are in coq/LedgerConservation.v.
(set-logic QF_LRA)
(declare-const a Real)
(declare-const b Real)
(declare-const x Real)
(assert (<= 0 x))
(assert (<= x a))
; 1. conservation: (a-x)+(b+x) = a+b has no counterexample
(push)
(assert (not (= (+ (- a x) (+ b x)) (+ a b))))
(check-sat)
(pop)
; 2. no-overdraft: a-x >= 0 has no counterexample
(push)
(assert (not (>= (- a x) 0)))
(check-sat)
(pop)
