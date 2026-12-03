(* SPDX-License-Identifier: AGPL-3.0-only *)
(* Copyright (C) 2026 AHMADALIPARR *)

(** val negb : bool -> bool **)

let negb = function
| true -> false
| false -> true

(** val app : 'a1 list -> 'a1 list -> 'a1 list **)

let rec app l m =
  match l with
  | [] -> m
  | a :: l1 -> a :: (app l1 m)

(** val in_dec : ('a1 -> 'a1 -> bool) -> 'a1 -> 'a1 list -> bool **)

let rec in_dec h a = function
| [] -> false
| y :: l0 -> let s = h y a in if s then true else in_dec h a l0

(** val map : ('a1 -> 'a2) -> 'a1 list -> 'a2 list **)

let rec map f = function
| [] -> []
| a :: t -> (f a) :: (map f t)

(** val existsb : ('a1 -> bool) -> 'a1 list -> bool **)

let rec existsb f = function
| [] -> false
| a :: l0 -> (||) (f a) (existsb f l0)

(** val nodup : ('a1 -> 'a1 -> bool) -> 'a1 list -> 'a1 list **)

let rec nodup decA = function
| [] -> []
| x :: xs -> if in_dec decA x xs then nodup decA xs else x :: (nodup decA xs)

(** val string_dec : char list -> char list -> bool **)

let rec string_dec s x =
  match s with
  | [] -> (match x with
           | [] -> true
           | _::_ -> false)
  | a::s0 ->
    (match x with
     | [] -> false
     | a0::s1 -> if (=) a a0 then string_dec s0 s1 else false)

(** val eqb : char list -> char list -> bool **)

let rec eqb s1 s2 =
  match s1 with
  | [] -> (match s2 with
           | [] -> true
           | _::_ -> false)
  | c1::s1' ->
    (match s2 with
     | [] -> false
     | c2::s2' -> if (=) c1 c2 then eqb s1' s2' else false)

module ExactPropSat =
 struct
  type formula =
  | Atom of char list
  | Not of formula
  | And of formula * formula

  type env = (char list * bool) list

  (** val lookup : char list -> env -> bool **)

  let rec lookup x = function
  | [] -> false
  | p :: rest -> let (y, b) = p in if eqb x y then b else lookup x rest

  (** val eval : env -> formula -> bool **)

  let rec eval v = function
  | Atom x -> lookup x v
  | Not p -> negb (eval v p)
  | And (p, q) -> (&&) (eval v p) (eval v q)

  (** val variables : formula -> char list list **)

  let rec variables = function
  | Atom x -> x :: []
  | Not p -> variables p
  | And (p, q) -> app (variables p) (variables q)

  (** val valuations : char list list -> env list **)

  let rec valuations = function
  | [] -> [] :: []
  | x :: rest ->
    let vs = valuations rest in
    app (map (fun v -> (x, false) :: v) vs) (map (fun v -> (x, true) :: v) vs)

  (** val sat : formula -> bool **)

  let sat f =
    existsb (fun v -> eval v f) (valuations (nodup string_dec (variables f)))
 end
