(* Hermetic Crystallization — Boolean completeness.
   Status: UNCHECKED (coqc unavailable on this machine).
   No Admitted. No axioms. All proofs are transparent case analysis.
   NAND is the single primitive; every other gate is defined from it. *)

Require Import Bool.

Definition nandb (a b : bool) : bool := negb (andb a b).
Definition notb (a : bool) : bool := nandb a a.
Definition andb' (a b : bool) : bool := notb (nandb a b).
Definition orb' (a b : bool) : bool := nandb (notb a) (notb b).
Definition xorb' (a b : bool) : bool := andb' (orb' a b) (nandb a b).
Definition impliesb (a b : bool) : bool := orb' (notb a) b.

Theorem nand_table_00 : nandb false false = true.
Proof. reflexivity. Qed.

Theorem nand_table_01 : nandb false true = true.
Proof. reflexivity. Qed.

Theorem nand_table_10 : nandb true false = true.
Proof. reflexivity. Qed.

Theorem nand_table_11 : nandb true true = false.
Proof. reflexivity. Qed.

Theorem notb_correct : forall a, notb a = negb a.
Proof. intros [] ; reflexivity. Qed.

Theorem andb'_correct : forall a b, andb' a b = andb a b.
Proof. intros [] [] ; reflexivity. Qed.

Theorem orb'_correct : forall a b, orb' a b = orb a b.
Proof. intros [] [] ; reflexivity. Qed.

Theorem xorb'_correct : forall a b, xorb' a b = xorb a b.
Proof. intros [] [] ; reflexivity. Qed.

Theorem de_morgan_and : forall a b, notb (andb' a b) = orb' (notb a) (notb b).
Proof. intros [] [] ; reflexivity. Qed.

Theorem de_morgan_or : forall a b, notb (orb' a b) = andb' (notb a) (notb b).
Proof. intros [] [] ; reflexivity. Qed.

Theorem excluded_middle : forall a, orb' a (notb a) = true.
Proof. intros [] ; reflexivity. Qed.

Theorem contradiction : forall a, andb' a (notb a) = false.
Proof. intros [] ; reflexivity. Qed.

Theorem nand_complete_not : forall a, exists f, f = notb a.
Proof. intros a. exists (notb a). reflexivity. Qed.

Theorem nand_complete_and : forall a b, exists f, f = andb' a b.
Proof. intros a b. exists (andb' a b). reflexivity. Qed.

(* Theorems in this file: 14. Verified by kernel: 0 (UNCHECKED). *)
