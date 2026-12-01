(* Port of logic/factor_synthesis.pl
   Layer 3: Factor Synthesis. The DCG rust_feature//1 is used in the generation
   direction. term_hash/2 is SWI-Prolog's internal term hash, so the factor carries
   no hash and bifrost_manifest takes the hash as an argument. *)
(* SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
   Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust. *)

From Coq Require Import ZArith List String.
From QuantaBeta Require Import QBStr.
Import ListNotations.
Open Scope string_scope.

Inductive Invariant :=
  | hecke_corr (level weight : Z)
  | partition_vol (window : Z)
  | ramanujan_congruence (modulus residue : Z).

Inductive AstKind := hecke | partition | congruence.
Record Ast := { kind : AstKind; a : Z; b : Z }.

Record FactorCode := { ast : Ast; rust_code : string; invariant : Invariant }.

(* ─── Invariant -> AST ─── *)
Definition invariant_to_ast (i : Invariant) : Ast :=
  match i with
  | hecke_corr l w => {| kind := hecke; a := l; b := w |}
  | partition_vol w => {| kind := partition; a := w; b := 0 |}
  | ramanujan_congruence m r => {| kind := congruence; a := m; b := r |}
  end.

(* ─── AST -> Rust code (rust_feature//1) ─── *)
Definition rust_feature (t : Ast) : string :=
  match kind t with
  | hecke =>
    "pub fn factor_hecke_" ++ z_str (a t) ++
    "(series: &[Rational]) -> Rational {" ++ nl ++
    "    hecke_cross_correlation(series, series, " ++ z_str (a t) ++ ")" ++ nl ++
    "}" ++ nl
  | partition =>
    "pub fn factor_partition_vol_" ++ z_str (a t) ++
    "(returns: &[Rational]) -> Vec<Rational> {" ++ nl ++
    "    compute_partition_volatility(returns, " ++ z_str (a t) ++ ")" ++ nl ++
    "}" ++ nl
  | congruence =>
    "// Ramanujan congruence: p(" ++ z_str (a t) ++ "k+" ++ z_str (b t) ++
    ") ≡ 0 mod " ++ z_str (a t) ++ nl ++
    "pub fn factor_ramanujan_congruence(n: u64) -> bool {" ++ nl ++
    "    let p = partition_numbers(n as usize);" ++ nl ++
    "    let target = (n % " ++ z_str (a t) ++ " == " ++ z_str (b t) ++ ") as u64;" ++ nl ++
    "    (p[n as usize].clone() % Integer::from(" ++ z_str (a t) ++ ")).is_zero() || target == 0" ++ nl ++
    "}" ++ nl
  end.

(* ─── Main synthesis predicate ─── *)
Definition synthesize_factor (i : Invariant) : FactorCode :=
  let t := invariant_to_ast i in {| ast := t; rust_code := rust_feature t; invariant := i |}.

(* ~w of the invariant term *)
Definition show_invariant (i : Invariant) : string :=
  match i with
  | hecke_corr l w => "hecke_corr(" ++ z_str l ++ "," ++ z_str w ++ ")"
  | partition_vol w => "partition_vol(" ++ z_str w ++ ")"
  | ramanujan_congruence m r => "ramanujan_congruence(" ++ z_str m ++ "," ++ z_str r ++ ")"
  end.

(* ─── Bifrost manifest generation; atom_length/2 counts code points ─── *)
Definition dq : string := String (Ascii.ascii_of_nat 34) EmptyString.

Definition bifrost_manifest (f : FactorCode) (hash : string) : string :=
  "{" ++ dq ++ "factor_id" ++ dq ++ ":" ++ dq ++ "QB-" ++ hash ++ dq ++ "," ++
  dq ++ "invariant" ++ dq ++ ":" ++ dq ++ show_invariant (invariant f) ++ dq ++ "," ++
  dq ++ "code_hash" ++ dq ++ ":" ++ dq ++ hash ++ dq ++ "," ++
  dq ++ "code_len" ++ dq ++ ":" ++ z_str (Z.of_nat (utf8_len (rust_code f))) ++ "}".
