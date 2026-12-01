(* Port of crates/ramanujan-ops/src/hecke.rs
   Hecke operators T_n on q-expansions. Exact integer coefficients. *)
(* SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
   Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust. *)

module B = Bigint

type modular_form = { level : int; weight : int; coeffs : B.t array }
let prec f = Array.length f.coeffs

type hecke_operator = { index : int; op_weight : int }

let rec gcd a b = if b = 0 then a else gcd b (a mod b)

let divisors n =
  let divs = ref [] in
  let i = ref 1 in
  while !i * !i <= n do
    if n mod !i = 0 then begin
      divs := !i :: !divs;
      if !i <> n / !i then divs := (n / !i) :: !divs
    end;
    incr i
  done;
  List.rev !divs

(* T_n(f) has a_m = sum_{d | gcd(n,m)} d^(k-1) * a_{nm/d^2} *)
let apply op f pr =
  let n = op.index and k = op.op_weight in
  if k = 0 then failwith "attempt to subtract with overflow";
  let result = Array.init pr (fun m ->
    let g = gcd n m in
    List.fold_left (fun coeff d ->
      let idx = n * m / (d * d) in
      if idx < prec f then B.add coeff (B.mul (B.pow (B.of_int d) (k - 1)) f.coeffs.(idx))
      else coeff) B.zero (divisors g)) in
  { level = f.level; weight = f.weight; coeffs = result }

(* Deligne bound check: |a_p| <= 2 * p^((k-1)/2) *)
let deligne_bound_holds a_p p k =
  if k = 0 then failwith "attempt to subtract with overflow";
  let e = (k - 1) / 2 in
  B.le (B.abs a_p) (B.mul (B.of_int 2) (B.pow (B.of_int p) e))
