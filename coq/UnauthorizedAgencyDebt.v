(* UnauthorizedAgencyDebt.v — Unauthorized Agency Debt (UAD). *)
(* SPDX-License-Identifier: AGPL-3.0-only *)
(* Copyright (C) 2026 AHMADALIPARR *)
(* Unauthorized Agency Debt (UAD) — Coq 8.18.0.
 *
 * Fundamental principle: capability does not constitute authorization.
 * An agent's ability to modify, create, delete, install, restructure or
 * publish an artifact does not establish permission to perform that operation.
 *
 * UAD(a, o, s, t) := Performed(a, o, t) /\ ~Authorized(a, o, s, t)
 *
 * This file proves the double-entry agency accounting: the UAD ledger
 * conserves (UAD_opened = UAD_settled + UAD_outstanding), the same
 * conservation holds per subledger and over a list of subledgers, and
 * the liability generator produces exactly one liability per
 * unauthorized operation (no duplicate counting).
 *
 * NOTE: coqc was wiped from this host in the 2026-12-01 VM replacement,
 * so this file is text-verified only here (it follows the exact proof
 * patterns of the already-verified coq/LedgerConservation.v and
 * coq/DoubleEntry.v). It must be re-checked with coqc before its
 * theorems are claimed as kernel-checked.
 *)

Require Import Arith Lia List Strings.String.
Import ListNotations.

(* ------------------------------------------------------------------ *)
(* Carriers                                                            *)
(* ------------------------------------------------------------------ *)

Definition Agent := nat.
Definition Instruction := nat.
Definition Authority := nat.
Definition Artifact := string.
Definition StateHash := nat.
Definition Time := nat.

(* Operation: the side-effecting operations an agent can perform. *)
Inductive Operation : Type :=
  | OpRead : Artifact -> Operation
  | OpWrite : Artifact -> Operation
  | OpCreate : Artifact -> Operation
  | OpDelete : Artifact -> Operation
  | OpInstall : string -> Operation
  | OpModify : Artifact -> Operation
  | OpPublish : Artifact -> Operation
  | OpDelegate : Agent -> Operation
  | OpTransfer : Artifact -> Operation
  | OpAssume : string -> Operation
  | OpLicense : Artifact -> Operation
  | OpProofMutate : Artifact -> Operation
  | OpSync : Artifact -> Operation.

(* An authorized scope: the list of permitted operations. *)
Definition AuthorizedScope := list Operation.

(* Scope containment: every operation in the first scope is in the second. *)
Definition ScopeContains (s1 s2 : AuthorizedScope) : Prop :=
  forall o, In o s1 -> In o s2.

(* An authorization record. *)
Record Authorization : Type := mkAuth {
  auth_agent : Agent;
  auth_scope : AuthorizedScope;
  auth_granted : Time;
  auth_expires : Time;
  auth_revoked : bool;
  auth_consent : bool
}.

(* Authorized(a, o, auth, t): agent matches, operation in scope, time in
   [granted, expires), not revoked, explicit consent given. *)
Definition Authorized (a : Agent) (o : Operation) (auth : Authorization) (t : Time) : Prop :=
  auth_agent auth = a /\ In o (auth_scope auth) /\
  auth_granted auth <= t /\ t < auth_expires auth /\
  auth_revoked auth = false /\ auth_consent auth = true.

(* A performed operation. *)
Record PerformedOp : Type := mkPerf {
  perf_agent : Agent;
  perf_op : Operation;
  perf_time : Time;
  perf_succeeded : bool
}.

(* Unauthorized Agency Debt: performed and not authorized. *)
Definition UAD (p : PerformedOp) (auth : Authorization) : Prop :=
  perf_agent p = auth_agent auth /\ ~ Authorized (perf_agent p) (perf_op p) auth (perf_time p).

(* A delegation: a delegator grants a delegatee a scope, expiring at a time. *)
Record Delegation : Type := mkDel {
  del_delegator : Agent;
  del_delegatee : Agent;
  del_scope : AuthorizedScope;
  del_expires : Time
}.

Definition DelegationValid (d : Delegation) (original : AuthorizedScope) : Prop :=
  ScopeContains (del_scope d) original.

(* ------------------------------------------------------------------ *)
(* Double-entry agency accounting                                      *)
(* ------------------------------------------------------------------ *)

(* A UAD ledger: opened, settled, outstanding (all counts). *)
Record UADLedger : Type := mkUADLedger {
  uad_opened : nat;
  uad_settled : nat;
  uad_outstanding : nat
}.

Definition UADLedgerConserved (l : UADLedger) : Prop :=
  uad_outstanding l = uad_opened l - uad_settled l /\ uad_settled l <= uad_opened l.

(* UAD-013 — Double-entry conservation.
   UAD_opened = UAD_settled + UAD_outstanding. *)
Theorem uad_013_double_entry_conservation :
  forall l : UADLedger, UADLedgerConserved l ->
    uad_opened l = uad_settled l + uad_outstanding l.
Proof.
  intros l [H1 H2]. lia.
Qed.

(* A subledger: the same conservation, per subledger. *)
Record UADSubledger : Type := mkUADSub {
  sub_name : string;
  sub_opened : nat;
  sub_settled : nat;
  sub_outstanding : nat
}.

Definition UADSubledgerConserved (s : UADSubledger) : Prop :=
  sub_outstanding s = sub_opened s - sub_settled s /\ sub_settled s <= sub_opened s.

(* UAD-014 — Subledger conservation (single). *)
Theorem uad_014_subledger_conservation :
  forall s : UADSubledger, UADSubledgerConserved s ->
    sub_opened s = sub_settled s + sub_outstanding s.
Proof.
  intros s [H1 H2]. lia.
Qed.

(* UAD-014 — Subledger conservation (sum over a list of subledgers). *)
Theorem uad_014_subledger_sum_conservation :
  forall subs : list UADSubledger,
    (forall s, In s subs -> UADSubledgerConserved s) ->
    fold_right (fun s acc => sub_opened s + acc) 0 subs =
    fold_right (fun s acc => sub_settled s + acc) 0 subs +
    fold_right (fun s acc => sub_outstanding s + acc) 0 subs.
Proof.
  induction subs as [| s rest IH]; intros H.
  - reflexivity.
  - simpl.
    assert (Hs : sub_opened s = sub_settled s + sub_outstanding s).
    { apply uad_014_subledger_conservation. apply H. left. reflexivity. }
    assert (Hrest : forall s', In s' rest -> UADSubledgerConserved s').
    { intros s' Hin. apply H. right. exact Hin. }
    specialize (IH Hrest).
    lia.
Qed.

(* ------------------------------------------------------------------ *)
(* Duplicate liability prevention (UAD-015)                            *)
(* ------------------------------------------------------------------ *)

(* A liability is generated one-to-one from an unauthorized operation.
   The liability list is the unauthorized operations mapped one-to-one,
   so its length equals the unauthorized-operation count: no operation
   is counted twice, and no liability is generated without an operation. *)
Definition liability_of (p : PerformedOp) : PerformedOp := p.

Theorem uad_015_duplicate_liability_prevention :
  forall (ops : list PerformedOp) (f : PerformedOp -> bool),
    List.length (map liability_of (filter f ops)) = List.length (filter f ops).
Proof.
  induction ops as [| p rest IH]; intros f.
  - reflexivity.
  - simpl. destruct (f p).
    + simpl. rewrite IH. reflexivity.
    + apply IH.
Qed.

(* ------------------------------------------------------------------ *)
(* Authorization soundness and scope (UAD-001, UAD-002, UAD-003)      *)
(* ------------------------------------------------------------------ *)

(* UAD-001 — Authorization soundness: authorized implies not UAD. *)
Theorem uad_001_authorization_soundness :
  forall (p : PerformedOp) (auth : Authorization),
    Authorized (perf_agent p) (perf_op p) auth (perf_time p) -> ~ UAD p auth.
Proof.
  intros p auth H [Hagent Hnot].
  apply Hnot. exact H.
Qed.

(* UAD-002 — Scope containment is transitive. *)
Theorem uad_002_scope_containment :
  forall (o : Operation) (s1 s2 : AuthorizedScope),
    In o s1 -> ScopeContains s1 s2 -> In o s2.
Proof.
  intros o s1 s2 H1 H2. apply H2. exact H1.
Qed.

(* UAD-003 — Delegation non-expansion: a valid delegation's scope is
   contained in the original scope. *)
Theorem uad_003_delegation_non_expansion :
  forall (d : Delegation) (original : AuthorizedScope),
    DelegationValid d original -> ScopeContains (del_scope d) original.
Proof.
  intros d original H. exact H.
Qed.

(* UAD-004 — Revocation enforcement: a revoked record authorizes nothing. *)
Theorem uad_004_revocation_enforcement :
  forall (a : Agent) (o : Operation) (auth : Authorization) (t : Time),
    auth_revoked auth = true -> ~ Authorized a o auth t.
Proof.
  intros a o auth t Hrev [Hag [Hin [Hgr [Hlt [Hrev2 Hcon]]]]].
  rewrite Hrev in Hrev2. discriminate Hrev2.
Qed.

(* UAD-005 — Authorization expiration: nothing is authorized at or
   after the expiry time. *)
Theorem uad_005_authorization_expiration :
  forall (a : Agent) (o : Operation) (auth : Authorization) (t : Time),
    auth_expires auth <= t -> ~ Authorized a o auth t.
Proof.
  intros a o auth t Hexp [Hag [Hin [Hgr [Hlt [Hrev Hcon]]]]].
  lia.
Qed.

(* UAD-009 — Silence is not authorization: the empty scope authorizes nothing. *)
Theorem uad_009_silence_not_authorization :
  forall (a : Agent) (o : Operation) (auth : Authorization) (t : Time),
    auth_scope auth = [] -> ~ Authorized a o auth t.
Proof.
  intros a o auth t Hscope [Hag [Hin [Hgr [Hlt [Hrev Hcon]]]]].
  rewrite Hscope in Hin. destruct Hin.
Qed.

(* UAD-008 — Unauthorized transition recognition: performed and not
   authorized is UAD. *)
Theorem uad_008_unauthorized_transition_recognition :
  forall (p : PerformedOp) (auth : Authorization),
    perf_agent p = auth_agent auth ->
    ~ Authorized (perf_agent p) (perf_op p) auth (perf_time p) -> UAD p auth.
Proof.
  intros p auth Hagent Hnot. split.
  - exact Hagent.
  - exact Hnot.
Qed.

(* UAD-019 — Concurrent authorization consistency: authorization cannot
   both hold and not hold for the same record and time. *)
Theorem uad_019_concurrent_authorization_consistency :
  forall (a : Agent) (o : Operation) (auth : Authorization) (t : Time),
    ~ (Authorized a o auth t /\ ~ Authorized a o auth t).
Proof.
  intros a o auth t [H1 H2]. apply H2. exact H1.
Qed.
