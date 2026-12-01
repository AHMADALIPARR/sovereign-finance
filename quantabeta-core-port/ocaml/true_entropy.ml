(* Port of crates/true-entropy/src/lib.rs
   H(P) = log2(N) - (1/N) * sum(c_i * log2(c_i)) at prec_bits with MPFR-style rounding. *)
(* SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
   Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust. *)

module B = Bigint
module Q = Rational

let positives counts =
  let ts = List.filter (fun c -> B.sign c > 0) counts in
  (ts, List.fold_left B.add B.zero ts)

(* point estimate, round-to-nearest throughout *)
let shannon_entropy_exact (counts : B.t list) (p : int) : Q.t =
  let (terms, total) = positives counts in
  if terms = [] || B.is_zero total then Q.zero
  else begin
    let sum_c_log_c = List.fold_left (fun acc c ->
        let fc = Mpfr.of_integer p c in
        let log_c = Mpfr.log2 p Mpfr.Nearest fc in
        Mpfr.add p acc (Mpfr.mul p fc log_c)) Q.zero terms in
    let f_total = Mpfr.of_integer p total in
    let n_log_n = Mpfr.mul p (Mpfr.log2 p Mpfr.Nearest f_total) f_total in
    Mpfr.div p (Mpfr.sub p n_log_n sum_c_log_c) f_total
  end

(* [L, U]: log2 rounded Up / Down as in the source; other operations nearest *)
let shannon_entropy_interval (counts : B.t list) (p : int) : Q.t * Q.t =
  let (terms, total) = positives counts in
  if terms = [] then (Q.zero, Q.zero)
  else begin
    let sum_with mode = List.fold_left (fun acc c ->
        let fc = Mpfr.of_integer p c in
        Mpfr.add p acc (Mpfr.mul p fc (Mpfr.log2 p mode fc))) Q.zero terms in
    let f_total = Mpfr.of_integer p total in
    let sum_hi = sum_with Mpfr.Up in
    let n_log_n_lo = Mpfr.mul p (Mpfr.log2 p Mpfr.Down f_total) f_total in
    let h_lo = Mpfr.div p (Mpfr.sub p n_log_n_lo sum_hi) f_total in
    let sum_lo = sum_with Mpfr.Down in
    let n_log_n_hi = Mpfr.mul p (Mpfr.log2 p Mpfr.Up f_total) f_total in
    let h_hi = Mpfr.div p (Mpfr.sub p n_log_n_hi sum_lo) f_total in
    (h_lo, h_hi)
  end

(* symbolic representation: coeff * log2(base) *)
type sym_log2 = { coeff : Q.t; base : B.t }

(* H = log2(N) + sum(-c_i/N * log2(c_i)); no evaluation, no rounding *)
let shannon_entropy_symbolic (counts : B.t list) : sym_log2 list =
  let (terms, total) = positives counts in
  if terms = [] then []
  else { coeff = Q.make B.one total; base = total }
       :: List.map (fun c -> { coeff = Q.make (B.neg c) total; base = c }) terms
