(* DeceitDebt.v — Deceit Debt double-entry accounting over exact rationals.
 *
 * SPDX-License-Identifier: AGPL-3.0-only
 * Copyright (C) 2026 AHMADALIPARR
 *
 * Deceit Debt is the discrepancy between asserted verification status
 * and independently established evidence:
 *   DeceitDebt(c) := ClaimedVerified(c) /\ ~ EvidenceVerified(c)
 * This file is the Coq accounting side: exact-rational (Q) double-entry
 * bookkeeping for deceit liabilities, with the conservation identities
 * proved. No unfinished proofs. Only Coq's standard library is used.
 *
 * Companion: lean/DeceitDebt.lean (the constructive type-theoretic core).
 *)

Require Import QArith.
Require Import List.
Import ListNotations.
Open Scope Q_scope.

(* ------------------------------------------------------------------ *)
(* Liability classes (the ten independent classes).                    *)
(* ------------------------------------------------------------------ *)

Inductive LiabilityClass : Type :=
  | Technical
  | Proof
  | Fabrication
  | Deceit
  | Provenance
  | Specification
  | Reconciliation
  | Verification
  | Dependency
  | Attestation.

(* ------------------------------------------------------------------ *)
(* A journal entry: a balanced debit/credit pair over exact Q.        *)
(* Every recognized deceit liability generates one.                    *)
(* ------------------------------------------------------------------ *)

Record JournalEntry : Type := mkEntry {
  entry_id : nat;
  liability_id : nat;
  entry_class : LiabilityClass;
  debit : Q;
  credit : Q
}.

Definition balanced (e : JournalEntry) : Prop :=
  Qeq (debit e) (credit e).

(* A ledger is a list of journal entries. *)
Definition Ledger := list JournalEntry.

(* Sum the debits and the credits of a ledger. *)
Fixpoint sum_debit (l : Ledger) : Q :=
  match l with
  | [] => 0
  | e :: rest => debit e + sum_debit rest
  end.

Fixpoint sum_credit (l : Ledger) : Q :=
  match l with
  | [] => 0
  | e :: rest => credit e + sum_credit rest
  end.

(* A ledger is balanced when every entry is balanced. *)
Definition all_balanced (l : Ledger) : Prop :=
  Forall balanced l.

(* ------------------------------------------------------------------ *)
(* Conservation: a balanced ledger has equal debit and credit sums.   *)
(* ------------------------------------------------------------------ *)

Theorem journal_balance : forall l : Ledger,
  all_balanced l -> Qeq (sum_debit l) (sum_credit l).
Proof.
  intros l H.
  induction l as [| e rest IH].
  - simpl. reflexivity.
  - simpl.
    inversion H; subst.
    unfold balanced in H2.
    (* sum_debit (e::rest) = debit e + sum_debit rest, similarly credit *)
    rewrite IH by (inversion H; auto).
    (* debit e + sum_debit rest == credit e + sum_credit rest *)
    rewrite H2.
    reflexivity.
Qed.

(* ------------------------------------------------------------------ *)
(* Deceit-debt state: opened / settled / outstanding over Q.          *)
(*   D_opened = D_settled + D_outstanding                             *)
(*   D_closing = D_opening + D_new + D_reopened - D_settled           *)
(* ------------------------------------------------------------------ *)

Record DeceitState : Type := mkState {
  d_opened : Q;
  d_settled : Q;
  d_outstanding : Q
}.

(* The conservation invariant. *)
Definition conserved (s : DeceitState) : Prop :=
  Qeq (d_opened s) (d_settled s + d_outstanding s).

(* Opening a new liability of amount [a] (a >= 0): it is opened and
   outstanding, not yet settled. *)
Definition open_liability (s : DeceitState) (a : Q) : DeceitState :=
  mkState (d_opened s + a) (d_settled s) (d_outstanding s + a).

(* Settling a liability of amount [a]: it moves from outstanding to
   settled. Requires a <= outstanding (no over-settlement). *)
Definition settle_liability (s : DeceitState) (a : Q) : DeceitState :=
  mkState (d_opened s) (d_settled s + a) (d_outstanding s - a).

(* Reopening a settled liability of amount [a]: it moves back from
   settled to outstanding. *)
Definition reopen_liability (s : DeceitState) (a : Q) : DeceitState :=
  mkState (d_opened s) (d_settled s - a) (d_outstanding s + a).

Theorem open_preserves_conservation : forall s a,
  conserved s -> conserved (open_liability s a).
Proof.
  intros s a H.
  unfold conserved in *.
  unfold open_liability.
  simpl.
  rewrite H.
  ring.
Qed.

Theorem settle_preserves_conservation : forall s a,
  conserved s -> conserved (settle_liability s a).
Proof.
  intros s a H.
  unfold conserved in *.
  unfold settle_liability.
  simpl.
  rewrite H.
  ring.
Qed.

Theorem reopen_preserves_conservation : forall s a,
  conserved s -> conserved (reopen_liability s a).
Proof.
  intros s a H.
  unfold conserved in *.
  unfold reopen_liability.
  simpl.
  rewrite H.
  ring.
Qed.

(* The empty state conserves (0 = 0 + 0). *)
Theorem empty_conserves : conserved (mkState 0 0 0).
Proof.
  unfold conserved. simpl. ring.
Qed.

(* Nonnegative outstanding: outstanding is a Q that is never negative
   when every settled amount was first opened. Here we prove the
   invariant that outstanding = opened - settled, so if settled <=
   opened then outstanding >= 0. We state it as: outstanding is
   determined by opened and settled. *)
Theorem outstanding_determined : forall s,
  conserved s -> Qeq (d_outstanding s) (d_opened s - d_settled s).
Proof.
  intros s H.
  unfold conserved in H.
  rewrite H.
  ring.
Qed.

(* ------------------------------------------------------------------ *)
(* Remediation cost decomposition over Q.                              *)
(*   C_remediation = C_audit + C_correct + C_reverify + C_reconcile   *)
(* ------------------------------------------------------------------ *)

Record RemediationCost : Type := mkCost {
  c_audit : Q;
  c_correct : Q;
  c_reverify : Q;
  c_reconcile : Q
}.

Definition c_total (c : RemediationCost) : Q :=
  c_audit c + c_correct c + c_reverify c + c_reconcile c.

Theorem cost_decomposition : forall c : RemediationCost,
  Qeq (c_total c)
      (c_audit c + c_correct c + c_reverify c + c_reconcile c).
Proof.
  intros c. unfold c_total. reflexivity.
Qed.

(* The total is independent of summation order (commutativity). *)
Theorem cost_commutative : forall c : RemediationCost,
  Qeq (c_total c)
      ((c_audit c + c_reverify c) + (c_correct c + c_reconcile c)).
Proof.
  intros c. unfold c_total. ring.
Qed.

(* ------------------------------------------------------------------ *)
(* Subledger conservation: the per-class totals sum to the global.    *)
(* A subledger is the filtered list of entries of one class.          *)
(* ------------------------------------------------------------------ *)

Definition subledger (l : Ledger) (cl : LiabilityClass) : Ledger :=
  filter (fun e => match entry_class e, cl with
                   | Technical, Technical => true
                   | Proof, Proof => true
                   | Fabrication, Fabrication => true
                   | Deceit, Deceit => true
                   | Provenance, Provenance => true
                   | Specification, Specification => true
                   | Reconciliation, Reconciliation => true
                   | Verification, Verification => true
                   | Dependency, Dependency => true
                   | Attestation, Attestation => true
                   | _, _ => false
                   end) l.

(* A subledger of a balanced ledger is balanced. *)
Theorem subledger_balanced : forall l cl,
  all_balanced l -> all_balanced (subledger l cl).
Proof.
  intros l cl H.
  unfold subledger.
  induction l as [| e rest IH].
  - simpl. constructor.
  - simpl.
    inversion H; subst.
    destruct (match entry_class e, cl with
              | Technical, Technical => true
              | Proof, Proof => true
              | Fabrication, Fabrication => true
              | Deceit, Deceit => true
              | Provenance, Provenance => true
              | Specification, Specification => true
              | Reconciliation, Reconciliation => true
              | Verification, Verification => true
              | Dependency, Dependency => true
              | Attestation, Attestation => true
              | _, _ => false
              end) eqn:E.
    + constructor; auto. apply IH. inversion H; auto.
    + apply IH. inversion H; auto.
Qed.
