(* Port of crates/ramanujan-ops/src/qseries.rs
   q-Series and Rogers-Ramanujan identities. Exact Rational. *)
(* SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
   Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust. *)

module Q = Rational

(* q^n by repeated multiplication / division *)
let q_power q n =
  if n = 0 then Q.one
  else begin
    let r = ref Q.one in
    if n > 0 then for _ = 1 to n do r := Q.mul !r q done
    else for _ = 1 to - n do r := Q.div !r q done;
    !r
  end

(* [n]_q = (q^n - q^(-n)) / (q - q^(-1)) *)
let q_integer n q =
  if Q.equal q Q.one then Q.of_int n
  else begin
    let q_n = q_power q n and q_neg = q_power q (- n) in
    let num = Q.sub q_n q_neg in
    let den = Q.sub q (q_power q (-1)) in
    if Q.equal den Q.zero then Q.of_int n else Q.div num den
  end

(* (a; q)_n = prod_{k=0}^{n-1} (1 - a*q^k) *)
let q_pochhammer a q n =
  let r = ref Q.one in
  for k = 0 to n - 1 do r := Q.mul !r (Q.sub Q.one (Q.mul a (q_power q k))) done;
  !r

(* Rogers-Ramanujan first identity check up to order prec *)
let rogers_ramanujan_check q prec =
  let lhs = ref Q.zero and n = ref 0 in
  while !n * !n < prec do
    let q_n2 = q_power q (!n * !n) in
    let poch = q_pochhammer q q !n in
    if not (Q.equal poch Q.zero) then lhs := Q.add !lhs (Q.div q_n2 poch);
    incr n
  done;
  let rhs = ref Q.one and k = ref 0 in
  while 5 * !k + 4 < prec do
    let q1 = Q.sub Q.one (q_power q (5 * !k + 1)) in
    let q4 = Q.sub Q.one (q_power q (5 * !k + 4)) in
    if not (Q.equal q1 Q.zero) && not (Q.equal q4 Q.zero) then rhs := Q.div !rhs (Q.mul q1 q4);
    incr k
  done;
  Q.lt (Q.abs (Q.sub !lhs !rhs)) (Q.of_ints 1 1000000)
