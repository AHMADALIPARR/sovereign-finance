(* SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001 *)
(* ChurchBackends.v — ADR-035 module 5 (last): the three backends. *)
(* (A) C11 model mirroring church_chapel.c (ff_add/ff_sub/ff_mul/ *)
(* ff_pow binary square-and-multiply/ff_inv, ntt4/ntt8 over F_17). *)
(* (B) NaNd Sharp machine model: 16 registers x 32-bit, 16-bit *)
(* addresses, NAND step function, NAND full adder, ripple-carry *)
(* adder. (C) Chapel parallel model: pmap/preduce, parallel DFT, *)
(* end-to-end equivalence with the C11 model and the field. *)

Require Import Arith Lia ZArith List Bool.
Import ListNotations.
Require Import ChurchLowering FermatNTT FiniteField NandBlackLinalg.

(* ---------- A1. C11 field operations (Z-level) ---------- *)

Definition c_add (a b p : Z) : Z := (a + b)%Z mod p.

Definition c_sub (a b p : Z) : Z :=
  if (b <=? a)%Z then (a - b)%Z else (a + p - b)%Z.

Definition c_mul (a b p : Z) : Z := (a * b)%Z mod p.

(* c_pow mirrors ff_pow: binary square-and-multiply. fp_pow IS that
   algorithm (NandBlackLinalg, fp_pow_bits + fp_pow_closed), so the
   C11 model is the Z-level wrapper over it, reduced first. *)
Definition c_pow (a : Z) (b : nat) (p : Z) : Z :=
  Z.of_nat (fp_pow (Z.to_nat (reduce a p)) b (Z.to_nat p)).

Definition c_inv (a p : Z) : Z := c_pow a (Z.to_nat p - 2)%nat p.

Lemma c_add_correct : forall a b p, (2 <= p)%Z ->
  c_add a b p = field_add a b p.
Proof. intros a b p Hp. reflexivity. Qed.

Lemma c_mul_correct : forall a b p, (2 <= p)%Z ->
  c_mul a b p = field_mul a b p.
Proof. intros a b p Hp. reflexivity. Qed.

Lemma c_sub_correct : forall a b p, (2 <= p)%Z ->
  (0 <= a < p)%Z -> (0 <= b < p)%Z ->
  c_sub a b p = reduce (a - b)%Z p.
Proof.
  intros a b p Hp Ha Hb. unfold c_sub, reduce.
  destruct (Z.leb_spec b a) as [Hle | Hgt].
  - symmetry. apply Z.mod_small. lia.
  - assert (Hm : ((a - b)%Z mod p = (a + p - b)%Z mod p)%Z).
    { replace (a - b)%Z with ((a + p - b)%Z + (-1) * p)%Z by ring.
      rewrite Z.mod_add by lia. reflexivity. }
    rewrite Hm. symmetry. apply Z.mod_small. lia.
Qed.

Lemma c_pow_correct : forall a b p, (2 <= p)%Z ->
  c_pow a b p = reduce (a ^ Z.of_nat b)%Z p.
Proof.
  intros a b p Hp. unfold c_pow. symmetry. apply reduce_pow_fp. exact Hp.
Qed.

Lemma c_inv_correct : forall a p, (2 <= p)%Z ->
  c_inv a p = reduce (a ^ (p - 2))%Z p.
Proof.
  intros a p Hp. unfold c_inv. rewrite c_pow_correct by exact Hp.
  f_equal. f_equal.
  assert (H2 : (2 <= Z.to_nat p)%nat).
  { apply Nat2Z.inj_le. rewrite Z2Nat.id by lia. lia. }
  rewrite Nat2Z.inj_sub by exact H2.
  rewrite Z2Nat.id by lia. reflexivity.
Qed.

Lemma c_inv_correct_nat : forall a p, (2 <= p)%Z -> (0 <= a)%Z ->
  c_inv a p = Z.of_nat (fp_inv (Z.to_nat a) (Z.to_nat p)).
Proof.
  intros a p Hp Ha. unfold c_inv, c_pow, fp_inv.
  assert (Hr : (Z.to_nat (reduce a p) = (Z.to_nat a mod Z.to_nat p)%nat)).
  { unfold reduce. rewrite Z2Nat.inj_mod by lia. reflexivity. }
  rewrite Hr.
  rewrite fp_pow_closed by lia.
  rewrite fp_pow_closed by lia.
  f_equal.
  apply pow_mod. lia.
Qed.

(* ---------- A2. Z-level DFT (the C loops, over Z) ---------- *)

Fixpoint zsum (f : nat -> Z) (n : nat) : Z :=
  match n with
  | 0%nat => 0%Z
  | S n' => (f n' + zsum f n')%Z
  end.

Lemma zsum_ext : forall f g n,
  (forall j, (j < n)%nat -> f j = g j) -> zsum f n = zsum g n.
Proof.
  intros f g n H. induction n as [| n IH].
  - reflexivity.
  - assert (H' : forall j, (j < n)%nat -> f j = g j)
      by (intros j Hj; apply H; lia).
    assert (Hn : f n = g n) by (apply H; lia).
    cbn [zsum]. rewrite Hn. rewrite IH by exact H'. reflexivity.
Qed.

Lemma zsum_mod_congr : forall f g n p, (p <> 0)%Z ->
  (forall j, (j < n)%nat -> (f j mod p = g j mod p)%Z) ->
  (zsum f n mod p = zsum g n mod p)%Z.
Proof.
  intros f g n p Hp H. induction n as [| n IH].
  - reflexivity.
  - assert (H' : forall j, (j < n)%nat -> (f j mod p = g j mod p)%Z)
      by (intros j Hj; apply H; lia).
    assert (Hn : (f n mod p = g n mod p)%Z) by (apply H; lia).
    assert (HIH : (zsum f n mod p = zsum g n mod p)%Z) by (apply IH; exact H').
    cbn [zsum].
    rewrite (Z.add_mod (f n) (zsum f n) p Hp).
    rewrite (Z.add_mod (g n) (zsum g n) p Hp).
    rewrite Hn. rewrite HIH. reflexivity.
Qed.

Lemma zsum_of_nat_fsum : forall f n p, (0 < p)%nat ->
  (forall j, (j < n)%nat -> (f j < p)%nat) ->
  Z.of_nat (fsum f n p) = (zsum (fun j => Z.of_nat (f j)) n mod Z.of_nat p)%Z.
Proof.
  intros f n p Hp Hf. induction n as [| n IH].
  - cbn [fsum zsum]. symmetry. apply Z.mod_0_l. lia.
  - assert (Hf' : forall j, (j < n)%nat -> (f j < p)%nat)
      by (intros j Hj; apply Hf; lia).
    assert (Hfn : (f n < p)%nat) by (apply Hf; lia).
    assert (HFn : (fsum f n p < p)%nat) by (apply fsum_bound; assumption).
    assert (HIH : Z.of_nat (fsum f n p)
                  = (zsum (fun j => Z.of_nat (f j)) n mod Z.of_nat p)%Z)
      by (apply IH; exact Hf').
    cbn [fsum zsum].
    rewrite (fp_add_closed (f n) (fsum f n p) p Hp Hfn HFn).
    rewrite Nat2Z.inj_mod. rewrite Nat2Z.inj_add. rewrite HIH.
    rewrite Z.add_mod_idemp_r by lia. reflexivity.
Qed.

Lemma nth_map_of_nat : forall (ys : list nat) j,
  nth j (map Z.of_nat ys) 0%Z = Z.of_nat (nth j ys 0%nat).
Proof.
  intros ys. induction ys as [| y ys IH]; intros j.
  - destruct j; reflexivity.
  - destruct j as [| j].
    + reflexivity.
    + cbn [map nth]. apply IH.
Qed.

(* The C loops, over Z: out[k] = sum_j in[j] * omega^(j*k) mod p,
   inverse with n^-1 and omega^-1, exactly ntt_fwd/inv_generic. *)
Definition c_dft (n omega p : nat) (xs : list Z) : list Z :=
  map (fun k => (zsum (fun j => (nth j xs 0%Z
                                 * Z.of_nat (fp_pow omega (j * k)%nat p))%Z)
                     n mod Z.of_nat p)%Z)
      (seq 0%nat n).

Definition c_idft (n omega p : nat) (xs : list Z) : list Z :=
  map (fun k => (Z.of_nat (fp_inv n p)
                 * zsum (fun j => (nth j xs 0%Z
                    * Z.of_nat (fp_pow (fp_inv omega p) (j * k)%nat p))%Z)
                     n mod Z.of_nat p)%Z)
      (seq 0%nat n).

Lemma c_dft_length : forall n omega p xs, length (c_dft n omega p xs) = n.
Proof.
  intros n omega p xs. unfold c_dft. rewrite map_length, seq_length.
  reflexivity.
Qed.

Lemma c_idft_length : forall n omega p xs, length (c_idft n omega p xs) = n.
Proof.
  intros n omega p xs. unfold c_idft. rewrite map_length, seq_length.
  reflexivity.
Qed.

Lemma c_dft_nth : forall n omega p xs k, (k < n)%nat ->
  nth k (c_dft n omega p xs) 0%Z
  = (zsum (fun j => (nth j xs 0%Z
                     * Z.of_nat (fp_pow omega (j * k)%nat p))%Z)
          n mod Z.of_nat p)%Z.
Proof.
  intros n omega p xs k Hk. unfold c_dft.
  rewrite (@nth_indep _ _ k 0%Z
    ((fun k0 : nat => (zsum (fun j : nat => (nth j xs 0%Z
                     * Z.of_nat (fp_pow omega (j * k0)%nat p))%Z)
          n mod Z.of_nat p)%Z) 0%nat)).
  2: { rewrite map_length, seq_length. exact Hk. }
  rewrite (@map_nth nat Z (fun k0 : nat => (zsum (fun j : nat => (nth j xs 0%Z
                     * Z.of_nat (fp_pow omega (j * k0)%nat p))%Z)
          n mod Z.of_nat p)%Z) (seq 0%nat n) 0%nat k).
  rewrite (@seq_nth n 0%nat k 0%nat Hk).
  cbn beta. rewrite Nat.add_0_l. reflexivity.
Qed.

Lemma zsum_of_nat_fp_mul : forall (a b : nat -> nat) n p, (0 < p)%nat ->
  (zsum (fun j => (Z.of_nat (a j) * Z.of_nat (b j))%Z) n mod Z.of_nat p)%Z
  = Z.of_nat (fsum (fun j => fp_mul (a j) (b j) p) n p).
Proof.
  intros a b n p Hp.
  rewrite (zsum_of_nat_fsum (fun j => fp_mul (a j) (b j) p) n p Hp).
  2: { intros j _. apply fp_mul_bound. exact Hp. }
  symmetry. apply zsum_mod_congr; [lia |].
  intros j _. rewrite (fp_mul_closed (a j) (b j) p Hp).
  rewrite Nat2Z.inj_mod. rewrite Nat2Z.inj_mul.
  rewrite Z.mod_mod by lia. reflexivity.
Qed.

Lemma c_dft_correct : forall n omega p ys, (0 < p)%nat ->
  c_dft n omega p (map Z.of_nat ys) = map Z.of_nat (dft n omega p ys).
Proof.
  intros n omega p ys Hp.
  apply (nth_ext _ _ 0%Z 0%Z).
  - rewrite c_dft_length, map_length, dft_length. reflexivity.
  - intros k Hk. rewrite c_dft_length in Hk.
    rewrite (c_dft_nth n omega p (map Z.of_nat ys) k Hk).
    rewrite (nth_map_of_nat (dft n omega p ys) k).
    rewrite (dft_nth n omega p ys k Hk).
    rewrite (zsum_ext (fun j => (nth j (map Z.of_nat ys) 0%Z
                                 * Z.of_nat (fp_pow omega (j * k)%nat p))%Z)
                      (fun j => (Z.of_nat (nth j ys 0%nat)
                                 * Z.of_nat (fp_pow omega (j * k)%nat p))%Z) n).
    2: { intros j _. rewrite nth_map_of_nat. reflexivity. }
    apply zsum_of_nat_fp_mul. exact Hp.
Qed.
Lemma c_idft_nth : forall n omega p xs k, (k < n)%nat ->
  nth k (c_idft n omega p xs) 0%Z
  = (Z.of_nat (fp_inv n p)
     * zsum (fun j => (nth j xs 0%Z
        * Z.of_nat (fp_pow (fp_inv omega p) (j * k)%nat p))%Z)
         n mod Z.of_nat p)%Z.
Proof.
  intros n omega p xs k Hk. unfold c_idft.
  rewrite (@nth_indep _ _ k 0%Z
    ((fun k0 : nat => (Z.of_nat (fp_inv n p)
     * zsum (fun j : nat => (nth j xs 0%Z
        * Z.of_nat (fp_pow (fp_inv omega p) (j * k0)%nat p))%Z)
         n mod Z.of_nat p)%Z) 0%nat)).
  2: { rewrite map_length, seq_length. exact Hk. }
  rewrite (@map_nth nat Z (fun k0 : nat => (Z.of_nat (fp_inv n p)
     * zsum (fun j : nat => (nth j xs 0%Z
        * Z.of_nat (fp_pow (fp_inv omega p) (j * k0)%nat p))%Z)
         n mod Z.of_nat p)%Z) (seq 0%nat n) 0%nat k).
  rewrite (@seq_nth n 0%nat k 0%nat Hk).
  cbn beta. rewrite Nat.add_0_l. reflexivity.
Qed.


Lemma c_idft_correct : forall n omega p ys, (0 < p)%nat ->
  c_idft n omega p (map Z.of_nat ys) = map Z.of_nat (idft n omega p ys).
Proof.
  intros n omega p ys Hp.
  apply (nth_ext _ _ 0%Z 0%Z).
  - rewrite c_idft_length, map_length, idft_length. reflexivity.
  - intros k Hk. rewrite c_idft_length in Hk.
    rewrite (c_idft_nth n omega p (map Z.of_nat ys) k Hk).
    rewrite (nth_map_of_nat (idft n omega p ys) k).
    rewrite (idft_nth n omega p ys k Hk).
    rewrite (zsum_ext (fun j => (nth j (map Z.of_nat ys) 0%Z
                    * Z.of_nat (fp_pow (fp_inv omega p) (j * k)%nat p))%Z)
                      (fun j => (Z.of_nat (nth j ys 0%nat)
                    * Z.of_nat (fp_pow (fp_inv omega p) (j * k)%nat p))%Z) n).
    2: { intros j _. rewrite nth_map_of_nat. reflexivity. }
    rewrite (fp_mul_closed (fp_inv n p)
               (fsum (fun j => fp_mul (nth j ys 0%nat)
                                      (fp_pow (fp_inv omega p) (j * k)%nat p) p) n p)
               p Hp).
    rewrite Nat2Z.inj_mod. rewrite Nat2Z.inj_mul.
    rewrite <- (zsum_of_nat_fp_mul (fun j => nth j ys 0%nat)
                                   (fun j => fp_pow (fp_inv omega p) (j * k)%nat p)
                                   n p Hp).
    rewrite (Z.mul_mod (Z.of_nat (fp_inv n p))
               (zsum (fun j => (Z.of_nat (nth j ys 0%nat)
                    * Z.of_nat (fp_pow (fp_inv omega p) (j * k)%nat p))%Z) n)
               (Z.of_nat p)) by lia.
    rewrite (Z.mul_mod (Z.of_nat (fp_inv n p))
               (zsum (fun j => (Z.of_nat (nth j ys 0%nat)
                    * Z.of_nat (fp_pow (fp_inv omega p) (j * k)%nat p))%Z) n
                mod Z.of_nat p)
               (Z.of_nat p)) by lia.
    rewrite Z.mod_mod by lia. reflexivity.
Qed.

(* ---------- A3. The concrete NTTs over F_17 ---------- *)

Definition c_ntt4_fwd := c_dft 4 4 17.
Definition c_ntt4_inv := c_idft 4 4 17.
Definition c_ntt8_fwd := c_dft 8 2 17.
Definition c_ntt8_inv := c_idft 8 2 17.

Lemma c_ntt4_fwd_correct : forall xs,
  c_ntt4_fwd (map Z.of_nat xs) = map Z.of_nat (ntt4_fwd xs).
Proof.
  intros xs. unfold c_ntt4_fwd, ntt4_fwd. apply c_dft_correct. lia.
Qed.

Lemma c_ntt4_inv_correct : forall xs,
  c_ntt4_inv (map Z.of_nat xs) = map Z.of_nat (ntt4_inv xs).
Proof.
  intros xs. unfold c_ntt4_inv, ntt4_inv. apply c_idft_correct. lia.
Qed.

Lemma c_ntt8_fwd_correct : forall xs,
  c_ntt8_fwd (map Z.of_nat xs) = map Z.of_nat (ntt8_fwd xs).
Proof.
  intros xs. unfold c_ntt8_fwd, ntt8_fwd. apply c_dft_correct. lia.
Qed.

Lemma c_ntt8_inv_correct : forall xs,
  c_ntt8_inv (map Z.of_nat xs) = map Z.of_nat (ntt8_inv xs).
Proof.
  intros xs. unfold c_ntt8_inv, ntt8_inv. apply c_idft_correct. lia.
Qed.

Lemma map_of_nat_to_nat : forall xs,
  (forall x, In x xs -> (0 <= x)%Z) ->
  map Z.of_nat (map Z.to_nat xs) = xs.
Proof.
  induction xs as [| x xs IH]; intros H.
  - reflexivity.
  - cbn [map]. rewrite Z2Nat.id by (apply H; left; reflexivity).
    rewrite IH by (intros y Hy; apply H; right; exact Hy).
    reflexivity.
Qed.

Lemma c_ntt4_roundtrip : forall xs, length xs = 4%nat ->
  (forall x, In x xs -> (0 <= x < 17)%Z) ->
  c_ntt4_inv (c_ntt4_fwd xs) = xs.
Proof.
  intros xs Hlen Hb.
  assert (Hxs : xs = map Z.of_nat (map Z.to_nat xs)).
  { symmetry. apply map_of_nat_to_nat. intros x Hx. exact (proj1 (Hb x Hx)). }
  rewrite Hxs at 1.
  rewrite c_ntt4_fwd_correct.
  rewrite c_ntt4_inv_correct.
  rewrite (ntt4_correct (map Z.to_nat xs)).
  - apply map_of_nat_to_nat. intros x Hx. exact (proj1 (Hb x Hx)).
  - rewrite map_length. exact Hlen.
  - intros x Hx. apply in_map_iff in Hx as [z [Hz Hzin]].
    subst x. apply Nat2Z.inj_lt. rewrite Z2Nat.id by (exact (proj1 (Hb z Hzin))).
    exact (proj2 (Hb z Hzin)).
Qed.

Lemma c_ntt8_roundtrip : forall xs, length xs = 8%nat ->
  (forall x, In x xs -> (0 <= x < 17)%Z) ->
  c_ntt8_inv (c_ntt8_fwd xs) = xs.
Proof.
  intros xs Hlen Hb.
  assert (Hxs : xs = map Z.of_nat (map Z.to_nat xs)).
  { symmetry. apply map_of_nat_to_nat. intros x Hx. exact (proj1 (Hb x Hx)). }
  rewrite Hxs at 1.
  rewrite c_ntt8_fwd_correct.
  rewrite c_ntt8_inv_correct.
  rewrite (ntt8_correct (map Z.to_nat xs)).
  - apply map_of_nat_to_nat. intros x Hx. exact (proj1 (Hb x Hx)).
  - rewrite map_length. exact Hlen.
  - intros x Hx. apply in_map_iff in Hx as [z [Hz Hzin]].
    subst x. apply Nat2Z.inj_lt. rewrite Z2Nat.id by (exact (proj1 (Hb z Hzin))).
    exact (proj2 (Hb z Hzin)).
Qed.

(* ---------- B. NaNd Sharp machine model ---------- *)
(* 16 registers of 32-bit values, 16-bit memory addresses,
   little-endian bytes (cf. ChurchLowering byte_of). *)

Definition mstate : Type := (nat -> Z) * (nat -> Z) * nat.

Definition regs (s : mstate) : nat -> Z := fst (fst s).
Definition mem (s : mstate) : nat -> Z := snd (fst s).
Definition pc (s : mstate) : nat := snd s.

Definition upd (f : nat -> Z) (i : nat) (v : Z) : nat -> Z :=
  fun j => if Nat.eqb j i then v else f j.

Inductive instr : Type :=
  | NAND : nat -> nat -> nat -> instr
  | LOAD : nat -> nat -> instr
  | STORE : nat -> nat -> instr
  | LDI : nat -> Z -> instr
  | JMP : nat -> instr
  | JZ : nat -> nat -> instr.

Definition step (s : mstate) (i : instr) : mstate :=
  match i with
  | NAND rd ra rb =>
      (upd (regs s) rd ((Z.lnot (Z.land (regs s ra) (regs s rb))) mod 2 ^ 32)%Z,
       mem s, S (pc s))
  | LOAD rd addr => (upd (regs s) rd (mem s addr), mem s, S (pc s))
  | STORE ra addr => (regs s, upd (mem s) addr (regs s ra), S (pc s))
  | LDI rd imm => (upd (regs s) rd (imm mod 2 ^ 32)%Z, mem s, S (pc s))
  | JMP addr => (regs s, mem s, addr)
  | JZ ra addr =>
      (regs s, mem s, if (regs s ra =? 0)%Z then addr else S (pc s))
  end.

Fixpoint run (s : mstate) (prog : list instr) : mstate :=
  match prog with
  | [] => s
  | i :: rest => run (step s i) rest
  end.

Lemma nand_step_correct : forall s rd ra rb,
  regs (step s (NAND rd ra rb)) rd
  = ((Z.lnot (Z.land (regs s ra) (regs s rb))) mod 2 ^ 32)%Z.
Proof.
  intros s rd ra rb. unfold step, regs, upd.
  cbn [fst]. rewrite Nat.eqb_refl. reflexivity.
Qed.

Lemma load_step_correct : forall s rd addr,
  regs (step s (LOAD rd addr)) rd = mem s addr.
Proof.
  intros s rd addr. unfold step, regs, upd.
  cbn [fst]. rewrite Nat.eqb_refl. reflexivity.
Qed.

Lemma ldi_step_correct : forall s rd imm,
  regs (step s (LDI rd imm)) rd = (imm mod 2 ^ 32)%Z.
Proof.
  intros s rd imm. unfold step, regs, upd.
  cbn [fst]. rewrite Nat.eqb_refl. reflexivity.
Qed.

(* NAND-based full adder: built ONLY from NAND gates. *)
Definition nandb (x y : bool) : bool := negb (andb x y).

Definition nand_full_adder (a b cin : bool) : bool * bool :=
  let x1 := nandb a b in
  let x2 := nandb a x1 in
  let x3 := nandb b x1 in
  let s1 := nandb x2 x3 in
  let c1 := nandb x1 x1 in
  let x4 := nandb s1 cin in
  let x5 := nandb s1 x4 in
  let x6 := nandb cin x4 in
  let s := nandb x5 x6 in
  let c2 := nandb x4 x4 in
  let c := nandb (nandb c1 c1) (nandb c2 c2) in
  (s, c).

Lemma full_adder_correct : forall a b cin,
  nand_full_adder a b cin
  = (xorb (xorb a b) cin, orb (andb a b) (andb (xorb a b) cin)).
Proof.
  intros a b cin. destruct a, b, cin; reflexivity.
Qed.

Lemma nand_full_adder_num : forall a b cin s c,
  nand_full_adder a b cin = (s, c) ->
  ((if s then 1 else 0) + 2 * (if c then 1 else 0)
   = (if a then 1 else 0) + (if b then 1 else 0)
     + (if cin then 1 else 0))%nat.
Proof.
  intros a b cin s c H. rewrite full_adder_correct in H.
  injection H as Hs Hc. subst s. subst c.
  destruct a, b, cin; reflexivity.
Qed.

(* Little-endian bit lists, least significant bit first. *)
Fixpoint bits_to_nat (xs : list bool) : nat :=
  match xs with
  | [] => 0%nat
  | b :: rest => ((if b then 1 else 0) + 2 * bits_to_nat rest)%nat
  end.

Fixpoint ripple_add (xs ys : list bool) (cin : bool) : list bool * bool :=
  match xs, ys with
  | [], [] => ([], cin)
  | x :: xs', y :: ys' =>
      let (s, c) := nand_full_adder x y cin in
      let (rest, cout) := ripple_add xs' ys' c in
      (s :: rest, cout)
  | _, _ => ([], cin)
  end.

Lemma ripple_add_correct : forall xs ys cin, length xs = length ys ->
  (bits_to_nat (fst (ripple_add xs ys cin))
   + 2 ^ length xs * (if snd (ripple_add xs ys cin) then 1 else 0)
   = bits_to_nat xs + bits_to_nat ys + (if cin then 1 else 0))%nat.
Proof.
  intros xs. induction xs as [| x xs' IH]; intros ys cin Hlen.
  - destruct ys as [| y ys']; [| discriminate Hlen].
    cbn [ripple_add bits_to_nat fst snd length Nat.pow].
    destruct cin; lia.
  - destruct ys as [| y ys']; [discriminate Hlen |].
    assert (Hlen' : length xs' = length ys')
      by (cbn [length] in Hlen; lia).
    cbn [ripple_add].
    destruct (nand_full_adder x y cin) as [s c] eqn:Efa.
    destruct (ripple_add xs' ys' c) as [rest cout] eqn:Er.
    cbn [fst snd bits_to_nat length Nat.pow].
    assert (Hnum := nand_full_adder_num x y cin s c Efa).
    assert (HIH := IH ys' c Hlen').
    rewrite Er in HIH. cbn [fst snd] in HIH.
    lia.
Qed.

(* The machine ripple-carry add, reduced mod p, is the field add
   on the register values (here: on the bit-list values). *)
Lemma machine_add_correct : forall xs ys p, length xs = length ys ->
  (2 <= p)%Z ->
  field_add (Z.of_nat (bits_to_nat xs)) (Z.of_nat (bits_to_nat ys)) p
  = reduce (Z.of_nat (bits_to_nat (fst (ripple_add xs ys false)))
            + Z.of_nat (2 ^ length xs)
              * (if snd (ripple_add xs ys false) then 1 else 0))%Z p.
Proof.
  intros xs ys p Hlen Hp.
  assert (Hrip := ripple_add_correct xs ys false Hlen).
  assert (Hz : (Z.of_nat (bits_to_nat (fst (ripple_add xs ys false))
                          + 2 ^ length xs
                            * (if snd (ripple_add xs ys false)
                               then 1 else 0))%nat
                = Z.of_nat (bits_to_nat xs + bits_to_nat ys)%nat)%Z).
  { f_equal. rewrite Hrip. lia. }
  rewrite Nat2Z.inj_add in Hz.
  rewrite Nat2Z.inj_mul in Hz.
  assert (Hif : (Z.of_nat (if snd (ripple_add xs ys false) then 1 else 0)%nat
                  = (if snd (ripple_add xs ys false) then 1 else 0)%Z)).
  { destruct (snd (ripple_add xs ys false)); reflexivity. }
  rewrite Hif in Hz.
  unfold field_add. rewrite Hz. rewrite Nat2Z.inj_add. reflexivity.
Qed.

(* ---------- C. Chapel parallel model ---------- *)
(* pmap / preduce model Chapel's parallel map and reduce; the
   fold direction is fold_left, matching the sequential sum. *)

Definition pmap {A B : Type} (f : A -> B) (xs : list A) : list B :=
  map f xs.

Definition preduce {B : Type} (f : B -> B -> B) (init : B)
  (xs : list B) : B := fold_left f xs init.

Lemma pmap_map : forall {A B : Type} (f : A -> B) (xs : list A),
  pmap f xs = map f xs.
Proof. intros A B f xs. reflexivity. Qed.

Lemma preduce_fold : forall {B : Type} (f : B -> B -> B) (init : B)
  (xs : list B), preduce f init xs = fold_left f xs init.
Proof. intros B f init xs. reflexivity. Qed.

Definition par_dft (n omega p : nat) (xs : list nat) : list nat :=
  pmap (fun k => fsum (fun j => fp_mul (nth j xs 0%nat)
                                      (fp_pow omega (j * k)%nat p) p) n p)
       (seq 0%nat n).

Definition par_idft (n omega p : nat) (xs : list nat) : list nat :=
  pmap (fun k => fp_mul (fp_inv n p)
                       (fsum (fun j => fp_mul (nth j xs 0%nat)
                          (fp_pow (fp_inv omega p) (j * k)%nat p) p) n p)
                       p)
       (seq 0%nat n).

Lemma par_dft_correct : forall n omega p xs,
  par_dft n omega p xs = dft n omega p xs.
Proof. intros n omega p xs. reflexivity. Qed.

Lemma par_idft_correct : forall n omega p xs,
  par_idft n omega p xs = idft n omega p xs.
Proof. intros n omega p xs. reflexivity. Qed.

Definition par_ntt4_fwd := par_dft 4 4 17.
Definition par_ntt4_inv := par_idft 4 4 17.
Definition par_ntt8_fwd := par_dft 8 2 17.
Definition par_ntt8_inv := par_idft 8 2 17.

Lemma par_ntt4_correct : forall xs, par_ntt4_fwd xs = ntt4_fwd xs.
Proof. intros xs. reflexivity. Qed.

Lemma par_ntt4_inv_correct : forall xs, par_ntt4_inv xs = ntt4_inv xs.
Proof. intros xs. reflexivity. Qed.

Lemma par_ntt8_correct : forall xs, par_ntt8_fwd xs = ntt8_fwd xs.
Proof. intros xs. reflexivity. Qed.

Lemma par_ntt8_inv_correct : forall xs, par_ntt8_inv xs = ntt8_inv xs.
Proof. intros xs. reflexivity. Qed.

Lemma fold_left_add_init : forall ys init,
  (fold_left Z.add ys init = (init + fold_left Z.add ys 0%Z))%Z.
Proof.
  induction ys as [| y ys IH]; intros init.
  - cbn [fold_left]. lia.
  - cbn [fold_left]. rewrite (IH (init + y)%Z).
    rewrite (IH (0 + y)%Z). lia.
Qed.

(* Deterministic partitioning: the parallel sum does not depend
   on how the list is split. *)
Lemma preduce_add_split : forall xs ys,
  (preduce Z.add 0%Z (xs ++ ys)
   = (preduce Z.add 0%Z xs + preduce Z.add 0%Z ys))%Z.
Proof.
  intros xs ys. unfold preduce. rewrite fold_left_app.
  rewrite fold_left_add_init. reflexivity.
Qed.

(* Bit encoder for register values: 32-bit little-endian lists. *)
Fixpoint nat_to_bits (v k : nat) : list bool :=
  match k with
  | 0%nat => []
  | S k' => Nat.odd v :: nat_to_bits (Nat.div2 v) k'
  end.

Lemma nat_to_bits_length : forall v k, length (nat_to_bits v k) = k.
Proof.
  intros v k. revert v. induction k as [| k IH]; intros v.
  - reflexivity.
  - cbn [nat_to_bits length]. rewrite IH. reflexivity.
Qed.

Lemma bits_to_nat_nat_to_bits : forall v k, (v < 2 ^ k)%nat ->
  bits_to_nat (nat_to_bits v k) = v.
Proof.
  intros v k. revert v. induction k as [| k IH]; intros v H.
  - assert (v = 0%nat) by (cbn [Nat.pow] in H; lia). subst v. reflexivity.
  - cbn [nat_to_bits bits_to_nat].
    assert (Hdiv : (Nat.div2 v < 2 ^ k)%nat).
    { rewrite Nat.div2_div. apply Nat.Div0.div_lt_upper_bound.
      cbn [Nat.pow] in H. lia. }
    rewrite (IH (Nat.div2 v) Hdiv).
    destruct (Nat.odd v) eqn:Eo; cbn.
    + pose proof (Nat.div2_odd v) as Hdv. rewrite Eo in Hdv.
      cbn [Nat.b2n] in Hdv. lia.
    + pose proof (Nat.div2_odd v) as Hdv. rewrite Eo in Hdv.
      cbn [Nat.b2n] in Hdv. lia.
Qed.

(* ---------- C2. End-to-end backend equivalence ---------- *)
(* p is in the Fermat-prime range (17 / 257 / 65537), so lowered
   values fit in 32-bit registers. *)

Lemma backend_equiv_add : forall n m p, (2 <= p)%Z -> (p <= 65537)%Z ->
  c_add (lower_nat n p) (lower_nat m p) p
    = field_add (lower_nat n p) (lower_nat m p) p
  /\ (reduce (Z.of_nat (bits_to_nat (fst (ripple_add
              (nat_to_bits (Z.to_nat (lower_nat n p)) 32%nat)
              (nat_to_bits (Z.to_nat (lower_nat m p)) 32%nat) false)))
            + Z.of_nat (2 ^ 32)%nat
              * (if snd (ripple_add
              (nat_to_bits (Z.to_nat (lower_nat n p)) 32%nat)
              (nat_to_bits (Z.to_nat (lower_nat m p)) 32%nat) false)
                 then 1 else 0))%Z p
    = field_add (lower_nat n p) (lower_nat m p) p)
  /\ (reduce (preduce Z.add 0%Z [lower_nat n p; lower_nat m p]) p
    = field_add (lower_nat n p) (lower_nat m p) p)%Z.
Proof.
  intros n m p Hp1 Hp2.
  assert (Hln : (0 <= lower_nat n p)%Z).
  { unfold lower_nat.
    pose proof (reduce_range (Z.of_nat n) p ltac:(lia)) as Hr. lia. }
  assert (Hlm : (0 <= lower_nat m p)%Z).
  { unfold lower_nat.
    pose proof (reduce_range (Z.of_nat m) p ltac:(lia)) as Hr. lia. }
  assert (Hlt32n : (Z.to_nat (lower_nat n p) < 2 ^ 32)%nat).
  { apply Nat2Z.inj_lt. rewrite Z2Nat.id by exact Hln.
    rewrite Nat2Z.inj_pow. cbn [Z.of_nat].
    unfold lower_nat.
    pose proof (reduce_range (Z.of_nat n) p ltac:(lia)) as Hr. lia. }
  assert (Hlt32m : (Z.to_nat (lower_nat m p) < 2 ^ 32)%nat).
  { apply Nat2Z.inj_lt. rewrite Z2Nat.id by exact Hlm.
    rewrite Nat2Z.inj_pow. cbn [Z.of_nat].
    unfold lower_nat.
    pose proof (reduce_range (Z.of_nat m) p ltac:(lia)) as Hr. lia. }
  assert (Hlen32 : length (nat_to_bits (Z.to_nat (lower_nat n p)) 32%nat)
                   = length (nat_to_bits (Z.to_nat (lower_nat m p)) 32%nat))
    by (rewrite !nat_to_bits_length; reflexivity).
  split; [apply c_add_correct; exact Hp1 |].
  split.
  - assert (Hm := machine_add_correct
                    (nat_to_bits (Z.to_nat (lower_nat n p)) 32%nat)
                    (nat_to_bits (Z.to_nat (lower_nat m p)) 32%nat)
                    p Hlen32 Hp1).
    rewrite !nat_to_bits_length in Hm.
    rewrite (bits_to_nat_nat_to_bits (Z.to_nat (lower_nat n p))
               32%nat Hlt32n) in Hm.
    rewrite (bits_to_nat_nat_to_bits (Z.to_nat (lower_nat m p))
               32%nat Hlt32m) in Hm.
    rewrite Z2Nat.id in Hm by exact Hln.
    rewrite Z2Nat.id in Hm by exact Hlm.
    symmetry. exact Hm.
  - unfold preduce, field_add, reduce. cbn [fold_left].
    rewrite Z.add_0_l. reflexivity.
Qed.

Lemma backend_equiv_mul : forall n m p, (2 <= p)%Z -> (p <= 65537)%Z ->
  c_mul (lower_nat n p) (lower_nat m p) p
    = field_mul (lower_nat n p) (lower_nat m p) p
  /\ (reduce (preduce Z.mul 1%Z [lower_nat n p; lower_nat m p]) p
    = field_mul (lower_nat n p) (lower_nat m p) p)%Z.
Proof.
  intros n m p Hp1 Hp2.
  split; [apply c_mul_correct; exact Hp1 |].
  unfold preduce, field_mul, reduce. cbn [fold_left].
  rewrite Z.mul_1_l. reflexivity.
Qed.

