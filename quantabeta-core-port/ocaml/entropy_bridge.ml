(* Port of logic/entropy.pl
   bifrost_call(rust_entropy, ...) is served by the True_entropy port at 256 bits.
   ledge_audit/2 is not defined in the source repository; no audit record is written. *)
(* SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
   Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust. *)

module B = Bigint
module Q = Rational

(* entropy(+Counts, -Entropy, -[Lo, Hi]); None when the guards fail *)
let entropy counts =
  if List.exists (fun c -> B.sign c < 0) counts || B.sign (List.fold_left B.add B.zero counts) <= 0 then None
  else Some (True_entropy.shannon_entropy_exact counts 256, True_entropy.shannon_entropy_interval counts 256)

(* entropy_symbolic(+Counts, -Terms): term(C, N) for every positive C *)
let entropy_symbolic counts =
  let n = List.fold_left B.add B.zero counts in
  if B.sign n > 0 then Some (List.map (fun c -> (c, n)) (List.filter (fun c -> B.sign c > 0) counts))
  else None

let entropy_coherent counts max_entropy =
  match entropy counts with Some (e, _) -> Q.lt e max_entropy | None -> false

(* partition_term(+I, +Ps, -PI) with Ps newest-first, as passed by partition_fill/4 *)
let partition_term i (ps : B.t list) =
  if i = 0 then B.one
  else begin
    let arr = Array.of_list ps in
    let sign k = if (k + 1) mod 2 = 0 then B.one else B.neg B.one in
    let part g =
      let s = ref B.zero in
      for k = 1 to i do
        let pg = g k in
        let idx = i - pg in
        if pg <= i && idx >= 0 && idx < Array.length arr then s := B.add !s (B.mul (sign k) arr.(idx))
      done;
      !s in
    B.add (part (fun k -> k * (3 * k - 1) / 2)) (part (fun k -> k * (3 * k + 1) / 2))
  end

(* partition_numbers/2 exactly as the clauses compute it: partition_term/3 reads
   nth0(I - Penta, Acc) with Acc newest-first *)
let partition_numbers n =
  let acc = ref [] in
  for i = 0 to n do acc := partition_term i !acc :: !acc done;
  List.rev !acc

let partition_entropy n = entropy (partition_numbers n)
