(* Port of crates/quantabeta-core/src/worm.rs
   Layer 6: Bifrost WORM factor registry. SHA-256 chain.
   Coq has no wall clock, so the UNIX timestamp is an argument. *)
(* SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
   Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust. *)

From Coq Require Import ZArith List String Bool.
From QuantaBeta Require Import QBStr Sha256.
Import ListNotations.
Open Scope string_scope.
Open Scope list_scope.

Record FactorArtifact := {
  factor_id : string; arithmetic_invariant : string; proof_hash : string; code_hash : string;
  sharpe_low : string; sharpe_high : string; pnl : string; entropy_signature : string;
  operator : string; timestamp : Z; previous_seal : option string; seal : string }.

Definition seal_content (a : FactorArtifact) (prev : string) : string :=
  join "|" [factor_id a; arithmetic_invariant a; proof_hash a; code_hash a; pnl a;
            entropy_signature a; operator a; z_str (timestamp a); prev].

Definition with_link (a : FactorArtifact) (prev : option string) (s : string) : FactorArtifact :=
  {| factor_id := factor_id a; arithmetic_invariant := arithmetic_invariant a; proof_hash := proof_hash a;
     code_hash := code_hash a; sharpe_low := sharpe_low a; sharpe_high := sharpe_high a; pnl := pnl a;
     entropy_signature := entropy_signature a; operator := operator a; timestamp := timestamp a;
     previous_seal := prev; seal := s |}.

(* FactorArtifact::new with the timestamp supplied *)
Definition new_artifact (ts : Z) (fid inv ph ch sl sh p es op : string) (prev : option string) : FactorArtifact :=
  let a0 := {| factor_id := fid; arithmetic_invariant := inv; proof_hash := ph; code_hash := ch;
               sharpe_low := sl; sharpe_high := sh; pnl := p; entropy_signature := es; operator := op;
               timestamp := ts; previous_seal := prev; seal := "" |} in
  with_link a0 prev (sha256_hex (seal_content a0 (match prev with Some s => s | None => "GENESIS" end))).

(* Append-only WORM ledger, oldest first *)
Definition FactorLedger := list FactorArtifact.

Definition link (last : option FactorArtifact) (a : FactorArtifact) : FactorArtifact :=
  match last with
  | None => a
  | Some l => with_link a (Some (seal l)) (sha256_hex (seal_content a (seal l)))
  end.

Definition append (l : FactorLedger) (a : FactorArtifact) : FactorLedger :=
  l ++ [link (last (map Some l) None) a].

Definition linked (prev cur : FactorArtifact) : bool :=
  match previous_seal cur with Some s => String.eqb s (seal prev) | None => false end.

Fixpoint verify_chain (l : FactorLedger) : bool :=
  match l with
  | x :: (y :: _) as rest => linked x y && verify_chain rest
  | _ => true
  end.

Lemma verify_chain_cons2 : forall y z rest,
  verify_chain (y :: z :: rest) = linked y z && verify_chain (z :: rest).
Proof. reflexivity. Qed.

Lemma verify_chain_snoc : forall l x b,
  verify_chain ((l ++ [x]) ++ [b]) = verify_chain (l ++ [x]) && linked x b.
Proof.
  induction l as [| y l IH]; intros x b.
  - simpl. rewrite andb_true_r. reflexivity.
  - destruct l as [| z l].
    + simpl. destruct (linked y x), (linked x b); reflexivity.
    + change (((y :: z :: l) ++ [x]) ++ [b]) with (y :: z :: ((l ++ [x]) ++ [b])).
      change ((y :: z :: l) ++ [x]) with (y :: z :: (l ++ [x])).
      rewrite !verify_chain_cons2.
      specialize (IH x b).
      change (((z :: l) ++ [x]) ++ [b]) with (z :: ((l ++ [x]) ++ [b])) in IH.
      change ((z :: l) ++ [x]) with (z :: (l ++ [x])) in IH.
      rewrite IH. apply andb_assoc.
Qed.

Lemma last_map_some_snoc : forall (l : list FactorArtifact) x,
  last (map Some (l ++ [x])) None = Some x.
Proof.
  intros l x. rewrite map_app. simpl. apply last_last.
Qed.

Lemma link_linked : forall x a, linked x (link (Some x) a) = true.
Proof. intros x a. unfold linked, link, with_link. simpl. apply String.eqb_refl. Qed.

(* Appending always keeps the chain valid. *)
Theorem append_preserves_chain : forall l a,
  verify_chain l = true -> verify_chain (append l a) = true.
Proof.
  intros l a H. unfold append.
  destruct l as [| y l] using rev_ind.
  - reflexivity.
  - rewrite last_map_some_snoc. rewrite verify_chain_snoc, H, link_linked. reflexivity.
Qed.

(* Any ledger built by appends from the empty ledger verifies. *)
Theorem appended_ledger_verifies : forall arts,
  verify_chain (fold_left append arts []) = true.
Proof.
  intros arts. assert (G : forall l, verify_chain l = true -> verify_chain (fold_left append arts l) = true).
  { induction arts as [| a arts IH]; intros l Hl; simpl; [exact Hl | apply IH, append_preserves_chain, Hl]. }
  apply G. reflexivity.
Qed.
