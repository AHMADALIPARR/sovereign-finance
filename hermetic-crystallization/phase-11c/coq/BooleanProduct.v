(* BooleanProduct.v -- Phase 11c: the Boolean matrix product contract.
   A Boolean matrix is a function nat -> nat -> bool with explicit
   dimensions. The Boolean product (OR-AND) is
     (A * B)[i,j] = OR_k (A[i,k] AND B[k,j]).
   The co-occurrence matrix C = B^T * B records, for each pair of
   columns, whether they share a 1 in some row. This is the contract the
   OCaml ml/geometry.ml (cooccurrence) and Scheme scheme/reference.scm
   (cooccurrence) implement, and the q q/similarity.q (cooccurrence).
   AGPL-3.0-only. *)

Require Import List Bool Arith Lia.
Import ListNotations.

(* A Boolean matrix: dimensions + entry function. *)
Record bmat : Type := mkBmat {
  brows : nat;
  bcols : nat;
  bget : nat -> nat -> bool
}.

(* Boolean product entry: OR over k of (A[i,k] AND B[k,j]). *)
Definition bmul_entry (A B : bmat) (i j : nat) : bool :=
  existsb (fun k => bget A i k && bget B k j) (seq 0 (bcols A)).

Definition bmul (A B : bmat) : bmat :=
  mkBmat (brows A) (bcols B) (bmul_entry A B).

Definition btranspose (A : bmat) : bmat :=
  mkBmat (bcols A) (brows A) (fun i j => bget A j i).

Definition cooccurrence (B : bmat) : bmat :=
  bmul (btranspose B) B.

(* --- the contract --- *)

(* existsb over a seq: true iff some index in range satisfies the test. *)
Lemma existsb_seq_true_iff :
  forall (f : nat -> bool) (n : nat),
    existsb f (seq 0 n) = true <-> exists k, k < n /\ f k = true.
Proof.
  intros f n.
  rewrite existsb_exists.
  split.
  - intros [k [Hin Hk]].
    apply in_seq in Hin.
    exists k. split; [lia|exact Hk].
  - intros [k [Hk Hf]].
    exists k. split; [apply in_seq; lia|exact Hf].
Qed.

(* The Boolean product entry: true iff the row and column share a 1. *)
Lemma bmul_entry_true_iff :
  forall A B i j,
    bmul_entry A B i j = true <->
    exists k, k < bcols A /\ bget A i k = true /\ bget B k j = true.
Proof.
  intros A B i j.
  unfold bmul_entry.
  rewrite existsb_seq_true_iff.
  split.
  - intros [k [Hk H]].
    apply andb_true_iff in H. destruct H as [Ha Hb].
    exists k. repeat split; auto.
  - intros [k [Hk [Ha Hb]]].
    exists k. split; auto. apply andb_true_iff. auto.
Qed.

(* The co-occurrence entry: C[i,j] is true iff columns i and j of B share
   a 1 in some row. *)
Lemma cooccurrence_entry :
  forall B i j,
    bget (cooccurrence B) i j = true <->
    exists k, k < brows B /\
      bget B k i = true /\ bget B k j = true.
Proof.
  intros B i j.
  unfold cooccurrence, bmul, btranspose.
  simpl.
  rewrite bmul_entry_true_iff.
  simpl.
  split; intros H; exact H.
Qed.

(* The co-occurrence matrix is symmetric. *)
Lemma cooccurrence_sym :
  forall B i j,
    bget (cooccurrence B) i j = bget (cooccurrence B) j i.
Proof.
  intros B i j.
  destruct (bget (cooccurrence B) i j) eqn:Ei.
  - rewrite (cooccurrence_entry B i j) in Ei.
    destruct Ei as [k [Hk [H1 H2]]].
    assert (H : bget (cooccurrence B) j i = true).
    { rewrite (cooccurrence_entry B j i). exists k. auto. }
    rewrite H. reflexivity.
  - destruct (bget (cooccurrence B) j i) eqn:Ej; auto.
    rewrite (cooccurrence_entry B j i) in Ej.
    destruct Ej as [k [Hk [H1 H2]]].
    assert (H : bget (cooccurrence B) i j = true).
    { rewrite (cooccurrence_entry B i j). exists k. auto. }
    rewrite H in Ei. discriminate.
Qed.

(* The diagonal: C[i,i] is true iff column i of B has a true entry. *)
Lemma cooccurrence_diag :
  forall B i,
    bget (cooccurrence B) i i = true <->
    exists k, k < brows B /\ bget B k i = true.
Proof.
  intros B i.
  rewrite (cooccurrence_entry B i i).
  split.
  - intros [k [Hk [H1 H2]]]. exists k. auto.
  - intros [k [Hk H1]]. exists k. auto.
Qed.

(* --- concrete checks --- *)

(* The 4x3 all-zero Boolean matrix (IMG_2618.jpeg 4x3 at every threshold):
   its co-occurrence matrix is all zero. *)
Definition zero_4x3 : bmat :=
  mkBmat 4 3 (fun _ _ => false).

Example cooccurrence_zero_4x3 :
  forall i j, bget (cooccurrence zero_4x3) i j = false.
Proof. intros i j. reflexivity. Qed.

(* A single shared 1 gives a true co-occurrence entry. *)
Definition shared_one : bmat :=
  mkBmat 3 2 (fun i j =>
    match i, j with
    | 0, 0 => true | 0, 1 => false
    | 1, 0 => false | 1, 1 => true
    | 2, 0 => true | 2, 1 => true
    | _, _ => false
    end).

Example cooccurrence_shared_one :
  bget (cooccurrence shared_one) 0 1 = true.
Proof. reflexivity. Qed.
