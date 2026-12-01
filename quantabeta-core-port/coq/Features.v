(* Port of crates/quantabeta-core/src/features.rs
   Layer 1: Symbolic Feature Algebra. Exact Z / Q arithmetic. *)
(* SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
   Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust. *)

From Coq Require Import ZArith QArith List.
Import ListNotations.
Open Scope Z_scope.

(* AST node for symbolic feature expressions *)
Inductive FeatureExpr : Type :=
| LogReturn
| PartitionVol (window : nat)
| HeckeCorr (level : Z)
| Compose (a b : FeatureExpr).

Record FeatureMeta := { arity : nat; complexity : Z; algebraic_degree : Z }.
Record SymbolicFeature := { expr : FeatureExpr; metadata : FeatureMeta }.

(* inner loop of the pentagonal recurrence: k = 1, 2, ... while g_k <= i *)
Fixpoint pent_sum (fuel : nat) (k i : Z) (p : Z -> Z) (acc : Z) : Z :=
  match fuel with
  | O => acc
  | S f =>
    let g_pos := (k * (3 * k - 1)) / 2 in
    let g_neg := (k * (3 * k + 1)) / 2 in
    if Z.ltb i g_pos then acc
    else
      let s := if Z.odd k then 1 else -1 in
      let acc1 := acc + s * p (i - g_pos) in
      let acc2 := if Z.leb g_neg i then acc1 + s * p (i - g_neg) else acc1 in
      pent_sum f (k + 1) i p acc2
  end.

(* [p(m); ...; p(0)] *)
Fixpoint pn_rev (m : nat) : list Z :=
  match m with
  | O => [1]
  | S m' =>
    let prev := pn_rev m' in
    let get (j : Z) := nth (Z.to_nat (Z.of_nat m' - j)) prev 0 in
    pent_sum (S m) 1 (Z.of_nat m) get 0 :: prev
  end.

(* p(0)..p(n) by Euler's pentagonal recurrence *)
Definition partition_numbers (n : nat) : list Z := rev (pn_rev n).

(* frequency table: (bucket, count) in first-seen order *)
Fixpoint bump (b : Z) (t : list (Z * nat)) : list (Z * nat) :=
  match t with
  | [] => [(b, 1%nat)]
  | (b', c) :: rest => if Z.eqb b b' then (b', S c) :: rest else (b', c) :: bump b rest
  end.

Fixpoint windows (fuel : nat) (w : nat) (l : list Q) : list (list Q) :=
  match fuel with
  | O => []
  | S f => if Nat.ltb (length l) w then [] else firstn w l :: windows f w (tl l)
  end.

Definition bucket (window : nat) (r : Q) : Z :=
  let scaled := Qred (r * inject_Z 10000) in
  Z.rem (Z.abs (Qnum scaled)) (Z.of_nat window).

(* Ramanujan partition volatility; None where the source panics (window = 0) *)
Definition compute_partition_volatility (returns : list Q) (window : nat) : option (list Q) :=
  if Nat.ltb (length returns) window then Some []
  else if Nat.eqb window 0 then None
  else
    let cache := partition_numbers (window + 10) in
    let p_total := nth window cache 0 in
    Some (List.map (fun w =>
      let freq := fold_left (fun t r => bump (bucket window r) t) w [] in
      if Z.eqb p_total 0 then 0%Q
      else Qred (fold_left (fun acc bc =>
             acc + (nth (Nat.min (snd bc) window) cache 0%Z # Z.to_pos p_total))%Q freq 0%Q))
      (windows (S (length returns)) window returns)).

(* <T_n(a), b> / len; None where the source divides by zero (len = 0) *)
Definition hecke_cross_correlation (series_a series_b : list Q) (level : nat) : option Q :=
  let n := level in
  let len := Nat.min (length series_a) (length series_b) in
  if Nat.ltb len n then Some 0%Q
  else if Nat.eqb len 0 then None
  else
    let t_n_a := List.map (fun m => if Nat.ltb (m * n) len then nth (m * n) series_a 0%Q else 0%Q) (seq 0 len) in
    let dot := fold_left Qplus (List.map (fun ab => (fst ab * snd ab)%Q) (combine t_n_a series_b)) 0%Q in
    Some (Qred (dot / inject_Z (Z.of_nat len))).
