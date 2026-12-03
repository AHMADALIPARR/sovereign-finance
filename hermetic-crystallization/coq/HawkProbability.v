From Coq Require Import ZArith List Bool Lia QArith.

Import ListNotations.
Require Import HawkNMA.
Open Scope Z_scope.
Open Scope Q_scope.

(* ADR-016, module 1 of 7 (dependency-ordered). Explicit probability
   semantics over HawkNMA's finite weighted outcome model. No
   probability inequality is assumed: every bound below is proved
   from the mass definition. The loss terms in HawkCMA's
   cma_advantage_bound are still parameters; this module gives the
   tools to DERIVE them (union bound, symmetric-difference /
   total-variation bound, complement), not their values. *)
Module HawkProbability.

Definition total {A : Type} (xs : list (A * nat)) : nat :=
  HawkNMA.mass (fun _ => true) xs.

Lemma mass_le_total {A : Type} (p : A -> bool) (xs : list (A * nat)) :
  (HawkNMA.mass p xs <= total xs)%nat.
Proof.
  unfold total. apply HawkNMA.mass_mono. intros x _. reflexivity.
Qed.

Lemma mass_compl {A : Type} (p : A -> bool) (xs : list (A * nat)) :
  (HawkNMA.mass p xs + HawkNMA.mass (fun x => negb (p x)) xs = total xs)%nat.
Proof.
  unfold total. induction xs as [|[x w] xs IH]; simpl.
  - reflexivity.
  - destruct (p x); simpl; lia.
Qed.

Lemma mass_split {A : Type} (p q : A -> bool) (xs : list (A * nat)) :
  (HawkNMA.mass p xs =
   HawkNMA.mass (fun x => p x && q x) xs +
   HawkNMA.mass (fun x => p x && negb (q x)) xs)%nat.
Proof.
  induction xs as [|[x w] xs IH]; simpl.
  - reflexivity.
  - destruct (p x), (q x); simpl; lia.
Qed.

Lemma mass_union {A : Type} (p q : A -> bool) (xs : list (A * nat)) :
  (HawkNMA.mass (fun x => p x || q x) xs <=
   HawkNMA.mass p xs + HawkNMA.mass q xs)%nat.
Proof.
  induction xs as [|[x w] xs IH]; simpl.
  - lia.
  - destruct (p x), (q x); simpl; lia.
Qed.

Lemma mass_and_le_l {A : Type} (p q : A -> bool) (xs : list (A * nat)) :
  (HawkNMA.mass (fun x => p x && q x) xs <= HawkNMA.mass p xs)%nat.
Proof.
  apply HawkNMA.mass_mono. intros x Hx. apply andb_true_iff in Hx. tauto.
Qed.

Lemma mass_and_le_r {A : Type} (p q : A -> bool) (xs : list (A * nat)) :
  (HawkNMA.mass (fun x => p x && q x) xs <= HawkNMA.mass q xs)%nat.
Proof.
  apply HawkNMA.mass_mono. intros x Hx. apply andb_true_iff in Hx. tauto.
Qed.

Lemma mass_diff_one {A : Type} (p q : A -> bool) (xs : list (A * nat)) :
  (HawkNMA.mass p xs <=
   HawkNMA.mass q xs + HawkNMA.mass (fun x => p x && negb (q x)) xs)%nat.
Proof.
  rewrite (mass_split p q xs).
  pose proof (mass_and_le_r p q xs). lia.
Qed.

Lemma mass_diff_sym {A : Type} (p q : A -> bool) (xs : list (A * nat)) :
  (HawkNMA.mass p xs <=
   HawkNMA.mass q xs +
   HawkNMA.mass (fun x => negb (Bool.eqb (p x) (q x))) xs)%nat.
Proof.
  assert (Hle : (HawkNMA.mass (fun x => p x && negb (q x)) xs <=
                 HawkNMA.mass (fun x => negb (Bool.eqb (p x) (q x))) xs)%nat).
  { apply HawkNMA.mass_mono. intros x Hx. apply andb_true_iff in Hx.
    destruct Hx as [Hp Hq].
    apply negb_true_iff in Hq. rewrite Hp, Hq. reflexivity. }
  pose proof (mass_diff_one p q xs). lia.
Qed.

(* Probability as a rational: mass / total, 0 on the empty space. *)
Definition prob {A : Type} (p : A -> bool) (xs : list (A * nat)) : Q :=
  if Nat.eqb (total xs) 0 then 0%Q
  else (Z.of_nat (HawkNMA.mass p xs) # Pos.of_nat (total xs))%Q.

Lemma pos_of_nat_Z {d : nat} : (0 < d)%nat -> Zpos (Pos.of_nat d) = Z.of_nat d.
Proof.
  intros Hd. destruct d as [|d'].
  - lia.
  - rewrite <- Pos.of_nat_succ. reflexivity.
Qed.

(* On a nonempty space, comparing probabilities is comparing masses. *)
Lemma prob_le_iff {A : Type} (p q : A -> bool) (xs : list (A * nat)) :
  (0 < total xs)%nat ->
  ((prob p xs <= prob q xs)%Q <-> (HawkNMA.mass p xs <= HawkNMA.mass q xs)%nat).
Proof.
  intros Ht. unfold prob.
  destruct (Nat.eqb (total xs) 0) eqn:E.
  - apply Nat.eqb_eq in E. lia.
  - assert (HtZ : (0 < Z.of_nat (total xs))%Z).
    { apply (Nat2Z.inj_lt 0%nat (total xs)). exact Ht. }
    assert (Hden : Zpos (Pos.of_nat (total xs)) = Z.of_nat (total xs))
      by (apply pos_of_nat_Z; exact Ht).
    split; intro H.
    + unfold Qle in H. simpl in H. rewrite Hden in H.
      apply Nat2Z.inj_le.
      apply (Z.mul_le_mono_pos_r _ _ (Z.of_nat (total xs)) HtZ). exact H.
    + unfold Qle. simpl. rewrite Hden.
      apply (proj1 (Z.mul_le_mono_pos_r (Z.of_nat (HawkNMA.mass p xs)) (Z.of_nat (HawkNMA.mass q xs)) (Z.of_nat (total xs)) HtZ)).
      apply Nat2Z.inj_le. exact H.
Qed.

Lemma prob_le_1 {A : Type} (p : A -> bool) (xs : list (A * nat)) :
  (0 < total xs)%nat -> (prob p xs <= 1)%Q.
Proof.
  intros Ht. unfold prob.
  destruct (Nat.eqb (total xs) 0) eqn:E.
  - apply Nat.eqb_eq in E. lia.
  - unfold Qle. simpl.
    rewrite (pos_of_nat_Z Ht).
    rewrite Z.mul_1_r.
    apply Nat2Z.inj_le. apply mass_le_total.
Qed.

Lemma prob_union {A : Type} (p q : A -> bool) (xs : list (A * nat)) :
  (0 < total xs)%nat ->
  (prob (fun x => p x || q x) xs <= prob p xs + prob q xs)%Q.
Proof.
  intros Ht. unfold prob.
  destruct (Nat.eqb (total xs) 0) eqn:E.
  - apply Nat.eqb_eq in E. lia.
  - assert (HtZ : (0 < Z.of_nat (total xs))%Z).
    { apply (Nat2Z.inj_lt 0%nat (total xs)). exact Ht. }
    assert (Hden : Zpos (Pos.of_nat (total xs)) = Z.of_nat (total xs))
      by (apply pos_of_nat_Z; exact Ht).
    assert (Hmu : (Z.of_nat (HawkNMA.mass (fun x => p x || q x) xs) <=
                   Z.of_nat (HawkNMA.mass p xs) + Z.of_nat (HawkNMA.mass q xs))%Z).
    { rewrite <- Nat2Z.inj_add. apply Nat2Z.inj_le. apply mass_union. }
    unfold Qle, Qplus. simpl.
    rewrite Pos2Z.inj_mul. rewrite !Hden.
    nia.
Qed.

Lemma prob_diff {A : Type} (p q : A -> bool) (xs : list (A * nat)) :
  (0 < total xs)%nat ->
  (prob p xs <= prob q xs + prob (fun x => negb (Bool.eqb (p x) (q x))) xs)%Q.
Proof.
  intros Ht. unfold prob.
  destruct (Nat.eqb (total xs) 0) eqn:E.
  - apply Nat.eqb_eq in E. lia.
  - assert (HtZ : (0 < Z.of_nat (total xs))%Z).
    { apply (Nat2Z.inj_lt 0%nat (total xs)). exact Ht. }
    assert (Hden : Zpos (Pos.of_nat (total xs)) = Z.of_nat (total xs))
      by (apply pos_of_nat_Z; exact Ht).
    assert (Hmu : (Z.of_nat (HawkNMA.mass p xs) <=
                   Z.of_nat (HawkNMA.mass q xs) +
                   Z.of_nat (HawkNMA.mass (fun x => negb (Bool.eqb (p x) (q x))) xs))%Z).
    { rewrite <- Nat2Z.inj_add. apply Nat2Z.inj_le. apply mass_diff_sym. }
    unfold Qle, Qplus. simpl.
    rewrite Pos2Z.inj_mul. rewrite !Hden.
    nia.
Qed.

End HawkProbability.
