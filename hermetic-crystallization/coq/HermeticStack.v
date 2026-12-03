(* Hermetic Crystallization — stack machine safety.
   Status: UNCHECKED (coqc unavailable on this machine).
   No Admitted. No axioms. The step function is total and explicit:
   underflow is a value (None), never a crash. Determinism holds by
   construction: step is a function, so equal inputs give equal outputs. *)

Require Import Arith List Lia.
Import ListNotations.

Inductive instr : Type :=
  | Push : nat -> instr
  | Add : instr
  | Halt : instr.

Definition stack : Type := list nat.

Definition step (s : stack) (i : instr) : option stack :=
  match i with
  | Push n => Some (n :: s)
  | Add =>
      match s with
      | b :: a :: rest => Some ((a + b) :: rest)
      | _ => None
      end
  | Halt => Some s
  end.

Theorem step_push : forall s n, step s (Push n) = Some (n :: s).
Proof. intros s n. reflexivity. Qed.

Theorem step_add : forall a b s,
  step (b :: a :: s) Add = Some ((a + b) :: s).
Proof. intros a b s. reflexivity. Qed.

Theorem step_add_underflow_empty : step [] Add = None.
Proof. reflexivity. Qed.

Theorem step_add_underflow_single : forall a, step [a] Add = None.
Proof. intros a. reflexivity. Qed.

Theorem step_halt : forall s, step s Halt = Some s.
Proof. intros s. reflexivity. Qed.

Theorem step_deterministic : forall s i s1 s2,
  step s i = Some s1 -> step s i = Some s2 -> s1 = s2.
Proof.
  intros s i s1 s2 H1 H2. rewrite H1 in H2. inversion H2. reflexivity.
Qed.

Theorem push_size : forall (s : stack) (n : nat), length (n :: s) = S (length s).
Proof. intros s n. reflexivity. Qed.

Theorem add_preserves_tail : forall a b s s',
  step (b :: a :: s) Add = Some s' -> exists v, s' = v :: s.
Proof.
  intros a b s s' H. simpl in H. inversion H. exists (a + b). reflexivity.
Qed.

(* Theorems in this file: 8. Verified by kernel: 0 (UNCHECKED). *)
