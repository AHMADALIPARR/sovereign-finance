(* Port of lean/Quantabeta/Validation.lean (computable parts; propositions are in ../coq) *)
(* SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
   Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust. *)

module Q = Rational

(* A compiled factor signal: rational value bounded in [-1, 1] *)
type factor = { signal : Q.t }
let make_factor s = if Q.le (Q.of_int (-1)) s && Q.le s Q.one then Some { signal = s } else None

(* Market tick: rational price, positive *)
type tick = { price : Q.t }
let make_tick p = if Q.lt Q.zero p then Some { price = p } else None

(* Entropy-bounded noise: perturbation magnitude bounded by epsilon *)
type entropy_bounded_noise = { epsilon : Q.t }
let make_noise e = if Q.lt Q.zero e then Some { epsilon = e } else None

(* zipWith over ticks and (ticks.tail ++ [price 0]), summed with foldl *)
let pnl (f : factor) (ticks : tick list) : Q.t =
  let prices = List.map (fun t -> t.price) ticks in
  let shifted = (match prices with [] -> [] | _ :: tl -> tl) @ [ Q.zero ] in
  let rec go acc a b = match a, b with
    | x :: xs, y :: ys -> go (Q.add acc (Q.mul f.signal (Q.sub y x))) xs ys
    | _ -> acc in
  go Q.zero prices shifted

(* 1 + 1618033988749895/10^15 *)
let phi = Q.add Q.one (Q.make (Bigint.of_string "1618033988749895") (Bigint.of_string "1000000000000000"))
