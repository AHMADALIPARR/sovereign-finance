(* Phase 11.B — ML compiler: checked signed-int64 arithmetic. *)
(* SPDX-License-Identifier: AGPL-3.0-only *)
(*
   Failure semantics are exactly those of hermetic::Machine
   (hermetic-crystallization/src/pmachine.hpp, via
   checked_add/sub/mul/neg in src/common.hpp):
     - ADD/SUB/MUL/NEG overflow fails closed with ArithOverflow.
     - DIV/MOD by zero fails closed with DivByZero.
     - INT64_MIN / -1 and INT64_MIN % -1 fail closed with ArithOverflow.
     - Division and remainder are truncating (C++ semantics): the
       remainder takes the sign of the dividend.
   OCaml's Int64 is a signed 64-bit integer, so every value here is
   already in range; the checks below detect when the exact
   mathematical result would leave the range, before the wrapping
   operation is ever performed (or, for multiplication, by an exact
   division check on the wrapped product).
*)

type error = Ast.fail

let min_int = Int64.min_int
let max_int = Int64.max_int

let add a b : (int64, Ast.fail) result =
  if b > 0L then
    if a > Int64.sub max_int b then Error Ast.ArithOverflow
    else Ok (Int64.add a b)
  else if b < 0L then
    (* min_int - b is in [min_int+1, 0]; it cannot overflow. *)
    if a < Int64.sub min_int b then Error Ast.ArithOverflow
    else Ok (Int64.add a b)
  else Ok a

let sub a b : (int64, Ast.fail) result =
  if b < 0L then
    (* max_int + b is in [-1, max_int-1]; it cannot overflow. *)
    if a > Int64.add max_int b then Error Ast.ArithOverflow
    else Ok (Int64.sub a b)
  else if b > 0L then
    if a < Int64.add min_int b then Error Ast.ArithOverflow
    else Ok (Int64.sub a b)
  else Ok a

let mul a b : (int64, Ast.fail) result =
  if a = 0L || b = 0L then Ok 0L
  else if (a = min_int && b = -1L) || (b = min_int && a = -1L) then
    (* The exact product is 2^63; Int64.div on the wrapped value
       would hit the min_int / -1 case, so exclude it first. *)
    Error Ast.ArithOverflow
  else
    let r = Int64.mul a b in
    (* Exactness check: if no overflow occurred then r / a = b.
       If overflow occurred then r is the wrapped product, r <> a*b,
       and r / a <> b (a <> 0, division is exact iff r = a*b). *)
    if Int64.div r a = b then Ok r else Error Ast.ArithOverflow

let neg a : (int64, Ast.fail) result =
  if a = min_int then Error Ast.ArithOverflow
  else Ok (Int64.neg a)

let div a b : (int64, Ast.fail) result =
  if b = 0L then Error Ast.DivByZero
  else if a = min_int && b = -1L then Error Ast.ArithOverflow
  else Ok (Int64.div a b)

let rem a b : (int64, Ast.fail) result =
  if b = 0L then Error Ast.DivByZero
  else if a = min_int && b = -1L then Error Ast.ArithOverflow
  else Ok (Int64.rem a b)

(* Apply a binary operator with the machine's failure semantics. *)
let apply_bin (op : Ast.binop) (a : int64) (b : int64)
    : (int64, Ast.fail) result =
  match op with
  | Ast.Add -> add a b
  | Ast.Sub -> sub a b
  | Ast.Mul -> mul a b
  | Ast.Div -> div a b
  | Ast.Mod -> rem a b
  | Ast.Eq -> Ok (if a = b then 1L else 0L)
  | Ast.Ne -> Ok (if a <> b then 1L else 0L)
  | Ast.Lt -> Ok (if a < b then 1L else 0L)
  | Ast.Le -> Ok (if a <= b then 1L else 0L)
  | Ast.Gt -> Ok (if a > b then 1L else 0L)
  | Ast.Ge -> Ok (if a >= b then 1L else 0L)

(* A literal is in range iff Int64.of_string accepted it; this is the
   lexer-facing entry point for decimal text. *)
let of_string (s : string) : (int64, Ast.fail) result =
  try Ok (Int64.of_string s)
  with Failure _ -> Error Ast.ArithOverflow
