(* Port of lean/Quantabeta/Validation.lean
   Layer 5: Formal Validation. Coq stdlib only (the source imports Mathlib).
   - Tick in the source carries 0 < price, but pnl appends the sentinel <0, _> and
     IsRobust builds perturbed ticks whose positivity does not follow; both are
     ported over raw prices (pnl_prices) so the definitions are well-formed.
   - axiom ramanujan_partition_congruence_5 (placeholder partitionNum := 0) is replaced
     by a proof for k <= 50 with the real partition numbers of Features.v.
   - axiom deligne_hecke_bound is false as stated (a_p is unconstrained); its
     negation is proved instead of assuming it.
   - theorem trivially_robust_increasing is false as stated; pnl telescopes to
     -signal * first price, and its negation is proved. *)
(* SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
   Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust. *)

From Coq Require Import ZArith QArith Qabs List Znumtheory Lia.
From QuantaBeta Require Import Features Partition.
Import ListNotations.
Open Scope Q_scope.

(* ─── Core types ─── *)

(* A compiled factor signal: rational value bounded in [-1, 1] *)
Record Factor := { signal : Q; bounded : -1 <= signal /\ signal <= 1 }.

(* Market tick: rational price, positive *)
Record Tick := { price : Q; positive : 0 < price }.

(* Entropy-bounded noise: perturbation magnitude bounded by epsilon *)
Record EntropyBoundedNoise := { epsilon : Q; eps_positive : 0 < epsilon }.

(* zipWith over prices and (tail ++ [0]), summed with foldl *)
Fixpoint zip_with {A B C} (f : A -> B -> C) (a : list A) (b : list B) : list C :=
  match a, b with
  | x :: xs, y :: ys => f x y :: zip_with f xs ys
  | _, _ => []
  end.

Definition pnl_prices (s : Q) (prices : list Q) : Q :=
  fold_left Qplus (zip_with (fun a b => s * (b - a)) prices (tl prices ++ [0])) 0.

Definition pnl (f : Factor) (ticks : list Tick) : Q := pnl_prices (signal f) (map price ticks).

(* ─── Golden ratio ─── *)

Definition phi : Q := 1 + 1618033988749895 # 1000000000000000.

Theorem phi_approx_property : phi > 1.
Proof. unfold phi, Qlt. simpl. lia. Qed.

(* ─── Ramanujan congruence invariant ─── *)

(* p(5k+4) = 0 (mod 5), checked for every k <= 50 *)
Theorem ramanujan_partition_congruence_5_upto_50 : forall k, (k <= 50)%nat ->
  Z.rem (nth (5 * k + 4) (partition_numbers (5 * 50 + 4)) 0%Z) 5 = 0%Z.
Proof. apply verify_5_spec. vm_compute. reflexivity. Qed.

(* Deligne bound as stated: |a_p| <= 2 * p^((k-1)/2) for every rational a_p *)
Definition deligne_hecke_bound_statement : Prop :=
  forall (p k : nat), prime (Z.of_nat p) -> forall a_p : Q,
    Qabs a_p <= inject_Z (2 * Z.of_nat p ^ Z.of_nat ((k - 1) / 2)).

Theorem deligne_hecke_bound_false : ~ deligne_hecke_bound_statement.
Proof.
  unfold deligne_hecke_bound_statement. intro H.
  specialize (H 2%nat 1%nat prime_2 3). vm_compute in H. apply H. reflexivity.
Qed.

(* ─── Robustness ─── *)

Definition IsRobust (f : Factor) (baseline : list Tick) (e : EntropyBoundedNoise) : Prop :=
  forall noise : list Q,
    length noise = length baseline ->
    (forall n, In n noise -> Qabs n <= epsilon e) ->
    let perturbed := zip_with (fun t n => price t + n) baseline noise in
    pnl_prices (signal f) perturbed > 0.

Lemma fold_left_Qplus_proper : forall l a b,
  a == b -> fold_left Qplus l a == fold_left Qplus l b.
Proof.
  induction l as [| x xs IH]; intros a b E; cbn [fold_left].
  - exact E.
  - apply IH. rewrite E. reflexivity.
Qed.

Lemma fold_left_Qplus_shift : forall l a b,
  fold_left Qplus l (a + b) == a + fold_left Qplus l b.
Proof.
  induction l as [| x xs IH]; intros a b; cbn [fold_left].
  - reflexivity.
  - rewrite (fold_left_Qplus_proper xs (a + b + x) (a + (b + x))) by ring.
    apply IH.
Qed.

(* pnl telescopes: sum of s*(p_{i+1} - p_i) with the sentinel 0 is -s * p_0 *)
Theorem pnl_prices_telescopes : forall s p0 ps,
  pnl_prices s (p0 :: ps) == - (s * p0).
Proof.
  intros s p0 ps. unfold pnl_prices. cbn [tl].
  revert p0. induction ps as [| p1 ps IH]; intro p0; cbn [app zip_with fold_left].
  - ring.
  - rewrite (fold_left_Qplus_proper _ (0 + s * (p1 - p0)) (s * (p1 - p0) + 0)) by ring.
    rewrite fold_left_Qplus_shift. specialize (IH p1).
    cbn [tl] in IH. rewrite IH. ring.
Qed.

(* trivially_robust_increasing as stated *)
Definition trivially_robust_increasing_statement : Prop :=
  forall (f : Factor), signal f = 1 ->
  forall (ticks : list Tick), (length ticks >= 2)%nat -> pnl f ticks >= 0.

Theorem trivially_robust_increasing_false : ~ trivially_robust_increasing_statement.
Proof.
  unfold trivially_robust_increasing_statement. intro H.
  assert (Hb : -1 <= 1 /\ 1 <= 1) by (split; unfold Qle; simpl; lia).
  assert (Hp : 0 < 1) by (unfold Qlt; simpl; lia).
  set (f := {| signal := 1; bounded := Hb |}).
  set (t := {| price := 1; positive := Hp |}).
  specialize (H f eq_refl [t; t] (le_n 2)).
  unfold pnl in H. simpl map in H. rewrite pnl_prices_telescopes in H.
  simpl in H. unfold Qle in H. simpl in H. lia.
Qed.

(* ─── Entropy monotonicity ─── *)

Record EntropyMonotone (residuals : list Q) : Prop := {
  nonincreasing : forall i j, (i < length residuals)%nat -> (j < length residuals)%nat ->
    (i < j)%nat -> nth i residuals 0 >= nth j residuals 0
}.
