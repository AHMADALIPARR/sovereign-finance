(* SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001 *)
(* FiniteField.v — ADR-035 Church-Chapel Arithmetic Correspondence.
   Clean field interface over NandBlackLinalg's nat field operations
   (fp_add / fp_sub / fp_mul / fp_pow / fp_inv), modular reduction
   correctness on Z, and trial-division primality of the Fermat primes
   17, 257, 65537, with concrete field instances at each. *)

Require Import Bool Lia Arith List Nat ZArith Znumtheory.
Import ListNotations.
Require Import NandBlackLinalg NandFermat FermatNumbers NandPocklington.

(* ---------- 1. Field laws, wrapping NandBlackLinalg ---------- *)

Lemma field_add_comm : forall a b p, (0 < p)%nat ->
  fp_add a b p = fp_add b a p.
Proof. intros a b p Hp. apply fp_add_comm. exact Hp. Qed.

Lemma field_add_assoc : forall a b c p, (0 < p)%nat ->
  (a < p)%nat -> (b < p)%nat -> (c < p)%nat ->
  fp_add (fp_add a b p) c p = fp_add a (fp_add b c p) p.
Proof. intros a b c p Hp Ha Hb Hc. apply fp_add_assoc; assumption. Qed.

Lemma field_mul_comm : forall a b p, (0 < p)%nat ->
  fp_mul a b p = fp_mul b a p.
Proof. intros a b p Hp. apply fp_mul_comm. exact Hp. Qed.

Lemma field_mul_assoc : forall a b c p, (0 < p)%nat ->
  fp_mul (fp_mul a b p) c p = fp_mul a (fp_mul b c p) p.
Proof. intros a b c p Hp. apply fp_mul_assoc. exact Hp. Qed.

Lemma field_mul_add_distr : forall a b c p, (0 < p)%nat ->
  (a < p)%nat -> (b < p)%nat ->
  fp_mul (fp_add a b p) c p = fp_add (fp_mul a c p) (fp_mul b c p) p.
Proof. intros a b c p Hp Ha Hb. apply fp_mul_add_distr; assumption. Qed.

Lemma field_add_0 : forall a p, (0 < p)%nat -> (a < p)%nat ->
  fp_add a 0 p = a.
Proof. intros a p Hp Ha. apply fp_add_0; assumption. Qed.

Lemma field_mul_1 : forall a p, (0 < p)%nat -> (a < p)%nat ->
  fp_mul a 1 p = a.
Proof. intros a p Hp Ha. apply fp_mul_1; assumption. Qed.

Lemma field_mul_0 : forall a p, (0 < p)%nat ->
  fp_mul a 0 p = 0%nat.
Proof. intros a p Hp. apply fp_mul_0. exact Hp. Qed.

Lemma field_sub_correct : forall a b p, (0 < p)%nat ->
  (a < p)%nat -> (b < p)%nat ->
  fp_add (fp_sub a b p) b p = a.
Proof. intros a b p Hp Ha Hb. apply fp_sub_correct; assumption. Qed.

(* ---------- 2. The inverse, unconditional for primes ---------- *)

Lemma field_inv : forall a p, (2 <= p)%nat ->
  prime (Z.of_nat p) -> (1 <= a)%nat -> (a < p)%nat ->
  fp_mul (fp_inv a p) a p = 1%nat.
Proof.
  intros a p Hp Hprime Ha1 Hap.
  apply fp_inv_correct_unconditional; try assumption.
  intros Hdiv.
  destruct Hdiv as [k Hk].
  assert (HaZ : (1 <= Z.of_nat a)%Z) by lia.
  assert (HapZ : (Z.of_nat a < Z.of_nat p)%Z) by lia.
  assert (HpZ : (2 <= Z.of_nat p)%Z) by lia.
  assert (Hk1 : (1 <= k)%Z).
  { destruct (Z_le_gt_dec k 0) as [Hk0 | Hk0].
    - exfalso. assert (Z.of_nat p * k <= 0)%Z by nia. lia.
    - lia. }
  assert (Z.of_nat p * k >= Z.of_nat p)%Z by nia.
  lia.
Qed.

(* ---------- 3. Modular reduction correctness on Z ---------- *)

Definition reduce (a p : Z) : Z := (a mod p)%Z.

Lemma reduce_range : forall a p, (0 < p)%Z ->
  (0 <= reduce a p < p)%Z.
Proof. intros a p Hp. unfold reduce. apply Z.mod_pos_bound. exact Hp. Qed.

Lemma reduce_idem : forall a p, (p <> 0)%Z ->
  reduce (reduce a p) p = reduce a p.
Proof. intros a p Hp. unfold reduce. apply Z.mod_mod. exact Hp. Qed.

Lemma reduce_add : forall a b p, (p <> 0)%Z ->
  reduce (a + b) p = reduce (reduce a p + reduce b p) p.
Proof.
  intros a b p Hp. unfold reduce.
  rewrite Z.add_mod by exact Hp. reflexivity.
Qed.

Lemma reduce_mul : forall a b p, (p <> 0)%Z ->
  reduce (a * b) p = reduce (reduce a p * reduce b p) p.
Proof.
  intros a b p Hp. unfold reduce.
  rewrite Z.mul_mod by exact Hp. reflexivity.
Qed.

(* ---------- 4. Trial-division primality ---------- *)
(* Generic machinery, following the small_divisor_641 pattern:
   any divisor m of p (1 < m < p) yields a small divisor d of p
   with 2 <= d <= B, provided B*B >= p. *)

Lemma small_divisor_of : forall (p : Z) (B : nat) (m : Z),
  (Z.of_nat B * Z.of_nat B >= p)%Z ->
  (1 < m)%Z -> (m | p)%Z -> (m < p)%Z ->
  exists d : Z, (2 <= d <= Z.of_nat B)%Z /\ (d | p)%Z.
Proof.
  intros p B m HB Hm1 Hmd Hmp.
  destruct (prime_divisor_exists m Hm1) as [r [Hrp Hrd]].
  assert (Hr1 : (1 < r)%Z) by (destruct Hrp as [H1 _]; exact H1).
  assert (Hrdp : (r | p)%Z) by (apply (Z.divide_trans _ m _); assumption).
  assert (Hrp' : (r < p)%Z).
  { assert (Hrm : (0 < m)%Z) by lia.
    pose proof (Z.divide_pos_le r m Hrm Hrd) as Hle. lia. }
  destruct (Z_le_gt_dec (r * r) p) as [Hle | Hgt].
  - exists r. split; [| exact Hrdp]. split; [lia | nia].
  - destruct Hrdp as [s Hs].
    assert (Hs1 : (1 < s)%Z).
    { destruct (Z.eq_dec s 1) as [Heq | Hsne].
      - exfalso. rewrite Heq in Hs. rewrite Z.mul_1_l in Hs. lia.
      - assert (Hs0 : (0 < s)%Z) by nia. lia. }
    assert (Hsr : (s < r)%Z) by nia.
    destruct (prime_divisor_exists s Hs1) as [r1 [Hr1p Hr1d]].
    assert (Hr11 : (1 < r1)%Z) by (destruct Hr1p as [H1 _]; exact H1).
    assert (Hr1dp : (r1 | p)%Z).
    { apply (Z.divide_trans _ s _); [exact Hr1d |].
      exists r. rewrite Hs. ring. }
    assert (Hr1sq : (r1 * r1 <= p)%Z).
    { assert (Hr1s : (r1 <= s)%Z) by (apply Z.divide_pos_le; [lia | exact Hr1d]).
      nia. }
    exists r1. split; [| exact Hr1dp]. split; [lia | nia].
Qed.

Lemma no_small_divisor_of : forall (p : Z) (B : nat),
  forallb (fun k => negb (p mod Z.of_nat k =? 0)%Z) (seq 2 (B - 1)%nat) = true ->
  forall d : Z, (2 <= d <= Z.of_nat B)%Z -> (p mod d <> 0)%Z.
Proof.
  intros p B Hall d Hd.
  assert (Hin : In (Z.to_nat d) (seq 2 (B - 1)%nat)).
  { apply in_seq. lia. }
  rewrite forallb_forall in Hall.
  specialize (Hall (Z.to_nat d) Hin).
  rewrite Z2Nat.id in Hall by lia.
  apply Z.eqb_neq.
  destruct (p mod d =? 0)%Z eqn:E; [discriminate Hall | reflexivity].
Qed.

Lemma prime_by_trial : forall (p : Z) (B : nat),
  (1 < p)%Z ->
  (Z.of_nat B * Z.of_nat B >= p)%Z ->
  forallb (fun k => negb (p mod Z.of_nat k =? 0)%Z) (seq 2 (B - 1)%nat) = true ->
  prime p.
Proof.
  intros p B Hp1 HB Hall.
  apply prime_intro; [exact Hp1 |].
  intros n Hn.
  destruct (Z.eq_dec (Z.gcd n p) 1) as [E | E].
  - apply Zgcd_1_rel_prime. exact E.
  - exfalso.
    assert (Hg1 : (1 < Z.gcd n p)%Z).
    { pose proof (Z.gcd_nonneg n p) as Hnn.
      destruct (Z.eq_dec (Z.gcd n p) 0) as [E0 | E0]; [| lia].
      exfalso. pose proof (Z.gcd_divide_r n p) as Hdr. rewrite E0 in Hdr.
      apply Z.divide_0_l in Hdr. lia. }
    assert (Hgp : (Z.gcd n p | p)%Z) by apply Z.gcd_divide_r.
    assert (Hgn : (Z.gcd n p <= n)%Z).
    { apply Z.divide_pos_le; [lia | apply Z.gcd_divide_l]. }
    assert (Hgp' : (Z.gcd n p < p)%Z) by lia.
    destruct (small_divisor_of p B (Z.gcd n p) HB Hg1 Hgp Hgp')
      as [d [Hd Hdd]].
    pose proof (no_small_divisor_of p B Hall d Hd) as Hmod.
    assert (Hd0 : (d <> 0)%Z) by lia.
    apply (proj2 (Z.mod_divide p d Hd0)) in Hdd.
    congruence.
Qed.

Lemma prime_17 : prime 17%Z.
Proof.
  apply (prime_by_trial 17%Z 5%nat).
  - lia.
  - simpl. lia.
  - reflexivity.
Qed.

Lemma prime_257 : prime 257%Z.
Proof.
  apply (prime_by_trial 257%Z 17%nat).
  - lia.
  - simpl. lia.
  - reflexivity.
Qed.

Lemma prime_65537 : prime 65537%Z.
Proof.
  apply (prime_by_trial 65537%Z 257%nat).
  - lia.
  - simpl. lia.
  - vm_compute. reflexivity.
Qed.

(* ---------- 5. Concrete field instances at the Fermat primes ---------- *)

Lemma field17_inv : forall a, (1 <= a)%nat -> (a < 17)%nat ->
  fp_mul (fp_inv a 17) a 17 = 1%nat.
Proof.
  intros a Ha1 Ha. apply field_inv; try lia.
  exact prime_17.
Qed.

Lemma field257_inv : forall a, (1 <= a)%nat -> (a < 257)%nat ->
  fp_mul (fp_inv a 257) a 257 = 1%nat.
Proof.
  intros a Ha1 Ha. apply field_inv; try lia.
  exact prime_257.
Qed.

Lemma field65537_inv : forall a, (1 <= a)%nat -> (a < 65537)%nat ->
  fp_mul (fp_inv a 65537) a 65537 = 1%nat.
Proof.
  intros a Ha1 Ha. apply field_inv; try lia.
  exact prime_65537.
Qed.

(* Record-free bundles: the field laws instantiated at each prime. *)

Lemma fermat_field_17 :
  (forall a b, (a < 17)%nat -> (b < 17)%nat -> fp_add a b 17 = fp_add b a 17) /\
  (forall a b c, (a < 17)%nat -> (b < 17)%nat -> (c < 17)%nat ->
     fp_add (fp_add a b 17) c 17 = fp_add a (fp_add b c 17) 17) /\
  (forall a b, fp_mul a b 17 = fp_mul b a 17) /\
  (forall a b c, fp_mul (fp_mul a b 17) c 17 = fp_mul a (fp_mul b c 17) 17) /\
  (forall a b c, (a < 17)%nat -> (b < 17)%nat ->
     fp_mul (fp_add a b 17) c 17 = fp_add (fp_mul a c 17) (fp_mul b c 17) 17) /\
  (forall a, (a < 17)%nat -> fp_add a 0 17 = a) /\
  (forall a, (a < 17)%nat -> fp_mul a 1 17 = a) /\
  (forall a, fp_mul a 0 17 = 0%nat) /\
  (forall a b, (a < 17)%nat -> (b < 17)%nat ->
     fp_add (fp_sub a b 17) b 17 = a) /\
  (forall a, (1 <= a)%nat -> (a < 17)%nat -> fp_mul (fp_inv a 17) a 17 = 1%nat).
Proof.
  refine (conj _ (conj _ (conj _ (conj _ (conj _ (conj _ (conj _ (conj _ (conj _ _))))))))).
  - intros a b Ha Hb. apply field_add_comm. lia.
  - intros a b c Ha Hb Hc. apply field_add_assoc; lia.
  - intros a b. apply field_mul_comm. lia.
  - intros a b c. apply field_mul_assoc. lia.
  - intros a b c Ha Hb. apply field_mul_add_distr; lia.
  - intros a Ha. apply field_add_0; lia.
  - intros a Ha. apply field_mul_1; lia.
  - intros a. apply field_mul_0. lia.
  - intros a b Ha Hb. apply field_sub_correct; lia.
  - intros a Ha1 Ha. apply field17_inv; lia.
Qed.

Lemma fermat_field_257 :
  (forall a b, (a < 257)%nat -> (b < 257)%nat -> fp_add a b 257 = fp_add b a 257) /\
  (forall a b c, (a < 257)%nat -> (b < 257)%nat -> (c < 257)%nat ->
     fp_add (fp_add a b 257) c 257 = fp_add a (fp_add b c 257) 257) /\
  (forall a b, fp_mul a b 257 = fp_mul b a 257) /\
  (forall a b c, fp_mul (fp_mul a b 257) c 257 = fp_mul a (fp_mul b c 257) 257) /\
  (forall a b c, (a < 257)%nat -> (b < 257)%nat ->
     fp_mul (fp_add a b 257) c 257 = fp_add (fp_mul a c 257) (fp_mul b c 257) 257) /\
  (forall a, (a < 257)%nat -> fp_add a 0 257 = a) /\
  (forall a, (a < 257)%nat -> fp_mul a 1 257 = a) /\
  (forall a, fp_mul a 0 257 = 0%nat) /\
  (forall a b, (a < 257)%nat -> (b < 257)%nat ->
     fp_add (fp_sub a b 257) b 257 = a) /\
  (forall a, (1 <= a)%nat -> (a < 257)%nat -> fp_mul (fp_inv a 257) a 257 = 1%nat).
Proof.
  refine (conj _ (conj _ (conj _ (conj _ (conj _ (conj _ (conj _ (conj _ (conj _ _))))))))).
  - intros a b Ha Hb. apply field_add_comm. lia.
  - intros a b c Ha Hb Hc. apply field_add_assoc; lia.
  - intros a b. apply field_mul_comm. lia.
  - intros a b c. apply field_mul_assoc. lia.
  - intros a b c Ha Hb. apply field_mul_add_distr; lia.
  - intros a Ha. apply field_add_0; lia.
  - intros a Ha. apply field_mul_1; lia.
  - intros a. apply field_mul_0. lia.
  - intros a b Ha Hb. apply field_sub_correct; lia.
  - intros a Ha1 Ha. apply field257_inv; lia.
Qed.

Lemma fermat_field_65537 :
  (forall a b, (a < 65537)%nat -> (b < 65537)%nat -> fp_add a b 65537 = fp_add b a 65537) /\
  (forall a b c, (a < 65537)%nat -> (b < 65537)%nat -> (c < 65537)%nat ->
     fp_add (fp_add a b 65537) c 65537 = fp_add a (fp_add b c 65537) 65537) /\
  (forall a b, fp_mul a b 65537 = fp_mul b a 65537) /\
  (forall a b c, fp_mul (fp_mul a b 65537) c 65537 = fp_mul a (fp_mul b c 65537) 65537) /\
  (forall a b c, (a < 65537)%nat -> (b < 65537)%nat ->
     fp_mul (fp_add a b 65537) c 65537 = fp_add (fp_mul a c 65537) (fp_mul b c 65537) 65537) /\
  (forall a, (a < 65537)%nat -> fp_add a 0 65537 = a) /\
  (forall a, (a < 65537)%nat -> fp_mul a 1 65537 = a) /\
  (forall a, fp_mul a 0 65537 = 0%nat) /\
  (forall a b, (a < 65537)%nat -> (b < 65537)%nat ->
     fp_add (fp_sub a b 65537) b 65537 = a) /\
  (forall a, (1 <= a)%nat -> (a < 65537)%nat -> fp_mul (fp_inv a 65537) a 65537 = 1%nat).
Proof.
  refine (conj _ (conj _ (conj _ (conj _ (conj _ (conj _ (conj _ (conj _ (conj _ _))))))))).
  - intros a b Ha Hb. apply field_add_comm. apply Nat.lt_0_succ.
  - intros a b c Ha Hb Hc. apply field_add_assoc;
      [ apply Nat.lt_0_succ | exact Ha | exact Hb | exact Hc ].
  - intros a b. apply field_mul_comm. apply Nat.lt_0_succ.
  - intros a b c. apply field_mul_assoc. apply Nat.lt_0_succ.
  - intros a b c Ha Hb. apply field_mul_add_distr;
      [ apply Nat.lt_0_succ | exact Ha | exact Hb ].
  - intros a Ha. apply field_add_0; [ apply Nat.lt_0_succ | exact Ha ].
  - intros a Ha. apply field_mul_1; [ apply Nat.lt_0_succ | exact Ha ].
  - intros a. apply field_mul_0. apply Nat.lt_0_succ.
  - intros a b Ha Hb. apply field_sub_correct;
      [ apply Nat.lt_0_succ | exact Ha | exact Hb ].
  - intros a Ha1 Ha. apply field65537_inv; lia.
Qed.
