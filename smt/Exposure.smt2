; SPDX-License-Identifier: AGPL-3.0-only
; Copyright (C) 2026 AHMADALIPARR
; Exposure.smt2 — Z3 constraint check (QF_NRA) for the FX round trip.
; unsat = no counterexample: if r12*r23*r31 = 1, a round trip returns a.
; This is a constraint-consistency check, not a formal proof;
; the proof is in coq/NoArbitrage.v (fx_roundtrip).
(set-logic QF_NRA)
(declare-const a Real)
(declare-const r12 Real)
(declare-const r23 Real)
(declare-const r31 Real)
(assert (> a 0))
(assert (= (* r12 r23 r31) 1))
(assert (not (= (* (* (* a r12) r23) r31) a)))
(check-sat)
