(* SPDX-License-Identifier: AGPL-3.0-only *)
(* Copyright (C) 2026 AHMADALIPARR *)

val negb : bool -> bool

type nat =
| O
| S of nat

val fst : ('a1 * 'a2) -> 'a1

val snd : ('a1 * 'a2) -> 'a2

val length : 'a1 list -> nat

val app : 'a1 list -> 'a1 list -> 'a1 list

val add : nat -> nat -> nat

module Nat :
 sig
  val eqb : nat -> nat -> bool

  val eq_dec : nat -> nat -> bool
 end

val in_dec : ('a1 -> 'a1 -> bool) -> 'a1 -> 'a1 list -> bool

val nth : nat -> 'a1 list -> 'a1 -> 'a1

val rev : 'a1 list -> 'a1 list

val map : ('a1 -> 'a2) -> 'a1 list -> 'a2 list

val flat_map : ('a1 -> 'a2 list) -> 'a1 list -> 'a2 list

val forallb : ('a1 -> bool) -> 'a1 list -> bool

val find : ('a1 -> bool) -> 'a1 list -> 'a1 option

val firstn : nat -> 'a1 list -> 'a1 list

val skipn : nat -> 'a1 list -> 'a1 list

val nodup : ('a1 -> 'a1 -> bool) -> 'a1 list -> 'a1 list

val seq : nat -> nat -> nat list

val repeat : 'a1 -> nat -> 'a1 list

val string_dec : char list -> char list -> bool

val eqb0 : char list -> char list -> bool

val append : char list -> char list -> char list

module ExactPropSat :
 sig
  type formula =
  | Atom of char list
  | Not of formula
  | And of formula * formula

  type env = (char list * bool) list

  val lookup : char list -> env -> bool

  val eval : env -> formula -> bool
 end

type bvexpr =
| BVVar of char list * nat
| BVConst of bool list
| BVAdd of bvexpr * bvexpr
| BVSub of bvexpr * bvexpr
| BVMul of bvexpr * bvexpr
| BVAnd of bvexpr * bvexpr
| BVOr of bvexpr * bvexpr
| BVXor of bvexpr * bvexpr
| BVNot of bvexpr
| BVShl of bvexpr * nat
| BVShr of bvexpr * nat

val bvwidth : bvexpr -> nat

val bv_wf : bvexpr -> bool

val map2 : ('a1 -> 'a2 -> 'a3) -> 'a1 list -> 'a2 list -> 'a3 list

type bvenv = (char list * bool list) list

val fnot : ExactPropSat.formula -> ExactPropSat.formula

val fand :
  ExactPropSat.formula -> ExactPropSat.formula -> ExactPropSat.formula

val for_ :
  ExactPropSat.formula -> ExactPropSat.formula -> ExactPropSat.formula

val fxor :
  ExactPropSat.formula -> ExactPropSat.formula -> ExactPropSat.formula

val true_f : ExactPropSat.formula

val false_f : ExactPropSat.formula

val unary : nat -> char list

val bit_atom : char list -> nat -> char list

val block_from : char list -> bool list -> nat -> ExactPropSat.env

val to_env : bvenv -> ExactPropSat.env

val add_f :
  ExactPropSat.formula list -> ExactPropSat.formula list ->
  ExactPropSat.formula -> ExactPropSat.formula list

val sub_f :
  ExactPropSat.formula list -> ExactPropSat.formula list ->
  ExactPropSat.formula -> ExactPropSat.formula list

val mul_f :
  ExactPropSat.formula list -> ExactPropSat.formula list -> nat ->
  ExactPropSat.formula list

val blast_bits : bvexpr -> ExactPropSat.formula list

val bv_vars : bvexpr -> (char list * nat) list

val eq_f :
  ExactPropSat.formula list -> ExactPropSat.formula list ->
  ExactPropSat.formula

val ult_f :
  ExactPropSat.formula list -> ExactPropSat.formula list ->
  ExactPropSat.formula

val slt_f :
  ExactPropSat.formula list -> ExactPropSat.formula list ->
  ExactPropSat.formula

type bvconstraint =
| BVEq of bvexpr * bvexpr
| BVUlt of bvexpr * bvexpr
| BVSlt of bvexpr * bvexpr

val bvc_vars : bvconstraint -> (char list * nat) list

val bvc_wf : bvconstraint -> bool

val blast_constraint : bvconstraint -> ExactPropSat.formula

val pair_string_nat_dec : (char list * nat) -> (char list * nat) -> bool

val agree_with : char list -> nat -> (char list * nat) -> bool

val width_consistent : (char list * nat) list -> bool

val all_bits : nat -> bool list list

val all_envs : (char list * nat) list -> bvenv list

type solver_result =
| SatResult of bvenv
| UnsatResult
| InvalidResult

val check_bv : bvconstraint -> bvenv -> bool

val solve_constraint : bvconstraint -> solver_result
