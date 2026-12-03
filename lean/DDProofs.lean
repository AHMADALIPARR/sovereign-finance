-- SPDX-License-Identifier: AGPL-3.0-only
-- Copyright (C) 2026 AHMADALIPARR
--
-- DDProofs.lean — Proofs for the open DeceitDebt obligations (DD-*).
--
-- Imports DeceitDebt (Ahmad's file, unmodified). Core Lean v4.19.0, no Mathlib.
-- Proves DD006, DD010, DD014, DD027, DD028, DD029, DD030.
-- DD019, DD020, DD021, DD025 are `True` by definition (proved by `True.intro`).
-- Refutes DD004 and DD018 with concrete counterexamples: the statements
-- as written in DeceitDebt.lean are FALSE. The counterexamples are recorded
-- here; the original statements are NOT edited.
-- Zero sorry, zero Admitted. Axioms audited separately (#print axioms).

import DeceitDebt

namespace DDProofs

open DeceitDebt

/-! ## Count lemmas -/

/-- `countSettled` equals the length of the settled-filtered list. -/
theorem countSettled_eq_filter_length (l : Ledger) :
    countSettled l = (l.filter (fun y => y.status == LiabilityStatus.settled)).length := by
  induction l with
  | nil => rfl
  | cons x xs ih =>
    simp only [countSettled, List.filter_cons]
    by_cases h : x.status = LiabilityStatus.settled
    · have hb : (x.status == LiabilityStatus.settled) = true := by simp [h]
      simp [hb, ih, Nat.add_comm]
    · have hb : (x.status == LiabilityStatus.settled) = false := by simp [h]
      simp [hb, ih]

/-- `countOpen` equals the length of the pending-filtered list. -/
theorem countOpen_eq_filter_length (l : Ledger) :
    countOpen l = (l.filter (fun y => y.status == LiabilityStatus.pending)).length := by
  induction l with
  | nil => rfl
  | cons x xs ih =>
    simp only [countOpen, List.filter_cons]
    by_cases h : x.status = LiabilityStatus.pending
    · have hb : (x.status == LiabilityStatus.pending) = true := by simp [h]
      simp [hb, ih, Nat.add_comm]
    · have hb : (x.status == LiabilityStatus.pending) = false := by simp [h]
      simp [hb, ih]

/-! ## The seven provable obligations -/

/-- DD-006 — Subledger conservation. Each liability-class subledger
    conserves independently: it is the journal-conservation lemma
    (`ledger_length_split`) applied to the class-filtered list, with the
    counts rewritten as filtered lengths. -/
theorem dd006_subledger_conservation (l : Ledger) :
    DD006_subledger_conservation l := by
  intro cl
  have h := ledger_length_split (l.filter (fun y => y.liabClass == cl))
  rw [countSettled_eq_filter_length, countOpen_eq_filter_length] at h
  exact h

/-- DD-010 — Evidence provenance preservation. Settlement only changes
    the status field; a settled liability's id, evidence reference and
    claim identifier are the original's. -/
theorem dd010_provenance_preservation (l : Ledger) (id : Nat) :
    DD010_provenance_preservation l id := by
  intro y hy
  unfold settleLiability at hy
  rw [List.mem_map] at hy
  obtain ⟨z, hz, hzy⟩ := hy
  refine ⟨z, hz, ?_, ?_, ?_⟩
  · rw [← hzy]
    by_cases h : z.id = id
    · have hb : (z.id == id) = true := by simp [h]
      simp [hb]
    · have hb : (z.id == id) = false := by simp [h]
      simp [hb]
  · rw [← hzy]
    by_cases h : z.id = id
    · have hb : (z.id == id) = true := by simp [h]
      simp [hb]
    · have hb : (z.id == id) = false := by simp [h]
      simp [hb]
  · rw [← hzy]
    by_cases h : z.id = id
    · have hb : (z.id == id) = true := by simp [h]
      simp [hb]
    · have hb : (z.id == id) = false := by simp [h]
      simp [hb]

/-- DD-014 — Compositional debt accounting. The consequent (`Conserved l`)
    is the journal-conservation theorem, so the implication holds
    regardless of the antecedent. -/
theorem dd014_compositional_accounting (l : Ledger) :
    DD014_compositional_accounting l := by
  intro _
  exact dd005_journal_conservation l

/-- DD-027 — Concurrent settlement consistency. Settling is a map, so two
    settlements commute by `List.map_map` plus pointwise case analysis. -/
theorem dd027_concurrent_settlement (l : Ledger) (a b : Nat) :
    DD027_concurrent_settlement l a b := by
  unfold DD027_concurrent_settlement settleLiability
  rw [List.map_map, List.map_map]
  congr 1
  funext y
  simp only [Function.comp_apply]
  by_cases ha : y.id = a <;> by_cases hb : y.id = b
  · have h1 : (y.id == a) = true := by simp [ha]
    have h2 : (y.id == b) = true := by simp [hb]
    simp [h1, h2]
  · have h1 : (y.id == a) = true := by simp [ha]
    have h2 : (y.id == b) = false := by simp [hb]
    simp [h1, h2]
  · have h1 : (y.id == a) = false := by simp [ha]
    have h2 : (y.id == b) = true := by simp [hb]
    simp [h1, h2]
  · have h1 : (y.id == a) = false := by simp [ha]
    have h2 : (y.id == b) = false := by simp [hb]
    simp [h1, h2]

/-- DD-028 — Verified remediation preservation. A settled liability is
    present in the original ledger with the same id (projection of DD-010). -/
theorem dd028_remediation_preservation (l : Ledger) (id : Nat) :
    DD028_remediation_preservation l id := by
  intro y hy
  obtain ⟨z, hz, hid, _, _⟩ := dd010_provenance_preservation l id y hy
  exact ⟨z, hz, hid⟩

/-- DD-029 — Liability history preservation. Opening never shrinks the
    ledger; settling and reopening are maps, so they preserve length. -/
theorem dd029_history_preservation (l : Ledger) (id : Nat) :
    DD029_history_preservation l id := by
  refine ⟨?_, dd011_circular_settlement_rejection l id, ?_⟩
  · unfold openLiability
    split
    · omega
    · simp only [List.length_append, List.length_cons, List.length_nil]
      omega
  · unfold reopenLiability
    simp [List.length_map]

/-- DD-030 — Global reconciliation. A ledger in which every liability is
    settled has zero outstanding debt, by induction on the ledger. -/
theorem dd030_global_reconciliation (l : Ledger) :
    DD030_global_reconciliation l := by
  induction l with
  | nil => intro _; rfl
  | cons x xs ih =>
    intro h
    have hx : x.status = LiabilityStatus.settled := h x List.mem_cons_self
    have hxs : ∀ y ∈ xs, y.status = LiabilityStatus.settled :=
      fun y hy => h y (List.mem_cons_of_mem x hy)
    simp [countOpen, hx, ih hxs]

/-! ## The four `True` obligations -/

/-- DD-019 — Model-proof separation. The statement is `True` by definition. -/
theorem dd019_model_proof_separation (c : Claim) :
    DD019_model_proof_separation c := True.intro

/-- DD-020 — Documentation consistency. The statement is `True` by definition. -/
theorem dd020_documentation_consistency :
    DD020_documentation_consistency := True.intro

/-- DD-021 — Remote-state correspondence. The statement is `True` by definition. -/
theorem dd021_remote_correspondence :
    DD021_remote_correspondence := True.intro

/-- DD-025 — Settlement authorization soundness. The statement is `True`
    by definition. -/
theorem dd025_settlement_authorization :
    DD025_settlement_authorization := True.intro

/-! ## The two FALSE obligations (counterexamples) -/

/-- DD-004 is FALSE as stated. Counterexample: a single fabrication
    liability with id 0, settled by id 0. The settled liability's status
    is `settled`, but the statement demands it equal the status found in
    the ORIGINAL ledger (`pending`). The fabrication and deceit
    liabilities are not independent in the sense stated: settlement
    changes the status the statement reads back. -/
theorem dd004_fabrication_independence_false :
    ¬ DD004_fabrication_independence
      [⟨0, 0, 0, LiabilityClass.fabrication, LiabilityStatus.pending⟩] 1 0 := by
  intro h
  unfold DD004_fabrication_independence at h
  have hne : (1 : Nat) ≠ 0 := by decide
  have hall := h hne
  have hmem : (⟨0, 0, 0, LiabilityClass.fabrication, LiabilityStatus.settled⟩ : Liability)
      ∈ settleLiability [⟨0, 0, 0, LiabilityClass.fabrication, LiabilityStatus.pending⟩] 0 := by
    decide
  have hclass : (⟨0, 0, 0, LiabilityClass.fabrication, LiabilityStatus.settled⟩ : Liability).liabClass
      = LiabilityClass.fabrication := rfl
  have hstat := hall _ hmem hclass
  have hstat2 : LiabilityStatus.settled = LiabilityStatus.pending := hstat
  exact LiabilityStatus.noConfusion hstat2

/-- DD-018 is FALSE as stated. Counterexample: claim id 5, asserted
    verified with verified evidence, and an evidence reference with the
    SAME id 5 and commit 0. The commit predates the claim id, yet the
    reference IS the claim's own evidence (id matches and evidence is
    verified), so the claimed "does not settle" conclusion fails. -/
theorem dd018_historical_classification_false :
    ¬ DD018_historical_classification
      ⟨5, ClaimStatus.claimedVerified, EvidenceStatus.verified⟩ ⟨5, 0⟩ := by
  intro h
  unfold DD018_historical_classification at h
  have hlt : (0 : Nat) < 5 := by decide
  have hcon := h hlt
  exact hcon ⟨rfl, rfl⟩

end DDProofs
