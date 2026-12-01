(* Port of crates/true-entropy/src/lib.rs
   H(P) = log2(N) - (1/N) * sum(c_i * log2(c_i)) at prec_bits with MPFR-style rounding
   (Mpfr.v). Results are option only because Mpfr.log2 carries a bounded Ziv loop. *)
(* SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
   Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust. *)

From Coq Require Import ZArith QArith List.
From QuantaBeta Require Import Mpfr.
Import ListNotations.
Open Scope Z_scope.

Definition positives (counts : list Z) : list Z * Z :=
  let ts := filter (fun c => Z.ltb 0 c) counts in (ts, fold_left Z.add ts 0).

Definition obind {A B} (o : option A) (f : A -> option B) : option B :=
  match o with Some a => f a | None => None end.

Fixpoint sum_c_log_c (p : Z) (mode : round) (acc : Q) (ts : list Z) : option Q :=
  match ts with
  | [] => Some acc
  | c :: rest =>
    let fc := of_integer p c in
    obind (log2 p mode fc) (fun log_c => sum_c_log_c p mode (add p acc (mul p fc log_c)) rest)
  end.

(* point estimate, round-to-nearest throughout *)
Definition shannon_entropy_exact (counts : list Z) (p : Z) : option Q :=
  let (terms, total) := positives counts in
  match terms with
  | [] => Some 0%Q
  | _ =>
    if Z.eqb total 0 then Some 0%Q else
    obind (sum_c_log_c p Nearest 0%Q terms) (fun s =>
    let f_total := of_integer p total in
    obind (log2 p Nearest f_total) (fun l =>
    let n_log_n := mul p l f_total in
    Some (div p (sub p n_log_n s) f_total)))
  end.

(* [L, U]: log2 rounded Up / Down as in the source; other operations nearest *)
Definition shannon_entropy_interval (counts : list Z) (p : Z) : option (Q * Q) :=
  let (terms, total) := positives counts in
  match terms with
  | [] => Some (0%Q, 0%Q)
  | _ =>
    let f_total := of_integer p total in
    obind (sum_c_log_c p Up 0%Q terms) (fun sum_hi =>
    obind (log2 p Down f_total) (fun l_lo =>
    let n_log_n_lo := mul p l_lo f_total in
    let h_lo := div p (sub p n_log_n_lo sum_hi) f_total in
    obind (sum_c_log_c p Down 0%Q terms) (fun sum_lo =>
    obind (log2 p Up f_total) (fun l_hi =>
    let n_log_n_hi := mul p l_hi f_total in
    let h_hi := div p (sub p n_log_n_hi sum_lo) f_total in
    Some (h_lo, h_hi)))))
  end.

(* symbolic representation: coeff * log2(base) *)
Record SymLog2 := { coeff : Q; base : Z }.

(* H = log2(N) + sum(-c_i/N * log2(c_i)); no evaluation, no rounding *)
Definition shannon_entropy_symbolic (counts : list Z) : list SymLog2 :=
  let (terms, total) := positives counts in
  match terms with
  | [] => []
  | _ => {| coeff := Qred (1 # Z.to_pos total); base := total |}
         :: map (fun c => {| coeff := Qred ((- c) # Z.to_pos total); base := c |}) terms
  end.

(* n positive counts give n + 1 symbolic terms *)
Theorem symbolic_length : forall counts,
  filter (fun c => Z.ltb 0 c) counts <> [] ->
  length (shannon_entropy_symbolic counts) = S (length (filter (fun c => Z.ltb 0 c) counts)).
Proof.
  intros counts H. unfold shannon_entropy_symbolic, positives.
  destruct (filter (fun c => Z.ltb 0 c) counts) as [| x xs]; [contradiction |].
  simpl. rewrite length_map. reflexivity.
Qed.
