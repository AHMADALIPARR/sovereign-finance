(* Port of crates/ramanujan-ops/src/qseries.rs
   q-Series and Rogers-Ramanujan identities. Exact rational arithmetic (Q, kept reduced). *)
(* SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
   Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust. *)

From Coq Require Import ZArith QArith Qreduction Qabs List Lia.
Import ListNotations.
Open Scope Q_scope.

Definition qmul (a b : Q) : Q := Qred (a * b).
Definition qdiv (a b : Q) : Q := Qred (a / b).
Definition qsub (a b : Q) : Q := Qred (a - b).
Definition qadd (a b : Q) : Q := Qred (a + b).
Definition qltb (a b : Q) : bool := Z.ltb (Qnum a * Zpos (Qden b)) (Qnum b * Zpos (Qden a)).

(* q^n by repeated multiplication / division; None where the source panics
   (division by a zero q) *)
Definition q_power (q : Q) (n : Z) : option Q :=
  if Z.eqb n 0 then Some 1
  else if Z.ltb 0 n then Some (Nat.iter (Z.to_nat n) (fun r => qmul r q) 1)
  else if Qeq_bool q 0 then None
  else Some (Nat.iter (Z.to_nat (- n)) (fun r => qdiv r q) 1).

(* non-negative powers never panic *)
Definition q_power_nat (q : Q) (n : nat) : Q := Nat.iter n (fun r => qmul r q) 1.

Lemma q_power_of_nat : forall q n, q_power q (Z.of_nat n) = Some (q_power_nat q n).
Proof.
  intros q n. unfold q_power, q_power_nat. destruct n as [| n'].
  - reflexivity.
  - simpl. rewrite SuccNat2Pos.id_succ. reflexivity.
Qed.

(* [n]_q = (q^n - q^(-n)) / (q - q^(-1)) *)
Definition q_integer (n : nat) (q : Q) : option Q :=
  if Qeq_bool q 1 then Some (inject_Z (Z.of_nat n))
  else
    match q_power q (Z.of_nat n), q_power q (- Z.of_nat n), q_power q (-1) with
    | Some q_n, Some q_neg, Some q_m1 =>
      let num := qsub q_n q_neg in
      let den := qsub q q_m1 in
      if Qeq_bool den 0 then Some (inject_Z (Z.of_nat n)) else Some (qdiv num den)
    | _, _, _ => None
    end.

(* (a; q)_n = prod_{k=0}^{n-1} (1 - a*q^k) *)
Definition q_pochhammer (a q : Q) (n : nat) : Q :=
  fold_left (fun r k => qmul r (qsub 1 (qmul a (q_power_nat q k)))) (seq 0 n) 1.

(* Rogers-Ramanujan first identity check up to order prec *)
Definition rogers_ramanujan_check (q : Q) (prec : nat) : bool :=
  let ns := filter (fun n => Nat.ltb (n * n) prec) (seq 0 (S prec)) in
  let lhs := fold_left (fun acc n =>
    let q_n2 := q_power_nat q (n * n) in
    let poch := q_pochhammer q q n in
    if Qeq_bool poch 0 then acc else qadd acc (qdiv q_n2 poch)) ns 0 in
  let ks := filter (fun k => Nat.ltb (5 * k + 4) prec) (seq 0 (S prec)) in
  let rhs := fold_left (fun acc k =>
    let q1 := qsub 1 (q_power_nat q (5 * k + 1)) in
    let q4 := qsub 1 (q_power_nat q (5 * k + 4)) in
    if negb (Qeq_bool q1 0) && negb (Qeq_bool q4 0) then qdiv acc (qmul q1 q4) else acc) ks 1 in
  qltb (Qabs (lhs - rhs)) (1 # 1000000).

(* n*n and 5k+4 are increasing, so filtering seq 0 (S prec) gives exactly the
   iterations of the source's while loops *)

(* [n]_1 = n for every n *)
Theorem q_integer_at_1_general : forall n, q_integer n 1 = Some (inject_Z (Z.of_nat n)).
Proof. intro n. reflexivity. Qed.

(* (a; q)_0 = 1 for every a, q *)
Theorem q_pochhammer_n0_general : forall a q, q_pochhammer a q 0 = 1.
Proof. reflexivity. Qed.
