(* SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001 *)
(* FermatNTT.v — ADR-035 Church-Chapel Arithmetic Correspondence.
   Number-theoretic transform over the nat field operations of
   NandBlackLinalg, via FiniteField. Naive DFT / inverse DFT, the
   orthogonality of roots of unity, and correctness of the concrete
   NTTs of length 4 and 8 modulo 17 (omega = 4 and omega = 2). *)

Require Import Bool Lia Arith List Nat ZArith Znumtheory.
Import ListNotations.
Require Import NandBlackLinalg NandFermat FermatNumbers NandPocklington FiniteField.

(* ---------- 1. Finite sums in the field ---------- *)

Fixpoint fsum (f : nat -> nat) (n p : nat) : nat :=
  match n with
  | 0%nat => 0%nat
  | S n' => fp_add (f n') (fsum f n' p) p
  end.

Lemma fsum_bound : forall (f : nat -> nat) n p, (0 < p)%nat ->
  (forall j, (j < n)%nat -> (f j < p)%nat) ->
  (fsum f n p < p)%nat.
Proof.
  intros f n p Hp Hf. induction n as [|n IH].
  - cbn [fsum]. exact Hp.
  - assert (Hf' : forall j, (j < n)%nat -> (f j < p)%nat)
      by (intros j Hj; apply Hf; lia).
    assert (Hfn : (f n < p)%nat) by (apply Hf; lia).
    cbn [fsum]. apply fp_add_bound; [exact Hp | exact Hfn | apply IH; exact Hf'].
Qed.

Lemma fsum_ext : forall (f g : nat -> nat) n p,
  (forall j, (j < n)%nat -> f j = g j) ->
  fsum f n p = fsum g n p.
Proof.
  intros f g n p H. induction n as [|n IH].
  - reflexivity.
  - assert (H' : forall j, (j < n)%nat -> f j = g j)
      by (intros j Hj; apply H; lia).
    assert (Hn : f n = g n) by (apply H; lia).
    cbn [fsum]. rewrite Hn. rewrite IH by exact H'. reflexivity.
Qed.

Lemma fsum_0 : forall n p, (0 < p)%nat -> fsum (fun _ => 0%nat) n p = 0%nat.
Proof.
  intros n p Hp. induction n as [|n IH].
  - reflexivity.
  - cbn [fsum]. rewrite IH. apply fp_add_0; lia.
Qed.

Lemma fsum_all_0 : forall (f : nat -> nat) n p, (0 < p)%nat ->
  (forall j, (j < n)%nat -> f j = 0%nat) -> fsum f n p = 0%nat.
Proof.
  intros f n p Hp H. induction n as [|n IH].
  - reflexivity.
  - assert (H' : forall j, (j < n)%nat -> f j = 0%nat)
      by (intros j Hj; apply H; lia).
    assert (Hn : f n = 0%nat) by (apply H; lia).
    cbn [fsum]. rewrite Hn. rewrite IH by exact H'. apply fp_add_0; lia.
Qed.

Lemma fp_add_swap : forall a b c d p, (0 < p)%nat ->
  (a < p)%nat -> (b < p)%nat -> (c < p)%nat -> (d < p)%nat ->
  fp_add (fp_add a b p) (fp_add c d p) p = fp_add (fp_add a c p) (fp_add b d p) p.
Proof.
  intros a b c d p Hp Ha Hb Hc Hd.
  assert (Hcd : (fp_add c d p < p)%nat) by (apply fp_add_bound; assumption).
  assert (Hbd : (fp_add b d p < p)%nat) by (apply fp_add_bound; assumption).
  rewrite (fp_add_assoc a b (fp_add c d p) p Hp Ha Hb Hcd).
  rewrite <- (fp_add_assoc b c d p Hp Hb Hc Hd).
  rewrite (fp_add_comm b c p Hp).
  rewrite (fp_add_assoc c b d p Hp Hc Hb Hd).
  rewrite <- (fp_add_assoc a c (fp_add b d p) p Hp Ha Hc Hbd).
  reflexivity.
Qed.

Lemma fsum_add : forall (f g : nat -> nat) n p, (0 < p)%nat ->
  (forall j, (j < n)%nat -> (f j < p)%nat) ->
  (forall j, (j < n)%nat -> (g j < p)%nat) ->
  fsum (fun j => fp_add (f j) (g j) p) n p = fp_add (fsum f n p) (fsum g n p) p.
Proof.
  intros f g n p Hp Hf Hg. induction n as [|n IH].
  - cbn [fsum]. symmetry. apply fp_add_0; lia.
  - assert (Hf' : forall j, (j < n)%nat -> (f j < p)%nat)
      by (intros j Hj; apply Hf; lia).
    assert (Hg' : forall j, (j < n)%nat -> (g j < p)%nat)
      by (intros j Hj; apply Hg; lia).
    assert (Hfn : (f n < p)%nat) by (apply Hf; lia).
    assert (Hgn : (g n < p)%nat) by (apply Hg; lia).
    assert (HFn : (fsum f n p < p)%nat) by (apply fsum_bound; assumption).
    assert (HGn : (fsum g n p < p)%nat) by (apply fsum_bound; assumption).
    cbn [fsum]. rewrite (IH Hf' Hg').
    apply fp_add_swap; assumption.
Qed.

Lemma fsum_mul_l : forall (c : nat) (f : nat -> nat) n p, (0 < p)%nat ->
  (c < p)%nat -> (forall j, (j < n)%nat -> (f j < p)%nat) ->
  fsum (fun j => fp_mul c (f j) p) n p = fp_mul c (fsum f n p) p.
Proof.
  intros c f n p Hp Hc Hf. induction n as [|n IH].
  - cbn [fsum]. symmetry. apply fp_mul_0. exact Hp.
  - assert (Hf' : forall j, (j < n)%nat -> (f j < p)%nat)
      by (intros j Hj; apply Hf; lia).
    assert (Hfn : (f n < p)%nat) by (apply Hf; lia).
    assert (HFn : (fsum f n p < p)%nat) by (apply fsum_bound; assumption).
    cbn [fsum]. rewrite (IH Hf').
    rewrite (fp_mul_comm c (fp_add (f n) (fsum f n p) p) p Hp).
    rewrite (fp_mul_add_distr (f n) (fsum f n p) c p Hp Hfn HFn).
    rewrite (fp_mul_comm (f n) c p Hp).
    rewrite (fp_mul_comm (fsum f n p) c p Hp).
    reflexivity.
Qed.

Lemma fsum_swap : forall (f : nat -> nat -> nat) n m p, (0 < p)%nat ->
  (forall j l, (j < n)%nat -> (l < m)%nat -> (f j l < p)%nat) ->
  fsum (fun j => fsum (fun l => f j l) m p) n p
  = fsum (fun l => fsum (fun j => f j l) n p) m p.
Proof.
  intros f n m p Hp Hf. induction n as [|n IH].
  - cbn [fsum]. symmetry. apply fsum_0. exact Hp.
  - assert (Hf' : forall j l, (j < n)%nat -> (l < m)%nat -> (f j l < p)%nat)
      by (intros j l Hj Hl; apply Hf; lia).
    assert (Hfn : forall l, (l < m)%nat -> (f n l < p)%nat)
      by (intros l Hl; apply Hf; lia).
    cbn [fsum].
    rewrite (IH Hf').
    rewrite <- (fsum_add (fun l => f n l) (fun l => fsum (fun j => f j l) n p) m p Hp).
    + apply fsum_ext. intros l Hl. cbn [fsum]. reflexivity.
    + intros l Hl. apply Hfn. exact Hl.
    + intros l Hl. apply fsum_bound; [exact Hp |].
      intros j Hj. apply Hf; lia.
Qed.

Lemma fsum_single : forall (f : nat -> nat) n k p, (0 < p)%nat ->
  (k < n)%nat ->
  (forall l, (l < n)%nat -> l <> k -> f l = 0%nat) ->
  (f k < p)%nat ->
  fsum f n p = f k.
Proof.
  intros f n k p Hp Hkn H0 Hfk.
  revert k Hkn H0 Hfk.
  induction n as [|n IH]; intros k Hkn H0 Hfk.
  - lia.
  - destruct (Nat.eq_dec n k) as [Heq | Hne].
    + subst n. cbn [fsum].
      rewrite (fsum_all_0 f k p Hp).
      2: { intros j Hj. apply H0; lia. }
      apply fp_add_0; lia.
    + assert (Hkn' : (k < n)%nat) by lia.
      assert (H0' : forall l, (l < n)%nat -> l <> k -> f l = 0%nat)
        by (intros l Hl Hlk; apply H0; lia).
      assert (Hfn : f n = 0%nat) by (apply H0; lia).
      assert (Hfb : forall j, (j < n)%nat -> (f j < p)%nat).
      { intros j Hj. destruct (Nat.eq_dec j k) as [Heqj | Hjk].
        - subst j. exact Hfk.
        - assert (Hjz : f j = 0%nat) by (apply H0; [lia | exact Hjk]).
          rewrite Hjz. lia. }
      assert (HFn : (fsum f n p < p)%nat) by (apply fsum_bound; assumption).
      cbn [fsum]. rewrite Hfn.
      rewrite (fp_add_comm 0 (fsum f n p) p Hp).
      rewrite (fp_add_0 (fsum f n p) p Hp HFn).
      apply IH; assumption.
Qed.

(* ---------- 2. Power algebra in the field ---------- *)

Lemma fp_pow_one : forall e p, (1 < p)%nat -> fp_pow 1 e p = 1%nat.
Proof.
  intros e p Hp. rewrite fp_pow_closed by lia.
  rewrite Nat.pow_1_l. apply Nat.mod_small. exact Hp.
Qed.

Lemma fp_pow_add : forall a e1 e2 p, (0 < p)%nat ->
  fp_pow a (e1 + e2) p = fp_mul (fp_pow a e1 p) (fp_pow a e2 p) p.
Proof.
  intros a e1 e2 p Hp.
  rewrite fp_pow_closed by exact Hp.
  rewrite fp_pow_closed by exact Hp.
  rewrite fp_pow_closed by exact Hp.
  rewrite fp_mul_closed by exact Hp.
  rewrite Nat.pow_add_r.
  rewrite Nat.mul_mod by lia.
  reflexivity.
Qed.

Lemma fp_pow_mul : forall a e1 e2 p, (0 < p)%nat ->
  fp_pow a (e1 * e2) p = fp_pow (fp_pow a e1 p) e2 p.
Proof.
  intros a e1 e2 p Hp.
  rewrite fp_pow_closed by exact Hp.
  rewrite fp_pow_closed by exact Hp.
  rewrite fp_pow_closed by exact Hp.
  rewrite (pow_mod (a ^ e1) e2 p Hp).
  rewrite <- Nat.pow_mul_r.
  reflexivity.
Qed.

Lemma fp_pow_period : forall omega n p e, (0 < p)%nat -> (1 < p)%nat ->
  (0 < n)%nat -> fp_pow omega n p = 1%nat ->
  fp_pow omega e p = fp_pow omega (e mod n) p.
Proof.
  intros omega n p e Hp Hp1 Hn Hord.
  assert (HL : fp_pow omega e p
               = fp_mul (fp_pow omega (n * (e / n)) p) (fp_pow omega (e mod n) p) p).
  { rewrite (Nat.div_mod_eq e n) at 1. apply fp_pow_add. exact Hp. }
  rewrite HL.
  rewrite fp_pow_mul by exact Hp.
  rewrite Hord.
  rewrite fp_pow_one by exact Hp1.
  rewrite (fp_mul_comm 1 (fp_pow omega (e mod n) p) p Hp).
  apply fp_mul_1; [exact Hp | apply fp_pow_bound; exact Hp].
Qed.

(* ---------- 3. Uniqueness of the inverse, and its power form ---------- *)

Lemma fp_mul_inv_unique : forall x y a p, (0 < p)%nat ->
  (x < p)%nat -> (y < p)%nat -> (a < p)%nat ->
  fp_mul x a p = 1%nat -> fp_mul y a p = 1%nat -> x = y.
Proof.
  intros x y a p Hp Hx Hy Ha Hx1 Hy1.
  rewrite <- (fp_mul_1 x p Hp Hx).
  rewrite <- Hy1.
  rewrite <- fp_mul_assoc by exact Hp.
  rewrite (fp_mul_comm x y p Hp).
  rewrite fp_mul_assoc by exact Hp.
  rewrite Hx1.
  apply fp_mul_1; assumption.
Qed.

Lemma fp_mul_inv_cancel : forall a x p, (0 < p)%nat ->
  (1 <= a)%nat -> (a < p)%nat -> (x < p)%nat ->
  prime (Z.of_nat p) -> (2 <= p)%nat ->
  fp_mul (fp_inv a p) (fp_mul a x p) p = x.
Proof.
  intros a x p Hp Ha1 Hap Hx Hprime Hp2.
  rewrite <- fp_mul_assoc by exact Hp.
  rewrite (field_inv a p Hp2 Hprime Ha1 Hap).
  rewrite (fp_mul_comm 1 x p Hp).
  apply fp_mul_1; assumption.
Qed.

Lemma fp_inv_eq_pow : forall omega n p, (0 < p)%nat -> (1 < p)%nat ->
  (2 <= p)%nat -> prime (Z.of_nat p) -> (0 < n)%nat ->
  (1 <= omega)%nat -> (omega < p)%nat -> fp_pow omega n p = 1%nat ->
  fp_inv omega p = fp_pow omega (n - 1) p.
Proof.
  intros omega n p Hp Hp1 Hp2 Hprime Hn Hom1 Homlt Hord.
  apply (fp_mul_inv_unique (fp_inv omega p) (fp_pow omega (n - 1) p) omega p Hp).
  - unfold fp_inv. apply fp_pow_bound. exact Hp.
  - apply fp_pow_bound. exact Hp.
  - exact Homlt.
  - apply field_inv; assumption.
  - assert (H1 : fp_pow omega 1 p = omega).
    { rewrite fp_pow_closed by exact Hp. rewrite Nat.pow_1_r.
      apply Nat.mod_small. exact Homlt. }
    assert (Hn1 : ((n - 1) + 1 = n)%nat) by lia.
    assert (H2 : fp_pow omega n p
                 = fp_mul (fp_pow omega (n - 1) p) (fp_pow omega 1 p) p).
    { rewrite <- Hn1 at 1. apply fp_pow_add. exact Hp. }
    rewrite H1 in H2. rewrite Hord in H2.
    symmetry. exact H2.
Qed.

(* ---------- 4. The exponent identity, via Z ---------- *)

Lemma exp_mod_identity : forall l k j n, (0 < n)%nat ->
  (l < n)%nat -> (k < n)%nat ->
  ((l * j + (n - 1) * (j * k)) mod n = (j * ((l + n - k) mod n)) mod n)%nat.
Proof.
  intros l k j n Hn Hl Hk.
  assert (HnZ : (Z.of_nat n <> 0)%Z) by lia.
  assert (Hkey : (Z.of_nat (l * j + (n - 1) * (j * k)) mod Z.of_nat n
                  = Z.of_nat (j * ((l + n - k) mod n)) mod Z.of_nat n)%Z).
  { rewrite Nat2Z.inj_add, Nat2Z.inj_mul, Nat2Z.inj_mul, Nat2Z.inj_mul.
    rewrite Nat2Z.inj_sub by lia.
    rewrite Nat2Z.inj_mul, Nat2Z.inj_mod.
    rewrite Nat2Z.inj_sub by lia.
    rewrite Nat2Z.inj_add.
    rewrite Z.mul_mod_idemp_r by exact HnZ.
    assert (HL : (Z.of_nat l * Z.of_nat j
                  + (Z.of_nat n - Z.of_nat 1) * (Z.of_nat j * Z.of_nat k)
                  = (Z.of_nat l * Z.of_nat j - Z.of_nat j * Z.of_nat k)
                    + (Z.of_nat j * Z.of_nat k) * Z.of_nat n)%Z) by ring.
    assert (HR : (Z.of_nat j * (Z.of_nat l + Z.of_nat n - Z.of_nat k)
                  = (Z.of_nat l * Z.of_nat j - Z.of_nat j * Z.of_nat k)
                    + Z.of_nat j * Z.of_nat n)%Z) by ring.
    rewrite HL. rewrite HR.
    rewrite Z.mod_add by exact HnZ.
    rewrite Z.mod_add by exact HnZ.
    reflexivity. }
  rewrite <- Nat2Z.inj_mod in Hkey.
  rewrite <- Nat2Z.inj_mod in Hkey.
  apply Nat2Z.inj. exact Hkey.
Qed.

(* ---------- 5. The DFT kernel ---------- *)

Lemma fp_pow_kernel : forall omega n p l k j,
  (0 < p)%nat -> (1 < p)%nat -> (0 < n)%nat ->
  (l < n)%nat -> (k < n)%nat ->
  fp_pow omega n p = 1%nat ->
  fp_inv omega p = fp_pow omega (n - 1) p ->
  fp_mul (fp_pow omega (l * j) p) (fp_pow (fp_inv omega p) (j * k) p) p
  = fp_pow omega (j * ((l + n - k) mod n)) p.
Proof.
  intros omega n p l k j Hp Hp1 Hn Hl Hk Hord Hinv.
  rewrite Hinv.
  rewrite <- (fp_pow_mul omega (n - 1) (j * k) p Hp).
  rewrite <- (fp_pow_add omega (l * j) ((n - 1) * (j * k)) p Hp).
  rewrite (fp_pow_period omega n p (l * j + (n - 1) * (j * k)) Hp Hp1 Hn Hord).
  rewrite (exp_mod_identity l k j n Hn Hl Hk).
  rewrite <- (fp_pow_period omega n p (j * ((l + n - k) mod n)) Hp Hp1 Hn Hord).
  reflexivity.
Qed.

(* ---------- 6. When the residue exponent vanishes ---------- *)

Lemma mod_n_sub_zero : forall l k n, (0 < n)%nat ->
  (l < n)%nat -> (k < n)%nat ->
  ((l + n - k) mod n = 0)%nat <-> l = k.
Proof.
  intros l k n Hn Hl Hk.
  destruct (le_gt_dec k l) as [Hkl | Hkl].
  - replace (l + n - k)%nat with ((l - k) + n)%nat by lia.
    rewrite Nat.Div0.add_mod by lia.
    rewrite Nat.Div0.mod_same by lia.
    rewrite Nat.add_0_r.
    rewrite Nat.Div0.mod_mod by lia.
    rewrite Nat.mod_small by lia.
    split; intros H; lia.
  - assert (H1 : (l + n - k < n)%nat) by lia.
    assert (H2 : (0 < l + n - k)%nat) by lia.
    rewrite Nat.mod_small by lia.
    split; intros H; lia.
Qed.

(* ---------- 7. The DFT and its inverse ---------- *)

Definition dft (n omega p : nat) (xs : list nat) : list nat :=
  map (fun k => fsum (fun j => fp_mul (nth j xs 0%nat) (fp_pow omega (j * k) p) p) n p)
      (seq 0%nat n).

Definition idft (n omega p : nat) (xs : list nat) : list nat :=
  map (fun k => fp_mul (fp_inv n p)
                       (fsum (fun j => fp_mul (nth j xs 0%nat)
                                              (fp_pow (fp_inv omega p) (j * k) p) p) n p)
                       p)
      (seq 0%nat n).

Lemma dft_length : forall n omega p xs, length (dft n omega p xs) = n.
Proof.
  intros n omega p xs. unfold dft. rewrite map_length, seq_length. reflexivity.
Qed.

Lemma idft_length : forall n omega p xs, length (idft n omega p xs) = n.
Proof.
  intros n omega p xs. unfold idft. rewrite map_length, seq_length. reflexivity.
Qed.

Lemma dft_nth : forall n omega p xs k, (k < n)%nat ->
  nth k (dft n omega p xs) 0%nat
  = fsum (fun j => fp_mul (nth j xs 0%nat) (fp_pow omega (j * k) p) p) n p.
Proof.
  intros n omega p xs k Hk. unfold dft.
  rewrite (@nth_indep _ _ k 0%nat
    ((fun k0 : nat => fsum (fun j : nat => fp_mul (nth j xs 0%nat) (fp_pow omega (j * k0) p) p) n p)
       0%nat)).
  2: { rewrite map_length, seq_length. exact Hk. }
  rewrite (@map_nth nat nat (fun k0 : nat => fsum (fun j : nat => fp_mul (nth j xs 0%nat) (fp_pow omega (j * k0) p) p) n p) (seq 0%nat n) 0%nat k).
  rewrite (@seq_nth n 0%nat k 0%nat Hk).
  cbn beta. rewrite Nat.add_0_l. reflexivity.
Qed.

Lemma idft_nth : forall n omega p xs k, (k < n)%nat ->
  nth k (idft n omega p xs) 0%nat
  = fp_mul (fp_inv n p)
           (fsum (fun j => fp_mul (nth j xs 0%nat) (fp_pow (fp_inv omega p) (j * k) p) p) n p)
           p.
Proof.
  intros n omega p xs k Hk. unfold idft.
  rewrite (@nth_indep _ _ k 0%nat
    ((fun k0 : nat => fp_mul (fp_inv n p)
       (fsum (fun j : nat => fp_mul (nth j xs 0%nat) (fp_pow (fp_inv omega p) (j * k0) p) p) n p)
       p) 0%nat)).
  2: { rewrite map_length, seq_length. exact Hk. }
  rewrite (@map_nth nat nat (fun k0 : nat => fp_mul (fp_inv n p) (fsum (fun j : nat => fp_mul (nth j xs 0%nat) (fp_pow (fp_inv omega p) (j * k0) p) p) n p) p) (seq 0%nat n) 0%nat k).
  rewrite (@seq_nth n 0%nat k 0%nat Hk).
  cbn beta. rewrite Nat.add_0_l. reflexivity.
Qed.

(* ---------- 8. DFT followed by IDFT is the identity ---------- *)

Lemma dft_idft : forall n omega p xs,
  (0 < n)%nat -> (1 < p)%nat -> (2 <= p)%nat -> prime (Z.of_nat p) ->
  (1 <= omega)%nat -> (omega < p)%nat -> (n < p)%nat ->
  fp_pow omega n p = 1%nat ->
  (forall r, (r < n)%nat ->
     fsum (fun j => fp_pow omega (j * r) p) n p
     = (if Nat.eqb r 0%nat then n else 0%nat)%nat) ->
  length xs = n ->
  (forall x, In x xs -> (x < p)%nat) ->
  idft n omega p (dft n omega p xs) = xs.
Proof.
  intros n omega p xs Hn Hp1 Hp2 Hprime Hom1 Homlt Hnp Hord Horth Hlen Hxb.
  assert (Hp0 : (0 < p)%nat) by lia.
  assert (Hinv : fp_inv omega p = fp_pow omega (n - 1) p).
  { apply fp_inv_eq_pow; assumption. }
  assert (HlenI : length (idft n omega p (dft n omega p xs)) = length xs).
  { rewrite idft_length. symmetry. exact Hlen. }
  apply (nth_ext _ _ 0%nat 0%nat).
  - exact HlenI.
  - intros k Hk. rewrite idft_length in Hk.
    rewrite (idft_nth n omega p (dft n omega p xs) k).
    2: { exact Hk. }
    assert (Hnth : forall j, (j < n)%nat ->
      nth j (dft n omega p xs) 0%nat
      = fsum (fun l => fp_mul (nth l xs 0%nat) (fp_pow omega (l * j) p) p) n p).
    { intros j Hj. apply dft_nth. exact Hj. }
    assert (Hxb_nth : forall l, (l < n)%nat -> (nth l xs 0%nat < p)%nat).
    { intros l Hl. apply Hxb. apply nth_In. rewrite Hlen. exact Hl. }
    assert (HA1 : forall j, (j < n)%nat ->
      fp_mul (nth j (dft n omega p xs) 0%nat) (fp_pow (fp_inv omega p) (j * k) p) p
      = fsum (fun l => fp_mul (fp_mul (nth l xs 0%nat) (fp_pow omega (l * j) p) p)
                              (fp_pow (fp_inv omega p) (j * k) p) p) n p).
    { intros j Hj. rewrite (Hnth j Hj).
      rewrite (fp_mul_comm (fsum (fun l => fp_mul (nth l xs 0%nat) (fp_pow omega (l * j) p) p) n p)
                           (fp_pow (fp_inv omega p) (j * k) p) p Hp0).
      rewrite <- (fsum_mul_l (fp_pow (fp_inv omega p) (j * k) p)
                             (fun l => fp_mul (nth l xs 0%nat) (fp_pow omega (l * j) p) p)
                             n p Hp0).
      2: { apply fp_pow_bound. exact Hp0. }
      2: { intros l Hl. apply fp_mul_bound. exact Hp0. }
      apply fsum_ext. intros l Hl. apply fp_mul_comm. exact Hp0. }
    assert (HA2 : fsum (fun j => fsum (fun l => fp_mul (fp_mul (nth l xs 0%nat) (fp_pow omega (l * j) p) p)
                                                      (fp_pow (fp_inv omega p) (j * k) p) p) n p) n p
                  = fsum (fun l => fsum (fun j => fp_mul (fp_mul (nth l xs 0%nat) (fp_pow omega (l * j) p) p)
                                                      (fp_pow (fp_inv omega p) (j * k) p) p) n p) n p).
    { apply fsum_swap; [exact Hp0 |].
      intros j l Hj Hl. apply fp_mul_bound. exact Hp0. }
    assert (HA3 : forall l j, (l < n)%nat ->
      fp_mul (fp_mul (nth l xs 0%nat) (fp_pow omega (l * j) p) p)
             (fp_pow (fp_inv omega p) (j * k) p) p
      = fp_mul (nth l xs 0%nat) (fp_pow omega (j * ((l + n - k) mod n)) p) p).
    { intros l j Hl.
      rewrite fp_mul_assoc by exact Hp0.
      rewrite (fp_pow_kernel omega n p l k j Hp0 Hp1 Hn Hl Hk Hord Hinv).
      reflexivity. }
    assert (HA4 : forall l, (l < n)%nat ->
      fsum (fun j => fp_mul (fp_mul (nth l xs 0%nat) (fp_pow omega (l * j) p) p)
                            (fp_pow (fp_inv omega p) (j * k) p) p) n p
      = fp_mul (nth l xs 0%nat)
               (fsum (fun j => fp_pow omega (j * ((l + n - k) mod n)) p) n p) p).
    { intros l Hl.
      rewrite (fsum_ext (fun j => fp_mul (fp_mul (nth l xs 0%nat) (fp_pow omega (l * j) p) p)
                                        (fp_pow (fp_inv omega p) (j * k) p) p)
                        (fun j => fp_mul (nth l xs 0%nat)
                                        (fp_pow omega (j * ((l + n - k) mod n)) p) p)
                        n p).
      2: { intros j Hj. apply HA3. exact Hl. }
      apply fsum_mul_l;
        [exact Hp0 | apply Hxb_nth; exact Hl | intros j Hj; apply fp_pow_bound; exact Hp0]. }
    assert (HA5 : forall l, (l < n)%nat ->
      fsum (fun j => fp_pow omega (j * ((l + n - k) mod n)) p) n p
      = (if Nat.eqb ((l + n - k) mod n) 0%nat then n else 0%nat)%nat).
    { intros l Hl. apply Horth. apply Nat.mod_upper_bound. lia. }
    assert (HA6 : fsum (fun l => fp_mul (nth l xs 0%nat)
               (if Nat.eqb ((l + n - k) mod n) 0%nat then n else 0%nat) p) n p
               = fp_mul (nth k xs 0%nat)
                        (if Nat.eqb ((k + n - k) mod n) 0%nat then n else 0%nat) p).
    { apply (fsum_single (fun l => fp_mul (nth l xs 0%nat)
               (if Nat.eqb ((l + n - k) mod n) 0%nat then n else 0%nat) p) n k p Hp0 Hk).
      - intros l Hl Hlk.
        assert (Hmod : ((l + n - k) mod n <> 0)%nat).
        { intros Hm. apply (proj1 (mod_n_sub_zero l k n Hn Hl Hk)) in Hm. contradiction. }
        destruct (Nat.eqb ((l + n - k) mod n) 0%nat) eqn:E.
        + apply Nat.eqb_eq in E. contradiction.
        + apply fp_mul_0. exact Hp0.
      - assert (Hmodk : ((k + n - k) mod n = 0)%nat).
        { replace (k + n - k)%nat with n by lia. apply Nat.Div0.mod_same. }
        rewrite Hmodk. rewrite Nat.eqb_refl.
        apply fp_mul_bound. exact Hp0. }
    assert (HA6' : fp_mul (nth k xs 0%nat)
                        (if Nat.eqb ((k + n - k) mod n) 0%nat then n else 0%nat) p
                   = fp_mul (nth k xs 0%nat) n p).
    { assert (Hmodk : ((k + n - k) mod n = 0)%nat).
      { replace (k + n - k)%nat with n by lia. apply Nat.Div0.mod_same. }
      rewrite Hmodk. rewrite Nat.eqb_refl. reflexivity. }
    rewrite (fsum_ext (fun j => fp_mul (nth j (dft n omega p xs) 0%nat) (fp_pow (fp_inv omega p) (j * k) p) p)
                      (fun j => fsum (fun l => fp_mul (fp_mul (nth l xs 0%nat) (fp_pow omega (l * j) p) p)
                                                      (fp_pow (fp_inv omega p) (j * k) p) p) n p)
                      n p).
    2: { intros j Hj. apply HA1. exact Hj. }
    rewrite HA2.
    rewrite (fsum_ext (fun l => fsum (fun j => fp_mul (fp_mul (nth l xs 0%nat) (fp_pow omega (l * j) p) p)
                                                      (fp_pow (fp_inv omega p) (j * k) p) p) n p)
                      (fun l => fp_mul (nth l xs 0%nat)
                                      (fsum (fun j => fp_pow omega (j * ((l + n - k) mod n)) p) n p) p)
                      n p).
    2: { intros l Hl. apply HA4. exact Hl. }
    rewrite (fsum_ext (fun l => fp_mul (nth l xs 0%nat)
                                      (fsum (fun j => fp_pow omega (j * ((l + n - k) mod n)) p) n p) p)
                      (fun l => fp_mul (nth l xs 0%nat)
                                      (if Nat.eqb ((l + n - k) mod n) 0%nat then n else 0%nat) p)
                      n p).
    2: { intros l Hl. rewrite (HA5 l Hl). reflexivity. }
    rewrite HA6.
    rewrite HA6'.
    rewrite (fp_mul_comm (nth k xs 0%nat) n p Hp0).
    apply fp_mul_inv_cancel; [exact Hp0 | lia | exact Hnp | apply Hxb_nth; exact Hk | exact Hprime | exact Hp2].
Qed.

(* ---------- 9. Orthogonality for the concrete NTTs ---------- *)

Lemma orth4 : forall r, (r < 4)%nat ->
  fsum (fun j => fp_pow 4 (j * r) 17) 4 17
  = (if Nat.eqb r 0%nat then 4%nat else 0%nat)%nat.
Proof.
  intros r Hr. destruct r as [|[|[|[|r]]]]; try lia; reflexivity.
Qed.

Lemma orth8 : forall r, (r < 8)%nat ->
  fsum (fun j => fp_pow 2 (j * r) 17) 8 17
  = (if Nat.eqb r 0%nat then 8%nat else 0%nat)%nat.
Proof.
  intros r Hr.
  destruct r as [|[|[|[|[|[|[|[|r]]]]]]]]; try lia; reflexivity.
Qed.

(* ---------- 10. The concrete NTTs modulo 17 ---------- *)

Definition ntt4_fwd := dft 4 4 17.
Definition ntt4_inv := idft 4 4 17.
Definition ntt8_fwd := dft 8 2 17.
Definition ntt8_inv := idft 8 2 17.

Lemma ntt4_correct : forall xs, length xs = 4%nat ->
  (forall x, In x xs -> (x < 17)%nat) -> ntt4_inv (ntt4_fwd xs) = xs.
Proof.
  intros xs Hlen Hxb. unfold ntt4_inv, ntt4_fwd.
  apply (dft_idft 4 4 17 xs); try lia.
  - exact prime_17.
  - reflexivity.
  - exact orth4.
  - exact Hxb.
Qed.

Lemma ntt8_correct : forall xs, length xs = 8%nat ->
  (forall x, In x xs -> (x < 17)%nat) -> ntt8_inv (ntt8_fwd xs) = xs.
Proof.
  intros xs Hlen Hxb. unfold ntt8_inv, ntt8_fwd.
  apply (dft_idft 8 2 17 xs); try lia.
  - exact prime_17.
  - reflexivity.
  - exact orth8.
  - exact Hxb.
Qed.
