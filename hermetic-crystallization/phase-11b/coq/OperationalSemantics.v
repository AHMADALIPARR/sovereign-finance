(* Phase 11.B — Coq: operational semantics of the P-machine. *)
(* SPDX-License-Identifier: AGPL-3.0-only *)
(*
   The single-step function and fuel-bounded run, mirroring
   hermetic-crystallization/src/pmachine.hpp EXACTLY, including
   the order of effects and the partial state mutations on
   failure. Verified against the C++ source (read 2026-12-02):
   - The loop advances pc (cur+1) and increments the step count
     BEFORE the instruction executes, so a failing instruction
     leaves pc = cur+1 and counts as a step.
   - A pc that runs off the end of the code is FBadJump
     ("pc ran off the end of code"); FNotHalted is in the enum
     but the C++ run() never produces it.
   - CALL overflow is FCallUnderflow (the C++'s own label), and
     the return address pushed is the already-advanced pc (cur+1).
   - ADD/SUB/MUL pop b then a; a failed checked op leaves both
     popped; a second pop that underflows leaves the first pop
     applied. DIV/MOD distinguish DivByZero (b = 0) from
     ArithOverflow (INT64_MIN / -1) after both pops.
   - ALOAD/ASTORE pop idx then base (ASTORE pops v, idx, base);
     bounds are idx in [0, len) AND idx < 4096 - base - 1
     (the FRACTURE fix against forged length cells). ALEN does
     NOT check the length cell's sanity.
   - LOD/STO check the address BEFORE popping/pushing.
   - HALT is recorded as st_fail = Some FNone (no failure).
   - The step limit is enforced by the fuel bound of [run]:
     fuel 0 returns the state unchanged, and [outcome_of] maps
     a still-running state to OStepLimit. This makes [run_add]
     (fuel splitting) hold, which the compiler proof needs.
*)

From Coq Require Import ZArith List Bool Lia.
Require Import Phase11B.MachineState Phase11B.Int64Semantics.
Import ListNotations.
Open Scope Z_scope.

Definition prog := list instr.

(* --- state setters --- *)

Definition set_pc (pc : nat) (st : state) : state :=
  mkState pc (st_stack st) (st_calls st) (st_mem st)
          (st_out st) (st_steps st) (st_fail st).

Definition set_stack (stk : list Z) (st : state) : state :=
  mkState (st_pc st) stk (st_calls st) (st_mem st)
          (st_out st) (st_steps st) (st_fail st).

Definition set_calls (cs : list nat) (st : state) : state :=
  mkState (st_pc st) (st_stack st) cs (st_mem st)
          (st_out st) (st_steps st) (st_fail st).

Definition set_mem (mem : nat -> Z) (st : state) : state :=
  mkState (st_pc st) (st_stack st) (st_calls st) mem
          (st_out st) (st_steps st) (st_fail st).

Definition set_out (out : list Z) (st : state) : state :=
  mkState (st_pc st) (st_stack st) (st_calls st) (st_mem st)
          out (st_steps st) (st_fail st).

Definition tick (st : state) : state :=
  mkState (st_pc st) (st_stack st) (st_calls st) (st_mem st)
          (st_out st) (st_steps st + 1) (st_fail st).

(* --- stack and memory helpers --- *)

Definition pop1 (stk : list Z) : option (Z * list Z) :=
  match stk with
  | v :: rest => Some (v, rest)
  | [] => None
  end.

Definition push1 (v : Z) (stk : list Z) : option (list Z) :=
  if (length stk <? stack_max)%nat then Some (v :: stk) else None.

Definition mem_update (mem : nat -> Z) (a : nat) (v : Z) : nat -> Z :=
  fun n => if Nat.eq_dec n a then v else mem n.

Definition valid_target (p : prog) (t : Z) : bool :=
  (0 <=? t) && (t <? Z.of_nat (length p)).

Definition jump_to (p : prog) (t : Z) (st : state) : state :=
  if valid_target p t then set_pc (Z.to_nat t) st
  else with_fail FBadJump st.

(* --- operation helpers (exact C++ pop order) --- *)

(* Binary op: pop b, pop a, compute, push. A failed second pop
   leaves the first pop applied; a failed computation leaves
   both pops applied. *)
Definition binop_exec (f : Z -> Z -> option Z) (fl : fail) (st : state) : state :=
  match pop1 (st_stack st) with
  | None => with_fail FStackUnderflow st
  | Some (b, stk1) =>
      match pop1 stk1 with
      | None => with_fail FStackUnderflow (set_stack stk1 st)
      | Some (a, stk2) =>
          match f a b with
          | Some v =>
              match push1 v stk2 with
              | Some stk3 => set_stack stk3 st
              | None => with_fail FStackOverflow (set_stack stk2 st)
              end
          | None => with_fail fl (set_stack stk2 st)
          end
      end
  end.

(* DIV/MOD: DivByZero when b = 0, ArithOverflow for INT64_MIN/-1. *)
Definition divop (f : Z -> Z -> option Z) (st : state) : state :=
  match pop1 (st_stack st) with
  | None => with_fail FStackUnderflow st
  | Some (b, stk1) =>
      match pop1 stk1 with
      | None => with_fail FStackUnderflow (set_stack stk1 st)
      | Some (a, stk2) =>
          match f a b with
          | Some v =>
              match push1 v stk2 with
              | Some stk3 => set_stack stk3 st
              | None => with_fail FStackOverflow (set_stack stk2 st)
              end
          | None =>
              if (b =? 0)%Z then with_fail FDivByZero (set_stack stk2 st)
              else with_fail FArithOverflow (set_stack stk2 st)
          end
      end
  end.

(* Comparison: pop b, pop a, push 1/0. *)
Definition cmpop (c : Z -> Z -> bool) (st : state) : state :=
  match pop1 (st_stack st) with
  | None => with_fail FStackUnderflow st
  | Some (b, stk1) =>
      match pop1 stk1 with
      | None => with_fail FStackUnderflow (set_stack stk1 st)
      | Some (a, stk2) =>
          match push1 (if c a b then 1 else 0) stk2 with
          | Some stk3 => set_stack stk3 st
          | None => with_fail FStackOverflow (set_stack stk2 st)
          end
      end
  end.

(* Unary op: pop a, compute, push. *)
Definition unop (f : Z -> option Z) (fl : fail) (st : state) : state :=
  match pop1 (st_stack st) with
  | None => with_fail FStackUnderflow st
  | Some (a, stk1) =>
      match f a with
      | Some v =>
          match push1 v stk1 with
          | Some stk2 => set_stack stk2 st
          | None => with_fail FStackOverflow (set_stack stk1 st)
          end
      | None => with_fail fl (set_stack stk1 st)
      end
  end.

(* --- single-instruction execution --- *)
(* [st] has already been ticked and pc-advanced by [step]
   (mirroring ++pc / ++steps_ before the switch in C++). *)

Definition exec (p : prog) (i : instr) (st : state) : state :=
  match i with
  | LIT n =>
      match push1 n (st_stack st) with
      | Some stk' => set_stack stk' st
      | None => with_fail FStackOverflow st
      end
  | LOD a =>
      if (0 <=? a) && (a <? 4096) then
        match push1 (st_mem st (Z.to_nat a)) (st_stack st) with
        | Some stk' => set_stack stk' st
        | None => with_fail FStackOverflow st
        end
      else with_fail FBadAddress st
  | STO a =>
      if (0 <=? a) && (a <? 4096) then
        match pop1 (st_stack st) with
        | None => with_fail FStackUnderflow st
        | Some (v, stk') =>
            set_mem (mem_update (st_mem st) (Z.to_nat a) v) (set_stack stk' st)
        end
      else with_fail FBadAddress st
  | ADD => binop_exec checked_add FArithOverflow st
  | SUB => binop_exec checked_sub FArithOverflow st
  | MUL => binop_exec checked_mul FArithOverflow st
  | DIV => divop checked_div st
  | MOD => divop checked_mod st
  | NEG => unop checked_neg FArithOverflow st
  | EQ => cmpop Z.eqb st
  | NE => cmpop (fun a b => negb (Z.eqb a b)) st
  | LT => cmpop Z.ltb st
  | LE => cmpop Z.leb st
  | GT => cmpop (fun a b => Z.ltb b a) st
  | GE => cmpop (fun a b => Z.leb b a) st
  | JMP t => jump_to p t st
  | JZ t =>
      match pop1 (st_stack st) with
      | None => with_fail FStackUnderflow st
      | Some (v, stk') =>
          if (v =? 0)%Z then jump_to p t (set_stack stk' st)
          else set_stack stk' st
      end
  | CALL t =>
      if valid_target p t then
        if (length (st_calls st) <? call_max)%nat then
          set_pc (Z.to_nat t) (set_calls (st_pc st :: st_calls st) st)
        else with_fail FCallUnderflow st
      else with_fail FBadJump st
  | RET =>
      match st_calls st with
      | [] => with_fail FCallUnderflow st
      | ret :: cs' => set_pc ret (set_calls cs' st)
      end
  | HALT => with_fail FNone st
  | PRINT =>
      match pop1 (st_stack st) with
      | None => with_fail FStackUnderflow st
      | Some (v, stk') => set_out (st_out st ++ [v]) (set_stack stk' st)
      end
  | DUP =>
      match st_stack st with
      | [] => with_fail FStackUnderflow st
      | v :: _ =>
          match push1 v (st_stack st) with
          | Some stk' => set_stack stk' st
          | None => with_fail FStackOverflow st
          end
      end
  | DROP =>
      match pop1 (st_stack st) with
      | None => with_fail FStackUnderflow st
      | Some (_, stk') => set_stack stk' st
      end
  | SWAP =>
      match pop1 (st_stack st) with
      | None => with_fail FStackUnderflow st
      | Some (b, stk1) =>
          match pop1 stk1 with
          | None => with_fail FStackUnderflow (set_stack stk1 st)
          | Some (a, stk2) => set_stack (a :: b :: stk2) st
          end
      end
  | ALOAD =>
      match pop1 (st_stack st) with
      | None => with_fail FStackUnderflow st
      | Some (idx, stk1) =>
          match pop1 stk1 with
          | None => with_fail FStackUnderflow (set_stack stk1 st)
          | Some (base, stk2) =>
              if (0 <=? base) && (base <? 4096) then
                let len := st_mem st (Z.to_nat base) in
                if (0 <=? idx) && (idx <? len) && (idx <? 4096 - base - 1) then
                  match push1 (st_mem st (Z.to_nat (base + 1 + idx))) stk2 with
                  | Some stk3 => set_stack stk3 st
                  | None => with_fail FStackOverflow (set_stack stk2 st)
                  end
                else with_fail FBadAddress (set_stack stk2 st)
              else with_fail FBadAddress (set_stack stk2 st)
          end
      end
  | ASTORE =>
      match pop1 (st_stack st) with
      | None => with_fail FStackUnderflow st
      | Some (v, stk1) =>
          match pop1 stk1 with
          | None => with_fail FStackUnderflow (set_stack stk1 st)
          | Some (idx, stk2) =>
              match pop1 stk2 with
              | None => with_fail FStackUnderflow (set_stack stk2 st)
              | Some (base, stk3) =>
                  if (0 <=? base) && (base <? 4096) then
                    let len := st_mem st (Z.to_nat base) in
                    if (0 <=? idx) && (idx <? len) && (idx <? 4096 - base - 1) then
                      set_mem (mem_update (st_mem st) (Z.to_nat (base + 1 + idx)) v)
                              (set_stack stk3 st)
                    else with_fail FBadAddress (set_stack stk3 st)
                  else with_fail FBadAddress (set_stack stk3 st)
              end
          end
      end
  | ALEN =>
      match pop1 (st_stack st) with
      | None => with_fail FStackUnderflow st
      | Some (base, stk') =>
          if (0 <=? base) && (base <? 4096) then
            match push1 (st_mem st (Z.to_nat base)) stk' with
            | Some stk'' => set_stack stk'' st
            | None => with_fail FStackOverflow (set_stack stk' st)
            end
          else with_fail FBadAddress (set_stack stk' st)
      end
  end.

(* --- single step --- *)
(* Already stopped: unchanged. pc off the end: FBadJump (the C++
   returns BadJump for "pc ran off the end of code"). Otherwise
   tick + advance pc, then execute. *)

Definition step (p : prog) (st : state) : state :=
  match st_fail st with
  | Some _ => st
  | None =>
      match nth_error p (st_pc st) with
      | None => with_fail FBadJump st
      | Some i => exec p i (tick (advance 1 st))
      end
  end.

(* --- fuel-bounded run --- *)
(* Fuel 0 returns the state unchanged (the step limit is read off
   the final state by [outcome_of], not written into it). *)

Fixpoint run (fuel : nat) (p : prog) (st : state) : state :=
  match fuel with
  | O => st
  | S fuel' =>
      match st_fail st with
      | Some _ => st
      | None => run fuel' p (step p st)
      end
  end.

Definition run_default (p : prog) (st : state) : state :=
  run default_max_steps p st.

(* --- outcomes --- *)

Inductive outcome : Type :=
  | OHalted
  | OFailed : fail -> outcome
  | OStepLimit.

Definition outcome_of (st : state) : outcome :=
  match st_fail st with
  | Some FNone => OHalted
  | Some f => OFailed f
  | None => OStepLimit
  end.

(* --- run lemmas --- *)

Lemma run_S : forall fuel p st,
  run (S fuel) p st =
  match st_fail st with
  | Some _ => st
  | None => run fuel p (step p st)
  end.
Proof. intros. reflexivity. Qed.

Lemma run_stopped : forall fuel p st,
  st_fail st <> None -> run fuel p st = st.
Proof.
  intros fuel p st H. destruct fuel as [| fuel'].
  - reflexivity.
  - rewrite run_S. destruct (st_fail st) as [f |] eqn:E.
    + reflexivity.
    + contradiction.
Qed.

Lemma run_add : forall fuel1 fuel2 p st,
  run (fuel1 + fuel2) p st = run fuel2 p (run fuel1 p st).
Proof.
  induction fuel1 as [| n IH]; intros fuel2 p st.
  - reflexivity.
  - rewrite Nat.add_succ_l. rewrite !run_S.
    destruct (st_fail st) as [f |] eqn:E.
    + rewrite run_stopped by (rewrite E; discriminate).
      reflexivity.
    + rewrite IH. reflexivity.
Qed.
