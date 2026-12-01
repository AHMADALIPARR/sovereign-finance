(* Port of crates/ramanujan-ops/src/partition.rs *)
(* SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
   Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust. *)

module B = Bigint

let partition_numbers = Features.partition_numbers

(* p(5k+4) = 0 (mod 5) for k in 0..=max_k *)
let verify_ramanujan_congruence_5 max_k =
  let p = partition_numbers (5 * max_k + 4) in
  let ok = ref true in
  for k = 0 to max_k do
    if not (B.is_zero (B.rem p.(5 * k + 4) (B.of_int 5))) then ok := false
  done;
  !ok

(* p(7k+5) = 0 (mod 7) for k in 0..=max_k *)
let verify_ramanujan_congruence_7 max_k =
  let p = partition_numbers (7 * max_k + 5) in
  let ok = ref true in
  for k = 0 to max_k do
    if not (B.is_zero (B.rem p.(7 * k + 5) (B.of_int 7))) then ok := false
  done;
  !ok

(* exact state count p(n) *)
let complexity_invariant n = (partition_numbers n).(n)
