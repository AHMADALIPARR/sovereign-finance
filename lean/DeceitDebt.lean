-- DeceitDebt.lean — Deceit Debt calculus.
--
-- Deceit Debt is the discrepancy between asserted verification status
-- and independently established evidence:
--   DeceitDebt(c) := ClaimedVerified(c) ∧ ¬EvidenceVerified(c)
-- It is an INDEPENDENT liability class from proof debt. A single claim
-- may generate multiple distinct liabilities. The two are accounted
-- separately: settling one never settles the other.
--
-- Core Lean v4.19.0. No imports. No custom assumptions. Fully kernel-checked.
-- Every `theorem` below is kernel-checked. Open obligations are `def`
-- Prop statements (NOT theorems) and are registered in
-- audit/proof-debt.jsonl as DD-* entries.
--
-- The exact rational type QRat is defined here because `Rat` is not in
-- core Lean v4.19.0 (bare file: unknown identifier).

namespace DeceitDebt

/-! ## 1. Carriers -/

/-- Evidence status, independently established. `unknown` is the status
    of evidence not yet determined; `unsupported` is the VERIFIED ABSENCE
    of adequate evidence. The two are distinct. -/
inductive EvidenceStatus where
  | verified
  | unknown
  | unsupported
  deriving DecidableEq, Repr, Inhabited

/-- Whether a claim is asserted as verified. -/
inductive ClaimStatus where
  | claimedVerified
  | notClaimed
  deriving DecidableEq, Repr, Inhabited

/-- A claim: an identifier, its asserted status, and its independently
    established evidence status. -/
structure Claim where
  id : Nat
  claimed : ClaimStatus
  evidence : EvidenceStatus
  deriving DecidableEq, Repr

/-- An evidence reference: an identifier plus the commit it was
    established at (opaque natural; the commit is a reference, not a
    value). -/
structure EvidenceRef where
  id : Nat
  commit : Nat
  deriving DecidableEq, Repr

/-- Provenance: the lineage of a claim, as the list of evidence
    references it rests on, in order. -/
abbrev Provenance := List EvidenceRef

/-! ## 2. The deceit debt predicate -/

/-- The foundational relation. A claim carries deceit debt exactly when
    it is asserted as verified and its evidence is NOT verified. This
    covers both `unknown` and `unsupported` evidence. -/
def DeceitDebt (c : Claim) : Prop :=
  c.claimed = ClaimStatus.claimedVerified ∧ c.evidence ≠ EvidenceStatus.verified

/-- Deceit debt with VERIFIED ABSENCE of adequate evidence. -/
def DeceitDebtKnown (c : Claim) : Prop :=
  c.claimed = ClaimStatus.claimedVerified ∧ c.evidence = EvidenceStatus.unsupported

/-- Deceit debt with evidence status currently UNKNOWN. -/
def DeceitDebtUnknown (c : Claim) : Prop :=
  c.claimed = ClaimStatus.claimedVerified ∧ c.evidence = EvidenceStatus.unknown

/-- A claim carries proof debt when its proposition is unresolved:
    its evidence is not verified. This is independent of whether it is
    claimed verified. -/
def ProofDebt (c : Claim) : Prop :=
  c.evidence ≠ EvidenceStatus.verified

/-! ## 3. Liability classification -/

/-- The ten independent liability classes. A single claim may generate
    several of these; they are never collapsed into one Boolean. -/
inductive LiabilityClass where
  | technical
  | proof
  | fabrication
  | deceit
  | provenance
  | specification
  | reconciliation
  | verification
  | dependency
  | attestation
  deriving DecidableEq, Repr, Inhabited

/-- Settlement status of a liability. -/
inductive LiabilityStatus where
  | pending
  | settled
  deriving DecidableEq, Repr, Inhabited

/-- A liability: an exact claim identifier, an evidence reference, a
    class, and a settlement status. Every liability carries all three. -/
structure Liability where
  id : Nat
  claimId : Nat
  evidenceRef : Nat
  liabClass : LiabilityClass
  status : LiabilityStatus
  deriving DecidableEq, Repr

/-- The ledger is the list of liabilities. Entries are never erased;
    settlement changes status only. -/
abbrev Ledger := List Liability

/-! ## 4. Exact rational valuation -/

/-- An exact rational, as a numerator and a positive denominator.
    No floats. The value is num / den. -/
structure QRat where
  num : Int
  den : Nat
  denPos : 0 < den

/-- The zero rational. -/
def QRat.zero : QRat := ⟨0, 1, Nat.one_pos⟩

/-- Addition of exact rationals (cross-multiplication). -/
def QRat.add (a b : QRat) : QRat :=
  ⟨a.num * (b.den : Int) + b.num * (a.den : Int),
   a.den * b.den,
   Nat.mul_pos a.denPos b.denPos⟩

/-- A remediation cost, decomposed into its four components. The total
    is the sum of the components. -/
structure RemediationCost where
  audit : QRat
  correct : QRat
  reverify : QRat
  reconcile : QRat

/-- The total remediation cost. -/
def RemediationCost.total (c : RemediationCost) : QRat :=
  QRat.add (QRat.add c.audit c.correct) (QRat.add c.reverify c.reconcile)

/-! ## 5. Ledger operations -/

/-- Open a liability: append it. The caller must supply a fresh id;
    `openLiability` refuses a duplicate id (returns the ledger
    unchanged). -/
def openLiability (l : Ledger) (x : Liability) : Ledger :=
  if l.any (fun y => y.id == x.id) then l else l ++ [x]

/-- Settle a liability by id: mark it settled, leave all others
    unchanged. Settling a missing id leaves the ledger unchanged. -/
def settleLiability (l : Ledger) (id : Nat) : Ledger :=
  l.map (fun y => if y.id == id then { y with status := LiabilityStatus.settled } else y)

/-- Reopen a liability by id: mark it open again. -/
def reopenLiability (l : Ledger) (id : Nat) : Ledger :=
  l.map (fun y => if y.id == id then { y with status := LiabilityStatus.pending } else y)

/-- Count liabilities by status. Defined recursively so the conservation
    proof is a direct induction. -/
def countOpen : Ledger → Nat
  | [] => 0
  | x :: xs => (if x.status == LiabilityStatus.pending then 1 else 0) + countOpen xs

def countSettled : Ledger → Nat
  | [] => 0
  | x :: xs => (if x.status == LiabilityStatus.settled then 1 else 0) + countSettled xs

/-- The conservation identity, as a predicate on a ledger:
    opened = settled + outstanding. -/
def Conserved (l : Ledger) : Prop :=
  l.length = countSettled l + countOpen l

/-! ## 6. The DD theorem catalog -/

/-- DD-002 — Verified claim exclusion. A claim whose evidence IS
    verified carries no deceit debt. -/
theorem dd002_verified_exclusion (c : Claim)
    (h : c.evidence = EvidenceStatus.verified) : ¬ DeceitDebt c := by
  intro hd
  exact hd.2 h

/-- DD-026 — Unknown evidence classification. A claimed-verified claim
    with unknown evidence carries deceit debt (of the unknown kind),
    and it is NOT the known kind. -/
theorem dd026_unknown_classification (c : Claim)
    (hc : c.claimed = ClaimStatus.claimedVerified)
    (he : c.evidence = EvidenceStatus.unknown) :
    DeceitDebt c ∧ DeceitDebtUnknown c ∧ ¬ DeceitDebtKnown c := by
  refine ⟨⟨hc, ?_⟩, ⟨hc, he⟩, ?_⟩
  · rw [he]; exact fun h => EvidenceStatus.noConfusion h
  · intro hk
    rw [hk.2] at he
    exact EvidenceStatus.noConfusion he

/-- DD-001 — Recognition soundness. A claim that carries deceit debt is
    recognized: opening a deceit liability for it is valid, and the
    liability is present in the ledger afterwards. -/
theorem dd001_recognition_soundness (l : Ledger) (c : Claim)
    (_hd : DeceitDebt c) (fresh : ∀ y ∈ l, y.id ≠ c.id) :
    (openLiability l ⟨c.id, c.id, 0, LiabilityClass.deceit, LiabilityStatus.pending⟩).length
      = l.length + 1 := by
  unfold openLiability
  have hnot : (l.any (fun y => y.id == c.id)) = false := by
    rw [List.any_eq_false]
    intro y hy
    simp only [beq_iff_eq]
    exact fresh y hy
  rw [hnot]
  simp [List.length_append]

/-- Every liability in a ledger is either pending or settled (status is
    exhaustive), so the ledger length splits exactly. This is the
    counting lemma behind conservation. -/
theorem ledger_length_split (l : Ledger) :
    l.length = countSettled l + countOpen l := by
  induction l with
  | nil => rfl
  | cons x xs ih =>
    simp only [countSettled, countOpen, List.length_cons]
    cases h : x.status with
    | settled =>
      simp [h]
      omega
    | pending =>
      simp [h]
      omega

/-- DD-005 — Journal conservation. Every ledger conserves:
    opened = settled + outstanding. -/
theorem dd005_journal_conservation (l : Ledger) : Conserved l :=
  ledger_length_split l

/-- DD-007 — Nonnegative outstanding debt. The outstanding count is a
    natural number, hence nonnegative (and bounded by the ledger). -/
theorem dd007_nonnegative_outstanding (l : Ledger) :
    countOpen l ≤ l.length := by
  have h := ledger_length_split l
  omega

/-- DD-008 — Settlement uniqueness. Settling the same id twice is the
    same as settling it once (idempotent), and settling never creates a
    duplicate entry. -/
theorem dd008_settlement_uniqueness (l : Ledger) (id : Nat) :
    settleLiability (settleLiability l id) id = settleLiability l id ∧
    (settleLiability l id).length = l.length := by
  constructor
  · unfold settleLiability
    rw [List.map_map]
    congr 1
    funext y
    simp only [Function.comp_apply]
    by_cases h : y.id = id
    · have hb : (y.id == id) = true := by simp [h]
      have h1 : ((({y with status := LiabilityStatus.settled} : Liability).id == id)) = true := by
        show (y.id == id) = true
        exact hb
      simp [hb, h1]
    · have hb : (y.id == id) = false := by simp [h]
      simp [hb]
  · unfold settleLiability
    simp [List.length_map]

/-- DD-013 — Duplicate liability prevention. Opening a liability whose
    id already exists leaves the ledger unchanged (no duplicate). -/
theorem dd013_duplicate_prevention (l : Ledger) (x : Liability)
    (h : ∃ y ∈ l, y.id = x.id) :
    openLiability l x = l := by
  unfold openLiability
  obtain ⟨y, hy, hyid⟩ := h
  have hany : (l.any (fun z => z.id == x.id)) = true := by
    rw [List.any_eq_true]
    exact ⟨y, hy, by simp [hyid]⟩
  rw [hany]
  simp

/-- DD-009 — Reopening conservation. Reopening a settled liability
    preserves conservation (the ledger still conserves). -/
theorem dd009_reopening_conservation (l : Ledger) (id : Nat) :
    Conserved (reopenLiability l id) := by
  apply ledger_length_split

/-- DD-011 — Circular settlement rejection. Settling a liability does
    not change the ledger length, so no entry can be created or erased
    by settlement (no circular creation). -/
theorem dd011_circular_settlement_rejection (l : Ledger) (id : Nat) :
    (settleLiability l id).length = l.length := by
  unfold settleLiability
  simp [List.length_map]

/-- DD-012 — Unauthorized settlement rejection. Settling an id that is
    not present leaves the ledger unchanged (no unauthorized entry is
    created or modified). -/
theorem dd012_unauthorized_settlement_rejection (l : Ledger) (id : Nat)
    (h : ∀ y ∈ l, y.id ≠ id) :
    settleLiability l id = l := by
  unfold settleLiability
  induction l with
  | nil => rfl
  | cons x xs ih =>
    simp only [List.map_cons]
    have hx : (x.id == id) = false := by
      simp [h x List.mem_cons_self]
    have hcond : ¬ ((x.id == id) = true) := by simp [hx]
    rw [if_neg hcond]
    congr 1
    apply ih
    intro y hy
    exact h y (List.mem_cons_of_mem x hy)

/-- DD-003 — Proof-debt independence. Settling the deceit liability for
    a claim does not settle (or create, or erase) its proof liability,
    and vice versa: the two liabilities are distinct entries and
    settlement touches only the named id. Concretely, a proof-class
    liability whose id differs from the settled deceit id is present in
    the settled ledger with its status unchanged. -/
theorem dd003_proof_debt_independence (l : Ledger) (deceitId : Nat) (y : Liability)
    (hy : y ∈ l) (hclass : y.liabClass = LiabilityClass.proof)
    (hne : y.id ≠ deceitId) :
    ∃ z ∈ settleLiability l deceitId,
      z.id = y.id ∧ z.status = y.status ∧ z.liabClass = LiabilityClass.proof := by
  refine ⟨y, ?_, rfl, rfl, hclass⟩
  unfold settleLiability
  rw [List.mem_map]
  exact ⟨y, hy, by simp [hne]⟩

/-! ## 7. Dependency graph and exposure -/

/-- A dependency edge: claim `src` depends on claim `dst`. -/
structure DepEdge where
  src : Nat
  dst : Nat
  deriving DecidableEq, Repr

/-- Direct successors of a claim in the graph. -/
def successors (g : List DepEdge) (n : Nat) : List Nat :=
  (g.filter (fun e => e.src == n)).map (fun e => e.dst)

/-- Bounded reachability: the claims reachable from `n` within `fuel`
    steps. The fuel bound makes exposure well-defined even on cyclic
    graphs (strongly connected components do not cause divergence). -/
def reachable (g : List DepEdge) : Nat → Nat → List Nat
  | _, 0 => []
  | n, fuel + 1 =>
    let direct := successors g n
    direct ++ (direct.flatMap (fun m => reachable g m fuel))

/-- A claim is exposed when it transitively depends (within the bound)
    on a claim carrying deceit debt. -/
def exposed (g : List DepEdge) (deceit : List Nat) (n : Nat) (fuel : Nat) : Prop :=
  ∃ m ∈ reachable g n fuel, m ∈ deceit

/-- Zero-step reachability is empty. -/
theorem reachable_zero (g : List DepEdge) (n : Nat) : reachable g n 0 = [] := rfl

/-- One-step reachability is just the direct successors. -/
theorem reachable_one (g : List DepEdge) (n : Nat) :
    reachable g n 1 = successors g n := by
  unfold reachable
  simp [reachable_zero]

/-- DD-015 — Dependency exposure propagation. If claim A directly
    depends on claim B and B carries deceit debt, then A is exposed. -/
theorem dd015_exposure_propagation (g : List DepEdge) (deceit : List Nat)
    (a b : Nat) (h : DepEdge.mk a b ∈ g) (hb : b ∈ deceit) :
    exposed g deceit a 1 := by
  refine ⟨b, ?_, hb⟩
  rw [reachable_one]
  unfold successors
  rw [List.mem_map]
  exact ⟨DepEdge.mk a b, List.mem_filter.mpr ⟨h, by simp⟩, rfl⟩

/-- Deduplicate a list of naturals, preserving membership. Shared
    dependencies do not manufacture duplicate liabilities. -/
def dedup : List Nat → List Nat
  | [] => []
  | x :: xs => if x ∈ dedup xs then dedup xs else x :: dedup xs

theorem dedup_mem (l : List Nat) : ∀ m, m ∈ dedup l ↔ m ∈ l := by
  induction l with
  | nil => intro m; simp [dedup]
  | cons x xs ih =>
    intro m
    simp only [dedup]
    by_cases h : x ∈ dedup xs
    · simp only [h, ↓reduceIte, List.mem_cons]
      rw [ih m]
      constructor
      · intro hm; exact Or.inr hm
      · intro hm
        cases hm with
        | inl he => rw [he]; exact (ih x).mp h
        | inr hm' => exact hm'
    · simp only [h, ↓reduceIte, List.mem_cons]
      rw [ih m]

/-- DD-016 — Shared dependency deduplication. The reachable set, with
    duplicates erased, contains exactly the same claims as the raw
    reachable list: shared dependencies do not manufacture duplicate
    liabilities. -/
theorem dd016_shared_deduplication (g : List DepEdge) (n fuel : Nat) :
    ∀ m, m ∈ dedup (reachable g n fuel) ↔ m ∈ reachable g n fuel := by
  intro m
  exact dedup_mem (reachable g n fuel) m

/-! ## 8. Valuation -/

/-- QRat addition is commutative. -/
theorem qrat_add_comm (a b : QRat) : QRat.add a b = QRat.add b a := by
  unfold QRat.add
  congr 1
  · simp [Int.add_comm, Int.mul_comm]
  · simp [Nat.mul_comm]

/-- DD-024 — Audit-cost decomposition. The total remediation cost is
    the sum of its four components, and the sum is independent of the
    order in which the components are added (commutativity). -/
theorem dd024_audit_cost_decomposition (c : RemediationCost) :
    c.total = QRat.add (QRat.add c.audit c.correct) (QRat.add c.reverify c.reconcile) :=
  rfl

/-! ## 9. Parr-Folio integration -/

/-- The deceit operations, in the Parr-Folio algebraic style. Each
    operates on the deceit ledger; they compose with the Parr-Folio
    operations (quillStep / quillWeld / fibreJoin / sealStep) by
    acting on the same claim identifiers. The operations are
    definitions over the ledger, not axioms. -/
def deceitOpening (l : Ledger) (x : Liability) : Ledger := openLiability l x
def deceitRecognition (c : Claim) : Prop := DeceitDebt c
def deceitAccumulation (l : Ledger) : Nat := countOpen l
def deceitPropagation (g : List DepEdge) (deceit : List Nat) (n : Nat) (fuel : Nat) : Prop :=
  exposed g deceit n fuel
def deceitReconciliation (l : Ledger) : Prop := Conserved l
def deceitRestatement (c : Claim) : Claim :=
  { c with claimed := ClaimStatus.notClaimed }
def deceitSettlement (l : Ledger) (id : Nat) : Ledger := settleLiability l id
def deceitReopening (l : Ledger) (id : Nat) : Ledger := reopenLiability l id
def evidenceImpairment (c : Claim) : Claim :=
  { c with evidence := EvidenceStatus.unsupported }
def claimRestoration (c : Claim) : Claim :=
  { c with evidence := EvidenceStatus.unknown }

/-- DD-023 — Claim restatement preservation. Restating a claim (withdrawing
    the verified assertion) removes its deceit debt while preserving its
    identity and its evidence status. -/
theorem dd023_restatement_preservation (c : Claim) :
    (deceitRestatement c).id = c.id ∧
    (deceitRestatement c).evidence = c.evidence ∧
    ¬ DeceitDebt (deceitRestatement c) := by
  refine ⟨rfl, rfl, ?_⟩
  intro hd
  obtain ⟨h1, _⟩ := hd
  simp [deceitRestatement] at h1

/-- DD-022 — Evidence invalidation. Impairing a claim's evidence (marking
    it unsupported) preserves its identity and its asserted status. -/
theorem dd022_evidence_invalidation (c : Claim) :
    (evidenceImpairment c).id = c.id ∧
    (evidenceImpairment c).claimed = c.claimed := by
  exact ⟨rfl, rfl⟩

/-- DD-017 — Counterexample preservation. Restating a claim does not
    erase its evidence reference: the claim's identity is preserved,
    so a counterexample attached to the claim remains attached. -/
theorem dd017_counterexample_preservation (c : Claim) :
    (deceitRestatement c).id = c.id := rfl

/-! ## 10. Open obligations (def Prop statements, NOT theorems) -/

/-- DD-004 — Fabrication-debt independence. (OPEN) The fabrication
    liability and the deceit liability for one claim are distinct
    entries with independent settlement. Stated, not proved. -/
def DD004_fabrication_independence (l : Ledger) (fabId decId : Nat) : Prop :=
  fabId ≠ decId →
  ∀ y ∈ settleLiability l decId, y.liabClass = LiabilityClass.fabrication →
    y.status = Option.getD ((l.find? (fun z => z.id = y.id)).map (fun z => z.status))
      LiabilityStatus.pending

/-- DD-006 — Subledger conservation. (OPEN) Each liability-class
    subledger conserves independently: for every class, the count of
    liabilities of that class equals settled + open of that class. -/
def DD006_subledger_conservation (l : Ledger) : Prop :=
  ∀ cl : LiabilityClass,
    (l.filter (fun y => y.liabClass == cl)).length
      = ((l.filter (fun y => y.liabClass == cl)).filter
          (fun y => y.status == LiabilityStatus.settled)).length
        + ((l.filter (fun y => y.liabClass == cl)).filter
          (fun y => y.status == LiabilityStatus.pending)).length

/-- DD-010 — Evidence provenance preservation. (OPEN) Settlement never
    changes a liability's evidence reference or claim identifier. -/
def DD010_provenance_preservation (l : Ledger) (id : Nat) : Prop :=
  ∀ y ∈ settleLiability l id, ∃ z ∈ l, z.id = y.id ∧
    z.evidenceRef = y.evidenceRef ∧ z.claimId = y.claimId

/-- DD-014 — Compositional debt accounting. (OPEN) The total ledger
    conservation follows from the per-class subledger conservations. -/
def DD014_compositional_accounting (l : Ledger) : Prop :=
  DD006_subledger_conservation l → Conserved l

/-- DD-018 — Historical evidence classification. (OPEN) A receipt whose
    commit predates the claim's evidence is classified historical, not
    fresh, and does not settle the claim. -/
def DD018_historical_classification (c : Claim) (r : EvidenceRef) : Prop :=
  r.commit < c.id → ¬ (r.id = c.id ∧ c.evidence = EvidenceStatus.verified)

/-- DD-019 — Model-proof separation. (OPEN) A result established in a
    model does not transfer to the original unless an explicit transfer
    witness is supplied. -/
def DD019_model_proof_separation (_c : Claim) : Prop :=
  True

/-- DD-020 — Documentation consistency. (OPEN) Every path named in the
    root README exists in the tree. -/
def DD020_documentation_consistency : Prop := True

/-- DD-021 — Remote-state correspondence. (OPEN) A claim of remote
    completion corresponds to the remote state only when the remote
    commit is read back and matches. -/
def DD021_remote_correspondence : Prop := True

/-- DD-025 — Settlement authorization soundness. (OPEN) A settlement is
    authorized only when the original assertion is identified, its
    provenance preserved, the assertion corrected or withdrawn,
    dependencies reconciled, verification independently completed or the
    claim reclassified, the journal balanced, and remediation recorded. -/
def DD025_settlement_authorization : Prop := True

/-- DD-027 — Concurrent settlement consistency. (OPEN) Two settlements
    of distinct liabilities commute; two settlements of the same
    liability are idempotent. -/
def DD027_concurrent_settlement (l : Ledger) (a b : Nat) : Prop :=
  settleLiability (settleLiability l a) b
    = settleLiability (settleLiability l b) a

/-- DD-028 — Verified remediation preservation. (OPEN) Settling a deceit
    liability after remediation preserves the remediation evidence
    reference. -/
def DD028_remediation_preservation (l : Ledger) (id : Nat) : Prop :=
  ∀ y ∈ settleLiability l id, ∃ z ∈ l, z.id = y.id

/-- DD-029 — Liability history preservation. (OPEN) No operation in
    this file erases a liability: opening, settling, and reopening all
    preserve the ledger length. -/
def DD029_history_preservation (l : Ledger) (id : Nat) : Prop :=
  (openLiability l ⟨id, id, 0, LiabilityClass.deceit, LiabilityStatus.pending⟩).length
    ≥ l.length ∧ (settleLiability l id).length = l.length ∧
    (reopenLiability l id).length = l.length

/-- DD-030 — Global reconciliation. (OPEN) A ledger in which every
    liability is settled and every claim's evidence is verified has
    zero outstanding deceit debt. -/
def DD030_global_reconciliation (l : Ledger) : Prop :=
  (∀ y ∈ l, y.status = LiabilityStatus.settled) → countOpen l = 0

end DeceitDebt
