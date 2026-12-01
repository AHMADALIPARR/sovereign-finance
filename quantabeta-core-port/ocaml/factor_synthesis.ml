(* Port of logic/factor_synthesis.pl
   term_hash/2 is SWI-Prolog's internal term hash, so bifrost_manifest takes the hash. *)
(* SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
   Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust. *)

type invariant =
  | Hecke_corr of int * int
  | Partition_vol of int
  | Ramanujan_congruence of int * int

type ast = { kind : string; a : int; b : int }

type factor = { ast : ast; rust_code : string; invariant : invariant }

let invariant_to_ast = function
  | Hecke_corr (l, w) -> { kind = "hecke"; a = l; b = w }
  | Partition_vol w -> { kind = "partition"; a = w; b = 0 }
  | Ramanujan_congruence (m, r) -> { kind = "congruence"; a = m; b = r }

(* rust_feature//1, generation direction *)
let rust_feature = function
  | { kind = "hecke"; a = l; _ } -> Some (Printf.sprintf
      "pub fn factor_hecke_%d(series: &[Rational]) -> Rational {\n    hecke_cross_correlation(series, series, %d)\n}\n" l l)
  | { kind = "partition"; a = w; _ } -> Some (Printf.sprintf
      "pub fn factor_partition_vol_%d(returns: &[Rational]) -> Vec<Rational> {\n    compute_partition_volatility(returns, %d)\n}\n" w w)
  | { kind = "congruence"; a = m; b = r } -> Some (Printf.sprintf
      "// Ramanujan congruence: p(%dk+%d) \xe2\x89\xa1 0 mod %d\npub fn factor_ramanujan_congruence(n: u64) -> bool {\n    let p = partition_numbers(n as usize);\n    let target = (n %% %d == %d) as u64;\n    (p[n as usize].clone() %% Integer::from(%d)).is_zero() || target == 0\n}\n" m r m m r m)
  | _ -> None

let synthesize_factor inv =
  let a = invariant_to_ast inv in
  match rust_feature a with Some code -> Some { ast = a; rust_code = code; invariant = inv } | None -> None

let show_invariant = function
  | Hecke_corr (l, w) -> Printf.sprintf "hecke_corr(%d,%d)" l w
  | Partition_vol w -> Printf.sprintf "partition_vol(%d)" w
  | Ramanujan_congruence (m, r) -> Printf.sprintf "ramanujan_congruence(%d,%d)" m r

let show_ast a = Printf.sprintf "ast(%s,%d,%d)" a.kind a.a a.b

(* atom_length/2 counts characters (code points), not bytes *)
let utf8_length s =
  let n = ref 0 in
  String.iter (fun c -> if Char.code c land 0xc0 <> 0x80 then incr n) s;
  !n

(* bifrost_manifest/2 with the hash supplied by the caller *)
let bifrost_manifest f hash =
  Printf.sprintf "{\"factor_id\":\"QB-%s\",\"invariant\":\"%s\",\"code_hash\":\"%s\",\"code_len\":%d}"
    hash (show_invariant f.invariant) hash (utf8_length f.rust_code)
