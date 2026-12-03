(* SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001 *)
(* ChurchLowering.v — ADR-035 module 4: lowering of Church numerals *)
(* and Church arithmetic to the finite field (FiniteField.reduce), *)
(* with machine-width overflow safety for the NAND machine *)
(* (16-bit addresses, 32-bit registers, 64-bit mul intermediates, *)
(* little-endian bytes) and an NTT value-range note. *)
(* *)
(* TYPE NOTE (pinned by reading the sources): FiniteField exposes *)
(* reduce on Z but fp_add / fp_mul / fp_pow on nat (NandBlackLinalg). *)
(* So field_add / field_mul below are Z-level wrappers over reduce, *)
(* and every fp_pow statement carries the Z.of_nat coercion of the *)
(* nat power; there is no Z-typed fp_pow in FiniteField to use. *)
(* Exponentiation lowering is stated for S m only: exp at 0 reduces *)
(* to Abs (Var 0), not church 1 (ChurchArith.exp_zero). *)

Require Import Arith Lia ZArith List.
Require Import Church ChurchArith FiniteField FermatNTT NandBlackLinalg.

(* ---------- 1. Lowering and the Z-level field operations ---------- *)

Definition lower_nat (n : nat) (p : Z) : Z := reduce (Z.of_nat n) p.

Definition field_add (a b p : Z) : Z := reduce (a + b)%Z p.

Definition field_mul (a b p : Z) : Z := reduce (a * b)%Z p.

Lemma lower_add : forall n m p, (2 <= p)%Z ->
  lower_nat (n + m)%nat p
  = field_add (lower_nat n p) (lower_nat m p) p.
Proof.
  intros n m p Hp. unfold lower_nat, field_add.
  rewrite Nat2Z.inj_add. apply reduce_add. lia.
Qed.

Lemma lower_mul : forall n m p, (2 <= p)%Z ->
  lower_nat (n * m)%nat p
  = field_mul (lower_nat n p) (lower_nat m p) p.
Proof.
  intros n m p Hp. unfold lower_nat, field_mul.
  rewrite Nat2Z.inj_mul. apply reduce_mul. lia.
Qed.

(* ---------- 2. Power lowering ---------- *)

Lemma reduce_pow : forall a b p, (2 <= p)%Z ->
  reduce (a ^ Z.of_nat b)%Z p
  = reduce ((reduce a p) ^ Z.of_nat b)%Z p.
Proof.
  intros a b p Hp. induction b as [| b IHb].
  - simpl. reflexivity.
  - replace (Z.of_nat (S b)) with (Z.succ (Z.of_nat b))
      by (rewrite Nat2Z.inj_succ; reflexivity).
    rewrite !Z.pow_succ_r by lia.
    rewrite (reduce_mul a (a ^ Z.of_nat b) p) by lia.
    rewrite IHb.
    rewrite (reduce_mul (reduce a p) ((reduce a p) ^ Z.of_nat b) p) by lia.
    rewrite (reduce_idem a p) by lia.
    reflexivity.
Qed.

Lemma reduce_pow_fp : forall a b p, (2 <= p)%Z ->
  reduce (a ^ Z.of_nat b)%Z p
  = Z.of_nat (fp_pow (Z.to_nat (reduce a p)) b (Z.to_nat p)).
Proof.
  intros a b p Hp.
  assert (HpN : (0 < Z.to_nat p)%nat).
  { apply Nat2Z.inj_lt. rewrite Z2Nat.id by lia. lia. }
  rewrite reduce_pow by exact Hp.
  rewrite fp_pow_closed by exact HpN.
  rewrite Nat2Z.inj_mod, Nat2Z.inj_pow.
  rewrite (Z2Nat.id (reduce a p))
    by (pose proof (reduce_range a p ltac:(lia)) as Hr; lia).
  rewrite (Z2Nat.id p) by lia.
  unfold reduce. reflexivity.
Qed.

Lemma lower_exp_succ : forall n m p, (2 <= p)%Z ->
  lower_nat (n ^ S m)%nat p
  = Z.of_nat (fp_pow (Z.to_nat (lower_nat n p)) (S m) (Z.to_nat p)).
Proof.
  intros n m p Hp. unfold lower_nat. rewrite Nat2Z.inj_pow.
  apply reduce_pow_fp. exact Hp.
Qed.

(* ---------- 3. Church-side lowering ties ---------- *)

Lemma church_lower_add : forall n m p, (2 <= p)%Z ->
  multi (App (App church_add (church n)) (church m)) (church (n + m)%nat)
  /\ lower_nat (n + m)%nat p
     = field_add (lower_nat n p) (lower_nat m p) p.
Proof.
  intros n m p Hp. split.
  - apply add_correct.
  - apply lower_add. exact Hp.
Qed.

Lemma church_lower_mul : forall n m p, (2 <= p)%Z ->
  multi (App (App church_mul (church n)) (church m)) (church (n * m)%nat)
  /\ lower_nat (n * m)%nat p
     = field_mul (lower_nat n p) (lower_nat m p) p.
Proof.
  intros n m p Hp. split.
  - apply mul_correct.
  - apply lower_mul. exact Hp.
Qed.

Lemma church_lower_exp_succ : forall n m p, (2 <= p)%Z ->
  multi (App (App church_exp (church n)) (church (S m))) (church (n ^ S m)%nat)
  /\ lower_nat (n ^ S m)%nat p
     = Z.of_nat (fp_pow (Z.to_nat (lower_nat n p)) (S m) (Z.to_nat p)).
Proof.
  intros n m p Hp. split.
  - apply exp_correct_succ.
  - apply lower_exp_succ. exact Hp.
Qed.

(* ---------- 4. Machine-width overflow safety ---------- *)
(* NAND machine facts: memory addresses are 16-bit, register values *)
(* are 32-bit; multiplication intermediates need 64 bits. *)

Definition addr16 (a : nat) : Prop := (a < 2 ^ 16)%nat.

Definition reg32 (v : Z) : Prop := (0 <= v < 2 ^ 32)%Z.

Lemma field_val_reg32 : forall p v, (2 <= p)%Z -> (p <= 65537)%Z ->
  reg32 (reduce v p).
Proof.
  intros p v Hp1 Hp2. unfold reg32.
  pose proof (reduce_range v p ltac:(lia)) as Hr.
  assert (H32 : (2 ^ 32 = 4294967296)%Z) by reflexivity.
  lia.
Qed.

Lemma mul_intermediate_64 : forall a b p, (2 <= p)%Z -> (p <= 65537)%Z ->
  ((reduce a p) * (reduce b p) < 2 ^ 64)%Z.
Proof.
  intros a b p Hp1 Hp2.
  pose proof (reduce_range a p ltac:(lia)) as Ha.
  pose proof (reduce_range b p ltac:(lia)) as Hb.
  assert (H64 : (2 ^ 64 = 18446744073709551616)%Z) by reflexivity.
  nia.
Qed.

Lemma mul_needs_64 : exists a b : Z,
  ((reduce a 65537) * (reduce b 65537) >= 2 ^ 32)%Z.
Proof.
  exists 65536%Z, 65536%Z.
  assert (H32 : (2 ^ 32 = 4294967296)%Z) by reflexivity.
  unfold reduce. rewrite !Z.mod_small by lia. lia.
Qed.

Lemma ntt_index_addr16 : forall i, (i < 8)%nat -> addr16 i.
Proof.
  intros i Hi. unfold addr16.
  apply (Nat.lt_trans _ 8%nat _ Hi).
  change 8%nat with (2 ^ 3)%nat.
  apply Nat.pow_lt_mono_r; lia.
Qed.

(* ---------- 5. Little-endian byte decomposition ---------- *)

Definition byte_of (v : Z) (i : nat) : Z := (v / 256 ^ Z.of_nat i)%Z mod 256.

Lemma byte_of_bound : forall v i, (0 <= v)%Z -> (0 <= byte_of v i < 256)%Z.
Proof. intros v i Hv. unfold byte_of. apply Z.mod_pos_bound. lia. Qed.

Lemma le_roundtrip : forall v, (0 <= v < 2 ^ 32)%Z ->
  (byte_of v 0 + 256 * byte_of v 1 + 256 ^ 2 * byte_of v 2
   + 256 ^ 3 * byte_of v 3 = v)%Z.
Proof.
  intros v Hv.
  assert (H32 : (2 ^ 32 = 4294967296)%Z) by reflexivity.
  assert (Hd1 : (0 <= v / 256 < 16777216)%Z).
  { split. apply Z.div_pos; lia. apply Z.div_lt_upper_bound; lia. }
  assert (Hd2 : (0 <= v / 256 / 256 < 65536)%Z).
  { split. apply Z.div_pos; lia. apply Z.div_lt_upper_bound; lia. }
  assert (Hd3 : (0 <= v / 256 / 256 / 256 < 256)%Z).
  { split. apply Z.div_pos; lia. apply Z.div_lt_upper_bound; lia. }
  assert (Hv0 : (v = 256 * (v / 256) + v mod 256)%Z)
    by (apply Z.div_mod; lia).
  assert (Hv1 : (v / 256 = 256 * (v / 256 / 256) + (v / 256) mod 256)%Z)
    by (apply Z.div_mod; lia).
  assert (Hv2 : (v / 256 / 256
                 = 256 * (v / 256 / 256 / 256) + (v / 256 / 256) mod 256)%Z)
    by (apply Z.div_mod; lia).
  assert (Hb0 : (byte_of v 0 = v mod 256)%Z).
  { unfold byte_of. change (256 ^ Z.of_nat 0)%Z with 1%Z.
    rewrite Z.div_1_r. reflexivity. }
  assert (Hb1 : (byte_of v 1 = (v / 256) mod 256)%Z).
  { unfold byte_of. change (256 ^ Z.of_nat 1)%Z with 256%Z. reflexivity. }
  assert (Hb2 : (byte_of v 2 = (v / 256 / 256) mod 256)%Z).
  { unfold byte_of. change (256 ^ Z.of_nat 2)%Z with 65536%Z.
    replace 65536%Z with (256 * 256)%Z by lia.
    rewrite <- Z.div_div by lia. reflexivity. }
  assert (Hb3 : (byte_of v 3 = (v / 256 / 256 / 256) mod 256)%Z).
  { unfold byte_of. change (256 ^ Z.of_nat 3)%Z with 16777216%Z.
    replace 16777216%Z with (256 * 256 * 256)%Z by lia.
    rewrite <- Z.div_div by lia. rewrite <- Z.div_div by lia. reflexivity. }
  assert (Hb3' : ((v / 256 / 256 / 256) mod 256 = v / 256 / 256 / 256)%Z).
  { apply Z.mod_small. lia. }
  rewrite Hb0, Hb1, Hb2, Hb3, Hb3'.
  assert (E2 : (256 ^ 2 = 65536)%Z) by reflexivity.
  assert (E3 : (256 ^ 3 = 16777216)%Z) by reflexivity.
  rewrite E2, E3. lia.
Qed.

(* ---------- 6. NTT lowering note ---------- *)
(* NTT inputs and outputs are field values, hence 32-bit registers. *)

Lemma ntt_val_reg32 : forall n omega p xs k,
  (0 < p)%nat -> (Z.of_nat p <= 65537)%Z -> (k < n)%nat ->
  reg32 (Z.of_nat (nth k (dft n omega p xs) 0%nat)).
Proof.
  intros n omega p xs k Hp Hple Hk. unfold reg32.
  rewrite dft_nth by exact Hk.
  assert (Hb : (fsum (fun j => fp_mul (nth j xs 0%nat)
                                  (fp_pow omega (j * k) p) p) n p < p)%nat).
  { apply fsum_bound; [exact Hp |].
    intros j _. apply fp_mul_bound. exact Hp. }
  assert (HbZ : (Z.of_nat (fsum (fun j => fp_mul (nth j xs 0%nat)
                                  (fp_pow omega (j * k) p) p) n p)
                 < Z.of_nat p)%Z)
    by (apply Nat2Z.inj_lt; exact Hb).
  assert (H32 : (2 ^ 32 = 4294967296)%Z) by reflexivity.
  split; lia.
Qed.

Lemma ntt_inv_val_reg32 : forall n omega p xs k,
  (0 < p)%nat -> (Z.of_nat p <= 65537)%Z -> (k < n)%nat ->
  reg32 (Z.of_nat (nth k (idft n omega p xs) 0%nat)).
Proof.
  intros n omega p xs k Hp Hple Hk. unfold reg32.
  rewrite idft_nth by exact Hk.
  assert (Hb : (fp_mul (fp_inv n p)
    (fsum (fun j => fp_mul (nth j xs 0%nat)
                           (fp_pow (fp_inv omega p) (j * k) p) p) n p) p
    < p)%nat)
    by (apply fp_mul_bound; exact Hp).
  assert (HbZ : (Z.of_nat (fp_mul (fp_inv n p)
    (fsum (fun j => fp_mul (nth j xs 0%nat)
                           (fp_pow (fp_inv omega p) (j * k) p) p) n p) p)
    < Z.of_nat p)%Z)
    by (apply Nat2Z.inj_lt; exact Hb).
  assert (H32 : (2 ^ 32 = 4294967296)%Z) by reflexivity.
  split; lia.
Qed.

Lemma ntt4_fwd_val_reg32 : forall xs k, (k < 4)%nat ->
  reg32 (Z.of_nat (nth k (ntt4_fwd xs) 0%nat)).
Proof.
  intros xs k Hk. unfold ntt4_fwd. apply ntt_val_reg32; lia.
Qed.

Lemma ntt4_inv_val_reg32 : forall xs k, (k < 4)%nat ->
  reg32 (Z.of_nat (nth k (ntt4_inv xs) 0%nat)).
Proof.
  intros xs k Hk. unfold ntt4_inv. apply ntt_inv_val_reg32; lia.
Qed.

Lemma ntt8_fwd_val_reg32 : forall xs k, (k < 8)%nat ->
  reg32 (Z.of_nat (nth k (ntt8_fwd xs) 0%nat)).
Proof.
  intros xs k Hk. unfold ntt8_fwd. apply ntt_val_reg32; lia.
Qed.

Lemma ntt8_inv_val_reg32 : forall xs k, (k < 8)%nat ->
  reg32 (Z.of_nat (nth k (ntt8_inv xs) 0%nat)).
Proof.
  intros xs k Hk. unfold ntt8_inv. apply ntt_inv_val_reg32; lia.
Qed.
