(* Port of haskell/src/Verified/Entropy.hs (as fixed in Entropy_checked.hs)
   Symbolic entropy, rational log intervals, WORM serialization, partition numbers.
   option where the source raises an error or does not terminate. *)
(* SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
   Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust. *)

From Coq Require Import ZArith QArith Qreduction Qround List String.
From QuantaBeta Require Import QBStr.
Import ListNotations.
Open Scope Z_scope.

(* coeff * log2(base) *)
Record SymLog2 := { coeff : Q; base : Z }.
Record SymbolicEntropy := { terms : list SymLog2 }.

(* exact symbolic entropy from integer counts; None when no count is positive
   (the source's 1 % 0 raises "Ratio has zero denominator") *)
Definition entropy (counts : list Z) : option SymbolicEntropy :=
  let cs := filter (fun c => 0 <? c) counts in
  let n := fold_left Z.add cs 0 in
  if Z.eqb n 0 then None
  else Some {| terms := {| coeff := Qred (1 # Z.to_pos n); base := n |}
                      :: List.map (fun c => {| coeff := Qred (- (c # Z.to_pos n)); base := c |}) cs |}.

Definition ln2_lo : Q := 6931471805599453 # 10000000000000000.
Definition ln2_hi : Q := 6931471805599454 # 10000000000000000.

(* rational interval for ln(n). The source recursion does not terminate for n <= 0;
   fuel 2 * log2 n + 4 covers every n >= 1 *)
Fixpoint ln_rational_aux (fuel : nat) (n : Z) : option (Q * Q) :=
  match fuel with
  | O => None
  | S f =>
    if Z.eqb n 1 then Some (0%Q, 0%Q)
    else if Z.eqb n 2 then Some (ln2_lo, ln2_hi)
    else if Z.even n then
      match ln_rational_aux f (n / 2), ln_rational_aux f 2 with
      | Some (l, h), Some (l2, h2) => Some (Qred (l + l2), Qred (h + h2))
      | _, _ => None
      end
    else
      match ln_rational_aux f (n - 1) with
      | Some (l, h) =>
        let delta_lo := 2 # Z.to_pos (2 * n - 1 + 1) in
        let delta_hi := 2 # Z.to_pos (2 * n - 1 - 0) in
        Some (Qred (l + delta_lo), Qred (h + delta_hi))
      | None => None
      end
  end.

Definition ln_rational (n : Z) (prec : Z) : option (Q * Q) :=
  if n <=? 0 then None else ln_rational_aux (Z.to_nat (2 * Z.log2 n + 4)) n.

(* None for a non-positive argument (the source's error) *)
Definition log2_interval (n : Z) (prec : Z) : option (Q * Q) :=
  if n <=? 0 then None
  else if Z.eqb n 1 then Some (0%Q, 0%Q)
  else match ln_rational n prec with
       | Some (l, h) => Some (Qred (l / ln2_hi), Qred (h / ln2_lo))
       | None => None
       end.

Local Open Scope string_scope.

(* serialize entropy for WORM audit log; unwords *)
Definition serialize_entropy (e : SymbolicEntropy) : string :=
  let scale := (10 ^ 15)%Z in
  "H = " ++ join " " (List.map (fun t =>
    "(" ++ z_str (Qfloor (coeff t * inject_Z scale)) ++ "/" ++ z_str scale ++
    ")*log2(" ++ z_str (base t) ++ ")") (terms e)).
Local Close Scope string_scope.

(* Euler pentagonal partition numbers, the list-comprehension form of the source *)
Definition penta (k : Z) : Z := k * (3 * k - 1) / 2.
Definition sgn_k (k : Z) : Z := if Z.odd k then 1 else -1.

Definition compute_term (i : Z) (ps : list Z) : Z :=
  let safe_idx j := if j <? 0 then 0 else nth (Z.to_nat j) ps 0 in
  let ks := List.map (fun k => Z.of_nat k + 1) (seq 0 (Z.to_nat i)) in
  fold_left Z.add (List.map (fun k => sgn_k k * safe_idx (i - penta k))
                     (filter (fun k => penta k <=? i) ks)) 0
  + fold_left Z.add (List.map (fun k => sgn_k (- k) * safe_idx (i - penta (- k)))
                     (filter (fun k => penta (- k) <=? i) ks)) 0.

Fixpoint pn_build (m : nat) : list Z :=
  match m with
  | O => [1]
  | S m' => let ps := pn_build m' in ps ++ [compute_term (Z.of_nat m) ps]
  end.

Definition partition_numbers (n : nat) : list Z := pn_build n.

Definition partition_entropy (n : nat) : option SymbolicEntropy := entropy (partition_numbers n).

