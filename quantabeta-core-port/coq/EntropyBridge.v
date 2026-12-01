(* Port of logic/entropy.pl
   bifrost_call(rust_entropy, ...) is served by the TrueEntropy port at 256 bits.
   ledge_audit/2 and get_time/1 have no counterpart here: ledge_audit/2 is not defined
   in the source repository, and Coq has no wall clock; no audit record is written.
   None where the Prolog goal fails. *)
(* SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
   Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust. *)

From Coq Require Import ZArith QArith List.
From QuantaBeta Require Import TrueEntropy.
Import ListNotations.
Open Scope Z_scope.

(* entropy(+Counts, -Entropy, -[Lo, Hi]) *)
Definition entropy (counts : list Z) : option (Q * (Q * Q)) :=
  if existsb (fun c => c <? 0) counts || (fold_left Z.add counts 0 <=? 0) then None
  else match shannon_entropy_exact counts 256, shannon_entropy_interval counts 256 with
       | Some e, Some iv => Some (e, iv)
       | _, _ => None
       end.

(* entropy_symbolic(+Counts, -Terms): term(C, N) for every positive C *)
Definition entropy_symbolic (counts : list Z) : option (list (Z * Z)) :=
  let n := fold_left Z.add counts 0 in
  if 0 <? n then Some (map (fun c => (c, n)) (filter (fun c => 0 <? c) counts)) else None.

(* entropy_coherent(+Counts, +MaxEntropy) *)
Definition entropy_coherent (counts : list Z) (max_entropy : Q) : bool :=
  match entropy counts with
  | Some (e, _) => negb (Qle_bool max_entropy e)
  | None => false
  end.

(* partition_term(+I, +Ps, -PI) with Ps newest-first, as passed by partition_fill/4;
   nth0/3 fails (the term is skipped) when Idx is out of range *)
Definition part_sum (i : Z) (ps : list Z) (g : Z -> Z) : Z :=
  let sign k := if Z.even (k + 1) then 1 else -1 in
  fold_left (fun s k =>
    let pg := g k in
    let idx := i - pg in
    if (pg <=? i) && (0 <=? idx) && (idx <? Z.of_nat (length ps))
    then s + sign k * nth (Z.to_nat idx) ps 0 else s)
    (map (fun k => Z.of_nat k + 1) (seq 0 (Z.to_nat i))) 0.

Definition partition_term (i : Z) (ps : list Z) : Z :=
  if Z.eqb i 0 then 1
  else part_sum i ps (fun k => Z.quot (k * (3 * k - 1)) 2) + part_sum i ps (fun k => Z.quot (k * (3 * k + 1)) 2).

(* partition_fill/4 from 0 to n, then reverse *)
Fixpoint partition_fill (fuel : nat) (i : Z) (acc : list Z) : list Z :=
  match fuel with
  | O => rev acc
  | S f => partition_fill f (i + 1) (partition_term i acc :: acc)
  end.

Definition partition_numbers (n : nat) : list Z := partition_fill (S n) 0 [].

(* partition_entropy(+N, -Entropy, -Interval) *)
Definition partition_entropy (n : nat) : option (Q * (Q * Q)) := entropy (partition_numbers n).
