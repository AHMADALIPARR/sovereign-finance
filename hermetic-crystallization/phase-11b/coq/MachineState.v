(* Phase 11.B — Coq: machine state and the int64 model. *)
(* SPDX-License-Identifier: AGPL-3.0-only *)
(*
   The P-machine state over Z with EXPLICIT int64 bounds. Bounded
   arithmetic is never silently replaced with unbounded integers:
   every arithmetic operation is a checked operation returning
   [option Z] (None = the exact result leaves int64 range, or the
   operation is undefined). This extends the natural-number stack
   model of hermetic-crystallization/coq/HermeticStack.v (Push/Add/
   Halt over [list nat]), which is insufficient to establish
   correctness of the signed-int64 production implementation.
   Failure classes and the 29-op instruction set are exactly those
   of hermetic-crystallization/src/pmachine.hpp. Division and
   remainder are TRUNCATING (Z.quot / Z.rem), matching C++: the
   remainder takes the sign of the dividend. Z.div / Z.modulo are
   Euclidean and are NOT used for the machine semantics.
*)

From Coq Require Import ZArith List Bool Lia.
Import ListNotations.
Open Scope Z_scope.

Definition int64_min : Z := -9223372036854775808.
Definition int64_max : Z := 9223372036854775807.

Definition in_int64 (z : Z) : Prop := int64_min <= z <= int64_max.
Definition in_int64_b (z : Z) : bool :=
  (int64_min <=? z) && (z <=? int64_max).

Lemma in_int64_b_correct : forall z,
  in_int64_b z = true <-> in_int64 z.
Proof.
  intros z. unfold in_int64_b, in_int64.
  rewrite andb_true_iff, !Z.leb_le. reflexivity.
Qed.

Lemma in_int64_b_false : forall z,
  in_int64_b z = false <-> ~ in_int64 z.
Proof.
  intros z. unfold in_int64_b, in_int64.
  rewrite andb_false_iff, !Z.leb_nle.
  split.
  - intros [H | H] [H1 H2]; lia.
  - intros H. destruct (Z_le_gt_dec int64_min z) as [H1 | H1].
    + right. destruct (Z_le_gt_dec z int64_max) as [H2 | H2]; lia.
    + left. lia.
Qed.

(* Failure classes: exactly the Fail enum of pmachine.hpp. *)
Inductive fail : Type :=
  | FNone
  | FStackUnderflow
  | FStackOverflow
  | FDivByZero
  | FBadAddress
  | FBadJump
  | FCallUnderflow
  | FStepLimit
  | FNotHalted
  | FArithOverflow.

(* The full 29-op instruction set of pmachine.hpp. *)
Inductive instr : Type :=
  | LIT : Z -> instr
  | LOD : Z -> instr
  | STO : Z -> instr
  | ADD : instr
  | SUB : instr
  | MUL : instr
  | DIV : instr
  | MOD : instr
  | NEG : instr
  | EQ : instr
  | NE : instr
  | LT : instr
  | LE : instr
  | GT : instr
  | GE : instr
  | JMP : Z -> instr
  | JZ : Z -> instr
  | CALL : Z -> instr
  | RET : instr
  | HALT : instr
  | PRINT : instr
  | DUP : instr
  | DROP : instr
  | SWAP : instr
  | ALOAD : instr
  | ASTORE : instr
  | ALEN : instr.

Definition mem_size : nat := 4096.
Definition stack_max : nat := 1024.
Definition call_max : nat := 256.
Definition default_max_steps : nat := 100000.

(* Machine state. Memory is a total function (default 0); the stack
   is a list with the top at the head; the call stack holds return
   program counters; [st_fail] is None while the machine runs. *)
Record state : Type := mkState {
  st_pc : nat;
  st_stack : list Z;
  st_calls : list nat;
  st_mem : nat -> Z;
  st_out : list Z;
  st_steps : nat;
  st_fail : option fail
}.

Definition init_state : state :=
  mkState 0 [] [] (fun _ => 0) [] 0 None.

Definition push (v : Z) (st : state) : state :=
  mkState (st_pc st) (v :: st_stack st) (st_calls st)
          (st_mem st) (st_out st) (st_steps st) (st_fail st).

Definition advance (n : nat) (st : state) : state :=
  mkState (st_pc st + n) (st_stack st) (st_calls st)
          (st_mem st) (st_out st) (st_steps st) (st_fail st).

Definition with_fail (f : fail) (st : state) : state :=
  mkState (st_pc st) (st_stack st) (st_calls st)
          (st_mem st) (st_out st) (st_steps st) (Some f).

Lemma advance_add : forall n m st,
  advance n (advance m st) = advance (n + m) st.
Proof.
  intros n m st. destruct st. unfold advance. simpl.
  f_equal. lia.
Qed.

Lemma push_advance : forall v n st,
  push v (advance n st) = advance n (push v st).
Proof.
  intros v n st. destruct st. unfold push, advance. simpl.
  reflexivity.
Qed.

Lemma advance_0 : forall st, advance 0 st = st.
Proof. intros st. destruct st. unfold advance. simpl. f_equal. lia. Qed.

(* Checked arithmetic: the exact result, or None when it leaves
   int64 range or the operation is undefined. *)
Definition checked_add (a b : Z) : option Z :=
  if in_int64_b (a + b) then Some (a + b) else None.
Definition checked_sub (a b : Z) : option Z :=
  if in_int64_b (a - b) then Some (a - b) else None.
Definition checked_mul (a b : Z) : option Z :=
  if in_int64_b (a * b) then Some (a * b) else None.
Definition checked_neg (a : Z) : option Z :=
  if in_int64_b (- a) then Some (- a) else None.
Definition checked_div (a b : Z) : option Z :=
  if (b =? 0)%Z then None
  else if ((a =? int64_min) && (b =? -1))%Z then None
  else Some (Z.quot a b).
Definition checked_mod (a b : Z) : option Z :=
  if (b =? 0)%Z then None
  else if ((a =? int64_min) && (b =? -1))%Z then None
  else Some (Z.rem a b).
