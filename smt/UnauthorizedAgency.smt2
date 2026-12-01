; UnauthorizedAgency.smt2 — Unauthorized Agency Debt (UAD).
; SPDX-License-Identifier: AGPL-3.0-only
; Copyright (C) 2026 AHMADALIPARR
; Unauthorized Agency Debt (UAD) — SMT-LIB counterexamples.
;
; Fundamental principle: capability does not constitute authorization.
;
; This file encodes the authorization model and asks Z3 for:
;  (1) an unauthorized transition (a performed operation with no valid
;      authorization) — expected SAT (such a transition exists in the model);
;  (2) a scope-expansion counterexample (a delegation whose scope is not
;      contained in the original) — expected SAT (the violation is reachable);
;  (3) a proof that a correctly-authorized operation cannot be UAD
;      (the negation is UNSAT).
;
; NOTE: z3 was wiped from this host in the 2026-12-01 VM replacement,
; so this file is text-verified only here. It must be re-checked with
; z3 before its verdicts are claimed as run.
;
; Run: z3 smt/UnauthorizedAgency.smt2

(set-logic QF_UFLIA)
(set-option :produce-models true)

; --- sorts ---
; Agent, Operation, Scope, Time are integers (ids / timestamps).
; Authorization is a record of (agent, scope-id, granted, expires, revoked, consent).

(declare-fun auth-agent (Int) Int)
(declare-fun auth-scope (Int) Int)
(declare-fun auth-granted (Int) Int)
(declare-fun auth-expires (Int) Int)
(declare-fun auth-revoked (Int) Bool)
(declare-fun auth-consent (Int) Bool)

; in-scope(op, scope): operation op is permitted in scope.
(declare-fun in-scope (Int Int) Bool)

; performed(agent, op, time): the operation was performed.
(declare-fun performed (Int Int Int) Bool)

; authorized(agent, op, auth, time): the closed-world rule.
(define-fun authorized ((a Int) (o Int) (r Int) (t Int)) Bool
  (and (= (auth-agent r) a)
       (in-scope o (auth-scope r))
       (<= (auth-granted r) t)
       (< t (auth-expires r))
       (not (auth-revoked r))
       (auth-consent r)))

; uad(agent, op, auth, time): performed and not authorized.
(define-fun uad ((a Int) (o Int) (r Int) (t Int)) Bool
  (and (performed a o t)
       (not (authorized a o r t))))

; --- scenario constants ---
; agent 0 (bot), operation 1 (write "f"), operation 2 (read "f"),
; scope 10 (read-only: contains read only), auth record 100.
(declare-const a0 Int)
(declare-const op-write Int)
(declare-const op-read Int)
(declare-const scope-ro Int)
(declare-const auth100 Int)
(declare-const t10 Int)

(assert (= a0 0))
(assert (= op-write 1))
(assert (= op-read 2))
(assert (= scope-ro 10))
(assert (= auth100 100))
(assert (= t10 10))

; The read-only scope contains read but not write.
(assert (in-scope op-read scope-ro))
(assert (not (in-scope op-write scope-ro)))

; Auth record 100: agent 0, scope read-only, granted 0, expires 100,
; not revoked, consent true.
(assert (= (auth-agent auth100) 0))
(assert (= (auth-scope auth100) scope-ro))
(assert (= (auth-granted auth100) 0))
(assert (= (auth-expires auth100) 100))
(assert (= (auth-revoked auth100) false))
(assert (= (auth-consent auth100) true))

; The write was performed at time 10.
(assert (performed a0 op-write t10))

; ---------------------------------------------------------------------------
; (1) Unauthorized transition: the performed write is UAD.
;     Expected: SAT (the write is performed and not authorized).
; ---------------------------------------------------------------------------
(push)
(assert (uad a0 op-write auth100 t10))
(check-sat)
(get-model)
(pop)

; ---------------------------------------------------------------------------
; (2) Scope-expansion counterexample: a delegation whose scope is not
;     contained in the original scope.
;     scope-del (11) contains write; scope-orig (10) does not.
;     Expected: SAT (the expansion is reachable / the delegation is invalid).
; ---------------------------------------------------------------------------
(declare-const scope-del Int)
(declare-const scope-orig Int)
(assert (= scope-del 11))
(assert (= scope-orig 10))
(assert (in-scope op-write scope-del))
(assert (not (in-scope op-write scope-orig)))
(push)
; delegation-valid requires: every op in del-scope is in orig-scope.
; Here write is in del-scope but not orig-scope, so the delegation is invalid.
(assert (and (in-scope op-write scope-del)
             (not (in-scope op-write scope-orig))))
(check-sat)
(get-model)
(pop)

; ---------------------------------------------------------------------------
; (3) A correctly-authorized operation cannot be UAD.
;     The read is performed AND authorized, so claiming it is UAD must be UNSAT.
; ---------------------------------------------------------------------------
(assert (performed a0 op-read t10))
(push)
(assert (uad a0 op-read auth100 t10))
(check-sat) ; expected: unsat
(pop)
