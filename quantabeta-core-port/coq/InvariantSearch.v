(* Port of haskell/src/Quantabeta/InvariantSearch.hs
   Layer 2: Arithmetic Invariant Search. Haskell Int -> Z; Rational -> Q;
   Double -> Coq primitive float (Floats). option where the source raises an error. *)
(* SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
   Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust. *)

From Coq Require Import ZArith QArith Qreduction Qabs List String Bool Floats Uint63 Lia.
From QuantaBeta Require Import QBStr Mpfr.
Import ListNotations.
Open Scope Z_scope.

Inductive InvariantExpr :=
  | HeckeCorr (level weight : Z)
  | PartitionVol (window : Z)
  | RamanujanCong (modulus residue : Z)
  | Compose (a b : InvariantExpr).

Definition expr_eq_dec : forall x y : InvariantExpr, {x = y} + {x <> y}.
Proof. decide equality; apply Z.eq_dec. Defined.

Definition expr_eqb (x y : InvariantExpr) : bool := if expr_eq_dec x y then true else false.

(* well-typed invariant check *)
Fixpoint well_typed (e : InvariantExpr) : bool :=
  match e with
  | HeckeCorr level weight => (0 <? level) && (0 <? weight) && Z.eqb (weight mod 2) 0
  | PartitionVol window => (0 <? window) && (window <=? 252)
  | RamanujanCong modulus residue => existsb (Z.eqb modulus) [5; 7; 11; 13] && (residue <? modulus)
  | Compose a b => well_typed a && well_typed b
  end.

(* Ramanujan partition congruences (exact). all short-circuits like Haskell's;
   None where the source raises (div by zero, negative or too-large index) *)
Fixpoint all_cong (m r : Z) (pvs : list Z) (ks : list Z) : option bool :=
  match ks with
  | [] => Some true
  | k :: rest =>
    let idx := m * k + r in
    if (idx <? 0) || (Z.of_nat (List.length pvs) <=? idx) then None
    else if Z.eqb ((nth (Z.to_nat idx) pvs 0) mod m) 0 then all_cong m r pvs rest
    else Some false
  end.

Definition enum_from_to (a b : Z) : list Z :=
  map (fun i => a + Z.of_nat i) (seq 0 (Z.to_nat (b - a + 1))).

Definition ramanujan_congruence (m r : Z) (p_values : list Z) : option bool :=
  if Z.eqb m 0 then None
  else all_cong m r p_values (enum_from_to 0 ((Z.of_nat (List.length p_values) - r - 1) / m)).

(* |a_p| <= 2 * p^((k-1)/2); None for a negative exponent (Haskell (^) error) *)
Definition deligne_bound (p k : Z) (a_p : Q) : option bool :=
  let e := (k - 1) / 2 in
  if e <? 0 then None
  else Some (Qle_bool (Qabs a_p) (inject_Z (2 * p ^ e))).

(* fromRational :: Rational -> Double: round to 53 bits, then scale *)
Definition to_float (x : Q) : float :=
  let r := round_to 53 Nearest x in
  let m := Qnum r in
  if Z.eqb m 0 then 0%float
  else
    let k := Z.log2 (Zpos (Qden r)) in
    let t := Z.max 0 (Z.log2 (Z.abs m) - 52) in
    let mag := Z.ldexp (of_uint63 (Uint63.of_Z (Z.abs m / 2 ^ t))) (t - k) in
    if m <? 0 then PrimFloat.opp mag else mag.

Fixpoint qsum (l : list Q) : Q := match l with [] => 0%Q | x :: r => Qred (x + qsum r) end.

(* IC > 0; None where the source divides by a zero length *)
Definition ic_positive (signals returns : list Q) : option bool :=
  let n := inject_Z (Z.of_nat (List.length signals)) in
  if Qeq_bool n 0 then None else
  let mean_s := Qred (qsum signals / n) in
  let mean_r := Qred (qsum returns / n) in
  let num := qsum (map (fun '(s, r) => Qred ((s - mean_s) * (r - mean_r))) (combine signals returns)) in
  let den_s := PrimFloat.sqrt (to_float (Qred (qsum (map (fun s => Qred ((s - mean_s) * (s - mean_s))) signals) / n))) in
  let den_r := PrimFloat.sqrt (to_float (Qred (qsum (map (fun r => Qred ((r - mean_r) * (r - mean_r))) returns) / n))) in
  let ic := if PrimFloat.eqb (PrimFloat.mul den_s den_r) 0%float then 0%float
            else PrimFloat.div (to_float num) (PrimFloat.mul den_s den_r) in
  Some (PrimFloat.ltb 0%float ic).

Definition candidate_invariants : list InvariantExpr :=
  flat_map (fun l => map (fun w => HeckeCorr l w) [2; 4; 6; 8]) [2; 3; 5; 7; 11; 13; 17; 19]
  ++ map (fun w => PartitionVol w) [5; 10; 20; 63; 126; 252]
  ++ flat_map (fun m => map (fun r => RamanujanCong m r) [m - 1]) [5; 7; 11].

(* Data.List.nub: keep first occurrences *)
Fixpoint nub_aux (seen : list InvariantExpr) (l : list InvariantExpr) : list InvariantExpr :=
  match l with
  | [] => []
  | x :: xs => if existsb (expr_eqb x) seen then nub_aux seen xs else x :: nub_aux (x :: seen) xs
  end.
Definition nub (l : list InvariantExpr) : list InvariantExpr := nub_aux [] l.

Definition search_invariants (features : list InvariantExpr) : list InvariantExpr :=
  filter well_typed (nub (features ++ candidate_invariants)).

Fixpoint score_invariant (e : InvariantExpr) : Z :=
  match e with
  | HeckeCorr level weight => level + weight
  | PartitionVol window => window
  | RamanujanCong modulus _ => modulus
  | Compose a b => score_invariant a + score_invariant b + 1
  end.

(* sortBy (comparing scoreInvariant): stable *)
Fixpoint insert_by (x : InvariantExpr) (l : list InvariantExpr) : list InvariantExpr :=
  match l with
  | [] => [x]
  | y :: ys => if score_invariant x <? score_invariant y then x :: l else y :: insert_by x ys
  end.
(* elements are inserted in list order after any equal score: stable *)
Definition rank_invariants (l : list InvariantExpr) : list InvariantExpr :=
  fold_left (fun acc x => insert_by x acc) l [].

Local Open Scope string_scope.

(* Haskell derived Show (showsPrec) *)
Definition paren (b : bool) (s : string) : string := if b then "(" ++ s ++ ")" else s.

Fixpoint shows_prec (d : Z) (e : InvariantExpr) : string :=
  match e with
  | HeckeCorr level weight =>
    paren (11 <=? d)%Z ("HeckeCorr {level = " ++ z_str level ++ ", weight = " ++ z_str weight ++ "}")
  | PartitionVol window => paren (11 <=? d)%Z ("PartitionVol {window = " ++ z_str window ++ "}")
  | RamanujanCong modulus residue =>
    paren (11 <=? d)%Z ("RamanujanCong {modulus = " ++ z_str modulus ++ ", residue = " ++ z_str residue ++ "}")
  | Compose a b => paren (11 <=? d)%Z ("Compose " ++ shows_prec 11 a ++ " " ++ shows_prec 11 b)
  end.

Definition show (e : InvariantExpr) : string := shows_prec 0 e.

Definition invariant_type (e : InvariantExpr) : string :=
  match e with
  | HeckeCorr _ _ => "hecke-eigenvalue-correlation"
  | PartitionVol _ => "ramanujan-partition-volatility"
  | RamanujanCong _ _ => "ramanujan-congruence"
  | Compose _ _ => "composed"
  end.

(* unlines *)
Definition to_sgml_claim (inv : InvariantExpr) : string :=
  String.concat "" (List.map (fun s => s ++ nl)
    [ "<claim>";
      "  <source>" ++ show inv ++ "</source>";
      "  <invariant_type>" ++ invariant_type inv ++ "</invariant_type>";
      "  <actor>quantabeta-invariant-search</actor>";
      "</claim>" ]).

(* every result of search_invariants is well-typed *)
Theorem search_invariants_well_typed : forall features e,
  In e (search_invariants features) -> well_typed e = true.
Proof.
  intros features e H. unfold search_invariants in H.
  apply filter_In in H. destruct H as [_ H]. exact H.
Qed.
