(* RoundingBounds.v — exactness: Q addition, subtraction and *)
(* multiplication-by-then-division introduce zero rounding error. *)
(* There is no rounding in Q. A cents-rounding bound (floor to 1/100 *)
(* with error < 1/100) is open proof debt, not proved here. *)
(* SPDX-License-Identifier: AGPL-3.0-only *)
(* Copyright (C) 2026 AHMADALIPARR *)

From Coq Require Import QArith Qring.
From SovereignFinance Require Import LedgerConservation.
Open Scope Q_scope.

Theorem q_add_sub_cancel :
  forall a b : Q, (a + b - b == a)%Q.
Proof. intros. ring. Qed.

Theorem q_add_exact :
  forall a b : Q, ((a + b) - (a + b) == 0)%Q.
Proof. intros. ring. Qed.

Theorem q_mul_div_cancel :
  forall a b : Q, ~ (b == 0)%Q -> (a * b / b == a)%Q.
Proof. intros a b Hb. field. exact Hb. Qed.

Theorem q_transfer_zero_error :
  forall a b x : Q,
    ((fst (qtransfer a b x) + snd (qtransfer a b x)) - (a + b) == 0)%Q.
Proof.
  intros a b x.
  rewrite qtransfer_conservation. ring.
Qed.

Print Assumptions q_add_sub_cancel.
Print Assumptions q_mul_div_cancel.
Print Assumptions q_transfer_zero_error.

(* Cents-floor rounding bounds (SF-006), including negative amounts.
   Flooring to cents means rounding down to a multiple of 1/100:
   cents_floor x = Qfloor (x * 100) / 100. Because Qfloor rounds
   toward -infinity, the error x - cents_floor x lies in [0, 1/100)
   for EVERY x -- positive, zero, or negative. The negative case is
   the hard one: e.g. x = -1/3 floors to -34/100, error 1/300. *)
(* SPDX-License-Identifier: AGPL-3.0-only *)
(* Copyright (C) 2026 AHMADALIPARR *)

From Coq Require Import Qround Lia.
Open Scope Q_scope.

Definition cents_floor (x : Q) : Q := (Qfloor (x * 100) # 100)%Q.

Lemma qfloor_le_q : forall q, ((Qfloor q # 1) <= q)%Q.
Proof. intros q. apply Qfloor_le. Qed.

Lemma qfloor_lt_q : forall q, (q < ((Qfloor q + 1) # 1))%Q.
Proof. intros q. apply Qlt_floor. Qed.

Lemma cents_floor_le : forall x, (cents_floor x <= x)%Q.
Proof.
  intros x. unfold cents_floor.
  assert (Hle : ((Qfloor (x * 100) # 1) <= x * 100)%Q)
    by apply qfloor_le_q.
  assert (H100 : (0 <= / 100)%Q).
  { apply Qinv_le_0_compat. unfold Qle. simpl. lia. }
  assert (Hmul : ((Qfloor (x * 100) # 1) * / 100
                  <= (x * 100) * / 100)%Q).
  { apply Qmult_le_compat_r; assumption. }
  assert (E1 : ((Qfloor (x * 100) # 1) * / 100
                == (Qfloor (x * 100) # 100))%Q)
    by (unfold Qeq; simpl; lia).
  assert (E2 : ((x * 100) * / 100 == x)%Q) by field.
  rewrite E1, E2 in Hmul. exact Hmul.
Qed.

Lemma cents_floor_lt : forall x, (x < cents_floor x + 1 / 100)%Q.
Proof.
  intros x. unfold cents_floor.
  assert (Hlt : (x * 100 < ((Qfloor (x * 100) + 1) # 1))%Q)
    by apply qfloor_lt_q.
  assert (H100 : (0 < / 100)%Q).
  { apply Qinv_lt_0_compat. unfold Qlt. simpl. lia. }
  assert (Hmul : ((x * 100) * / 100
                  < ((Qfloor (x * 100) + 1) # 1) * / 100)%Q).
  { apply Qmult_lt_compat_r; assumption. }
  assert (E1 : ((x * 100) * / 100 == x)%Q) by field.
  assert (E2 : (((Qfloor (x * 100) + 1) # 1) * / 100
                == (Qfloor (x * 100) # 100) + 1 / 100)%Q)
    by (unfold Qeq; simpl; lia).
  rewrite E1, E2 in Hmul. exact Hmul.
Qed.

Theorem cents_floor_error_nonneg :
  forall x, (0 <= x - cents_floor x)%Q.
Proof.
  intros x.
  apply (proj1 (Qle_minus_iff (cents_floor x) x)).
  apply cents_floor_le.
Qed.

Theorem cents_floor_error_lt :
  forall x, (x - cents_floor x < 1 / 100)%Q.
Proof.
  intros x.
  assert (H := cents_floor_lt x).
  apply (proj1 (Qlt_minus_iff x (cents_floor x + 1 / 100))) in H.
  apply (proj2 (Qlt_minus_iff (x - cents_floor x) (1 / 100))).
  assert (Heq : (1 / 100 + - (x - cents_floor x)
                 == cents_floor x + 1 / 100 + - x)%Q) by ring.
  rewrite Heq. exact H.
Qed.

(* Concrete examples: positive and NEGATIVE amounts. *)
Example cents_floor_pos_example :
  (cents_floor (1 # 150) == 0)%Q.
Proof. vm_compute. reflexivity. Qed.

Example cents_floor_neg_example :
  (cents_floor (-1 # 3) == (-34 # 100))%Q.
Proof. vm_compute. reflexivity. Qed.

Example cents_floor_neg_error_example :
  (0 <= (-1 # 3) - cents_floor (-1 # 3)
   /\ (-1 # 3) - cents_floor (-1 # 3) < 1 / 100)%Q.
Proof.
  split.
  - apply cents_floor_error_nonneg.
  - apply cents_floor_error_lt.
Qed.

(* NEGATIVE regression test: the 1/100 bound is tight. A bound of
   1/200 is FALSE: x = 1/150 floors to 0, error 1/150 > 1/200. *)
Theorem cents_floor_bound_tight :
  ~ (forall x : Q, (x - cents_floor x < 1 / 200)%Q).
Proof.
  intros H. specialize (H (1 # 150)).
  assert (Hcf : (cents_floor (1 # 150) == 0)%Q).
  { vm_compute. reflexivity. }
  rewrite Hcf in H.
  assert (Heq : ((1 # 150) - 0 == (1 # 150))%Q) by ring.
  rewrite Heq in H.
  vm_compute in H. unfold Qlt in H. simpl in H. discriminate.
Qed.

Print Assumptions cents_floor_error_nonneg.
Print Assumptions cents_floor_error_lt.
Print Assumptions cents_floor_bound_tight.

(* Print Assumptions for the remaining theorems/lemmas. *)
Print Assumptions cents_floor_le.
Print Assumptions cents_floor_lt.
Print Assumptions cents_floor_neg_error_example.
Print Assumptions cents_floor_neg_example.
Print Assumptions cents_floor_pos_example.
Print Assumptions q_add_exact.
Print Assumptions qfloor_le_q.
Print Assumptions qfloor_lt_q.
