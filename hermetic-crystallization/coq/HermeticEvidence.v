(* Hermetic Crystallization — Fabrication Confirmation Debt kernel.
   Status: UNCHECKED (coqc unavailable on this machine).
   No Admitted. No axioms.
   A claim carries its evidence as a list of evidence identifiers.
   A confirmation is admissible only when the evidence is present,
   distinct from the claim itself (non-circular), and repetition of an
   entry adds no new evidence. These are the formal counterparts of
   the FCD invariants: repetition does not create evidence; circular
   confirmation does not discharge an obligation. *)

Require Import Arith List Lia.
Import ListNotations.

Record Claim : Type := mkClaim {
  cid : nat;
  evidence : list nat
}.

Definition confirms (c : Claim) (e : nat) : Prop :=
  In e (evidence c) /\ e <> cid c.

Definition noncircular (c : Claim) : Prop :=
  ~ In (cid c) (evidence c).

Theorem confirm_not_self : forall c e,
  confirms c e -> e <> cid c.
Proof. intros c e [H _]. exact H. Qed.

Theorem circular_rejected : forall c,
  In (cid c) (evidence c) -> ~ confirms c (cid c).
Proof.
  intros c Hin [H1 H2]. apply H2. reflexivity.
Qed.

Theorem noncircular_no_self_confirm : forall c,
  noncircular c -> ~ confirms c (cid c).
Proof.
  intros c Hnc [H1 H2]. apply Hnc. exact H1.
Qed.

Theorem repetition_neutral : forall c e,
  confirms c e -> confirms (mkClaim (cid c) (evidence c ++ [e])) e.
Proof.
  intros c e [H1 H2]. split.
  - apply in_or_app. left. exact H1.
  - exact H2.
Qed.

Theorem repetition_adds_nothing : forall c e,
  In e (evidence c) -> In e (evidence c ++ [e]).
Proof.
  intros c e H. apply in_or_app. left. exact H.
Qed.

(* Theorems in this file: 5. Verified by kernel: 0 (UNCHECKED). *)
