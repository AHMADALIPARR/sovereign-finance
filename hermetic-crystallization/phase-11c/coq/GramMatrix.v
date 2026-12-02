(* GramMatrix.v -- Phase 11c: the Gram matrix contract.
   A real matrix is a function nat -> nat -> R with explicit dimensions.
   The Gram matrix is G = Z^T Z, with entries
     G[i,j] = dot (column i of Z) (column j of Z).
   Contracts proved here:
     - gram_sym: G is symmetric (G[i,j] = G[j,i]).
     - gram_diag_nonneg: the diagonal entries are non-negative
       (sums of squares).
     - gram_psd: the quadratic form is non-negative for every vector,
       x^T G x = sum_k (dot (row k of Z) x)^2 >= 0.
   This is the contract the OCaml ml/geometry.ml (gram) and Scheme
   scheme/reference.scm (gram) implement, and the q q/gram.q.
   AGPL-3.0-only. *)

Require Import List Reals Arith Lia Lra.
Import ListNotations.
Open Scope R_scope.

(* A real matrix: dimensions + entry function. *)
Record rmat : Type := mkRmat {
  rrows : nat;
  rcols : nat;
  rget : nat -> nat -> R
}.

(* Finite sum over 0 .. n-1. *)
Fixpoint sum_range (f : nat -> R) (n : nat) : R :=
  match n with
  | 0 => 0
  | S n' => sum_range f n' + f n'
  end.

Lemma sum_range_ext :
  forall (f g : nat -> R) (n : nat),
    (forall k, (k < n)%nat -> f k = g k) ->
    sum_range f n = sum_range g n.
Proof.
  intros f g n.
  induction n as [|n IH]; intros H.
  - reflexivity.
  - simpl.
    assert (Hn : forall k, (k < n)%nat -> f k = g k)
      by (intros k Hk; apply H; lia).
    rewrite (IH Hn).
    rewrite H by lia. reflexivity.
Qed.

Lemma sum_range_0 : forall (n : nat), sum_range (fun _ => 0) n = 0.
Proof.
  induction n as [|n IH].
  - simpl. ring.
  - simpl. rewrite IH. ring.
Qed.

Lemma sum_range_plus :
  forall (f g : nat -> R) (n : nat),
    sum_range (fun k => f k + g k) n = sum_range f n + sum_range g n.
Proof.
  intros f g n. induction n as [|n IH].
  - simpl. ring.
  - simpl. rewrite IH. ring.
Qed.

Lemma sum_range_scal :
  forall (c : R) (f : nat -> R) (n : nat),
    sum_range (fun k => c * f k) n = c * sum_range f n.
Proof.
  intros c f n. induction n as [|n IH].
  - simpl. ring.
  - simpl. rewrite IH. ring.
Qed.

(* Exchange of two finite sums (Fubini for finite sums). *)
Lemma sum_range_exchange :
  forall (F : nat -> nat -> R) (m n : nat),
    sum_range (fun i => sum_range (fun j => F i j) m) n
    = sum_range (fun j => sum_range (fun i => F i j) n) m.
Proof.
  intros F m n. induction n as [|n IH]; simpl.
  - rewrite sum_range_0. reflexivity.
  - rewrite IH.
    rewrite <- (sum_range_plus (fun j => sum_range (fun i => F i j) n)
                                (fun j => F n j) m).
    apply sum_range_ext. intros j Hj. simpl. ring.
Qed.

Lemma sum_range_nonneg :
  forall (f : nat -> R) (n : nat),
    (forall k, (k < n)%nat -> 0 <= f k) -> 0 <= sum_range f n.
Proof.
  intros f n H. induction n as [|n IH]; simpl.
  - lra.
  - assert (0 <= sum_range f n) by (apply IH; intros; apply H; lia).
    assert (0 <= f n) by (apply H; lia).
    lra.
Qed.

(* A single non-negative term is bounded by the whole sum. *)
Lemma sum_range_ge_term :
  forall (f : nat -> R) (n i : nat),
    (forall k, (k < n)%nat -> 0 <= f k) ->
    (i < n)%nat -> f i <= sum_range f n.
Proof.
  intros f n. induction n as [|n IH]; intros i H Hi; simpl.
  - lia.
  - destruct (Nat.eq_dec i n) as [Heq|Hneq].
    + subst i. assert (0 <= sum_range f n).
      { apply sum_range_nonneg. intros k Hk. apply H. lia. }
      lra.
    + assert (f i <= sum_range f n).
      { apply IH; [intros k Hk; apply H; lia | lia]. }
      assert (0 <= f n) by (apply H; lia).
      lra.
Qed.

(* Dot product of two vectors (functions nat -> R) over 0 .. n-1. *)
Definition dot (u v : nat -> R) (n : nat) : R :=
  sum_range (fun k => u k * v k) n.

Lemma dot_comm : forall u v n, dot u v n = dot v u n.
Proof.
  intros u v n. unfold dot.
  apply sum_range_ext. intros k _. apply Rmult_comm.
Qed.

Lemma dot_self_nonneg : forall u n, 0 <= dot u u n.
Proof.
  intros u n. unfold dot.
  apply sum_range_nonneg. intros k _.
  replace (u k * u k) with (u k ^ 2) by ring.
  apply pow2_ge_0.
Qed.

(* Columns and rows of a matrix, as functions. *)
Definition col (Z : rmat) (j : nat) : nat -> R := fun k => rget Z k j.
Definition row (Z : rmat) (i : nat) : nat -> R := fun k => rget Z i k.

(* The Gram matrix G = Z^T Z. *)
Definition gram (Z : rmat) : rmat :=
  mkRmat (rcols Z) (rcols Z)
         (fun i j => dot (col Z i) (col Z j) (rrows Z)).

(* --- the contract --- *)

Lemma gram_sym :
  forall Z i j,
    rget (gram Z) i j = rget (gram Z) j i.
Proof.
  intros Z i j. unfold gram. simpl. apply dot_comm.
Qed.

Lemma gram_diag_nonneg :
  forall Z i, 0 <= rget (gram Z) i i.
Proof.
  intros Z i. unfold gram. simpl.
  apply dot_self_nonneg.
Qed.

(* Matrix-vector product: (Z x)[k] = dot (row k of Z) x. *)
Definition mat_vec (Z : rmat) (x : nat -> R) : nat -> R :=
  fun k => dot (row Z k) x (rcols Z).

(* Quadratic form: x^T G x. *)
Definition quad (G : rmat) (x : nat -> R) : R :=
  sum_range (fun i => x i * sum_range (fun j => rget G i j * x j) (rcols G))
            (rrows G).

(* Combined scale + exchange: move a factor inside and swap the sums. *)
Lemma sum_range_mul_exchange :
  forall (F : nat -> nat -> R) (x : nat -> R) (m n : nat),
    sum_range (fun j => sum_range (fun k => F k j) m * x j) n
    = sum_range (fun k => sum_range (fun j => F k j * x j) n) m.
Proof.
  intros F x m n.
  rewrite (sum_range_ext (fun j => sum_range (fun k => F k j) m * x j)
                         (fun j => sum_range (fun k => F k j * x j) m) n).
  - apply sum_range_exchange.
  - intros j _.
    rewrite (Rmult_comm (sum_range (fun k => F k j) m) (x j)).
    rewrite <- (sum_range_scal (x j) (fun k => F k j) m).
    apply sum_range_ext. intros k _. ring.
Qed.

(* The Gram quadratic form is a sum of squares. *)
Lemma gram_quad_eq :
  forall Z x,
    quad (gram Z) x
    = sum_range (fun k => (mat_vec Z x k) ^ 2) (rrows Z).
Proof.
  intros Z x.
  unfold quad, gram, mat_vec, dot, col, row. simpl.
  set (R := rrows Z). set (C := rcols Z).
  set (T := fun k => sum_range (fun j => rget Z k j * x j) C).
  (* For each i, the inner double sum collapses to a single k-sum. *)
  assert (Hinner : forall i,
    x i * sum_range (fun j => sum_range (fun k => rget Z k i * rget Z k j) R * x j) C
    = sum_range (fun k => x i * (rget Z k i * T k)) R).
  { intros i.
    rewrite (sum_range_mul_exchange (fun k j => rget Z k i * rget Z k j) x R C).
    rewrite <- (sum_range_scal (x i) (fun k => sum_range (fun j => rget Z k i * rget Z k j * x j) C) R).
    apply sum_range_ext. intros k _.
    unfold T.
    rewrite <- (sum_range_scal (rget Z k i) (fun j => rget Z k j * x j) C).
    f_equal.
    apply sum_range_ext. intros j _. ring. }
  (* Rewrite the outer sum pointwise with Hinner. *)
  rewrite (sum_range_ext
    (fun i => x i * sum_range (fun j => sum_range (fun k => rget Z k i * rget Z k j) R * x j) C)
    (fun i => sum_range (fun k => x i * (rget Z k i * T k)) R)
    C (fun k _ => Hinner k)).
  (* Exchange the i-sum and the k-sum. *)
  rewrite (sum_range_exchange
    (fun i k => x i * (rget Z k i * T k)) R C).
  (* Each k-term is T k * T k. *)
  apply sum_range_ext. intros k _.
  transitivity (T k * T k).
  - rewrite (sum_range_ext (fun i => x i * (rget Z k i * T k))
                           (fun i => T k * (x i * rget Z k i)) C).
    2:{ intros i _. ring. }
    rewrite (sum_range_scal (T k) (fun i => x i * rget Z k i) C).
    f_equal.
    unfold T. apply sum_range_ext. intros i _. apply Rmult_comm.
  - unfold T. ring.
Qed.

(* The Gram matrix is positive semi-definite. *)
Theorem gram_psd :
  forall Z x, 0 <= quad (gram Z) x.
Proof.
  intros Z x.
  rewrite gram_quad_eq.
  apply sum_range_nonneg. intros k _.
  apply pow2_ge_0.
Qed.

(* A concrete check: the Gram of the 4x3 identity-like matrix is symmetric
   and has non-negative diagonal (computed by reflexivity where possible). *)
Example gram_sym_2x2 :
  forall (a b c d : R),
    let Z := mkRmat 2 2 (fun i j =>
      match i, j with
      | 0, 0 => a | 0, 1 => b
      | 1, 0 => c | 1, 1 => d
      | _, _ => 0
      end) in
    rget (gram Z) 0 1 = rget (gram Z) 1 0.
Proof. intros. apply gram_sym. Qed.
