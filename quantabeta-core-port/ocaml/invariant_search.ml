(* Port of haskell/src/Quantabeta/InvariantSearch.hs
   Layer 2: Arithmetic Invariant Search. Haskell Int -> OCaml int (63-bit). *)
(* SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
   Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust. *)

module B = Bigint
module Q = Rational

type invariant_expr =
  | HeckeCorr of { level : int; weight : int }
  | PartitionVol of { window : int }
  | RamanujanCong of { modulus : int; residue : int }
  | Compose of invariant_expr * invariant_expr

let fdiv a b = let q = a / b in if (a mod b <> 0) && ((a < 0) <> (b < 0)) then q - 1 else q
let fmod a b = a - b * fdiv a b

let rec well_typed = function
  | HeckeCorr { level; weight } -> level > 0 && weight > 0 && fmod weight 2 = 0
  | PartitionVol { window } -> window > 0 && window <= 252
  | RamanujanCong { modulus; residue } -> List.mem modulus [5; 7; 11; 13] && residue < modulus
  | Compose (a, b) -> well_typed a && well_typed b

(* Ramanujan partition congruences over a list of p-values *)
let ramanujan_congruence m r (p_values : int list) =
  let arr = Array.of_list p_values in
  let upper = fdiv (Array.length arr - r - 1) m in
  let ok = ref true in
  for k = 0 to upper do
    let idx = m * k + r in
    if idx < 0 || idx >= Array.length arr then failwith "Prelude.!!: index out of range";
    if fmod arr.(idx) m <> 0 then ok := false
  done;
  !ok

(* |a_p| <= 2 * p^((k-1)/2) *)
let deligne_bound p k (a_p : Q.t) =
  let e = fdiv (k - 1) 2 in
  if e < 0 then failwith "Negative exponent";
  Q.le (Q.abs a_p) (Q.of_bigint (B.mul (B.of_int 2) (B.pow (B.of_int p) e)))

(* IC > 0, with the Double sqrt / division used by the source *)
let ic_positive (signals : Q.t list) (returns : Q.t list) =
  let n = Q.of_int (List.length signals) in
  let mean_s = Q.div (Q.sum signals) n and mean_r = Q.div (Q.sum returns) n in
  let rec zip a b = match a, b with x :: xs, y :: ys -> (x, y) :: zip xs ys | _ -> [] in
  let num = Q.sum (List.map (fun (s, r) -> Q.mul (Q.sub s mean_s) (Q.sub r mean_r)) (zip signals returns)) in
  let sq m x = let d = Q.sub x m in Q.mul d d in
  let den_s = sqrt (Mpfr.to_float (Q.div (Q.sum (List.map (sq mean_s) signals)) n)) in
  let den_r = sqrt (Mpfr.to_float (Q.div (Q.sum (List.map (sq mean_r) returns)) n)) in
  let ic = if den_s *. den_r = 0.0 then 0.0 else Mpfr.to_float num /. (den_s *. den_r) in
  ic > 0.0

let candidate_invariants : invariant_expr list =
  List.concat_map (fun l -> List.map (fun w -> HeckeCorr { level = l; weight = w }) [2; 4; 6; 8])
    [2; 3; 5; 7; 11; 13; 17; 19]
  @ List.map (fun w -> PartitionVol { window = w }) [5; 10; 20; 63; 126; 252]
  @ List.concat_map (fun m -> List.map (fun r -> RamanujanCong { modulus = m; residue = r }) [m - 1]) [5; 7; 11]

let nub l =
  let rec go seen = function
    | [] -> List.rev seen
    | x :: xs -> if List.mem x seen then go seen xs else go (x :: seen) xs in
  go [] l

let search_invariants features = List.filter well_typed (nub (features @ candidate_invariants))

let rec score_invariant = function
  | HeckeCorr { level; weight } -> level + weight
  | PartitionVol { window } -> window
  | RamanujanCong { modulus; _ } -> modulus
  | Compose (a, b) -> score_invariant a + score_invariant b + 1

let rank_invariants l = List.stable_sort (fun a b -> compare (score_invariant a) (score_invariant b)) l

(* Haskell derived Show (showsPrec) *)
let rec shows_prec d e =
  let paren b s = if b then "(" ^ s ^ ")" else s in
  match e with
  | HeckeCorr { level; weight } ->
    paren (d >= 11) (Printf.sprintf "HeckeCorr {level = %d, weight = %d}" level weight)
  | PartitionVol { window } -> paren (d >= 11) (Printf.sprintf "PartitionVol {window = %d}" window)
  | RamanujanCong { modulus; residue } ->
    paren (d >= 11) (Printf.sprintf "RamanujanCong {modulus = %d, residue = %d}" modulus residue)
  | Compose (a, b) -> paren (d >= 11) ("Compose " ^ shows_prec 11 a ^ " " ^ shows_prec 11 b)

let show e = shows_prec 0 e

let invariant_type = function
  | HeckeCorr _ -> "hecke-eigenvalue-correlation"
  | PartitionVol _ -> "ramanujan-partition-volatility"
  | RamanujanCong _ -> "ramanujan-congruence"
  | Compose _ -> "composed"

let to_sgml_claim inv =
  String.concat "" (List.map (fun s -> s ^ "\n")
    [ "<claim>";
      "  <source>" ^ show inv ^ "</source>";
      "  <invariant_type>" ^ invariant_type inv ^ "</invariant_type>";
      "  <actor>quantabeta-invariant-search</actor>";
      "</claim>" ])
