(* Port of haskell/src/Verified/Entropy.hs (as fixed in Entropy_checked.hs) *)
(* SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
   Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust. *)

module B = Bigint
module Q = Rational

type sym_log2 = { coeff : Q.t; base : B.t }
type symbolic_entropy = { terms : sym_log2 list }

let ln2_lo = Q.make (B.of_string "6931471805599453") (B.of_string "10000000000000000")
let ln2_hi = Q.make (B.of_string "6931471805599454") (B.of_string "10000000000000000")

(* exact symbolic entropy from integer counts *)
let entropy (counts : B.t list) : symbolic_entropy =
  let cs = List.filter (fun c -> B.sign c > 0) counts in
  let n = List.fold_left B.add B.zero cs in
  let positive_term = { coeff = Q.make B.one n; base = n } in
  { terms = positive_term :: List.map (fun c -> { coeff = Q.neg (Q.make c n); base = c }) cs }

let rec ln_rational (n : B.t) (prec : int) : Q.t * Q.t =
  if B.equal n B.one then (Q.zero, Q.zero)
  else if B.equal n B.two then (ln2_lo, ln2_hi)
  else if not (B.is_odd n) then begin
    let (l, h) = ln_rational (B.quot n B.two) prec in
    let (l2, h2) = ln_rational B.two prec in
    (Q.add l l2, Q.add h h2)
  end else begin
    let (l, h) = ln_rational (B.sub n B.one) prec in
    let two_n = B.mul B.two n in
    let delta_lo = Q.make B.two (B.add (B.sub two_n B.one) B.one) in
    let delta_hi = Q.make B.two (B.sub (B.sub two_n B.one) B.zero) in
    (Q.add l delta_lo, Q.add h delta_hi)
  end

let log2_interval (n : B.t) (prec : int) : Q.t * Q.t =
  if B.sign n <= 0 then failwith "log2Interval: non-positive argument"
  else if B.equal n B.one then (Q.zero, Q.zero)
  else begin
    let (l, h) = ln_rational n prec in
    (Q.div l ln2_hi, Q.div h ln2_lo)
  end

let serialize_entropy (e : symbolic_entropy) : string =
  let scale = B.pow (B.of_int 10) 15 in
  "H = " ^ String.concat " " (List.map (fun t ->
      "(" ^ B.to_string (Q.floor (Q.mul t.coeff (Q.of_bigint scale))) ^ "/" ^ B.to_string scale ^
      ")*log2(" ^ B.to_string t.base ^ ")") e.terms)

(* Euler pentagonal partition numbers, the list-comprehension form of the source *)
let partition_numbers (n : int) : B.t list =
  let ps = Array.make (n + 1) B.zero in
  ps.(0) <- B.one;
  let fdiv a b = let q = a / b in if a mod b <> 0 && ((a < 0) <> (b < 0)) then q - 1 else q in
  let penta k = fdiv (k * (3 * k - 1)) 2 in
  let sign k = if k land 1 = 1 then B.one else B.neg B.one in
  let safe_idx j = if j < 0 then B.zero else ps.(j) in
  for i = 1 to n do
    let s = ref B.zero in
    for k = 1 to i do if penta k <= i then s := B.add !s (B.mul (sign k) (safe_idx (i - penta k))) done;
    for k = 1 to i do
      if penta (- k) <= i then s := B.add !s (B.mul (sign (- k)) (safe_idx (i - penta (- k))))
    done;
    ps.(i) <- !s
  done;
  Array.to_list ps

let partition_entropy n = entropy (partition_numbers n)
