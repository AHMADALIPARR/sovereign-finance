(* SPDX-License-Identifier: AGPL-3.0-only *)
(* Copyright (C) 2026 AHMADALIPARR *)
(* Driver: run the extracted ADR-031 solver on concrete constraints.
   Strings are char lists: ['x'] is the variable "x".
   Each case prints the solver outcome plus an independent re-check:
   Sat results are re-checked with the extracted check_bv (the blasted
   formula evaluated in the encoded assignment); Unsat/Invalid results
   are printed as returned. *)
module S = Exactsmt_solver

let rec nat_of_int n = if n = 0 then S.O else S.S (nat_of_int (n - 1))
let var x w = S.BVVar (List.init (String.length x) (fun i -> x.[i]), nat_of_int w)
let const bs = S.BVConst bs
let t = true
let f = false

let show_bits bs =
  String.concat "" (List.map (fun b -> if b then "1" else "0") bs)

let show_bv bv =
  "[" ^ String.concat "; "
    (List.map (fun (x, bs) ->
       "\"" ^ String.of_seq (List.to_seq x) ^ "\"=" ^ show_bits bs) bv)
  ^ "]"

let run name c =
  let r = S.solve_constraint c in
  let outcome = match r with
    | S.SatResult bv ->
        let chk = S.check_bv c bv in
        "SatResult " ^ show_bv bv ^ "  [check_bv=" ^ (if chk then "true" else "FALSE") ^ "]"
    | S.UnsatResult -> "UnsatResult"
    | S.InvalidResult -> "InvalidResult"
  in
  print_endline (name ^ " => " ^ outcome)

let () =
  (* 1. x = 0b10, 2-bit: SAT, first env in enumeration order is x=10 *)
  run "x=0b10 (2-bit)" (S.BVEq (var "x" 2, const [t; f]));
  (* 2. x < 0 unsigned, 1-bit: UNSAT *)
  run "x<0 unsigned (1-bit)" (S.BVUlt (var "x" 1, const [f]));
  (* 3. x < -1 signed, 1-bit: UNSAT (x in {0,-1}) *)
  run "x<-1 signed (1-bit)" (S.BVSlt (var "x" 1, const [t]));
  (* 4. x < 0 signed, 2-bit: SAT, first env x=11 (-1) *)
  run "x<0 signed (2-bit)" (S.BVSlt (var "x" 2, const [f; f]));
  (* 5. x+1 < 2, 2-bit: SAT, first env x=00 *)
  run "x+1<2 (2-bit)"
    (S.BVUlt (S.BVAdd (var "x" 2, const [f; t]), const [t; f]));
  (* 6. x at widths 2 and 3 in one constraint: INVALID (ill-formed widths) *)
  run "x@2 vs x@3 (mixed width)"
    (S.BVEq (S.BVAdd (var "x" 2, var "x" 3), const [f; f]));
  (* 7. ill-formed: add of width 2 and width 3: INVALID *)
  run "add width 2 + width 3 (ill-formed)"
    (S.BVEq (S.BVAdd (var "x" 2, var "y" 3), const [f; f]));
  (* 8. x = y, both 2-bit, distinct names: SAT *)
  run "x=y (2-bit)" (S.BVEq (var "x" 2, var "y" 2));
  (* 9. ~(x=x) shape: x < x unsigned: UNSAT *)
  run "x<x unsigned (2-bit)" (S.BVUlt (var "x" 2, var "x" 2));
  (* 10. validator, direct: width_consistent on a mixed list is false *)
  print_endline ("width_consistent [(\"x\",2);(\"x\",3)] = " ^
    (if S.width_consistent [(['x'], nat_of_int 2); (['x'], nat_of_int 3)] then "true" else "false"));
  print_endline ("width_consistent [(\"x\",2);(\"y\",3)] = " ^
    (if S.width_consistent [(['x'], nat_of_int 2); (['y'], nat_of_int 3)] then "true" else "false"))
