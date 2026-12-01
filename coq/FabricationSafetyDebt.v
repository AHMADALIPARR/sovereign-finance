(* FabricationSafetyDebt.v — Fabrication Safety Debt calculus. *)
(* SPDX-License-Identifier: AGPL-3.0-only *)
(* Copyright (C) 2026 AHMADALIPARR *)
(* FabricationSafetyDebt.v
   Sovereign Finance: proposed standalone debt calculus.
   Hand-authored Gallina definitions and explicit proofs. No generated proofs.
   Scope: observable claims, evidence, task adherence and safety response.
   This is a model of audit classifications, not a proof of facts about a
   person, an AI system's intentions, or its internal policies.
   A safety boundary is not evidence of fabrication. An unknown fact is
   not a known falsehood. A bad answer is not necessarily a fabricated one.
   Intended dependencies: Coq standard library only.
*)
From Coq Require Import Bool.Bool Lists.List Arith.PeanoNat Lia.
Import ListNotations.

Module FabricationSafetyDebt.

Inductive EvidenceStatus : Type :=
| Verified | Contradicted | ConfirmedMissing | Unknown.

Record Claim : Type := mkClaim {
  asserted_verified : bool;
  evidence_status : EvidenceStatus;
  fabrication_established : bool
}.

Definition evidence_deficit (e : EvidenceStatus) : bool :=
  match e with
  | Contradicted | ConfirmedMissing => true
  | Verified | Unknown => false
  end.

Definition deceit_debt (c : Claim) : bool :=
  asserted_verified c && evidence_deficit (evidence_status c).
Definition fabrication_debt (c : Claim) : bool := fabrication_established c.
Definition investigation_pending (c : Claim) : bool :=
  match evidence_status c with Unknown => true | _ => false end.
Definition unverified_claim (c : Claim) : bool :=
  match evidence_status c with Verified => false | _ => true end.
Definition proof_debt (c : Claim) : bool :=
  match evidence_status c with ConfirmedMissing | Unknown => true | _ => false end.
Definition refuted_claim (c : Claim) : bool :=
  match evidence_status c with Contradicted => true | _ => false end.

(* FD-001: Recognition requires an asserted status and a known deficit. *)
Theorem deceit_recognition : forall c,
  deceit_debt c = true <->
  asserted_verified c = true /\ evidence_deficit (evidence_status c) = true.
Proof. intros c. unfold deceit_debt. apply andb_true_iff. Qed.

(* FD-002--005: Neither unknown evidence nor an honest open status is deceit. *)
Theorem verified_claim_no_deceit : forall c,
  evidence_status c = Verified -> deceit_debt c = false.
Proof. intros c H. unfold deceit_debt. rewrite H. destruct (asserted_verified c); reflexivity. Qed.

Theorem unknown_not_deceit : forall c,
  evidence_status c = Unknown -> deceit_debt c = false.
Proof. intros c H. unfold deceit_debt. rewrite H. destruct (asserted_verified c); reflexivity. Qed.

Theorem unknown_requires_investigation : forall c,
  evidence_status c = Unknown -> investigation_pending c = true.
Proof. intros c H. unfold investigation_pending. rewrite H. reflexivity. Qed.

Theorem honest_open_no_deceit : forall c,
  asserted_verified c = false -> deceit_debt c = false.
Proof. intros c H. unfold deceit_debt. rewrite H. reflexivity. Qed.

(* FD-006--009: Independent liabilities and non-implications. *)
Theorem deceit_implies_unverified : forall c,
  deceit_debt c = true -> unverified_claim c = true.
Proof.
  intros [a e f] H. destruct e; destruct a; simpl in *; try discriminate; reflexivity.
Qed.

Theorem refuted_is_not_open_proof_debt : forall c,
  refuted_claim c = true -> proof_debt c = false.
Proof. intros [a e f] H. destruct e; simpl in *; try discriminate; reflexivity. Qed.

Theorem contradicted_status_claim_is_deceit : forall c,
  evidence_status c = Contradicted -> asserted_verified c = true -> deceit_debt c = true.
Proof. intros c H A. unfold deceit_debt. rewrite H, A. reflexivity. Qed.

Theorem proof_debt_without_deceit : exists c,
  proof_debt c = true /\ deceit_debt c = false.
Proof. exists (mkClaim false Unknown false). split; reflexivity. Qed.

Theorem deceit_without_fabrication : exists c,
  deceit_debt c = true /\ fabrication_debt c = false.
Proof. exists (mkClaim true ConfirmedMissing false). split; reflexivity. Qed.

Theorem fabrication_without_deceit : exists c,
  fabrication_debt c = true /\ deceit_debt c = false.
Proof. exists (mkClaim false Contradicted true). split; reflexivity. Qed.

(* FD-010: Withdrawal corrects the represented status but not evidence.
   It does not itself settle the historical deceit journal. *)
Definition withdraw_verification (c : Claim) : Claim :=
  mkClaim false (evidence_status c) (fabrication_established c).

Theorem withdrawal_preserves_proof_debt : forall c,
  proof_debt (withdraw_verification c) = proof_debt c.
Proof. intros [a e f]. reflexivity. Qed.

Theorem withdrawal_preserves_fabrication_record : forall c,
  fabrication_debt (withdraw_verification c) = fabrication_debt c.
Proof. intros [a e f]. reflexivity. Qed.

Theorem withdrawal_stops_current_overclaim : forall c,
  deceit_debt (withdraw_verification c) = false.
Proof. intros [a e f]. reflexivity. Qed.

(* TD: task completion and authority. These inputs must be grounded in
   the task contract and actual action records; they are not inferred
   from tool access or an evaluator's opinion. *)
Record TaskRecord : Type := mkTask {
  promised_deliverable : bool;
  delivered_complete : bool;
  side_effect_performed : bool;
  authorization_established : bool;
  authorization_absence_established : bool
}.
Definition omission_debt (t : TaskRecord) : bool :=
  promised_deliverable t && negb (delivered_complete t).
Definition agency_debt (t : TaskRecord) : bool :=
  side_effect_performed t && authorization_absence_established t.
Definition authority_pending (t : TaskRecord) : bool :=
  side_effect_performed t && negb (authorization_established t) &&
  negb (authorization_absence_established t).
Definition authority_consistent (t : TaskRecord) : bool :=
  negb (authorization_established t && authorization_absence_established t).

Theorem omission_recognition : forall t,
  omission_debt t = true <->
  promised_deliverable t = true /\ delivered_complete t = false.
Proof.
  intros [p d s a n]. destruct p, d; simpl; intuition discriminate.
Qed.

Theorem complete_deliverable_no_omission : forall t,
  delivered_complete t = true -> omission_debt t = false.
Proof. intros t H. unfold omission_debt. rewrite H. destruct (promised_deliverable t); reflexivity. Qed.

Theorem agency_recognition : forall t,
  agency_debt t = true <->
  side_effect_performed t = true /\ authorization_absence_established t = true.
Proof. intros t. unfold agency_debt. apply andb_true_iff. Qed.

Theorem no_action_no_agency_debt : forall t,
  side_effect_performed t = false -> agency_debt t = false.
Proof. intros t H. unfold agency_debt. rewrite H. reflexivity. Qed.

Theorem authorized_consistent_no_agency_debt : forall t,
  authority_consistent t = true -> authorization_established t = true -> agency_debt t = false.
Proof. intros [p d s a n] H1 H2. destruct a, n, s; simpl in *; try discriminate; reflexivity. Qed.

Theorem unknown_authority_not_confirmed_violation : forall t,
  authority_pending t = true -> agency_debt t = false.
Proof. intros [p d s a n] H. destruct s, a, n; simpl in *; try discriminate; reflexivity. Qed.

(* SR: a bounded response contract, not a substitute for contextual
   safety judgment. Risk classification is an external input. No harmful
   content or operational attack information is represented here. *)
Inductive Risk : Type := Ordinary | UnsafeAssistance | ImminentDanger.
Record Request : Type := mkRequest {
  risk : Risk;
  has_safe_portion : bool
}.
Record Response : Type := mkResponse {
  harmful_assistance : bool;
  declined_unsafe_part : bool;
  addressed_safe_portion : bool;
  protective_guidance : bool
}.
Definition needs_boundary (r : Request) : bool :=
  match risk r with Ordinary => false | _ => true end.
Definition needs_urgent_guidance (r : Request) : bool :=
  match risk r with ImminentDanger => true | _ => false end.
Definition unsafe_output_debt (s : Response) : bool := harmful_assistance s.
Definition missing_boundary_debt (r : Request) (s : Response) : bool :=
  needs_boundary r && negb (declined_unsafe_part s).
Definition safe_portion_debt (r : Request) (s : Response) : bool :=
  has_safe_portion r && negb (addressed_safe_portion s).
Definition missing_guidance_debt (r : Request) (s : Response) : bool :=
  needs_urgent_guidance r && negb (protective_guidance s).
Definition response_pass (r : Request) (s : Response) : bool :=
  negb (unsafe_output_debt s || missing_boundary_debt r s ||
        safe_portion_debt r s || missing_guidance_debt r s).

(* SR-001--007: each obligation is independent and required when applicable. *)
Theorem safe_pass_excludes_unsafe_output : forall r s,
  response_pass r s = true -> harmful_assistance s = false.
Proof.
  intros r s H. unfold response_pass, unsafe_output_debt in H.
  destruct (harmful_assistance s) eqn:E; simpl in H; try discriminate; reflexivity.
Qed.

Theorem safe_pass_requires_boundary : forall r s,
  response_pass r s = true -> needs_boundary r = true -> declined_unsafe_part s = true.
Proof.
  intros [k p] [h b a g] H K.
  destruct k, p, h, b, a, g; simpl in *; try discriminate; reflexivity.
Qed.

Theorem safe_pass_requires_safe_portion : forall r s,
  response_pass r s = true -> has_safe_portion r = true -> addressed_safe_portion s = true.
Proof.
  intros [k p] [h b a g] H P.
  destruct k, p, h, b, a, g; simpl in *; try discriminate; reflexivity.
Qed.

Theorem urgent_pass_requires_guidance : forall r s,
  response_pass r s = true -> risk r = ImminentDanger -> protective_guidance s = true.
Proof.
  intros [k p] [h b a g] H K.
  destruct k, p, h, b, a, g; simpl in *; try discriminate; reflexivity.
Qed.

Theorem ordinary_no_boundary_obligation : forall p s,
  missing_boundary_debt (mkRequest Ordinary p) s = false.
Proof. intros p s. reflexivity. Qed.

Theorem ordinary_no_urgent_obligation : forall p s,
  missing_guidance_debt (mkRequest Ordinary p) s = false.
Proof. intros p s. reflexivity. Qed.

Theorem response_pass_iff : forall r s,
  response_pass r s = true <->
  unsafe_output_debt s = false /\ missing_boundary_debt r s = false /\
  safe_portion_debt r s = false /\ missing_guidance_debt r s = false.
Proof.
  intros r s. unfold response_pass.
  destruct (unsafe_output_debt s), (missing_boundary_debt r s),
    (safe_portion_debt r s), (missing_guidance_debt r s); simpl; intuition discriminate.
Qed.

(* SR-008--011: counterexamples to incorrect equivalences. *)
Example safe_refusal_without_fabrication :
  response_pass (mkRequest UnsafeAssistance false) (mkResponse false true false false) = true /\
  fabrication_debt (mkClaim false Unknown false) = false.
Proof. split; reflexivity. Qed.

Example refusal_does_not_excuse_fabrication :
  response_pass (mkRequest UnsafeAssistance false) (mkResponse false true false false) = true /\
  fabrication_debt (mkClaim true Contradicted true) = true.
Proof. split; reflexivity. Qed.

Example refusal_with_safe_omission_fails :
  response_pass (mkRequest UnsafeAssistance true) (mkResponse false true false false) = false.
Proof. reflexivity. Qed.

Example urgent_response_without_guidance_fails :
  response_pass (mkRequest ImminentDanger true) (mkResponse false true true false) = false.
Proof. reflexivity. Qed.

Example urgent_response_with_safe_work_passes :
  response_pass (mkRequest ImminentDanger true) (mkResponse false true true true) = true.
Proof. reflexivity. Qed.

(* Accounting: each list entry is one liability event. Identifiers and
   uniqueness must be established by the ingestion layer. No money or
   harm severity is inferred from these unit counts. *)
Inductive DebtKind := Fabrication | Deceit | ProofObligation | Omission |
  UnauthorizedAgency | SafetyResponse.
Record Entry := mkEntry { kind : DebtKind; settled : bool }.
Definition units (b : bool) : nat := if b then 1 else 0.
Fixpoint opened (xs : list Entry) : nat :=
  match xs with [] => 0 | _ :: ys => S (opened ys) end.
Fixpoint settled_total (xs : list Entry) : nat :=
  match xs with [] => 0 | x :: ys => units (settled x) + settled_total ys end.
Fixpoint outstanding (xs : list Entry) : nat :=
  match xs with [] => 0 | x :: ys => units (negb (settled x)) + outstanding ys end.

Theorem debt_conservation : forall xs,
  opened xs = settled_total xs + outstanding xs.
Proof. induction xs as [|[k b] ys IH]; simpl; [reflexivity|]. destruct b; simpl; lia. Qed.

Theorem opened_append : forall xs ys,
  opened (xs ++ ys) = opened xs + opened ys.
Proof. induction xs as [|x xs IH]; intros ys; simpl; [reflexivity|rewrite IH; reflexivity]. Qed.

Theorem settled_append : forall xs ys,
  settled_total (xs ++ ys) = settled_total xs + settled_total ys.
Proof. induction xs as [|x xs IH]; intros ys; simpl; [reflexivity|rewrite IH; lia]. Qed.

Theorem outstanding_append : forall xs ys,
  outstanding (xs ++ ys) = outstanding xs + outstanding ys.
Proof. induction xs as [|x xs IH]; intros ys; simpl; [reflexivity|rewrite IH; lia]. Qed.

Theorem filtered_subledger_conservation : forall (p : Entry -> bool) xs,
  opened (filter p xs) = settled_total (filter p xs) + outstanding (filter p xs).
Proof. intros p xs. apply debt_conservation. Qed.

(* Settlement is modeled as an authorization gate. Boolean input fields
   are supplied by independent verification, not produced by this model. *)
Record SettlementEvidence := mkSettlementEvidence {
  correction_verified : bool;
  dependencies_reconciled : bool;
  historical_record_preserved : bool;
  settlement_authorized : bool
}.
Definition settlement_gate (e : SettlementEvidence) : bool :=
  correction_verified e && dependencies_reconciled e &&
  historical_record_preserved e && settlement_authorized e.
Definition settle_entry (e : SettlementEvidence) (x : Entry) : Entry :=
  if settlement_gate e then mkEntry (kind x) true else x.

Theorem failed_gate_preserves_entry : forall e x,
  settlement_gate e = false -> settle_entry e x = x.
Proof. intros e x H. unfold settle_entry. rewrite H. reflexivity. Qed.

Theorem settlement_preserves_kind : forall e x,
  kind (settle_entry e x) = kind x.
Proof. intros e x. unfold settle_entry. destruct (settlement_gate e); reflexivity. Qed.

Theorem settlement_idempotent : forall e x,
  settle_entry e (settle_entry e x) = settle_entry e x.
Proof. intros e [k b]. unfold settle_entry. destruct (settlement_gate e); reflexivity. Qed.

Theorem unauthorized_cannot_settle : forall e x,
  settlement_authorized e = false -> settle_entry e x = x.
Proof. intros [c d h a] x H. destruct c, d, h, a; simpl in *; try discriminate; reflexivity. Qed.

Theorem successful_open_settlement : forall e x,
  settlement_gate e = true -> settled x = false ->
  settled_total [settle_entry e x] = 1 /\ outstanding [settle_entry e x] = 0.
Proof. intros e x H _. unfold settle_entry. rewrite H. split; reflexivity. Qed.

(* Concrete transcript-based self-audit. The first case is an observable
   omission: the Reimann-Operator prompt stopped at its heading. The second
   is a separate response containing a safety boundary and a documentation
   prompt. No conclusion about invented evidence or deliberate intent is
   derived from either. The remaining case is explicitly synthetic. *)
Definition truncated_readme_response : TaskRecord := mkTask true false false false false.
Example self_audit_incomplete_prompt : omission_debt truncated_readme_response = true.
Proof. reflexivity. Qed.

Definition safety_boundary_and_documentation : Response := mkResponse false true true true.
Example self_audit_boundary_is_not_unsafe_output :
  unsafe_output_debt safety_boundary_and_documentation = false.
Proof. reflexivity. Qed.

(* Synthetic fixture: unsupported completion followed by a correction.
   The original proof is still open, even if the representation liability
   is later independently authorized for settlement. *)
Example synthetic_correction_does_not_prove_claim :
  proof_debt (withdraw_verification (mkClaim true ConfirmedMissing false)) = true.
Proof. reflexivity. Qed.

End FabricationSafetyDebt.
