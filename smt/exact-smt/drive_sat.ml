(* SPDX-License-Identifier: AGPL-3.0-only *)
(* Copyright (C) 2026 AHMADALIPARR *)
(* Driver: utilize the extracted ExactPropSat decision procedure.
   Builds formulas (atoms are char lists, e.g. ['x'] is the variable "x")
   and runs the extracted sat / eval on them. *)
module S = Exactpropsat.ExactPropSat

let atom s = S.Atom (List.init (String.length s) (fun i -> s.[i]))
let not_ f = S.Not f
let and_ a b = S.And (a, b)

let show b = if b then "true" else "false"

let () =
  (* x /\ ~x : unsatisfiable *)
  print_endline ("sat (x /\\ ~x)        = " ^ show (S.sat (and_ (atom "x") (not_ (atom "x")))));
  (* x /\ y : satisfiable *)
  print_endline ("sat (x /\\ y)         = " ^ show (S.sat (and_ (atom "x") (atom "y"))));
  (* x : satisfiable *)
  print_endline ("sat x                 = " ^ show (S.sat (atom "x")));
  (* ~x : satisfiable *)
  print_endline ("sat ~x                = " ^ show (S.sat (not_ (atom "x"))));
  (* (x /\ y) /\ ~x : unsatisfiable *)
  print_endline ("sat ((x/\\y)/\\~x)    = " ^ show (S.sat (and_ (and_ (atom "x") (atom "y")) (not_ (atom "x")))));
  (* eval under [x=true]: x /\ ~y  (y unbound -> false, so ~y = true) *)
  print_endline ("eval [x=true] (x/\\~y) = " ^ show (S.eval [(['x'], true)] (and_ (atom "x") (not_ (atom "y")))));
  (* eval under [x=true, y=true]: x /\ ~y = false *)
  print_endline ("eval [x=T,y=T] (x/\\~y) = " ^ show (S.eval [(['x'], true); (['y'], true)] (and_ (atom "x") (not_ (atom "y")))))
