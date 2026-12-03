(* SPDX-License-Identifier: AGPL-3.0-only *)
(* Copyright (C) 2026 AHMADALIPARR *)

val negb : bool -> bool

val app : 'a1 list -> 'a1 list -> 'a1 list

val in_dec : ('a1 -> 'a1 -> bool) -> 'a1 -> 'a1 list -> bool

val map : ('a1 -> 'a2) -> 'a1 list -> 'a2 list

val existsb : ('a1 -> bool) -> 'a1 list -> bool

val nodup : ('a1 -> 'a1 -> bool) -> 'a1 list -> 'a1 list

val string_dec : char list -> char list -> bool

val eqb : char list -> char list -> bool

module ExactPropSat :
 sig
  type formula =
  | Atom of char list
  | Not of formula
  | And of formula * formula

  type env = (char list * bool) list

  val lookup : char list -> env -> bool

  val eval : env -> formula -> bool

  val variables : formula -> char list list

  val valuations : char list list -> env list

  val sat : formula -> bool
 end
