; SPDX-License-Identifier: AGPL-3.0-only
; Copyright (C) 2026 AHMADALIPARR
; DeceitDebt.smt2 — Z3 constraint checks (QF_LRA) for deceit-debt accounting.
; unsat = no counterexample to the stated implication.
; This is a constraint-consistency check, not a formal proof;
; the proofs are in coq/DeceitDebt.v and lean/DeceitDebt.lean.
; Companion: lean/DeceitDebt.lean, coq/DeceitDebt.v, haskell/DeceitDebt.hs.
(set-logic QF_LRA)
(declare-const opened Real)
(declare-const settled Real)
(declare-const outstanding Real)
(declare-const amount Real)
; The state conserves: opened = settled + outstanding. Amounts are
; nonnegative (a liability amount is never negative).
(assert (= opened (+ settled outstanding)))
(assert (>= amount 0))
(assert (>= settled 0))
(assert (>= outstanding 0))
; 1. Opening a liability of `amount` conserves:
;    (opened + amount) = settled + (outstanding + amount).
(push)
(assert (not (= (+ opened amount) (+ settled (+ outstanding amount)))))
(check-sat)
(pop)
; 2. Settling a liability of `amount` conserves (amount <= outstanding):
;    opened = (settled + amount) + (outstanding - amount).
(assert (<= amount outstanding))
(push)
(assert (not (= opened (+ (+ settled amount) (- outstanding amount)))))
(check-sat)
(pop)
; 3. Reopening a liability of `amount` conserves (amount <= settled):
;    opened = (settled - amount) + (outstanding + amount).
(assert (<= amount settled))
(push)
(assert (not (= opened (+ (- settled amount) (+ outstanding amount)))))
(check-sat)
(pop)
; 4. Outstanding is determined by opened and settled:
;    outstanding = opened - settled has no counterexample.
(push)
(assert (not (= outstanding (- opened settled))))
(check-sat)
(pop)
; 5. Remediation cost decomposition:
;    C_total = C_audit + C_correct + C_reverify + C_reconcile.
(declare-const c_audit Real)
(declare-const c_correct Real)
(declare-const c_reverify Real)
(declare-const c_reconcile Real)
(declare-const c_total Real)
(assert (= c_total (+ (+ c_audit c_correct) (+ c_reverify c_reconcile))))
; 5a. The total equals the sum in a different association.
(push)
(assert (not (= c_total (+ (+ c_audit c_reverify) (+ c_correct c_reconcile)))))
(check-sat)
(pop)
; 5b. No component exceeds the total when all components are >= 0.
(assert (>= c_audit 0))
(assert (>= c_correct 0))
(assert (>= c_reverify 0))
(assert (>= c_reconcile 0))
(push)
(assert (not (<= c_audit c_total)))
(check-sat)
(pop)
