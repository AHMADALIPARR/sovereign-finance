(* SPDX-License-Identifier: AGPL-3.0-only *)
(* Copyright (C) 2026 AHMADALIPARR *)

(** val negb : bool -> bool **)

let negb = function
| true -> false
| false -> true

type nat =
| O
| S of nat

(** val fst : ('a1 * 'a2) -> 'a1 **)

let fst = function
| (x, _) -> x

(** val snd : ('a1 * 'a2) -> 'a2 **)

let snd = function
| (_, y) -> y

(** val length : 'a1 list -> nat **)

let rec length = function
| [] -> O
| _ :: l' -> S (length l')

(** val app : 'a1 list -> 'a1 list -> 'a1 list **)

let rec app l m =
  match l with
  | [] -> m
  | a :: l1 -> a :: (app l1 m)

(** val add : nat -> nat -> nat **)

let rec add n m =
  match n with
  | O -> m
  | S p -> S (add p m)

module Nat =
 struct
  (** val eqb : nat -> nat -> bool **)

  let rec eqb n m =
    match n with
    | O -> (match m with
            | O -> true
            | S _ -> false)
    | S n' -> (match m with
               | O -> false
               | S m' -> eqb n' m')

  (** val eq_dec : nat -> nat -> bool **)

  let rec eq_dec n m =
    match n with
    | O -> (match m with
            | O -> true
            | S _ -> false)
    | S n0 -> (match m with
               | O -> false
               | S n1 -> eq_dec n0 n1)
 end

(** val in_dec : ('a1 -> 'a1 -> bool) -> 'a1 -> 'a1 list -> bool **)

let rec in_dec h a = function
| [] -> false
| y :: l0 -> let s = h y a in if s then true else in_dec h a l0

(** val nth : nat -> 'a1 list -> 'a1 -> 'a1 **)

let rec nth n l default =
  match n with
  | O -> (match l with
          | [] -> default
          | x :: _ -> x)
  | S m -> (match l with
            | [] -> default
            | _ :: t -> nth m t default)

(** val rev : 'a1 list -> 'a1 list **)

let rec rev = function
| [] -> []
| x :: l' -> app (rev l') (x :: [])

(** val map : ('a1 -> 'a2) -> 'a1 list -> 'a2 list **)

let rec map f = function
| [] -> []
| a :: t -> (f a) :: (map f t)

(** val flat_map : ('a1 -> 'a2 list) -> 'a1 list -> 'a2 list **)

let rec flat_map f = function
| [] -> []
| x :: t -> app (f x) (flat_map f t)

(** val forallb : ('a1 -> bool) -> 'a1 list -> bool **)

let rec forallb f = function
| [] -> true
| a :: l0 -> (&&) (f a) (forallb f l0)

(** val find : ('a1 -> bool) -> 'a1 list -> 'a1 option **)

let rec find f = function
| [] -> None
| x :: tl -> if f x then Some x else find f tl

(** val firstn : nat -> 'a1 list -> 'a1 list **)

let rec firstn n l =
  match n with
  | O -> []
  | S n0 -> (match l with
             | [] -> []
             | a :: l0 -> a :: (firstn n0 l0))

(** val skipn : nat -> 'a1 list -> 'a1 list **)

let rec skipn n l =
  match n with
  | O -> l
  | S n0 -> (match l with
             | [] -> []
             | _ :: l0 -> skipn n0 l0)

(** val nodup : ('a1 -> 'a1 -> bool) -> 'a1 list -> 'a1 list **)

let rec nodup decA = function
| [] -> []
| x :: xs -> if in_dec decA x xs then nodup decA xs else x :: (nodup decA xs)

(** val seq : nat -> nat -> nat list **)

let rec seq start = function
| O -> []
| S len0 -> start :: (seq (S start) len0)

(** val repeat : 'a1 -> nat -> 'a1 list **)

let rec repeat x = function
| O -> []
| S k -> x :: (repeat x k)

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

(** val eqb0 : char list -> char list -> bool **)

let rec eqb0 s1 s2 =
  match s1 with
  | [] -> (match s2 with
           | [] -> true
           | _::_ -> false)
  | c1::s1' ->
    (match s2 with
     | [] -> false
     | c2::s2' -> if (=) c1 c2 then eqb0 s1' s2' else false)

(** val append : char list -> char list -> char list **)

let rec append s1 s2 =
  match s1 with
  | [] -> s2
  | c::s1' -> c::(append s1' s2)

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
  | p :: rest -> let (y, b) = p in if eqb0 x y then b else lookup x rest

  (** val eval : env -> formula -> bool **)

  let rec eval v = function
  | Atom x -> lookup x v
  | Not p -> negb (eval v p)
  | And (p, q) -> (&&) (eval v p) (eval v q)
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

(** val bvwidth : bvexpr -> nat **)

let rec bvwidth = function
| BVVar (_, w) -> w
| BVConst bs -> length bs
| BVAdd (e1, _) -> bvwidth e1
| BVSub (e1, _) -> bvwidth e1
| BVMul (e1, _) -> bvwidth e1
| BVAnd (e1, _) -> bvwidth e1
| BVOr (e1, _) -> bvwidth e1
| BVXor (e1, _) -> bvwidth e1
| BVNot e0 -> bvwidth e0
| BVShl (e0, _) -> bvwidth e0
| BVShr (e0, _) -> bvwidth e0

(** val bv_wf : bvexpr -> bool **)

let rec bv_wf = function
| BVAdd (e1, e2) ->
  (&&) ((&&) (bv_wf e1) (bv_wf e2)) (Nat.eqb (bvwidth e1) (bvwidth e2))
| BVSub (e1, e2) ->
  (&&) ((&&) (bv_wf e1) (bv_wf e2)) (Nat.eqb (bvwidth e1) (bvwidth e2))
| BVMul (e1, e2) ->
  (&&) ((&&) (bv_wf e1) (bv_wf e2)) (Nat.eqb (bvwidth e1) (bvwidth e2))
| BVAnd (e1, e2) ->
  (&&) ((&&) (bv_wf e1) (bv_wf e2)) (Nat.eqb (bvwidth e1) (bvwidth e2))
| BVOr (e1, e2) ->
  (&&) ((&&) (bv_wf e1) (bv_wf e2)) (Nat.eqb (bvwidth e1) (bvwidth e2))
| BVXor (e1, e2) ->
  (&&) ((&&) (bv_wf e1) (bv_wf e2)) (Nat.eqb (bvwidth e1) (bvwidth e2))
| BVNot e0 -> bv_wf e0
| BVShl (e0, _) -> bv_wf e0
| BVShr (e0, _) -> bv_wf e0
| _ -> true

(** val map2 : ('a1 -> 'a2 -> 'a3) -> 'a1 list -> 'a2 list -> 'a3 list **)

let rec map2 f a b =
  match a with
  | [] -> []
  | x :: a' -> (match b with
                | [] -> []
                | y :: b' -> (f x y) :: (map2 f a' b'))

type bvenv = (char list * bool list) list

(** val fnot : ExactPropSat.formula -> ExactPropSat.formula **)

let fnot p =
  ExactPropSat.Not p

(** val fand :
    ExactPropSat.formula -> ExactPropSat.formula -> ExactPropSat.formula **)

let fand p q =
  ExactPropSat.And (p, q)

(** val for_ :
    ExactPropSat.formula -> ExactPropSat.formula -> ExactPropSat.formula **)

let for_ p q =
  ExactPropSat.Not (ExactPropSat.And ((ExactPropSat.Not p), (ExactPropSat.Not
    q)))

(** val fxor :
    ExactPropSat.formula -> ExactPropSat.formula -> ExactPropSat.formula **)

let fxor p q =
  ExactPropSat.And ((for_ p q), (ExactPropSat.Not (fand p q)))

(** val true_f : ExactPropSat.formula **)

let true_f =
  ExactPropSat.Not (ExactPropSat.And ((ExactPropSat.Atom ('f'::('f'::[]))),
    (ExactPropSat.Not (ExactPropSat.Atom ('f'::('f'::[]))))))

(** val false_f : ExactPropSat.formula **)

let false_f =
  ExactPropSat.And ((ExactPropSat.Atom ('f'::('f'::[]))), (ExactPropSat.Not
    (ExactPropSat.Atom ('f'::('f'::[])))))

(** val unary : nat -> char list **)

let rec unary = function
| O -> []
| S n' -> '1'::(unary n')

(** val bit_atom : char list -> nat -> char list **)

let bit_atom x i =
  append x (append ('#'::[]) (unary i))

(** val block_from : char list -> bool list -> nat -> ExactPropSat.env **)

let block_from x bs start =
  map (fun j -> ((bit_atom x (add start j)), (nth j bs false)))
    (seq O (length bs))

(** val to_env : bvenv -> ExactPropSat.env **)

let to_env bv =
  flat_map (fun pat -> let (x, bs) = pat in block_from x bs O) bv

(** val add_f :
    ExactPropSat.formula list -> ExactPropSat.formula list ->
    ExactPropSat.formula -> ExactPropSat.formula list **)

let rec add_f a b c =
  match a with
  | [] -> []
  | x :: a' ->
    (match b with
     | [] -> []
     | y :: b' ->
       (fxor (fxor x y) c) :: (add_f a' b'
                                (for_ (fand x y) (fand c (fxor x y)))))

(** val sub_f :
    ExactPropSat.formula list -> ExactPropSat.formula list ->
    ExactPropSat.formula -> ExactPropSat.formula list **)

let rec sub_f a b c =
  match a with
  | [] -> []
  | x :: a' ->
    (match b with
     | [] -> []
     | y :: b' ->
       (fxor (fxor x (fnot y)) c) :: (sub_f a' b'
                                       (for_ (fand x (fnot y))
                                         (fand c (fxor x (fnot y))))))

(** val mul_f :
    ExactPropSat.formula list -> ExactPropSat.formula list -> nat ->
    ExactPropSat.formula list **)

let rec mul_f a b n =
  match b with
  | [] -> map (fun _ -> false_f) (seq O n)
  | y :: b' ->
    (match n with
     | O -> []
     | S n' ->
       let partial = map (fun x -> fand x y) a in
       let rest = false_f :: (mul_f a b' n') in add_f partial rest false_f)

(** val blast_bits : bvexpr -> ExactPropSat.formula list **)

let rec blast_bits = function
| BVVar (x, w) -> map (fun i -> ExactPropSat.Atom (bit_atom x i)) (seq O w)
| BVConst bs -> map (fun b -> if b then true_f else false_f) bs
| BVAdd (e1, e2) ->
  rev (add_f (rev (blast_bits e1)) (rev (blast_bits e2)) false_f)
| BVSub (e1, e2) ->
  rev (sub_f (rev (blast_bits e1)) (rev (blast_bits e2)) true_f)
| BVMul (e1, e2) ->
  rev (mul_f (rev (blast_bits e1)) (rev (blast_bits e2)) (bvwidth e1))
| BVAnd (e1, e2) -> map2 fand (blast_bits e1) (blast_bits e2)
| BVOr (e1, e2) -> map2 for_ (blast_bits e1) (blast_bits e2)
| BVXor (e1, e2) -> map2 fxor (blast_bits e1) (blast_bits e2)
| BVNot e0 -> map fnot (blast_bits e0)
| BVShl (e0, n) ->
  firstn (bvwidth e0) (app (skipn n (blast_bits e0)) (repeat false_f n))
| BVShr (e0, n) ->
  firstn (bvwidth e0) (app (repeat false_f n) (blast_bits e0))

(** val bv_vars : bvexpr -> (char list * nat) list **)

let rec bv_vars = function
| BVVar (x, w) -> (x, w) :: []
| BVConst _ -> []
| BVAdd (e1, e2) -> app (bv_vars e1) (bv_vars e2)
| BVSub (e1, e2) -> app (bv_vars e1) (bv_vars e2)
| BVMul (e1, e2) -> app (bv_vars e1) (bv_vars e2)
| BVAnd (e1, e2) -> app (bv_vars e1) (bv_vars e2)
| BVOr (e1, e2) -> app (bv_vars e1) (bv_vars e2)
| BVXor (e1, e2) -> app (bv_vars e1) (bv_vars e2)
| BVNot e0 -> bv_vars e0
| BVShl (e0, _) -> bv_vars e0
| BVShr (e0, _) -> bv_vars e0

(** val eq_f :
    ExactPropSat.formula list -> ExactPropSat.formula list ->
    ExactPropSat.formula **)

let rec eq_f a b =
  match a with
  | [] -> (match b with
           | [] -> true_f
           | _ :: _ -> false_f)
  | x :: a' ->
    (match b with
     | [] -> false_f
     | y :: b' -> fand (fnot (fxor x y)) (eq_f a' b'))

(** val ult_f :
    ExactPropSat.formula list -> ExactPropSat.formula list ->
    ExactPropSat.formula **)

let rec ult_f a b =
  match a with
  | [] -> false_f
  | x :: a' ->
    (match b with
     | [] -> false_f
     | y :: b' ->
       for_ (fand (fnot x) y) (fand (fnot (fxor x y)) (ult_f a' b')))

(** val slt_f :
    ExactPropSat.formula list -> ExactPropSat.formula list ->
    ExactPropSat.formula **)

let slt_f a b =
  match a with
  | [] -> false_f
  | x :: a' ->
    (match b with
     | [] -> false_f
     | y :: b' ->
       for_ (fand x (fnot y))
         (fand (fnot (fxor x y)) (ult_f (x :: a') (y :: b'))))

type bvconstraint =
| BVEq of bvexpr * bvexpr
| BVUlt of bvexpr * bvexpr
| BVSlt of bvexpr * bvexpr

(** val bvc_vars : bvconstraint -> (char list * nat) list **)

let bvc_vars = function
| BVEq (e1, e2) -> app (bv_vars e1) (bv_vars e2)
| BVUlt (e1, e2) -> app (bv_vars e1) (bv_vars e2)
| BVSlt (e1, e2) -> app (bv_vars e1) (bv_vars e2)

(** val bvc_wf : bvconstraint -> bool **)

let bvc_wf = function
| BVEq (e1, e2) ->
  (&&) ((&&) (bv_wf e1) (bv_wf e2)) (Nat.eqb (bvwidth e1) (bvwidth e2))
| BVUlt (e1, e2) ->
  (&&) ((&&) (bv_wf e1) (bv_wf e2)) (Nat.eqb (bvwidth e1) (bvwidth e2))
| BVSlt (e1, e2) ->
  (&&) ((&&) (bv_wf e1) (bv_wf e2)) (Nat.eqb (bvwidth e1) (bvwidth e2))

(** val blast_constraint : bvconstraint -> ExactPropSat.formula **)

let blast_constraint = function
| BVEq (e1, e2) -> eq_f (blast_bits e1) (blast_bits e2)
| BVUlt (e1, e2) -> ult_f (blast_bits e1) (blast_bits e2)
| BVSlt (e1, e2) -> slt_f (blast_bits e1) (blast_bits e2)

(** val pair_string_nat_dec :
    (char list * nat) -> (char list * nat) -> bool **)

let pair_string_nat_dec x y =
  let (s, n) = x in
  let (s0, n0) = y in
  let s1 = string_dec s s0 in if s1 then Nat.eq_dec n n0 else false

(** val agree_with : char list -> nat -> (char list * nat) -> bool **)

let agree_with x w p =
  if eqb0 (fst p) x then Nat.eqb (snd p) w else true

(** val width_consistent : (char list * nat) list -> bool **)

let rec width_consistent = function
| [] -> true
| p :: rest ->
  let (x, w) = p in
  (&&) (forallb (agree_with x w) rest) (width_consistent rest)

(** val all_bits : nat -> bool list list **)

let rec all_bits = function
| O -> [] :: []
| S w' ->
  app (map (fun x -> true :: x) (all_bits w'))
    (map (fun x -> false :: x) (all_bits w'))

(** val all_envs : (char list * nat) list -> bvenv list **)

let rec all_envs = function
| [] -> [] :: []
| p :: rest ->
  let (x, w) = p in
  flat_map (fun bs -> map (fun env0 -> (x, bs) :: env0) (all_envs rest))
    (all_bits w)

type solver_result =
| SatResult of bvenv
| UnsatResult
| InvalidResult

(** val check_bv : bvconstraint -> bvenv -> bool **)

let check_bv c bv =
  ExactPropSat.eval (to_env bv) (blast_constraint c)

(** val solve_constraint : bvconstraint -> solver_result **)

let solve_constraint c =
  if bvc_wf c
  then if width_consistent (bvc_vars c)
       then (match find (check_bv c)
                     (all_envs (nodup pair_string_nat_dec (bvc_vars c))) with
             | Some bv -> SatResult bv
             | None -> UnsatResult)
       else InvalidResult
  else InvalidResult
