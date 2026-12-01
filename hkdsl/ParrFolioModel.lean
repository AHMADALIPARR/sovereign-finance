/-!
# Non-Trivial Semantic Model Skeleton for `ParrFolio`
Zero `axiom` declarations. Every carrier, operation, predicate, and non-triviality
witness is constructed explicitly in Lean 4's core type theory.
-/

namespace ParrFolioModel

/-- Concrete categories of epistemic / provenance defects tracked as debt. -/
inductive DebtTag where
  | fabrication (stepLabel : String)
  | missingAntecedent (stepLabel : String)
  | palimpsestTrace (sourceId : String)
  | weldClash (leftId rightId : String)
  | vacuousSeal (sealId : String)
  | twistDrift (claimId : String)
  | fibreDefect (glossId : String)
  deriving DecidableEq, Repr

/-- Concrete carrier for `Debt`: an ordered ledger of unresolved provenance defects. -/
abbrev Debt := List DebtTag

/-- Concrete carrier for `EmptyDebt`: zero unresolved defects. -/
def EmptyDebt : Debt := []

/-- A step proposal `φ` applied to a folio `f`. -/
structure StepProposal where
  label : String
  hasAntecedent : Bool
  isFabricated : Bool
  deriving DecidableEq, Repr

/-- Concrete carrier for `PF` (Parr Folio): a provenance-bearing proof state. -/
structure PF where
  folioId : String
  antecedentIds : List String
  debt : Debt
  paperGrounded : Bool
  validDerivation : Bool
  closedProof : Bool
  deriving DecidableEq, Repr

/-- Projection extracting the debt ledger of a folio. -/
def debtOf (f : PF) : Debt := f.debt

/-! ## Concrete Operations -/

/-- `quillStep f φ`: advances `f` by `φ`, accumulating debt whenever `φ` is fabricated
    or lacks an antecedent folio, and invalidating derivation/grounding accordingly. -/
def quillStep (f : PF) (φ : StepProposal) : PF :=
  let newTags : Debt :=
    (if φ.isFabricated then [DebtTag.fabrication φ.label] else []) ++
    (if !φ.hasAntecedent then [DebtTag.missingAntecedent φ.label] else [])
  { folioId := f.folioId ++ "." ++ φ.label
    antecedentIds := if φ.hasAntecedent then f.folioId :: f.antecedentIds else f.antecedentIds
    debt := f.debt ++ newTags
    paperGrounded := f.paperGrounded && φ.hasAntecedent && !φ.isFabricated
    validDerivation := f.validDerivation && !φ.isFabricated
    closedProof := false }

/-- `quillWeld c d`: merges two folios, recording a clash tag if their grounding disagrees. -/
def quillWeld (c d : PF) : PF :=
  let clashTags : Debt :=
    if c.paperGrounded != d.paperGrounded then [DebtTag.weldClash c.folioId d.folioId] else []
  { folioId := "(" ++ c.folioId ++ "⋈" ++ d.folioId ++ ")"
    antecedentIds := c.antecedentIds ++ d.antecedentIds
    debt := c.debt ++ d.debt ++ clashTags
    paperGrounded := c.paperGrounded && d.paperGrounded
    validDerivation := c.validDerivation && d.validDerivation
    closedProof := false }

/-- `fibreJoin a b`: attaches marginalia/fibre `b` onto base folio `a`. -/
def fibreJoin (a b : PF) : PF :=
  { folioId := a.folioId ++ "[" ++ b.folioId ++ "]"
    antecedentIds := a.antecedentIds ++ b.antecedentIds
    debt := a.debt ++ b.debt
    paperGrounded := a.paperGrounded && b.paperGrounded
    validDerivation := a.validDerivation && b.validDerivation
    closedProof := a.closedProof && b.closedProof }

/-- `sealStep σ φ`: seals a proposal; vacuous seals inject debt rather than closing proof. -/
def sealStep (sealId : String) (vacuous : Bool) (f : PF) : PF :=
  let sealTags : Debt := if vacuous then [DebtTag.vacuousSeal sealId] else []
  { f with
    debt := f.debt ++ sealTags
    closedProof := !vacuous && f.debt.isEmpty && f.validDerivation && f.paperGrounded }

/-! ## Concrete Predicates -/

def Fabricated (_f : PF) (φ : StepProposal) : Prop :=
  φ.isFabricated = true

def HasAntecedentFolio (_f : PF) (φ : StepProposal) : Prop :=
  φ.hasAntecedent = true

/-! ### Status predicates — debt-based (FORCED by the 470 statements)

The 470 statements force these identifications; they are recorded here, not invented:
- Item 405 (`¬ HasFabrication ∧ ¬ HasPalimpsestDebt ∧ ¬ HasWeldClash ∧ ¬ HasVacuousSeal
  ∧ ¬ HasTwistDrift ∧ ¬ HasFibreDebt → CleanPaper`) requires "no tag of any kind" to
  imply `CleanPaper`. "No tag" gives `debt = []` but does NOT give the Bool flags, so
  `CleanPaper` cannot require the flags: `CleanPaper f := f.debt = EmptyDebt`.
- Items 388-396, 406 (`CleanPaper → PaperGrounded / ValidDerivation / ClosedProof`)
  then force `PaperGrounded`, `ValidDerivation`, `ClosedProof` to follow from `debt = []`
  alone, so they are `debt = EmptyDebt` as well.
- 22 `UnpaidFabrication` consequents have non-fabrication antecedents (weld 5, seal 5,
  twist 5, fibre 5, palimpsest 2), so `UnpaidFabrication` cannot be fabrication-tag-only:
  it is `debt ≠ EmptyDebt` (any unpaid debt).
The `PF` structure keeps its Bool flags and the operations keep updating them; the
flags are part of the carrier, but the status predicates read the debt. -/
def PaperGrounded (f : PF) : Prop :=
  f.debt = EmptyDebt

def ValidDerivation (f : PF) : Prop :=
  f.debt = EmptyDebt

def ClosedProof (f : PF) : Prop :=
  f.debt = EmptyDebt

def UnpaidFabrication (f : PF) : Prop :=
  f.debt ≠ EmptyDebt

def CleanPaper (f : PF) : Prop :=
  f.debt = EmptyDebt

/-! ## Non-Triviality Witnesses (Preventing Degenerate Collapse) -/

/-- A clean initial folio with zero debt. -/
def rootFolio : PF :=
  { folioId := "F0"
    antecedentIds := []
    debt := EmptyDebt
    paperGrounded := true
    validDerivation := true
    closedProof := true }

/-- A valid, grounded, non-fabricated step. -/
def validStep : StepProposal :=
  { label := "lemma_1"
    hasAntecedent := true
    isFabricated := false }

/-- A fabricated step. -/
def fabricatedStep : StepProposal :=
  { label := "phantom_1"
    hasAntecedent := true
    isFabricated := true }

/-- Non-triviality 1: `EmptyDebt` is distinct from fabricated debt. -/
theorem nonTrivial_debt_separation :
    debtOf (quillStep rootFolio fabricatedStep) ≠ EmptyDebt := by
  decide

/-- Non-triviality 2: A valid step on a clean folio preserves `EmptyDebt` and `CleanPaper`. -/
theorem nonTrivial_clean_preservation :
    CleanPaper (quillStep rootFolio validStep) := by
  simp [CleanPaper, quillStep, rootFolio, validStep, EmptyDebt]

/-- Non-triviality 3: `CleanPaper` is inhabited AND its negation is inhabited. -/
theorem nonTrivial_cleanPaper_split :
    CleanPaper (quillStep rootFolio validStep) ∧ ¬ CleanPaper (quillStep rootFolio fabricatedStep) := by
  constructor
  · exact nonTrivial_clean_preservation
  · simp [CleanPaper, quillStep, rootFolio, fabricatedStep, EmptyDebt]

/-! ## Sample Discharged Debt Theorems (Zero New Axioms) -/

/-- Discharges pattern `PF-aaaaa`: `Fabricated [f, φ] → Debt (quillStep f φ) ≠ EmptyDebt`. -/
theorem model_PF_aaaaa (f : PF) (φ : StepProposal)
    (hFab : Fabricated f φ) :
    debtOf (quillStep f φ) ≠ EmptyDebt := by
  unfold Fabricated at hFab
  intro hEmpty
  simp [debtOf, quillStep, hFab, EmptyDebt] at hEmpty

/-- Discharges pattern `PF-aaaab`: `¬ HasAntecedentFolio [f, φ] → Debt (quillStep f φ) ≠ EmptyDebt`. -/
theorem model_PF_missing_antecedent (f : PF) (φ : StepProposal)
    (hNoAnt : ¬ HasAntecedentFolio f φ) :
    debtOf (quillStep f φ) ≠ EmptyDebt := by
  unfold HasAntecedentFolio at hNoAnt
  have hFalse : φ.hasAntecedent = false := Bool.eq_false_iff.mpr hNoAnt
  intro hEmpty
  simp [debtOf, quillStep, hFalse, EmptyDebt] at hEmpty

/-- Discharges pattern `PF-aeadb`: `CleanPaper [Δ] → Debt Δ = EmptyDebt`. -/
theorem model_PF_aeadb (Δ : PF) (hClean : CleanPaper Δ) :
    debtOf Δ = EmptyDebt :=
  hClean

/-- Discharges pattern `PF-aebcb`: `CleanPaper (quillStep f φ) → ¬ Fabricated [f, φ]`. -/
theorem model_PF_aebcb (f : PF) (φ : StepProposal)
    (hClean : CleanPaper (quillStep f φ)) :
    ¬ Fabricated f φ := by
  intro hFab
  exact model_PF_aaaaa f φ hFab hClean

/-! ## Defect-Kind Predicates on Folios (the seven `DebtTag` kinds) -/

/-- The debt of `f` contains a tag of the given kind. -/
def hasTagKind (k : DebtTag → Bool) (f : PF) : Prop :=
  ∃ tag ∈ f.debt, k tag = true

def tagIsFabrication : DebtTag → Bool
  | DebtTag.fabrication _ => true
  | _ => false

def tagIsMissingAntecedent : DebtTag → Bool
  | DebtTag.missingAntecedent _ => true
  | _ => false

def tagIsPalimpsest : DebtTag → Bool
  | DebtTag.palimpsestTrace _ => true
  | _ => false

def tagIsWeldClash : DebtTag → Bool
  | DebtTag.weldClash _ _ => true
  | _ => false

def tagIsVacuousSeal : DebtTag → Bool
  | DebtTag.vacuousSeal _ => true
  | _ => false

def tagIsTwistDrift : DebtTag → Bool
  | DebtTag.twistDrift _ => true
  | _ => false

def tagIsFibreDefect : DebtTag → Bool
  | DebtTag.fibreDefect _ => true
  | _ => false

def HasFabricationTag (f : PF) : Prop := hasTagKind tagIsFabrication f
def HasMissingAntecedentTag (f : PF) : Prop := hasTagKind tagIsMissingAntecedent f
def HasPalimpsestTag (f : PF) : Prop := hasTagKind tagIsPalimpsest f
def HasWeldClashTag (f : PF) : Prop := hasTagKind tagIsWeldClash f
def HasVacuousSealTag (f : PF) : Prop := hasTagKind tagIsVacuousSeal f
def HasTwistDriftTag (f : PF) : Prop := hasTagKind tagIsTwistDrift f
def HasFibreDefectTag (f : PF) : Prop := hasTagKind tagIsFibreDefect f

/-- Any defect tag in the debt makes the debt non-empty. -/
theorem debt_nonempty_of_tag {f : PF} {k : DebtTag → Bool}
    (h : hasTagKind k f) : debtOf f ≠ EmptyDebt := by
  rcases h with ⟨tag, htag, _⟩
  intro hEmpty
  simp [debtOf, EmptyDebt] at hEmpty
  rw [hEmpty] at htag
  exact List.not_mem_nil htag

/-- A fabricated step puts a fabrication tag in the resulting debt. -/
theorem fabrication_tag_of_step (f : PF) (φ : StepProposal)
    (hFab : Fabricated f φ) : HasFabricationTag (quillStep f φ) := by
  unfold Fabricated at hFab
  refine ⟨DebtTag.fabrication φ.label, ?_, by simp [tagIsFabrication]⟩
  simp [quillStep, hFab]

/-- A step lacking an antecedent puts a missing-antecedent tag in the debt. -/
theorem missingAntecedent_tag_of_step (f : PF) (φ : StepProposal)
    (hNoAnt : ¬ HasAntecedentFolio f φ) : HasMissingAntecedentTag (quillStep f φ) := by
  unfold HasAntecedentFolio at hNoAnt
  have hFalse : φ.hasAntecedent = false := Bool.eq_false_iff.mpr hNoAnt
  refine ⟨DebtTag.missingAntecedent φ.label, ?_, by simp [tagIsMissingAntecedent]⟩
  simp [quillStep, hFalse]

/-! ## Pattern Theorems (each discharges a whole consequent-shape family) -/

/-- Pattern: any defect tag in the debt kills `CleanPaper`. -/
theorem pattern_tag_kills_clean {f : PF} {k : DebtTag → Bool}
    (h : hasTagKind k f) : ¬ CleanPaper f := by
  intro hClean
  exact debt_nonempty_of_tag h hClean

/-- Pattern: a fabricated step kills `PaperGrounded` of the result
    (`quillStep` clears the flag when `φ` is fabricated). -/
theorem pattern_fabricated_kills_grounded (f : PF) (φ : StepProposal)
    (hFab : Fabricated f φ) : ¬ PaperGrounded (quillStep f φ) := by
  intro hG
  exact model_PF_aaaaa f φ hFab hG

/-- Pattern: a fabricated step kills `ValidDerivation` of the result. -/
theorem pattern_fabricated_kills_valid (f : PF) (φ : StepProposal)
    (hFab : Fabricated f φ) : ¬ ValidDerivation (quillStep f φ) := by
  intro hV
  exact model_PF_aaaaa f φ hFab hV

/-- Pattern: a fabricated step kills `ClosedProof` of the result
    (`quillStep` always sets `closedProof := false`). -/
theorem pattern_fabricated_kills_closed (f : PF) (φ : StepProposal)
    (hFab : Fabricated f φ) : ¬ ClosedProof (quillStep f φ) := by
  intro hC
  exact model_PF_aaaaa f φ hFab hC

/-- Pattern: a fabricated step yields `UnpaidFabrication` of the result. -/
theorem pattern_fabricated_unpaid (f : PF) (φ : StepProposal)
    (hFab : Fabricated f φ) : UnpaidFabrication (quillStep f φ) :=
  model_PF_aaaaa f φ hFab

/-- Pattern: `CleanPaper` implies the debt is empty (already `model_PF_aeadb`). -/
theorem pattern_clean_debt_empty (Δ : PF) (hClean : CleanPaper Δ) :
    debtOf Δ = EmptyDebt :=
  hClean

/-- Pattern: `CleanPaper` implies no fabrication tag. -/
theorem pattern_clean_no_fabrication (Δ : PF) (hClean : CleanPaper Δ) :
    ¬ HasFabricationTag Δ := by
  intro h
  exact debt_nonempty_of_tag h hClean

/-- Pattern: `CleanPaper` implies no tag of any kind. -/
theorem pattern_clean_no_tag (Δ : PF) (hClean : CleanPaper Δ)
    (k : DebtTag → Bool) : ¬ hasTagKind k Δ := by
  intro h
  exact debt_nonempty_of_tag h hClean


/-! ## Named Defect Predicates (all 392, by DebtTag kind)

Each named defect predicate is its `DebtTag` kind, on the folio(s) it concerns:
- 1-arg `P [x]` (`x : PF`): `x`'s debt carries a tag of kind `K(P)`.
- 2-arg `P [f, φ]` (`f : PF`, `φ : StepProposal`): the stepped folio `quillStep f φ`
  carries a tag of kind `K(P)`.
- 2-arg `P [x, y]` (`x y : PF`): both `x` and `y` carry a tag of kind `K(P)`.
- 3-arg `P [f, g, φ]` (`f g : PF`, `φ : StepProposal`): both `f` and `g` carry one.
Within a kind the named predicates are kind-equivalent; the seven kinds are distinct.
-/

/-- fabrication-kind defect predicates (237). -/
def AbsentWitness (f : PF) (φ : StepProposal) : Prop := hasTagKind tagIsFabrication (quillStep f φ)
def AbstractOverclaim (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def AmbiguousReference (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def AmbiguousSymbol (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def AnachronisticFolio (f g : PF) : Prop := hasTagKind tagIsFabrication f ∧ hasTagKind tagIsFabrication g
def AssertedAsTheorem (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def AssumedLemma (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def AttestedWithoutProof (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def BackdatedClaim (f g : PF) : Prop := hasTagKind tagIsFabrication f ∧ hasTagKind tagIsFabrication g
def BlankFolioAssertion (f : PF) (φ : StepProposal) : Prop := hasTagKind tagIsFabrication (quillStep f φ)
def BlankMap (x y : PF) : Prop := hasTagKind tagIsFabrication x ∧ hasTagKind tagIsFabrication y
def BlankStep (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def BlankTheorem (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def BlindLedger (f : PF) : Prop := hasTagKind tagIsFabrication f
def BlurredFolio (f : PF) : Prop := hasTagKind tagIsFabrication f
def BrokenAdjunction (x y : PF) : Prop := hasTagKind tagIsFabrication x ∧ hasTagKind tagIsFabrication y
def BrokenAuditTrail (f : PF) : Prop := hasTagKind tagIsFabrication f
def BrokenReference (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def CategoryError (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def CircularDefinition (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def CircularFolioChain (f : PF) (φ : StepProposal) : Prop := hasTagKind tagIsFabrication (quillStep f φ)
def CircularReference (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def CircularStep (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def ClaimedClosedWithoutKernel (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def ClaimedTotality (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def ClippedFolio (f : PF) : Prop := hasTagKind tagIsFabrication f
def CollidingLabel (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def ConclusionBluff (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def ContradictoryStep (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def CosmeticClosure (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def CrossDomainLeap (x y : PF) : Prop := hasTagKind tagIsFabrication x ∧ hasTagKind tagIsFabrication y
def DanglingRelation (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def DetachedCorollary (f : PF) (φ : StepProposal) : Prop := hasTagKind tagIsFabrication (quillStep f φ)
def DetachedFolio (f : PF) : Prop := hasTagKind tagIsFabrication f
def DetachedMap (x y : PF) : Prop := hasTagKind tagIsFabrication x ∧ hasTagKind tagIsFabrication y
def DetachedReceipt (f : PF) : Prop := hasTagKind tagIsFabrication f
def DetachedReference (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def DetachedStep (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def DetachedTheorem (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def DisplacedFolio (f g : PF) : Prop := hasTagKind tagIsFabrication f ∧ hasTagKind tagIsFabrication g
def DisputedFolio (f : PF) : Prop := hasTagKind tagIsFabrication f
def DisputedLedger (f : PF) : Prop := hasTagKind tagIsFabrication f
def DistortedQuote (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def DriftFolio (f : PF) : Prop := hasTagKind tagIsFabrication f
def DriftFunctor (x y : PF) : Prop := hasTagKind tagIsFabrication x ∧ hasTagKind tagIsFabrication y
def ErroneousFolio (f : PF) : Prop := hasTagKind tagIsFabrication f
def ErroneousLedger (f : PF) : Prop := hasTagKind tagIsFabrication f
def ExaggeratedScope (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def FabricatedCitation (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def FabricatedCompleteness (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def FabricatedDefinition (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def FabricatedDerivation (f : PF) (φ : StepProposal) : Prop := hasTagKind tagIsFabrication (quillStep f φ)
def FabricatedFolio (f : PF) : Prop := hasTagKind tagIsFabrication f
def FabricatedInference (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def FabricatedLedger (f : PF) : Prop := hasTagKind tagIsFabrication f
def FabricatedOrder (f g : PF) : Prop := hasTagKind tagIsFabrication f ∧ hasTagKind tagIsFabrication g
def FabricatedSource (f : PF) (φ : StepProposal) : Prop := hasTagKind tagIsFabrication (quillStep f φ)
def FabricatedSourceRef (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def FabricatedTheorem (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def FabricatedTotality (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def FadedFolio (f : PF) : Prop := hasTagKind tagIsFabrication f
def FalseClosure (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def FalseEquivalence (x y : PF) : Prop := hasTagKind tagIsFabrication x ∧ hasTagKind tagIsFabrication y
def FictiveEmbedding (x y : PF) : Prop := hasTagKind tagIsFabrication x ∧ hasTagKind tagIsFabrication y
def FictiveFolio (f : PF) : Prop := hasTagKind tagIsFabrication f
def FictiveInference (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def FictiveLedger (f : PF) : Prop := hasTagKind tagIsFabrication f
def FictiveProofStep (f : PF) (φ : StepProposal) : Prop := hasTagKind tagIsFabrication (quillStep f φ)
def FictiveReference (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def FictiveSoundness (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def FictiveStep (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def FictiveTheorem (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def ForgedCitation (f : PF) (φ : StepProposal) : Prop := hasTagKind tagIsFabrication (quillStep f φ)
def ForgedReceipt (f : PF) : Prop := hasTagKind tagIsFabrication f
def ForkedLedger (f : PF) : Prop := hasTagKind tagIsFabrication f
def GapInLedger (f : PF) : Prop := hasTagKind tagIsFabrication f
def GhostQuill (f : PF) (φ : StepProposal) : Prop := hasTagKind tagIsFabrication (quillStep f φ)
def HandWavedStep (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def HollowDefinition (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def HollowFolio (f : PF) : Prop := hasTagKind tagIsFabrication f
def HollowInference (f : PF) (φ : StepProposal) : Prop := hasTagKind tagIsFabrication (quillStep f φ)
def HollowInferenceRule (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def HollowReceipt (f : PF) : Prop := hasTagKind tagIsFabrication f
def HollowReference (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def HollowSoundness (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def HollowSourceRef (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def HollowStep (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def HollowTheorem (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def HollowTranslation (x y : PF) : Prop := hasTagKind tagIsFabrication x ∧ hasTagKind tagIsFabrication y
def HoppedPremise (f g : PF) : Prop := hasTagKind tagIsFabrication f ∧ hasTagKind tagIsFabrication g
def IllTypedClaim (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def ImpureDefinition (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def InflatedClaim (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def InformalLeap (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def IntroductionInflation (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def InvertedSequence (f g : PF) : Prop := hasTagKind tagIsFabrication f ∧ hasTagKind tagIsFabrication g
def JumpedStep (f g : PF) : Prop := hasTagKind tagIsFabrication f ∧ hasTagKind tagIsFabrication g
def LeapedProof (f g : PF) : Prop := hasTagKind tagIsFabrication f ∧ hasTagKind tagIsFabrication g
def LooseFolio (f : PF) : Prop := hasTagKind tagIsFabrication f
def LooseProjection (x y : PF) : Prop := hasTagKind tagIsFabrication x ∧ hasTagKind tagIsFabrication y
def MisquotedClaim (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def MissingCitation (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def MissingFunctor (x y : PF) : Prop := hasTagKind tagIsFabrication x ∧ hasTagKind tagIsFabrication y
def MissingProofBody (f : PF) (φ : StepProposal) : Prop := hasTagKind tagIsFabrication (quillStep f φ)
def MissingQuantifierBound (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def MissingReceipt (f : PF) : Prop := hasTagKind tagIsFabrication f
def OpaqueDefinition (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def OrphanFolio (f : PF) : Prop := hasTagKind tagIsFabrication f
def OrphanMap (x y : PF) : Prop := hasTagKind tagIsFabrication x ∧ hasTagKind tagIsFabrication y
def OrphanReference (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def OrphanStep (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def OrphanTheorem (f : PF) (φ : StepProposal) : Prop := hasTagKind tagIsFabrication (quillStep f φ)
def OutOfContextClaim (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def OutOfOrderFolio (f g : PF) : Prop := hasTagKind tagIsFabrication f ∧ hasTagKind tagIsFabrication g
def OverclaimedTheorem (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def OverloadedTerm (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def PhantomFolio (f : PF) : Prop := hasTagKind tagIsFabrication f
def PhantomInference (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def PhantomLemma (f : PF) (φ : StepProposal) : Prop := hasTagKind tagIsFabrication (quillStep f φ)
def PhantomMap (x y : PF) : Prop := hasTagKind tagIsFabrication x ∧ hasTagKind tagIsFabrication y
def PhantomReceipt (f : PF) : Prop := hasTagKind tagIsFabrication f
def PhantomReference (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def PhantomSoundness (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def PhantomStep (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def PhantomTheorem (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def PlaceholderProof (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def PrematureClosure (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def PrematureConclusion (f g : PF) : Prop := hasTagKind tagIsFabrication f ∧ hasTagKind tagIsFabrication g
def PrematureFolio (f : PF) : Prop := hasTagKind tagIsFabrication f
def PrematureMap (x y : PF) : Prop := hasTagKind tagIsFabrication x ∧ hasTagKind tagIsFabrication y
def PrematureReference (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def PrematureStep (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def PrematureTheorem (φ : PF) : Prop := hasTagKind tagIsFabrication φ
/-- A step exists for any folio and proposal (trivial structural predicate). -/
def QuillStep (_f : PF) (_φ : StepProposal) : Prop := True
def RetroactiveFolio (f g : PF) : Prop := hasTagKind tagIsFabrication f ∧ hasTagKind tagIsFabrication g
def ScrambledOrder (f g : PF) : Prop := hasTagKind tagIsFabrication f ∧ hasTagKind tagIsFabrication g
def SeveredChain (f : PF) (φ : StepProposal) : Prop := hasTagKind tagIsFabrication (quillStep f φ)
def ShadowedSymbol (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def ShiftOfMeaning (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def ShiftedFolio (f g : PF) : Prop := hasTagKind tagIsFabrication f ∧ hasTagKind tagIsFabrication g
def SkewedFolio (f : PF) : Prop := hasTagKind tagIsFabrication f
def SkewedMap (x y : PF) : Prop := hasTagKind tagIsFabrication x ∧ hasTagKind tagIsFabrication y
def SkippedLemma (f g : PF) : Prop := hasTagKind tagIsFabrication f ∧ hasTagKind tagIsFabrication g
def SkippedStep (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def SortMismatch (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def SpeciousDefinition (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def SpeciousFolio (f : PF) : Prop := hasTagKind tagIsFabrication f
def SpeciousInference (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def SpeciousLedger (f : PF) : Prop := hasTagKind tagIsFabrication f
def SpeciousLemma (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def SpeciousOrder (f g : PF) : Prop := hasTagKind tagIsFabrication f ∧ hasTagKind tagIsFabrication g
def SpeciousSoundness (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def SpeciousSourceRef (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def SpeciousStep (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def SpeculativeFolio (f : PF) (φ : StepProposal) : Prop := hasTagKind tagIsFabrication (quillStep f φ)
def SpuriousLift (x y : PF) : Prop := hasTagKind tagIsFabrication x ∧ hasTagKind tagIsFabrication y
def SpuriousReference (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def SpuriousStep (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def SpuriousTheorem (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def StaleFolio (f : PF) : Prop := hasTagKind tagIsFabrication f
def StaleReceipt (f : PF) : Prop := hasTagKind tagIsFabrication f
def StaleReference (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def StaleStep (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def StubTheorem (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def SummaryDrift (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def TransposedFolio (f g : PF) : Prop := hasTagKind tagIsFabrication f ∧ hasTagKind tagIsFabrication g
def TruncatedFolio (f : PF) : Prop := hasTagKind tagIsFabrication f
def TruncatedLedger (f : PF) : Prop := hasTagKind tagIsFabrication f
def UnanchoredLedger (f : PF) : Prop := hasTagKind tagIsFabrication f
def UnanchoredNotation (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def UnbackedClaim (f : PF) (φ : StepProposal) : Prop := hasTagKind tagIsFabrication (quillStep f φ)
def UnbackedReference (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def UnbackedStep (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def UnbackedSummary (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def UnbackedTheorem (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def UnboundVariable (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def UncheckedDefinition (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def UncheckedFolio (f : PF) : Prop := hasTagKind tagIsFabrication f
def UncheckedHypothesis (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def UncheckedInference (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def UncheckedLedger (f : PF) : Prop := hasTagKind tagIsFabrication f
def UncheckedMorphism (x y : PF) : Prop := hasTagKind tagIsFabrication x ∧ hasTagKind tagIsFabrication y
def UncheckedReference (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def UncheckedSoundness (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def UncheckedSource (f : PF) : Prop := hasTagKind tagIsFabrication f
def UncheckedStep (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def UncheckedTrail (f : PF) : Prop := hasTagKind tagIsFabrication f
def UnclosedDefinition (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def UnclosedFolio (f : PF) : Prop := hasTagKind tagIsFabrication f
def UnclosedInference (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def UnclosedLedger (f : PF) : Prop := hasTagKind tagIsFabrication f
def UnclosedOrder (f g : PF) : Prop := hasTagKind tagIsFabrication f ∧ hasTagKind tagIsFabrication g
def UnclosedReference (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def UnclosedTheorem (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def UnclosedTotality (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def UndefinedPredicate (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def UnformalizedDefinition (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def UngroundedConclusion (f : PF) (φ : StepProposal) : Prop := hasTagKind tagIsFabrication (quillStep f φ)
def UngroundedConjecture (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def UngroundedFolio (f : PF) : Prop := hasTagKind tagIsFabrication f
def UngroundedLowering (x y : PF) : Prop := hasTagKind tagIsFabrication x ∧ hasTagKind tagIsFabrication y
def UngroundedOrder (f g : PF) : Prop := hasTagKind tagIsFabrication f ∧ hasTagKind tagIsFabrication g
def UngroundedReference (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def UngroundedStep (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def UninscribedPremise (f : PF) (φ : StepProposal) : Prop := hasTagKind tagIsFabrication (quillStep f φ)
def UnjustifiedAnalogy (x y : PF) : Prop := hasTagKind tagIsFabrication x ∧ hasTagKind tagIsFabrication y
def UnlinkedAxiom (f : PF) (φ : StepProposal) : Prop := hasTagKind tagIsFabrication (quillStep f φ)
def UnorderedPremise (f g : PF) : Prop := hasTagKind tagIsFabrication f ∧ hasTagKind tagIsFabrication g
def UnprovedCompleteness (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def UnprovedConjecture (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def UnprovedFolio (f : PF) : Prop := hasTagKind tagIsFabrication f
def UnprovedGeneralization (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def UnprovedIsomorphism (x y : PF) : Prop := hasTagKind tagIsFabrication x ∧ hasTagKind tagIsFabrication y
def UnprovedLedger (f : PF) : Prop := hasTagKind tagIsFabrication f
def UnprovedMap (x y : PF) : Prop := hasTagKind tagIsFabrication x ∧ hasTagKind tagIsFabrication y
def UnprovedSoundness (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def UnprovedTotality (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def UnprovenInference (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def UnprovenOrder (f g : PF) : Prop := hasTagKind tagIsFabrication f ∧ hasTagKind tagIsFabrication g
def UnprovenReduction (x y : PF) : Prop := hasTagKind tagIsFabrication x ∧ hasTagKind tagIsFabrication y
def UnprovenStep (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def UnreconciledLedger (f : PF) : Prop := hasTagKind tagIsFabrication f
def UnresolvedName (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def UnsealedLedger (f : PF) : Prop := hasTagKind tagIsFabrication f
def UnstatedCarrier (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def UnstatedCodomain (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def UnstatedDomain (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def UnverifiedClaim (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def UnverifiedFolio (f : PF) : Prop := hasTagKind tagIsFabrication f
def UnverifiedMap (x y : PF) : Prop := hasTagKind tagIsFabrication x ∧ hasTagKind tagIsFabrication y
def UnverifiedReceipt (f : PF) : Prop := hasTagKind tagIsFabrication f
def UnverifiedReference (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def UnwarrantedGenerality (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def VacuousStatement (φ : PF) : Prop := hasTagKind tagIsFabrication φ
def VoidFolio (f : PF) : Prop := hasTagKind tagIsFabrication f
def VoidLedger (f : PF) : Prop := hasTagKind tagIsFabrication f
def VoidReference (φ : PF) : Prop := hasTagKind tagIsFabrication φ

/-- palimpsest-kind defect predicates (27). -/
def BleachedFolio (f g : PF) : Prop := hasTagKind tagIsPalimpsest f ∧ hasTagKind tagIsPalimpsest g
def BlurredQuill (f g : PF) : Prop := hasTagKind tagIsPalimpsest f ∧ hasTagKind tagIsPalimpsest g
def ClippedDerivation (f g : PF) : Prop := hasTagKind tagIsPalimpsest f ∧ hasTagKind tagIsPalimpsest g
def DeletedHypothesis (f g : PF) : Prop := hasTagKind tagIsPalimpsest f ∧ hasTagKind tagIsPalimpsest g
def ErasedPremise (f g : PF) : Prop := hasTagKind tagIsPalimpsest f ∧ hasTagKind tagIsPalimpsest g
def FadedInscription (f g : PF) : Prop := hasTagKind tagIsPalimpsest f ∧ hasTagKind tagIsPalimpsest g
def GhostTrace (f g : PF) (_φ : StepProposal) : Prop := hasTagKind tagIsPalimpsest f ∧ hasTagKind tagIsPalimpsest g
def HiddenErasure (f g : PF) : Prop := hasTagKind tagIsPalimpsest f ∧ hasTagKind tagIsPalimpsest g
def IllegibleBridge (f g : PF) : Prop := hasTagKind tagIsPalimpsest f ∧ hasTagKind tagIsPalimpsest g
def MaskedCorrection (f g : PF) : Prop := hasTagKind tagIsPalimpsest f ∧ hasTagKind tagIsPalimpsest g
def OmittedStep (f g : PF) : Prop := hasTagKind tagIsPalimpsest f ∧ hasTagKind tagIsPalimpsest g
def OverwrittenFolio (f g : PF) : Prop := hasTagKind tagIsPalimpsest f ∧ hasTagKind tagIsPalimpsest g
def PalimpsestErasure (f g : PF) : Prop := hasTagKind tagIsPalimpsest f ∧ hasTagKind tagIsPalimpsest g
def RedactedLemma (f g : PF) : Prop := hasTagKind tagIsPalimpsest f ∧ hasTagKind tagIsPalimpsest g
def ScorchedMargin (f g : PF) : Prop := hasTagKind tagIsPalimpsest f ∧ hasTagKind tagIsPalimpsest g
def ScrapedInk (f g : PF) : Prop := hasTagKind tagIsPalimpsest f ∧ hasTagKind tagIsPalimpsest g
def SeveredMargin (f g : PF) : Prop := hasTagKind tagIsPalimpsest f ∧ hasTagKind tagIsPalimpsest g
def SilentRevision (f g : PF) : Prop := hasTagKind tagIsPalimpsest f ∧ hasTagKind tagIsPalimpsest g
def SmudgedProof (f g : PF) : Prop := hasTagKind tagIsPalimpsest f ∧ hasTagKind tagIsPalimpsest g
def StrippedJustification (f g : PF) : Prop := hasTagKind tagIsPalimpsest f ∧ hasTagKind tagIsPalimpsest g
def SuppressedCounterexample (f g : PF) : Prop := hasTagKind tagIsPalimpsest f ∧ hasTagKind tagIsPalimpsest g
def TornFolio (f g : PF) : Prop := hasTagKind tagIsPalimpsest f ∧ hasTagKind tagIsPalimpsest g
def TruncatedProof (f g : PF) : Prop := hasTagKind tagIsPalimpsest f ∧ hasTagKind tagIsPalimpsest g
def UnattestedRemainder (f g : PF) : Prop := hasTagKind tagIsPalimpsest f ∧ hasTagKind tagIsPalimpsest g
def UnhealedPalimpsest (f g : PF) : Prop := hasTagKind tagIsPalimpsest f ∧ hasTagKind tagIsPalimpsest g
def UnrecordedEdit (f g : PF) : Prop := hasTagKind tagIsPalimpsest f ∧ hasTagKind tagIsPalimpsest g
def UnrepairedPalimpsest (f g : PF) : Prop := hasTagKind tagIsPalimpsest f ∧ hasTagKind tagIsPalimpsest g

/-- weld-kind defect predicates (29). -/
def ArityClash (φ : PF) : Prop := hasTagKind tagIsWeldClash φ
def BrokenFolioLink (f : PF) (φ : StepProposal) : Prop := hasTagKind tagIsWeldClash (quillStep f φ)
def ContradictoryFolio (c d : PF) : Prop := hasTagKind tagIsWeldClash c ∧ hasTagKind tagIsWeldClash d
def DisjointMargin (c d : PF) : Prop := hasTagKind tagIsWeldClash c ∧ hasTagKind tagIsWeldClash d
def DriftFolioJoin (c d : PF) : Prop := hasTagKind tagIsWeldClash c ∧ hasTagKind tagIsWeldClash d
def FabricatedBridge (x y : PF) : Prop := hasTagKind tagIsWeldClash x ∧ hasTagKind tagIsWeldClash y
def FalseSeam (c d : PF) : Prop := hasTagKind tagIsWeldClash c ∧ hasTagKind tagIsWeldClash d
def FibreJoin (a b : PF) : Prop := hasTagKind tagIsWeldClash a ∧ hasTagKind tagIsWeldClash b
def ForcedFolioJoin (c d : PF) : Prop := hasTagKind tagIsWeldClash c ∧ hasTagKind tagIsWeldClash d
def FracturedChain (c d : PF) : Prop := hasTagKind tagIsWeldClash c ∧ hasTagKind tagIsWeldClash d
def HollowWeld (c d : PF) : Prop := hasTagKind tagIsWeldClash c ∧ hasTagKind tagIsWeldClash d
def LooseFolioSeam (c d : PF) : Prop := hasTagKind tagIsWeldClash c ∧ hasTagKind tagIsWeldClash d
def MismatchedCarrier (c d : PF) : Prop := hasTagKind tagIsWeldClash c ∧ hasTagKind tagIsWeldClash d
def PhantomWeld (c d : PF) : Prop := hasTagKind tagIsWeldClash c ∧ hasTagKind tagIsWeldClash d
def PrematureWeld (c d : PF) : Prop := hasTagKind tagIsWeldClash c ∧ hasTagKind tagIsWeldClash d
def PremiseGap (c d : PF) : Prop := hasTagKind tagIsWeldClash c ∧ hasTagKind tagIsWeldClash d
def RupturedFolio (c d : PF) : Prop := hasTagKind tagIsWeldClash c ∧ hasTagKind tagIsWeldClash d
def SkewedFolioWeld (c d : PF) : Prop := hasTagKind tagIsWeldClash c ∧ hasTagKind tagIsWeldClash d
def SyntheticJoin (c d : PF) : Prop := hasTagKind tagIsWeldClash c ∧ hasTagKind tagIsWeldClash d
def UnalignedQuill (c d : PF) : Prop := hasTagKind tagIsWeldClash c ∧ hasTagKind tagIsWeldClash d
def UnanchoredLink (c d : PF) : Prop := hasTagKind tagIsWeldClash c ∧ hasTagKind tagIsWeldClash d
def UncheckedComposition (c d : PF) : Prop := hasTagKind tagIsWeldClash c ∧ hasTagKind tagIsWeldClash d
def UnclosedBridge (x y : PF) : Prop := hasTagKind tagIsWeldClash x ∧ hasTagKind tagIsWeldClash y
def UnclosedWeld (c d : PF) : Prop := hasTagKind tagIsWeldClash c ∧ hasTagKind tagIsWeldClash d
def UngroundedBridge (c d : PF) : Prop := hasTagKind tagIsWeldClash c ∧ hasTagKind tagIsWeldClash d
def UnprovedBridge (c d : PF) : Prop := hasTagKind tagIsWeldClash c ∧ hasTagKind tagIsWeldClash d
def UnsettledGlue (c d : PF) : Prop := hasTagKind tagIsWeldClash c ∧ hasTagKind tagIsWeldClash d
def UnverifiedGlue (c d : PF) : Prop := hasTagKind tagIsWeldClash c ∧ hasTagKind tagIsWeldClash d
def VoidBridge (x y : PF) : Prop := hasTagKind tagIsWeldClash x ∧ hasTagKind tagIsWeldClash y

/-- seal-kind defect predicates (23). -/
def AmbiguousStamp (_σ : String) (vacuous : Bool) : Prop := vacuous = true
def BluffedSeal (_σ : String) (vacuous : Bool) : Prop := vacuous = true
def BrokenWax (_σ : String) (vacuous : Bool) : Prop := vacuous = true
def CosmeticSeal (_σ : String) (vacuous : Bool) : Prop := vacuous = true
def DetachedSeal (_σ : String) (vacuous : Bool) : Prop := vacuous = true
def FalseAttestation (_σ : String) (vacuous : Bool) : Prop := vacuous = true
def HollowSeal (_σ : String) (vacuous : Bool) : Prop := vacuous = true
def OverclaimedSeal (_σ : String) (vacuous : Bool) : Prop := vacuous = true
def PaperlessSeal (_σ : String) (vacuous : Bool) : Prop := vacuous = true
def PhantomSeal (_σ : String) (vacuous : Bool) : Prop := vacuous = true
def PrematureSeal (_σ : String) (vacuous : Bool) : Prop := vacuous = true
def ReusedSeal (_σ : String) (vacuous : Bool) : Prop := vacuous = true
def SealStep (_σ : String) (φ : PF) : Prop := hasTagKind tagIsVacuousSeal φ
def StaleSeal (_σ : String) (vacuous : Bool) : Prop := vacuous = true
def TautologicalClaim (φ : PF) : Prop := hasTagKind tagIsVacuousSeal φ
def UnanchoredSeal (_σ : String) (vacuous : Bool) : Prop := vacuous = true
def UncheckedStamp (_σ : String) (vacuous : Bool) : Prop := vacuous = true
def UnclosedSeal (_σ : String) (vacuous : Bool) : Prop := vacuous = true
def UnexaminedSeal (_σ : String) (vacuous : Bool) : Prop := vacuous = true
def UngroundedStamp (_σ : String) (vacuous : Bool) : Prop := vacuous = true
def UnprovenSeal (_σ : String) (vacuous : Bool) : Prop := vacuous = true
def UnverifiedStamp (_σ : String) (vacuous : Bool) : Prop := vacuous = true
def VoidAttestation (_σ : String) (vacuous : Bool) : Prop := vacuous = true

/-- twist-kind defect predicates (27). -/
def BorrowedClaim (x : PF) : Prop := hasTagKind tagIsTwistDrift x
def DisplacedClaim (x : PF) : Prop := hasTagKind tagIsTwistDrift x
def DistortedProvenance (x : PF) : Prop := hasTagKind tagIsTwistDrift x
def FabricatedAttribution (f : PF) (φ : StepProposal) : Prop := hasTagKind tagIsTwistDrift (quillStep f φ)
def FabricatedOrigin (x : PF) : Prop := hasTagKind tagIsTwistDrift x
def FalseProvenance (x : PF) : Prop := hasTagKind tagIsTwistDrift x
def FlippedConverse (x : PF) : Prop := hasTagKind tagIsTwistDrift x
def GhostAuthor (x : PF) : Prop := hasTagKind tagIsTwistDrift x
def HollowAttribution (x : PF) : Prop := hasTagKind tagIsTwistDrift x
def InvertedAttribution (x : PF) : Prop := hasTagKind tagIsTwistDrift x
def MisattributedClaim (x : PF) : Prop := hasTagKind tagIsTwistDrift x
def ParchmentTwist (x : PF) : Prop := hasTagKind tagIsTwistDrift x
def PhantomOrigin (x : PF) : Prop := hasTagKind tagIsTwistDrift x
def ReversedFolio (x : PF) : Prop := hasTagKind tagIsTwistDrift x
def SeveredProvenance (x : PF) : Prop := hasTagKind tagIsTwistDrift x
def SkewedAttribution (x : PF) : Prop := hasTagKind tagIsTwistDrift x
def SpeciousConverse (x : PF) : Prop := hasTagKind tagIsTwistDrift x
def SpoofedOrigin (x : PF) : Prop := hasTagKind tagIsTwistDrift x
def SwappedAuthorship (x : PF) : Prop := hasTagKind tagIsTwistDrift x
def TwistedPremise (x : PF) : Prop := hasTagKind tagIsTwistDrift x
def UncheckedTwist (x : PF) : Prop := hasTagKind tagIsTwistDrift x
def UnclosedTwist (x : PF) : Prop := hasTagKind tagIsTwistDrift x
def UngroundedTwist (x : PF) : Prop := hasTagKind tagIsTwistDrift x
def UnprovedConverse (x : PF) : Prop := hasTagKind tagIsTwistDrift x
def UnprovedOrigin (x : PF) : Prop := hasTagKind tagIsTwistDrift x
def UnverifiedAuthorship (x : PF) : Prop := hasTagKind tagIsTwistDrift x
def UnverifiedTwist (x : PF) : Prop := hasTagKind tagIsTwistDrift x

/-- fibre-kind defect predicates (25). -/
def BlankGloss (a b : PF) : Prop := hasTagKind tagIsFibreDefect a ∧ hasTagKind tagIsFibreDefect b
def BrokenGloss (a b : PF) : Prop := hasTagKind tagIsFibreDefect a ∧ hasTagKind tagIsFibreDefect b
def CircularGloss (a b : PF) : Prop := hasTagKind tagIsFibreDefect a ∧ hasTagKind tagIsFibreDefect b
def DetachedGloss (a b : PF) : Prop := hasTagKind tagIsFibreDefect a ∧ hasTagKind tagIsFibreDefect b
def DisconnectedNote (a b : PF) : Prop := hasTagKind tagIsFibreDefect a ∧ hasTagKind tagIsFibreDefect b
def DriftGloss (a b : PF) : Prop := hasTagKind tagIsFibreDefect a ∧ hasTagKind tagIsFibreDefect b
def ExtraneousGloss (a b : PF) : Prop := hasTagKind tagIsFibreDefect a ∧ hasTagKind tagIsFibreDefect b
def FabricatedNote (a b : PF) : Prop := hasTagKind tagIsFibreDefect a ∧ hasTagKind tagIsFibreDefect b
def FictiveGloss (a b : PF) : Prop := hasTagKind tagIsFibreDefect a ∧ hasTagKind tagIsFibreDefect b
def FloatingScholium (a b : PF) : Prop := hasTagKind tagIsFibreDefect a ∧ hasTagKind tagIsFibreDefect b
def HollowNote (a b : PF) : Prop := hasTagKind tagIsFibreDefect a ∧ hasTagKind tagIsFibreDefect b
def InventedScholium (f : PF) (φ : StepProposal) : Prop := hasTagKind tagIsFibreDefect (quillStep f φ)
def LooseGloss (a b : PF) : Prop := hasTagKind tagIsFibreDefect a ∧ hasTagKind tagIsFibreDefect b
def OrphanGloss (a b : PF) : Prop := hasTagKind tagIsFibreDefect a ∧ hasTagKind tagIsFibreDefect b
def PhantomGloss (a b : PF) : Prop := hasTagKind tagIsFibreDefect a ∧ hasTagKind tagIsFibreDefect b
def SkewedGloss (a b : PF) : Prop := hasTagKind tagIsFibreDefect a ∧ hasTagKind tagIsFibreDefect b
def SpuriousGloss (f : PF) (φ : StepProposal) : Prop := hasTagKind tagIsFibreDefect (quillStep f φ)
def SpuriousNote (a b : PF) : Prop := hasTagKind tagIsFibreDefect a ∧ hasTagKind tagIsFibreDefect b
def UnanchoredGloss (a b : PF) : Prop := hasTagKind tagIsFibreDefect a ∧ hasTagKind tagIsFibreDefect b
def UncheckedNote (a b : PF) : Prop := hasTagKind tagIsFibreDefect a ∧ hasTagKind tagIsFibreDefect b
def UnclosedGloss (a b : PF) : Prop := hasTagKind tagIsFibreDefect a ∧ hasTagKind tagIsFibreDefect b
def UngroundedNote (a b : PF) : Prop := hasTagKind tagIsFibreDefect a ∧ hasTagKind tagIsFibreDefect b
def UnprovedGloss (a b : PF) : Prop := hasTagKind tagIsFibreDefect a ∧ hasTagKind tagIsFibreDefect b
def UnverifiedGloss (a b : PF) : Prop := hasTagKind tagIsFibreDefect a ∧ hasTagKind tagIsFibreDefect b
def VoidGloss (a b : PF) : Prop := hasTagKind tagIsFibreDefect a ∧ hasTagKind tagIsFibreDefect b

/-! ## Special Predicates (status / category / structural) -/

/-- A genuine proof is a folio with no debt. -/
def GenuineProof (f : PF) : Prop := f.debt = EmptyDebt

/-- Has debt: the folio's debt is non-empty. -/
def HasDebt (f : PF) : Prop := f.debt ≠ EmptyDebt

/-- Category predicates for item 405 (the six kinds).
    `HasFabrication` covers BOTH `fabrication` and `missingAntecedent` tags, so that
    the six negations in item 405 jointly exclude every `DebtTag` kind and force
    `debt = []`. A missing antecedent is a kind of fabrication. -/
def HasFabrication (f : PF) : Prop :=
  hasTagKind tagIsFabrication f ∨ hasTagKind tagIsMissingAntecedent f

def HasPalimpsestDebt (f : PF) : Prop := hasTagKind tagIsPalimpsest f
def HasWeldClash (f : PF) : Prop := hasTagKind tagIsWeldClash f
def HasVacuousSeal (f : PF) : Prop := hasTagKind tagIsVacuousSeal f
def HasTwistDrift (f : PF) : Prop := hasTagKind tagIsTwistDrift f
def HasFibreDebt (f : PF) : Prop := hasTagKind tagIsFibreDefect f

/-- Structural predicates. `QuillWeld` / `MarginaliaFibre` / `Asserts` are trivially
    true (any two folios can be welded / joined / asserted); the content is in the
    defect predicate that accompanies them. -/
def QuillWeld (_c _d : PF) : Prop := True
def MarginaliaFibre (_a _b : PF) : Prop := True
def Asserts (_σ : String) (_φ : PF) : Prop := True

/-- A weld clash / broken seam: the welded folio carries a `weldClash` tag. -/
def Clash (c d : PF) : Prop := hasTagKind tagIsWeldClash (quillWeld c d)
def BrokenSeam (c d : PF) : Prop := hasTagKind tagIsWeldClash (quillWeld c d)

/-- Seal predicates. A seal is the pair `(σ, vacuous)`; `VacuousSeal` / `ForgedSeal`
    hold exactly when the seal is vacuous. -/
def VacuousSeal (_σ : String) (vacuous : Bool) : Prop := vacuous = true
def ForgedSeal (_σ : String) (vacuous : Bool) : Prop := vacuous = true

/-- An unsealed proof is a folio with debt. -/
def UnsealedProof (_σ : String) (φ : PF) : Prop := φ.debt ≠ EmptyDebt

/-- A trivial assertion is a seal-kind defect on the folio. -/
def TrivialAssertion (φ : PF) : Prop := hasTagKind tagIsVacuousSeal φ

/-! ## Propagation Helpers (a tag in a sub-folio's debt is in the combined debt) -/

theorem hasTagKind_quillStep_of_left {k : DebtTag → Bool} {f : PF} {φ : StepProposal}
    (h : hasTagKind k f) : hasTagKind k (quillStep f φ) := by
  rcases h with ⟨t, ht, hk⟩
  exact ⟨t, List.mem_append_left _ ht, hk⟩

theorem hasTagKind_fibreJoin_of_left {k : DebtTag → Bool} {a b : PF}
    (h : hasTagKind k a) : hasTagKind k (fibreJoin a b) := by
  rcases h with ⟨t, ht, hk⟩
  exact ⟨t, List.mem_append_left _ ht, hk⟩

theorem hasTagKind_fibreJoin_of_right {k : DebtTag → Bool} {a b : PF}
    (h : hasTagKind k b) : hasTagKind k (fibreJoin a b) := by
  rcases h with ⟨t, ht, hk⟩
  exact ⟨t, List.mem_append_right _ ht, hk⟩

theorem hasTagKind_quillWeld_of_left {k : DebtTag → Bool} {c d : PF}
    (h : hasTagKind k c) : hasTagKind k (quillWeld c d) := by
  rcases h with ⟨t, ht, hk⟩
  exact ⟨t, List.mem_append_left _ (List.mem_append_left _ ht), hk⟩

theorem hasTagKind_quillWeld_of_right {k : DebtTag → Bool} {c d : PF}
    (h : hasTagKind k d) : hasTagKind k (quillWeld c d) := by
  rcases h with ⟨t, ht, hk⟩
  exact ⟨t, List.mem_append_left _ (List.mem_append_right _ ht), hk⟩

theorem hasTagKind_sealStep_of_left {k : DebtTag → Bool} {σ : String} {vacuous : Bool} {f : PF}
    (h : hasTagKind k f) : hasTagKind k (sealStep σ vacuous f) := by
  rcases h with ⟨t, ht, hk⟩
  exact ⟨t, List.mem_append_left _ ht, hk⟩

/-- No tag of any kind implies the debt is empty (for item 405).
    `HasFabrication` covers both `fabrication` and `missingAntecedent` tags. -/
theorem debt_empty_of_no_tags (Δ : PF)
    (h1 : ¬ HasFabrication Δ)
    (h2 : ¬ HasPalimpsestDebt Δ)
    (h3 : ¬ HasWeldClash Δ)
    (h4 : ¬ HasVacuousSeal Δ)
    (h5 : ¬ HasTwistDrift Δ)
    (h6 : ¬ HasFibreDebt Δ) :
    Δ.debt = EmptyDebt := by
  cases hΔ : Δ.debt with
  | nil => rfl
  | cons t rest =>
    exfalso
    cases t with
    | fabrication lbl => exact h1 (Or.inl ⟨DebtTag.fabrication lbl, by simp [hΔ, hasTagKind, tagIsFabrication], by simp [tagIsFabrication]⟩)
    | missingAntecedent lbl => exact h1 (Or.inr ⟨DebtTag.missingAntecedent lbl, by simp [hΔ, hasTagKind, tagIsMissingAntecedent], by simp [tagIsMissingAntecedent]⟩)
    | palimpsestTrace sid => exact h2 ⟨DebtTag.palimpsestTrace sid, by simp [hΔ, hasTagKind, tagIsPalimpsest], by simp [tagIsPalimpsest]⟩
    | weldClash l r => exact h3 ⟨DebtTag.weldClash l r, by simp [hΔ, hasTagKind, tagIsWeldClash], by simp [tagIsWeldClash]⟩
    | vacuousSeal sid => exact h4 ⟨DebtTag.vacuousSeal sid, by simp [hΔ, hasTagKind, tagIsVacuousSeal], by simp [tagIsVacuousSeal]⟩
    | twistDrift cid => exact h5 ⟨DebtTag.twistDrift cid, by simp [hΔ, hasTagKind, tagIsTwistDrift], by simp [tagIsTwistDrift]⟩
    | fibreDefect gid => exact h6 ⟨DebtTag.fibreDefect gid, by simp [hΔ, hasTagKind, tagIsFibreDefect], by simp [tagIsFibreDefect]⟩

/-! ## The 470 Model Theorems

Each `ParrFabricationDebt_*` statement of `hkdsl/ParrFolio.lean`, proved in this
model. `model_PF_<id>` discharges PF-`<id>`. Only kernel-checked proofs; no axioms
beyond Lean's standard `propext` (see the `#print axioms` audit).
-/

/-- PF-aaaac (item 3; ParrFolio.lean:434): `¬ PaperGrounded [f, φ]`. -/
theorem model_PF_aaaac (f : PF) (φ : StepProposal)
    (h1 : GhostQuill f φ) :
    ¬ PaperGrounded (quillStep f φ) := by
  exact debt_nonempty_of_tag h1

/-- PF-aaaad (item 4; ParrFolio.lean:435): `Debt (quillStep f φ) ≠ EmptyDebt`. -/
theorem model_PF_aaaad (f : PF) (φ : StepProposal)
    (h1 : ForgedCitation f φ) :
    debtOf (quillStep f φ) ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-aaaae (item 5; ParrFolio.lean:436): `¬ ValidDerivation [f, φ]`. -/
theorem model_PF_aaaae (f : PF) (φ : StepProposal)
    (h1 : CircularFolioChain f φ) :
    ¬ ValidDerivation (quillStep f φ) := by
  exact debt_nonempty_of_tag h1

/-- PF-aaaba (item 6; ParrFolio.lean:437): `Debt (quillStep f φ) ≠ EmptyDebt`. -/
theorem model_PF_aaaba (f : PF) (φ : StepProposal)
    (h1 : OrphanTheorem f φ) :
    debtOf (quillStep f φ) ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-aaabb (item 7; ParrFolio.lean:438): `¬ ClosedProof [f, φ]`. -/
theorem model_PF_aaabb (f : PF) (φ : StepProposal)
    (h1 : UninscribedPremise f φ) :
    ¬ ClosedProof (quillStep f φ) := by
  exact debt_nonempty_of_tag h1

/-- PF-aaabc (item 8; ParrFolio.lean:439): `UnpaidFabrication [f, φ]`. -/
theorem model_PF_aaabc (f : PF) (φ : StepProposal)
    (h1 : PhantomLemma f φ) :
    UnpaidFabrication (quillStep f φ) := by
  exact debt_nonempty_of_tag h1

/-- PF-aaabd (item 9; ParrFolio.lean:440): `Debt (quillStep f φ) ≠ EmptyDebt`. -/
theorem model_PF_aaabd (f : PF) (φ : StepProposal)
    (h1 : DetachedCorollary f φ) :
    debtOf (quillStep f φ) ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-aaabe (item 10; ParrFolio.lean:441): `¬ PaperGrounded [f, φ]`. -/
theorem model_PF_aaabe (f : PF) (φ : StepProposal)
    (h1 : InventedScholium f φ) :
    ¬ PaperGrounded (quillStep f φ) := by
  exact debt_nonempty_of_tag h1

/-- PF-aaaca (item 11; ParrFolio.lean:442): `Debt (quillStep f φ) ≠ EmptyDebt`. -/
theorem model_PF_aaaca (f : PF) (φ : StepProposal)
    (h1 : SpuriousGloss f φ) :
    debtOf (quillStep f φ) ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-aaacb (item 12; ParrFolio.lean:443): `¬ ValidDerivation [f, φ]`. -/
theorem model_PF_aaacb (f : PF) (φ : StepProposal)
    (h1 : BlankFolioAssertion f φ) :
    ¬ ValidDerivation (quillStep f φ) := by
  exact debt_nonempty_of_tag h1

/-- PF-aaacc (item 13; ParrFolio.lean:444): `UnpaidFabrication [f, φ]`. -/
theorem model_PF_aaacc (f : PF) (φ : StepProposal)
    (h1 : FabricatedSource f φ) :
    UnpaidFabrication (quillStep f φ) := by
  exact debt_nonempty_of_tag h1

/-- PF-aaacd (item 14; ParrFolio.lean:445): `Debt (quillStep f φ) ≠ EmptyDebt`. -/
theorem model_PF_aaacd (f : PF) (φ : StepProposal)
    (h1 : SeveredChain f φ) :
    debtOf (quillStep f φ) ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-aaace (item 15; ParrFolio.lean:446): `¬ ClosedProof [f, φ]`. -/
theorem model_PF_aaace (f : PF) (φ : StepProposal)
    (h1 : UnlinkedAxiom f φ) :
    ¬ ClosedProof (quillStep f φ) := by
  exact debt_nonempty_of_tag h1

/-- PF-aaada (item 16; ParrFolio.lean:447): `Debt (quillStep f φ) ≠ EmptyDebt`. -/
theorem model_PF_aaada (f : PF) (φ : StepProposal)
    (h1 : FictiveProofStep f φ) :
    debtOf (quillStep f φ) ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-aaadb (item 17; ParrFolio.lean:448): `¬ PaperGrounded [f, φ]`. -/
theorem model_PF_aaadb (f : PF) (φ : StepProposal)
    (h1 : HollowInference f φ) :
    ¬ PaperGrounded (quillStep f φ) := by
  exact debt_nonempty_of_tag h1

/-- PF-aaadc (item 18; ParrFolio.lean:449): `UnpaidFabrication [f, φ]`. -/
theorem model_PF_aaadc (f : PF) (φ : StepProposal)
    (h1 : AbsentWitness f φ) :
    UnpaidFabrication (quillStep f φ) := by
  exact debt_nonempty_of_tag h1

/-- PF-aaadd (item 19; ParrFolio.lean:450): `Debt (quillStep f φ) ≠ EmptyDebt`. -/
theorem model_PF_aaadd (f : PF) (φ : StepProposal)
    (h1 : BrokenFolioLink f φ) :
    debtOf (quillStep f φ) ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-aaade (item 20; ParrFolio.lean:451): `¬ ValidDerivation [f, φ]`. -/
theorem model_PF_aaade (f : PF) (φ : StepProposal)
    (h1 : UnbackedClaim f φ) :
    ¬ ValidDerivation (quillStep f φ) := by
  exact debt_nonempty_of_tag h1

/-- PF-aaaea (item 21; ParrFolio.lean:452): `Debt (quillStep f φ) ≠ EmptyDebt`. -/
theorem model_PF_aaaea (f : PF) (φ : StepProposal)
    (h1 : FabricatedAttribution f φ) :
    debtOf (quillStep f φ) ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-aaaeb (item 22; ParrFolio.lean:453): `¬ ClosedProof [f, φ]`. -/
theorem model_PF_aaaeb (f : PF) (φ : StepProposal)
    (h1 : MissingProofBody f φ) :
    ¬ ClosedProof (quillStep f φ) := by
  exact debt_nonempty_of_tag h1

/-- PF-aaaec (item 23; ParrFolio.lean:454): `UnpaidFabrication [f, φ]`. -/
theorem model_PF_aaaec (f : PF) (φ : StepProposal)
    (h1 : SpeculativeFolio f φ) :
    UnpaidFabrication (quillStep f φ) := by
  exact debt_nonempty_of_tag h1

/-- PF-aaaed (item 24; ParrFolio.lean:455): `Debt (quillStep f φ) ≠ EmptyDebt`. -/
theorem model_PF_aaaed (f : PF) (φ : StepProposal)
    (h1 : UngroundedConclusion f φ) :
    debtOf (quillStep f φ) ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-aaaee (item 25; ParrFolio.lean:456): `¬ PaperGrounded [f, φ]`. -/
theorem model_PF_aaaee (f : PF) (φ : StepProposal)
    (h1 : FabricatedDerivation f φ) :
    ¬ PaperGrounded (quillStep f φ) := by
  exact debt_nonempty_of_tag h1

/-- PF-aabaa (item 26; ParrFolio.lean:457): `Debt (quillStep f φ) ≠ EmptyDebt`. -/
theorem model_PF_aabaa (f g : PF) (φ : StepProposal)
    (h1 : PalimpsestErasure f g)
    (_h2 : GhostTrace f g φ) :
    debtOf (quillStep f φ) ≠ EmptyDebt := by
  exact debt_nonempty_of_tag (hasTagKind_quillStep_of_left h1.1)

/-- PF-aabab (item 27; ParrFolio.lean:458): `¬ CleanPaper [f]`. -/
theorem model_PF_aabab (f g : PF) (_φ : StepProposal)
    (h1 : ScrapedInk f g) :
    ¬ CleanPaper f := by
  exact debt_nonempty_of_tag h1.1

/-- PF-aabac (item 28; ParrFolio.lean:459): `UnattestedRemainder [f, g]`. -/
theorem model_PF_aabac (f g : PF) (_φ : StepProposal)
    (h1 : OverwrittenFolio f g) :
    UnattestedRemainder f g := by
  exact h1

/-- PF-aabad (item 29; ParrFolio.lean:460): `Debt (quillStep f φ) ≠ EmptyDebt`. -/
theorem model_PF_aabad (f g : PF) (φ : StepProposal)
    (h1 : ErasedPremise f g) :
    debtOf (quillStep f φ) ≠ EmptyDebt := by
  exact debt_nonempty_of_tag (hasTagKind_quillStep_of_left h1.1)

/-- PF-aabae (item 30; ParrFolio.lean:461): `¬ ValidDerivation [f, φ]`. -/
theorem model_PF_aabae (f g : PF) (φ : StepProposal)
    (h1 : UnrepairedPalimpsest f g) :
    ¬ ValidDerivation (quillStep f φ) := by
  exact debt_nonempty_of_tag (hasTagKind_quillStep_of_left h1.1)

/-- PF-aabba (item 31; ParrFolio.lean:462): `Debt (quillStep f φ) ≠ EmptyDebt`. -/
theorem model_PF_aabba (f g : PF) (φ : StepProposal)
    (h1 : HiddenErasure f g) :
    debtOf (quillStep f φ) ≠ EmptyDebt := by
  exact debt_nonempty_of_tag (hasTagKind_quillStep_of_left h1.1)

/-- PF-aabbb (item 32; ParrFolio.lean:463): `¬ PaperGrounded [f, φ]`. -/
theorem model_PF_aabbb (f g : PF) (φ : StepProposal)
    (h1 : MaskedCorrection f g) :
    ¬ PaperGrounded (quillStep f φ) := by
  exact debt_nonempty_of_tag (hasTagKind_quillStep_of_left h1.1)

/-- PF-aabbc (item 33; ParrFolio.lean:464): `UnpaidFabrication [f, φ]`. -/
theorem model_PF_aabbc (f g : PF) (φ : StepProposal)
    (h1 : StrippedJustification f g) :
    UnpaidFabrication (quillStep f φ) := by
  exact debt_nonempty_of_tag (hasTagKind_quillStep_of_left h1.1)

/-- PF-aabbd (item 34; ParrFolio.lean:465): `Debt (quillStep f φ) ≠ EmptyDebt`. -/
theorem model_PF_aabbd (f g : PF) (φ : StepProposal)
    (h1 : SuppressedCounterexample f g) :
    debtOf (quillStep f φ) ≠ EmptyDebt := by
  exact debt_nonempty_of_tag (hasTagKind_quillStep_of_left h1.1)

/-- PF-aabbe (item 35; ParrFolio.lean:466): `¬ ClosedProof [f, φ]`. -/
theorem model_PF_aabbe (f g : PF) (φ : StepProposal)
    (h1 : DeletedHypothesis f g) :
    ¬ ClosedProof (quillStep f φ) := by
  exact debt_nonempty_of_tag (hasTagKind_quillStep_of_left h1.1)

/-- PF-aabca (item 36; ParrFolio.lean:467): `Debt (quillStep f φ) ≠ EmptyDebt`. -/
theorem model_PF_aabca (f g : PF) (φ : StepProposal)
    (h1 : OmittedStep f g) :
    debtOf (quillStep f φ) ≠ EmptyDebt := by
  exact debt_nonempty_of_tag (hasTagKind_quillStep_of_left h1.1)

/-- PF-aabcb (item 37; ParrFolio.lean:468): `¬ ValidDerivation [f, φ]`. -/
theorem model_PF_aabcb (f g : PF) (φ : StepProposal)
    (h1 : TruncatedProof f g) :
    ¬ ValidDerivation (quillStep f φ) := by
  exact debt_nonempty_of_tag (hasTagKind_quillStep_of_left h1.1)

/-- PF-aabcc (item 38; ParrFolio.lean:469): `UnattestedRemainder [f, g]`. -/
theorem model_PF_aabcc (f g : PF) (_φ : StepProposal)
    (h1 : ClippedDerivation f g) :
    UnattestedRemainder f g := by
  exact h1

/-- PF-aabcd (item 39; ParrFolio.lean:470): `Debt (quillStep f φ) ≠ EmptyDebt`. -/
theorem model_PF_aabcd (f g : PF) (φ : StepProposal)
    (h1 : SilentRevision f g) :
    debtOf (quillStep f φ) ≠ EmptyDebt := by
  exact debt_nonempty_of_tag (hasTagKind_quillStep_of_left h1.1)

/-- PF-aabce (item 40; ParrFolio.lean:471): `¬ PaperGrounded [f, φ]`. -/
theorem model_PF_aabce (f g : PF) (φ : StepProposal)
    (h1 : UnrecordedEdit f g) :
    ¬ PaperGrounded (quillStep f φ) := by
  exact debt_nonempty_of_tag (hasTagKind_quillStep_of_left h1.1)

/-- PF-aabda (item 41; ParrFolio.lean:472): `Debt (quillStep f φ) ≠ EmptyDebt`. -/
theorem model_PF_aabda (f g : PF) (φ : StepProposal)
    (h1 : BlurredQuill f g) :
    debtOf (quillStep f φ) ≠ EmptyDebt := by
  exact debt_nonempty_of_tag (hasTagKind_quillStep_of_left h1.1)

/-- PF-aabdb (item 42; ParrFolio.lean:473): `¬ ClosedProof [f, φ]`. -/
theorem model_PF_aabdb (f g : PF) (φ : StepProposal)
    (h1 : FadedInscription f g) :
    ¬ ClosedProof (quillStep f φ) := by
  exact debt_nonempty_of_tag (hasTagKind_quillStep_of_left h1.1)

/-- PF-aabdc (item 43; ParrFolio.lean:474): `UnpaidFabrication [f, φ]`. -/
theorem model_PF_aabdc (f g : PF) (φ : StepProposal)
    (h1 : IllegibleBridge f g) :
    UnpaidFabrication (quillStep f φ) := by
  exact debt_nonempty_of_tag (hasTagKind_quillStep_of_left h1.1)

/-- PF-aabdd (item 44; ParrFolio.lean:475): `Debt (quillStep f φ) ≠ EmptyDebt`. -/
theorem model_PF_aabdd (f g : PF) (φ : StepProposal)
    (h1 : BleachedFolio f g) :
    debtOf (quillStep f φ) ≠ EmptyDebt := by
  exact debt_nonempty_of_tag (hasTagKind_quillStep_of_left h1.1)

/-- PF-aabde (item 45; ParrFolio.lean:476): `¬ ValidDerivation [f, φ]`. -/
theorem model_PF_aabde (f g : PF) (φ : StepProposal)
    (h1 : RedactedLemma f g) :
    ¬ ValidDerivation (quillStep f φ) := by
  exact debt_nonempty_of_tag (hasTagKind_quillStep_of_left h1.1)

/-- PF-aabea (item 46; ParrFolio.lean:477): `Debt (quillStep f φ) ≠ EmptyDebt`. -/
theorem model_PF_aabea (f g : PF) (φ : StepProposal)
    (h1 : SmudgedProof f g) :
    debtOf (quillStep f φ) ≠ EmptyDebt := by
  exact debt_nonempty_of_tag (hasTagKind_quillStep_of_left h1.1)

/-- PF-aabeb (item 47; ParrFolio.lean:478): `¬ PaperGrounded [f, φ]`. -/
theorem model_PF_aabeb (f g : PF) (φ : StepProposal)
    (h1 : ScorchedMargin f g) :
    ¬ PaperGrounded (quillStep f φ) := by
  exact debt_nonempty_of_tag (hasTagKind_quillStep_of_left h1.1)

/-- PF-aabec (item 48; ParrFolio.lean:479): `UnattestedRemainder [f, g]`. -/
theorem model_PF_aabec (f g : PF) (_φ : StepProposal)
    (h1 : TornFolio f g) :
    UnattestedRemainder f g := by
  exact h1

/-- PF-aabed (item 49; ParrFolio.lean:480): `Debt (quillStep f φ) ≠ EmptyDebt`. -/
theorem model_PF_aabed (f g : PF) (φ : StepProposal)
    (h1 : SeveredMargin f g) :
    debtOf (quillStep f φ) ≠ EmptyDebt := by
  exact debt_nonempty_of_tag (hasTagKind_quillStep_of_left h1.1)

/-- PF-aabee (item 50; ParrFolio.lean:481): `¬ ClosedProof [f, φ]`. -/
theorem model_PF_aabee (f g : PF) (φ : StepProposal)
    (h1 : UnhealedPalimpsest f g) :
    ¬ ClosedProof (quillStep f φ) := by
  exact debt_nonempty_of_tag (hasTagKind_quillStep_of_left h1.1)

/-- PF-aacaa (item 51; ParrFolio.lean:482): `Debt (quillWeld c d) ≠ EmptyDebt`. -/
theorem model_PF_aacaa (c d _φ : PF)
    (_h1 : QuillWeld c d)
    (h2 : Clash c d) :
    debtOf (quillWeld c d) ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h2

/-- PF-aacab (item 52; ParrFolio.lean:483): `¬ ValidDerivation [φ]`. -/
theorem model_PF_aacab (c d _φ : PF)
    (h1 : BrokenSeam c d) :
    ¬ ValidDerivation (quillWeld c d) := by
  exact debt_nonempty_of_tag h1

/-- PF-aacac (item 53; ParrFolio.lean:484): `UnpaidFabrication [φ]`. -/
theorem model_PF_aacac (c d _φ : PF)
    (h1 : UnalignedQuill c d) :
    UnpaidFabrication (quillWeld c d) := by
  exact debt_nonempty_of_tag (hasTagKind_quillWeld_of_left h1.1)

/-- PF-aacad (item 54; ParrFolio.lean:485): `Debt (quillWeld c d) ≠ EmptyDebt`. -/
theorem model_PF_aacad (c d _φ : PF)
    (h1 : SkewedFolioWeld c d) :
    debtOf (quillWeld c d) ≠ EmptyDebt := by
  exact debt_nonempty_of_tag (hasTagKind_quillWeld_of_left h1.1)

/-- PF-aacae (item 55; ParrFolio.lean:486): `¬ PaperGrounded [φ]`. -/
theorem model_PF_aacae (c d _φ : PF)
    (h1 : DisjointMargin c d) :
    ¬ PaperGrounded (quillWeld c d) := by
  exact debt_nonempty_of_tag (hasTagKind_quillWeld_of_left h1.1)

/-- PF-aacba (item 56; ParrFolio.lean:487): `Debt (quillWeld c d) ≠ EmptyDebt`. -/
theorem model_PF_aacba (c d _φ : PF)
    (h1 : PrematureWeld c d) :
    debtOf (quillWeld c d) ≠ EmptyDebt := by
  exact debt_nonempty_of_tag (hasTagKind_quillWeld_of_left h1.1)

/-- PF-aacbb (item 57; ParrFolio.lean:488): `¬ ClosedProof [φ]`. -/
theorem model_PF_aacbb (c d _φ : PF)
    (h1 : UnprovedBridge c d) :
    ¬ ClosedProof (quillWeld c d) := by
  exact debt_nonempty_of_tag (hasTagKind_quillWeld_of_left h1.1)

/-- PF-aacbc (item 58; ParrFolio.lean:489): `UnpaidFabrication [φ]`. -/
theorem model_PF_aacbc (c d _φ : PF)
    (h1 : FalseSeam c d) :
    UnpaidFabrication (quillWeld c d) := by
  exact debt_nonempty_of_tag (hasTagKind_quillWeld_of_left h1.1)

/-- PF-aacbd (item 59; ParrFolio.lean:490): `Debt (quillWeld c d) ≠ EmptyDebt`. -/
theorem model_PF_aacbd (c d _φ : PF)
    (h1 : ContradictoryFolio c d) :
    debtOf (quillWeld c d) ≠ EmptyDebt := by
  exact debt_nonempty_of_tag (hasTagKind_quillWeld_of_left h1.1)

/-- PF-aacbe (item 60; ParrFolio.lean:491): `¬ ValidDerivation [φ]`. -/
theorem model_PF_aacbe (c d _φ : PF)
    (h1 : HollowWeld c d) :
    ¬ ValidDerivation (quillWeld c d) := by
  exact debt_nonempty_of_tag (hasTagKind_quillWeld_of_left h1.1)

/-- PF-aacca (item 61; ParrFolio.lean:492): `Debt (quillWeld c d) ≠ EmptyDebt`. -/
theorem model_PF_aacca (c d _φ : PF)
    (h1 : SyntheticJoin c d) :
    debtOf (quillWeld c d) ≠ EmptyDebt := by
  exact debt_nonempty_of_tag (hasTagKind_quillWeld_of_left h1.1)

/-- PF-aaccb (item 62; ParrFolio.lean:493): `¬ PaperGrounded [φ]`. -/
theorem model_PF_aaccb (c d _φ : PF)
    (h1 : UnverifiedGlue c d) :
    ¬ PaperGrounded (quillWeld c d) := by
  exact debt_nonempty_of_tag (hasTagKind_quillWeld_of_left h1.1)

/-- PF-aaccc (item 63; ParrFolio.lean:494): `UnpaidFabrication [φ]`. -/
theorem model_PF_aaccc (c d _φ : PF)
    (h1 : ForcedFolioJoin c d) :
    UnpaidFabrication (quillWeld c d) := by
  exact debt_nonempty_of_tag (hasTagKind_quillWeld_of_left h1.1)

/-- PF-aaccd (item 64; ParrFolio.lean:495): `Debt (quillWeld c d) ≠ EmptyDebt`. -/
theorem model_PF_aaccd (c d _φ : PF)
    (h1 : MismatchedCarrier c d) :
    debtOf (quillWeld c d) ≠ EmptyDebt := by
  exact debt_nonempty_of_tag (hasTagKind_quillWeld_of_left h1.1)

/-- PF-aacce (item 65; ParrFolio.lean:496): `¬ ClosedProof [φ]`. -/
theorem model_PF_aacce (c d _φ : PF)
    (h1 : UncheckedComposition c d) :
    ¬ ClosedProof (quillWeld c d) := by
  exact debt_nonempty_of_tag (hasTagKind_quillWeld_of_left h1.1)

/-- PF-aacda (item 66; ParrFolio.lean:497): `Debt (quillWeld c d) ≠ EmptyDebt`. -/
theorem model_PF_aacda (c d _φ : PF)
    (h1 : PhantomWeld c d) :
    debtOf (quillWeld c d) ≠ EmptyDebt := by
  exact debt_nonempty_of_tag (hasTagKind_quillWeld_of_left h1.1)

/-- PF-aacdb (item 67; ParrFolio.lean:498): `¬ ValidDerivation [φ]`. -/
theorem model_PF_aacdb (c d _φ : PF)
    (h1 : UnanchoredLink c d) :
    ¬ ValidDerivation (quillWeld c d) := by
  exact debt_nonempty_of_tag (hasTagKind_quillWeld_of_left h1.1)

/-- PF-aacdc (item 68; ParrFolio.lean:499): `UnpaidFabrication [φ]`. -/
theorem model_PF_aacdc (c d _φ : PF)
    (h1 : DriftFolioJoin c d) :
    UnpaidFabrication (quillWeld c d) := by
  exact debt_nonempty_of_tag (hasTagKind_quillWeld_of_left h1.1)

/-- PF-aacdd (item 69; ParrFolio.lean:500): `Debt (quillWeld c d) ≠ EmptyDebt`. -/
theorem model_PF_aacdd (c d _φ : PF)
    (h1 : FracturedChain c d) :
    debtOf (quillWeld c d) ≠ EmptyDebt := by
  exact debt_nonempty_of_tag (hasTagKind_quillWeld_of_left h1.1)

/-- PF-aacde (item 70; ParrFolio.lean:501): `¬ PaperGrounded [φ]`. -/
theorem model_PF_aacde (c d _φ : PF)
    (h1 : UnsettledGlue c d) :
    ¬ PaperGrounded (quillWeld c d) := by
  exact debt_nonempty_of_tag (hasTagKind_quillWeld_of_left h1.1)

/-- PF-aacea (item 71; ParrFolio.lean:502): `Debt (quillWeld c d) ≠ EmptyDebt`. -/
theorem model_PF_aacea (c d _φ : PF)
    (h1 : LooseFolioSeam c d) :
    debtOf (quillWeld c d) ≠ EmptyDebt := by
  exact debt_nonempty_of_tag (hasTagKind_quillWeld_of_left h1.1)

/-- PF-aaceb (item 72; ParrFolio.lean:503): `¬ ClosedProof [φ]`. -/
theorem model_PF_aaceb (c d _φ : PF)
    (h1 : UngroundedBridge c d) :
    ¬ ClosedProof (quillWeld c d) := by
  exact debt_nonempty_of_tag (hasTagKind_quillWeld_of_left h1.1)

/-- PF-aacec (item 73; ParrFolio.lean:504): `UnpaidFabrication [φ]`. -/
theorem model_PF_aacec (c d _φ : PF)
    (h1 : PremiseGap c d) :
    UnpaidFabrication (quillWeld c d) := by
  exact debt_nonempty_of_tag (hasTagKind_quillWeld_of_left h1.1)

/-- PF-aaced (item 74; ParrFolio.lean:505): `Debt (quillWeld c d) ≠ EmptyDebt`. -/
theorem model_PF_aaced (c d _φ : PF)
    (h1 : RupturedFolio c d) :
    debtOf (quillWeld c d) ≠ EmptyDebt := by
  exact debt_nonempty_of_tag (hasTagKind_quillWeld_of_left h1.1)

/-- PF-aacee (item 75; ParrFolio.lean:506): `¬ ValidDerivation [φ]`. -/
theorem model_PF_aacee (c d _φ : PF)
    (h1 : UnclosedWeld c d) :
    ¬ ValidDerivation (quillWeld c d) := by
  exact debt_nonempty_of_tag (hasTagKind_quillWeld_of_left h1.1)

/-- PF-aadaa (item 76; ParrFolio.lean:507): `Debt (sealStep σ φ) ≠ EmptyDebt`. -/
theorem model_PF_aadaa (σ : String) (vacuous : Bool) (φ : PF)
    (h1 : VacuousSeal σ vacuous)
    (_h2 : Asserts σ φ) :
    debtOf (sealStep σ vacuous φ) ≠ EmptyDebt := by
  have hv : vacuous = true := h1
  intro hE
  simp [ValidDerivation, PaperGrounded, ClosedProof, CleanPaper, UnpaidFabrication, debtOf, sealStep, hv, EmptyDebt] at hE

/-- PF-aadab (item 77; ParrFolio.lean:508): `¬ PaperGrounded [φ]`. -/
theorem model_PF_aadab (σ : String) (_vacuous : Bool) (φ : PF)
    (h1 : TrivialAssertion φ)
    (_h2 : UnsealedProof σ φ) :
    ¬ PaperGrounded φ := by
  exact debt_nonempty_of_tag h1

/-- PF-aadac (item 78; ParrFolio.lean:509): `UnpaidFabrication [φ]`. -/
theorem model_PF_aadac (σ : String) (vacuous : Bool) (φ : PF)
    (h1 : ForgedSeal σ vacuous) :
    UnpaidFabrication (sealStep σ vacuous φ) := by
  have hv : vacuous = true := h1
  intro hE
  simp [ValidDerivation, PaperGrounded, ClosedProof, CleanPaper, UnpaidFabrication, debtOf, sealStep, hv, EmptyDebt] at hE

/-- PF-aadad (item 79; ParrFolio.lean:510): `Debt (sealStep σ φ) ≠ EmptyDebt`. -/
theorem model_PF_aadad (σ : String) (vacuous : Bool) (φ : PF)
    (h1 : UnverifiedStamp σ vacuous) :
    debtOf (sealStep σ vacuous φ) ≠ EmptyDebt := by
  have hv : vacuous = true := h1
  intro hE
  simp [ValidDerivation, PaperGrounded, ClosedProof, CleanPaper, UnpaidFabrication, debtOf, sealStep, hv, EmptyDebt] at hE

/-- PF-aadae (item 80; ParrFolio.lean:511): `¬ ValidDerivation [φ]`. -/
theorem model_PF_aadae (σ : String) (vacuous : Bool) (φ : PF)
    (h1 : DetachedSeal σ vacuous) :
    ¬ ValidDerivation (sealStep σ vacuous φ) := by
  have hv : vacuous = true := h1
  intro hE
  simp [ValidDerivation, PaperGrounded, ClosedProof, CleanPaper, UnpaidFabrication, debtOf, sealStep, hv, EmptyDebt] at hE

/-- PF-aadba (item 81; ParrFolio.lean:512): `Debt (sealStep σ φ) ≠ EmptyDebt`. -/
theorem model_PF_aadba (σ : String) (vacuous : Bool) (φ : PF)
    (h1 : PrematureSeal σ vacuous) :
    debtOf (sealStep σ vacuous φ) ≠ EmptyDebt := by
  have hv : vacuous = true := h1
  intro hE
  simp [ValidDerivation, PaperGrounded, ClosedProof, CleanPaper, UnpaidFabrication, debtOf, sealStep, hv, EmptyDebt] at hE

/-- PF-aadbb (item 82; ParrFolio.lean:513): `¬ ClosedProof [φ]`. -/
theorem model_PF_aadbb (σ : String) (vacuous : Bool) (φ : PF)
    (h1 : CosmeticSeal σ vacuous) :
    ¬ ClosedProof (sealStep σ vacuous φ) := by
  have hv : vacuous = true := h1
  intro hE
  simp [ValidDerivation, PaperGrounded, ClosedProof, CleanPaper, UnpaidFabrication, debtOf, sealStep, hv, EmptyDebt] at hE

/-- PF-aadbc (item 83; ParrFolio.lean:514): `UnpaidFabrication [φ]`. -/
theorem model_PF_aadbc (_σ : String) (_vacuous : Bool) (φ : PF)
    (h1 : TautologicalClaim φ) :
    UnpaidFabrication φ := by
  exact debt_nonempty_of_tag h1

/-- PF-aadbd (item 84; ParrFolio.lean:515): `Debt (sealStep σ φ) ≠ EmptyDebt`. -/
theorem model_PF_aadbd (σ : String) (vacuous : Bool) (φ : PF)
    (h1 : HollowSeal σ vacuous) :
    debtOf (sealStep σ vacuous φ) ≠ EmptyDebt := by
  have hv : vacuous = true := h1
  intro hE
  simp [ValidDerivation, PaperGrounded, ClosedProof, CleanPaper, UnpaidFabrication, debtOf, sealStep, hv, EmptyDebt] at hE

/-- PF-aadbe (item 85; ParrFolio.lean:516): `¬ PaperGrounded [φ]`. -/
theorem model_PF_aadbe (σ : String) (vacuous : Bool) (φ : PF)
    (h1 : UncheckedStamp σ vacuous) :
    ¬ PaperGrounded (sealStep σ vacuous φ) := by
  have hv : vacuous = true := h1
  intro hE
  simp [ValidDerivation, PaperGrounded, ClosedProof, CleanPaper, UnpaidFabrication, debtOf, sealStep, hv, EmptyDebt] at hE

/-- PF-aadca (item 86; ParrFolio.lean:517): `Debt (sealStep σ φ) ≠ EmptyDebt`. -/
theorem model_PF_aadca (σ : String) (vacuous : Bool) (φ : PF)
    (h1 : PhantomSeal σ vacuous) :
    debtOf (sealStep σ vacuous φ) ≠ EmptyDebt := by
  have hv : vacuous = true := h1
  intro hE
  simp [ValidDerivation, PaperGrounded, ClosedProof, CleanPaper, UnpaidFabrication, debtOf, sealStep, hv, EmptyDebt] at hE

/-- PF-aadcb (item 87; ParrFolio.lean:518): `¬ ValidDerivation [φ]`. -/
theorem model_PF_aadcb (σ : String) (vacuous : Bool) (φ : PF)
    (h1 : StaleSeal σ vacuous) :
    ¬ ValidDerivation (sealStep σ vacuous φ) := by
  have hv : vacuous = true := h1
  intro hE
  simp [ValidDerivation, PaperGrounded, ClosedProof, CleanPaper, UnpaidFabrication, debtOf, sealStep, hv, EmptyDebt] at hE

/-- PF-aadcc (item 88; ParrFolio.lean:519): `UnpaidFabrication [φ]`. -/
theorem model_PF_aadcc (σ : String) (vacuous : Bool) (φ : PF)
    (h1 : OverclaimedSeal σ vacuous) :
    UnpaidFabrication (sealStep σ vacuous φ) := by
  have hv : vacuous = true := h1
  intro hE
  simp [ValidDerivation, PaperGrounded, ClosedProof, CleanPaper, UnpaidFabrication, debtOf, sealStep, hv, EmptyDebt] at hE

/-- PF-aadcd (item 89; ParrFolio.lean:520): `Debt (sealStep σ φ) ≠ EmptyDebt`. -/
theorem model_PF_aadcd (σ : String) (vacuous : Bool) (φ : PF)
    (h1 : BrokenWax σ vacuous) :
    debtOf (sealStep σ vacuous φ) ≠ EmptyDebt := by
  have hv : vacuous = true := h1
  intro hE
  simp [ValidDerivation, PaperGrounded, ClosedProof, CleanPaper, UnpaidFabrication, debtOf, sealStep, hv, EmptyDebt] at hE

/-- PF-aadce (item 90; ParrFolio.lean:521): `¬ ClosedProof [φ]`. -/
theorem model_PF_aadce (σ : String) (vacuous : Bool) (φ : PF)
    (h1 : UnprovenSeal σ vacuous) :
    ¬ ClosedProof (sealStep σ vacuous φ) := by
  have hv : vacuous = true := h1
  intro hE
  simp [ValidDerivation, PaperGrounded, ClosedProof, CleanPaper, UnpaidFabrication, debtOf, sealStep, hv, EmptyDebt] at hE

/-- PF-aadda (item 91; ParrFolio.lean:522): `Debt (sealStep σ φ) ≠ EmptyDebt`. -/
theorem model_PF_aadda (σ : String) (vacuous : Bool) (φ : PF)
    (h1 : ReusedSeal σ vacuous) :
    debtOf (sealStep σ vacuous φ) ≠ EmptyDebt := by
  have hv : vacuous = true := h1
  intro hE
  simp [ValidDerivation, PaperGrounded, ClosedProof, CleanPaper, UnpaidFabrication, debtOf, sealStep, hv, EmptyDebt] at hE

/-- PF-aaddb (item 92; ParrFolio.lean:523): `¬ PaperGrounded [φ]`. -/
theorem model_PF_aaddb (σ : String) (vacuous : Bool) (φ : PF)
    (h1 : UnanchoredSeal σ vacuous) :
    ¬ PaperGrounded (sealStep σ vacuous φ) := by
  have hv : vacuous = true := h1
  intro hE
  simp [ValidDerivation, PaperGrounded, ClosedProof, CleanPaper, UnpaidFabrication, debtOf, sealStep, hv, EmptyDebt] at hE

/-- PF-aaddc (item 93; ParrFolio.lean:524): `UnpaidFabrication [φ]`. -/
theorem model_PF_aaddc (σ : String) (vacuous : Bool) (φ : PF)
    (h1 : AmbiguousStamp σ vacuous) :
    UnpaidFabrication (sealStep σ vacuous φ) := by
  have hv : vacuous = true := h1
  intro hE
  simp [ValidDerivation, PaperGrounded, ClosedProof, CleanPaper, UnpaidFabrication, debtOf, sealStep, hv, EmptyDebt] at hE

/-- PF-aaddd (item 94; ParrFolio.lean:525): `Debt (sealStep σ φ) ≠ EmptyDebt`. -/
theorem model_PF_aaddd (σ : String) (vacuous : Bool) (φ : PF)
    (h1 : VoidAttestation σ vacuous) :
    debtOf (sealStep σ vacuous φ) ≠ EmptyDebt := by
  have hv : vacuous = true := h1
  intro hE
  simp [ValidDerivation, PaperGrounded, ClosedProof, CleanPaper, UnpaidFabrication, debtOf, sealStep, hv, EmptyDebt] at hE

/-- PF-aadde (item 95; ParrFolio.lean:526): `¬ ValidDerivation [φ]`. -/
theorem model_PF_aadde (σ : String) (vacuous : Bool) (φ : PF)
    (h1 : UnexaminedSeal σ vacuous) :
    ¬ ValidDerivation (sealStep σ vacuous φ) := by
  have hv : vacuous = true := h1
  intro hE
  simp [ValidDerivation, PaperGrounded, ClosedProof, CleanPaper, UnpaidFabrication, debtOf, sealStep, hv, EmptyDebt] at hE

/-- PF-aadea (item 96; ParrFolio.lean:527): `Debt (sealStep σ φ) ≠ EmptyDebt`. -/
theorem model_PF_aadea (σ : String) (vacuous : Bool) (φ : PF)
    (h1 : BluffedSeal σ vacuous) :
    debtOf (sealStep σ vacuous φ) ≠ EmptyDebt := by
  have hv : vacuous = true := h1
  intro hE
  simp [ValidDerivation, PaperGrounded, ClosedProof, CleanPaper, UnpaidFabrication, debtOf, sealStep, hv, EmptyDebt] at hE

/-- PF-aadeb (item 97; ParrFolio.lean:528): `¬ ClosedProof [φ]`. -/
theorem model_PF_aadeb (σ : String) (vacuous : Bool) (φ : PF)
    (h1 : FalseAttestation σ vacuous) :
    ¬ ClosedProof (sealStep σ vacuous φ) := by
  have hv : vacuous = true := h1
  intro hE
  simp [ValidDerivation, PaperGrounded, ClosedProof, CleanPaper, UnpaidFabrication, debtOf, sealStep, hv, EmptyDebt] at hE

/-- PF-aadec (item 98; ParrFolio.lean:529): `UnpaidFabrication [φ]`. -/
theorem model_PF_aadec (σ : String) (vacuous : Bool) (φ : PF)
    (h1 : UngroundedStamp σ vacuous) :
    UnpaidFabrication (sealStep σ vacuous φ) := by
  have hv : vacuous = true := h1
  intro hE
  simp [ValidDerivation, PaperGrounded, ClosedProof, CleanPaper, UnpaidFabrication, debtOf, sealStep, hv, EmptyDebt] at hE

/-- PF-aaded (item 99; ParrFolio.lean:530): `Debt (sealStep σ φ) ≠ EmptyDebt`. -/
theorem model_PF_aaded (σ : String) (vacuous : Bool) (φ : PF)
    (h1 : PaperlessSeal σ vacuous) :
    debtOf (sealStep σ vacuous φ) ≠ EmptyDebt := by
  have hv : vacuous = true := h1
  intro hE
  simp [ValidDerivation, PaperGrounded, ClosedProof, CleanPaper, UnpaidFabrication, debtOf, sealStep, hv, EmptyDebt] at hE

/-- PF-aadee (item 100; ParrFolio.lean:531): `¬ PaperGrounded [φ]`. -/
theorem model_PF_aadee (σ : String) (vacuous : Bool) (φ : PF)
    (h1 : UnclosedSeal σ vacuous) :
    ¬ PaperGrounded (sealStep σ vacuous φ) := by
  have hv : vacuous = true := h1
  intro hE
  simp [ValidDerivation, PaperGrounded, ClosedProof, CleanPaper, UnpaidFabrication, debtOf, sealStep, hv, EmptyDebt] at hE

/-- PF-aaeaa (item 101; ParrFolio.lean:532): `Debt x ≠ EmptyDebt`. -/
theorem model_PF_aaeaa (x : PF)
    (h1 : InvertedAttribution x)
    (_h2 : ParchmentTwist x) :
    debtOf x ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-aaeab (item 102; ParrFolio.lean:533): `¬ ValidDerivation [x]`. -/
theorem model_PF_aaeab (x : PF)
    (h1 : MisattributedClaim x) :
    ¬ ValidDerivation x := by
  exact debt_nonempty_of_tag h1

/-- PF-aaeac (item 103; ParrFolio.lean:534): `UnpaidFabrication [x]`. -/
theorem model_PF_aaeac (x : PF)
    (h1 : SwappedAuthorship x) :
    UnpaidFabrication x := by
  exact debt_nonempty_of_tag h1

/-- PF-aaead (item 104; ParrFolio.lean:535): `Debt x ≠ EmptyDebt`. -/
theorem model_PF_aaead (x : PF)
    (h1 : TwistedPremise x) :
    debtOf x ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-aaeae (item 105; ParrFolio.lean:536): `¬ PaperGrounded [x]`. -/
theorem model_PF_aaeae (x : PF)
    (h1 : FlippedConverse x) :
    ¬ PaperGrounded x := by
  exact debt_nonempty_of_tag h1

/-- PF-aaeba (item 106; ParrFolio.lean:537): `Debt x ≠ EmptyDebt`. -/
theorem model_PF_aaeba (x : PF)
    (h1 : UnverifiedTwist x) :
    debtOf x ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-aaebb (item 107; ParrFolio.lean:538): `¬ ClosedProof [x]`. -/
theorem model_PF_aaebb (x : PF)
    (h1 : SpeciousConverse x) :
    ¬ ClosedProof x := by
  exact debt_nonempty_of_tag h1

/-- PF-aaebc (item 108; ParrFolio.lean:539): `UnpaidFabrication [x]`. -/
theorem model_PF_aaebc (x : PF)
    (h1 : ReversedFolio x) :
    UnpaidFabrication x := by
  exact debt_nonempty_of_tag h1

/-- PF-aaebd (item 109; ParrFolio.lean:540): `Debt x ≠ EmptyDebt`. -/
theorem model_PF_aaebd (x : PF)
    (h1 : DistortedProvenance x) :
    debtOf x ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-aaebe (item 110; ParrFolio.lean:541): `¬ ValidDerivation [x]`. -/
theorem model_PF_aaebe (x : PF)
    (h1 : UncheckedTwist x) :
    ¬ ValidDerivation x := by
  exact debt_nonempty_of_tag h1

/-- PF-aaeca (item 111; ParrFolio.lean:542): `Debt x ≠ EmptyDebt`. -/
theorem model_PF_aaeca (x : PF)
    (h1 : FalseProvenance x) :
    debtOf x ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-aaecb (item 112; ParrFolio.lean:543): `¬ PaperGrounded [x]`. -/
theorem model_PF_aaecb (x : PF)
    (h1 : HollowAttribution x) :
    ¬ PaperGrounded x := by
  exact debt_nonempty_of_tag h1

/-- PF-aaecc (item 113; ParrFolio.lean:544): `UnpaidFabrication [x]`. -/
theorem model_PF_aaecc (x : PF)
    (h1 : GhostAuthor x) :
    UnpaidFabrication x := by
  exact debt_nonempty_of_tag h1

/-- PF-aaecd (item 114; ParrFolio.lean:545): `Debt x ≠ EmptyDebt`. -/
theorem model_PF_aaecd (x : PF)
    (h1 : DisplacedClaim x) :
    debtOf x ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-aaece (item 115; ParrFolio.lean:546): `¬ ClosedProof [x]`. -/
theorem model_PF_aaece (x : PF)
    (h1 : UnprovedConverse x) :
    ¬ ClosedProof x := by
  exact debt_nonempty_of_tag h1

/-- PF-aaeda (item 116; ParrFolio.lean:547): `Debt x ≠ EmptyDebt`. -/
theorem model_PF_aaeda (x : PF)
    (h1 : FabricatedOrigin x) :
    debtOf x ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-aaedb (item 117; ParrFolio.lean:548): `¬ ValidDerivation [x]`. -/
theorem model_PF_aaedb (x : PF)
    (h1 : SkewedAttribution x) :
    ¬ ValidDerivation x := by
  exact debt_nonempty_of_tag h1

/-- PF-aaedc (item 118; ParrFolio.lean:549): `UnpaidFabrication [x]`. -/
theorem model_PF_aaedc (x : PF)
    (h1 : PhantomOrigin x) :
    UnpaidFabrication x := by
  exact debt_nonempty_of_tag h1

/-- PF-aaedd (item 119; ParrFolio.lean:550): `Debt x ≠ EmptyDebt`. -/
theorem model_PF_aaedd (x : PF)
    (h1 : UngroundedTwist x) :
    debtOf x ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-aaede (item 120; ParrFolio.lean:551): `¬ PaperGrounded [x]`. -/
theorem model_PF_aaede (x : PF)
    (h1 : SeveredProvenance x) :
    ¬ PaperGrounded x := by
  exact debt_nonempty_of_tag h1

/-- PF-aaeea (item 121; ParrFolio.lean:552): `Debt x ≠ EmptyDebt`. -/
theorem model_PF_aaeea (x : PF)
    (h1 : UnclosedTwist x) :
    debtOf x ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-aaeeb (item 122; ParrFolio.lean:553): `¬ ClosedProof [x]`. -/
theorem model_PF_aaeeb (x : PF)
    (h1 : BorrowedClaim x) :
    ¬ ClosedProof x := by
  exact debt_nonempty_of_tag h1

/-- PF-aaeec (item 123; ParrFolio.lean:554): `UnpaidFabrication [x]`. -/
theorem model_PF_aaeec (x : PF)
    (h1 : UnverifiedAuthorship x) :
    UnpaidFabrication x := by
  exact debt_nonempty_of_tag h1

/-- PF-aaeed (item 124; ParrFolio.lean:555): `Debt x ≠ EmptyDebt`. -/
theorem model_PF_aaeed (x : PF)
    (h1 : SpoofedOrigin x) :
    debtOf x ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-aaeee (item 125; ParrFolio.lean:556): `¬ ValidDerivation [x]`. -/
theorem model_PF_aaeee (x : PF)
    (h1 : UnprovedOrigin x) :
    ¬ ValidDerivation x := by
  exact debt_nonempty_of_tag h1

/-- PF-abaaa (item 126; ParrFolio.lean:557): `Debt (fibreJoin a b) ≠ EmptyDebt`. -/
theorem model_PF_abaaa (a b : PF)
    (_h1 : MarginaliaFibre a b)
    (h2 : HasDebt a) :
    debtOf (fibreJoin a b) ≠ EmptyDebt := by
  intro hE
  apply h2
  simp only [debtOf, fibreJoin, EmptyDebt] at hE
  exact (List.append_eq_nil_iff.mp hE).1

/-- PF-abaab (item 127; ParrFolio.lean:558): `Debt (fibreJoin a b) ≠ EmptyDebt`. -/
theorem model_PF_abaab (a b : PF)
    (_h1 : MarginaliaFibre a b)
    (h2 : HasDebt b) :
    debtOf (fibreJoin a b) ≠ EmptyDebt := by
  intro hE
  apply h2
  simp only [debtOf, fibreJoin, EmptyDebt] at hE
  exact (List.append_eq_nil_iff.mp hE).2

/-- PF-abaac (item 128; ParrFolio.lean:559): `¬ PaperGrounded [a]`. -/
theorem model_PF_abaac (a b : PF)
    (h1 : UnanchoredGloss a b) :
    ¬ PaperGrounded a := by
  exact debt_nonempty_of_tag h1.1

/-- PF-abaad (item 129; ParrFolio.lean:560): `UnpaidFabrication [b]`. -/
theorem model_PF_abaad (a b : PF)
    (h1 : FloatingScholium a b) :
    UnpaidFabrication b := by
  exact debt_nonempty_of_tag h1.2

/-- PF-abaae (item 130; ParrFolio.lean:561): `¬ ClosedProof [a]`. -/
theorem model_PF_abaae (a b : PF)
    (h1 : DisconnectedNote a b) :
    ¬ ClosedProof a := by
  exact debt_nonempty_of_tag h1.1

/-- PF-ababa (item 131; ParrFolio.lean:562): `Debt (fibreJoin a b) ≠ EmptyDebt`. -/
theorem model_PF_ababa (a b : PF)
    (h1 : ExtraneousGloss a b) :
    debtOf (fibreJoin a b) ≠ EmptyDebt := by
  exact debt_nonempty_of_tag (hasTagKind_fibreJoin_of_left h1.1)

/-- PF-ababb (item 132; ParrFolio.lean:563): `¬ ValidDerivation [b]`. -/
theorem model_PF_ababb (a b : PF)
    (h1 : UnprovedGloss a b) :
    ¬ ValidDerivation b := by
  exact debt_nonempty_of_tag h1.2

/-- PF-ababc (item 133; ParrFolio.lean:564): `UnpaidFabrication [a]`. -/
theorem model_PF_ababc (a b : PF)
    (h1 : CircularGloss a b) :
    UnpaidFabrication a := by
  exact debt_nonempty_of_tag h1.1

/-- PF-ababd (item 134; ParrFolio.lean:565): `Debt (fibreJoin a b) ≠ EmptyDebt`. -/
theorem model_PF_ababd (a b : PF)
    (h1 : FabricatedNote a b) :
    debtOf (fibreJoin a b) ≠ EmptyDebt := by
  exact debt_nonempty_of_tag (hasTagKind_fibreJoin_of_left h1.1)

/-- PF-ababe (item 135; ParrFolio.lean:566): `¬ PaperGrounded [b]`. -/
theorem model_PF_ababe (a b : PF)
    (h1 : LooseGloss a b) :
    ¬ PaperGrounded b := by
  exact debt_nonempty_of_tag h1.2

/-- PF-abaca (item 136; ParrFolio.lean:567): `Debt (fibreJoin a b) ≠ EmptyDebt`. -/
theorem model_PF_abaca (a b : PF)
    (h1 : OrphanGloss a b) :
    debtOf (fibreJoin a b) ≠ EmptyDebt := by
  exact debt_nonempty_of_tag (hasTagKind_fibreJoin_of_left h1.1)

/-- PF-abacb (item 137; ParrFolio.lean:568): `¬ ClosedProof [a]`. -/
theorem model_PF_abacb (a b : PF)
    (h1 : UngroundedNote a b) :
    ¬ ClosedProof a := by
  exact debt_nonempty_of_tag h1.1

/-- PF-abacc (item 138; ParrFolio.lean:569): `UnpaidFabrication [b]`. -/
theorem model_PF_abacc (a b : PF)
    (h1 : BlankGloss a b) :
    UnpaidFabrication b := by
  exact debt_nonempty_of_tag h1.2

/-- PF-abacd (item 139; ParrFolio.lean:570): `Debt (fibreJoin a b) ≠ EmptyDebt`. -/
theorem model_PF_abacd (a b : PF)
    (h1 : SpuriousNote a b) :
    debtOf (fibreJoin a b) ≠ EmptyDebt := by
  exact debt_nonempty_of_tag (hasTagKind_fibreJoin_of_left h1.1)

/-- PF-abace (item 140; ParrFolio.lean:571): `¬ ValidDerivation [a]`. -/
theorem model_PF_abace (a b : PF)
    (h1 : BrokenGloss a b) :
    ¬ ValidDerivation a := by
  exact debt_nonempty_of_tag h1.1

/-- PF-abada (item 141; ParrFolio.lean:572): `Debt (fibreJoin a b) ≠ EmptyDebt`. -/
theorem model_PF_abada (a b : PF)
    (h1 : UncheckedNote a b) :
    debtOf (fibreJoin a b) ≠ EmptyDebt := by
  exact debt_nonempty_of_tag (hasTagKind_fibreJoin_of_left h1.1)

/-- PF-abadb (item 142; ParrFolio.lean:573): `¬ PaperGrounded [b]`. -/
theorem model_PF_abadb (a b : PF)
    (h1 : PhantomGloss a b) :
    ¬ PaperGrounded b := by
  exact debt_nonempty_of_tag h1.2

/-- PF-abadc (item 143; ParrFolio.lean:574): `UnpaidFabrication [a]`. -/
theorem model_PF_abadc (a b : PF)
    (h1 : HollowNote a b) :
    UnpaidFabrication a := by
  exact debt_nonempty_of_tag h1.1

/-- PF-abadd (item 144; ParrFolio.lean:575): `Debt (fibreJoin a b) ≠ EmptyDebt`. -/
theorem model_PF_abadd (a b : PF)
    (h1 : DetachedGloss a b) :
    debtOf (fibreJoin a b) ≠ EmptyDebt := by
  exact debt_nonempty_of_tag (hasTagKind_fibreJoin_of_left h1.1)

/-- PF-abade (item 145; ParrFolio.lean:576): `¬ ClosedProof [b]`. -/
theorem model_PF_abade (a b : PF)
    (h1 : UnverifiedGloss a b) :
    ¬ ClosedProof b := by
  exact debt_nonempty_of_tag h1.2

/-- PF-abeaa (item 146; ParrFolio.lean:577): `Debt (fibreJoin a b) ≠ EmptyDebt`. -/
theorem model_PF_abeaa (a b : PF)
    (h1 : SkewedGloss a b) :
    debtOf (fibreJoin a b) ≠ EmptyDebt := by
  exact debt_nonempty_of_tag (hasTagKind_fibreJoin_of_left h1.1)

/-- PF-abeab (item 147; ParrFolio.lean:578): `¬ ValidDerivation [a]`. -/
theorem model_PF_abeab (a b : PF)
    (h1 : FictiveGloss a b) :
    ¬ ValidDerivation a := by
  exact debt_nonempty_of_tag h1.1

/-- PF-abeac (item 148; ParrFolio.lean:579): `UnpaidFabrication [b]`. -/
theorem model_PF_abeac (a b : PF)
    (h1 : DriftGloss a b) :
    UnpaidFabrication b := by
  exact debt_nonempty_of_tag h1.2

/-- PF-abead (item 149; ParrFolio.lean:580): `Debt (fibreJoin a b) ≠ EmptyDebt`. -/
theorem model_PF_abead (a b : PF)
    (h1 : VoidGloss a b) :
    debtOf (fibreJoin a b) ≠ EmptyDebt := by
  exact debt_nonempty_of_tag (hasTagKind_fibreJoin_of_left h1.1)

/-- PF-abeae (item 150; ParrFolio.lean:581): `¬ PaperGrounded [a]`. -/
theorem model_PF_abeae (a b : PF)
    (h1 : UnclosedGloss a b) :
    ¬ PaperGrounded a := by
  exact debt_nonempty_of_tag h1.1

/-- PF-abeba (item 151; ParrFolio.lean:582): `¬ ValidDerivation [f]`. -/
theorem model_PF_abeba (f g : PF)
    (h1 : OutOfOrderFolio f g) :
    ¬ ValidDerivation f := by
  exact debt_nonempty_of_tag h1.1

/-- PF-abebb (item 152; ParrFolio.lean:583): `Debt f ≠ EmptyDebt`. -/
theorem model_PF_abebb (f g : PF)
    (h1 : RetroactiveFolio f g) :
    debtOf f ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1.1

/-- PF-abebc (item 153; ParrFolio.lean:584): `UnpaidFabrication [g]`. -/
theorem model_PF_abebc (f g : PF)
    (h1 : BackdatedClaim f g) :
    UnpaidFabrication g := by
  exact debt_nonempty_of_tag h1.2

/-- PF-abebd (item 154; ParrFolio.lean:585): `¬ ClosedProof [f]`. -/
theorem model_PF_abebd (f g : PF)
    (h1 : AnachronisticFolio f g) :
    ¬ ClosedProof f := by
  exact debt_nonempty_of_tag h1.1

/-- PF-abebe (item 155; ParrFolio.lean:586): `Debt g ≠ EmptyDebt`. -/
theorem model_PF_abebe (f g : PF)
    (h1 : PrematureConclusion f g) :
    debtOf g ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1.2

/-- PF-abeca (item 156; ParrFolio.lean:587): `¬ ValidDerivation [g]`. -/
theorem model_PF_abeca (f g : PF)
    (h1 : UnorderedPremise f g) :
    ¬ ValidDerivation g := by
  exact debt_nonempty_of_tag h1.2

/-- PF-abecb (item 157; ParrFolio.lean:588): `Debt f ≠ EmptyDebt`. -/
theorem model_PF_abecb (f g : PF)
    (h1 : InvertedSequence f g) :
    debtOf f ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1.1

/-- PF-abecc (item 158; ParrFolio.lean:589): `UnpaidFabrication [f]`. -/
theorem model_PF_abecc (f g : PF)
    (h1 : ShiftedFolio f g) :
    UnpaidFabrication f := by
  exact debt_nonempty_of_tag h1.1

/-- PF-abecd (item 159; ParrFolio.lean:590): `¬ PaperGrounded [g]`. -/
theorem model_PF_abecd (f g : PF)
    (h1 : DisplacedFolio f g) :
    ¬ PaperGrounded g := by
  exact debt_nonempty_of_tag h1.2

/-- PF-abece (item 160; ParrFolio.lean:591): `Debt g ≠ EmptyDebt`. -/
theorem model_PF_abece (f g : PF)
    (h1 : JumpedStep f g) :
    debtOf g ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1.2

/-- PF-abeda (item 161; ParrFolio.lean:592): `¬ ValidDerivation [f]`. -/
theorem model_PF_abeda (f g : PF)
    (h1 : SkippedLemma f g) :
    ¬ ValidDerivation f := by
  exact debt_nonempty_of_tag h1.1

/-- PF-abedb (item 162; ParrFolio.lean:593): `Debt f ≠ EmptyDebt`. -/
theorem model_PF_abedb (f g : PF)
    (h1 : HoppedPremise f g) :
    debtOf f ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1.1

/-- PF-abedc (item 163; ParrFolio.lean:594): `UnpaidFabrication [g]`. -/
theorem model_PF_abedc (f g : PF)
    (h1 : LeapedProof f g) :
    UnpaidFabrication g := by
  exact debt_nonempty_of_tag h1.2

/-- PF-abedd (item 164; ParrFolio.lean:595): `¬ ClosedProof [f]`. -/
theorem model_PF_abedd (f g : PF)
    (h1 : TransposedFolio f g) :
    ¬ ClosedProof f := by
  exact debt_nonempty_of_tag h1.1

/-- PF-abede (item 165; ParrFolio.lean:596): `Debt g ≠ EmptyDebt`. -/
theorem model_PF_abede (f g : PF)
    (h1 : ScrambledOrder f g) :
    debtOf g ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1.2

/-- PF-abeea (item 166; ParrFolio.lean:597): `¬ ValidDerivation [g]`. -/
theorem model_PF_abeea (f g : PF)
    (h1 : UnprovenOrder f g) :
    ¬ ValidDerivation g := by
  exact debt_nonempty_of_tag h1.2

/-- PF-abeeb (item 167; ParrFolio.lean:598): `Debt f ≠ EmptyDebt`. -/
theorem model_PF_abeeb (f g : PF)
    (h1 : FabricatedOrder f g) :
    debtOf f ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1.1

/-- PF-abeec (item 168; ParrFolio.lean:599): `UnpaidFabrication [f]`. -/
theorem model_PF_abeec (f g : PF)
    (h1 : SpeciousOrder f g) :
    UnpaidFabrication f := by
  exact debt_nonempty_of_tag h1.1

/-- PF-abeed (item 169; ParrFolio.lean:600): `¬ PaperGrounded [g]`. -/
theorem model_PF_abeed (f g : PF)
    (h1 : UngroundedOrder f g) :
    ¬ PaperGrounded g := by
  exact debt_nonempty_of_tag h1.2

/-- PF-abeee (item 170; ParrFolio.lean:601): `¬ ClosedProof [f]`. -/
theorem model_PF_abeee (f g : PF)
    (h1 : UnclosedOrder f g) :
    ¬ ClosedProof f := by
  exact debt_nonempty_of_tag h1.1

/-- PF-acaaa (item 171; ParrFolio.lean:602): `Debt φ ≠ EmptyDebt`. -/
theorem model_PF_acaaa (φ : PF)
    (h1 : UnprovedConjecture φ)
    (_h2 : AssertedAsTheorem φ) :
    debtOf φ ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-acaab (item 172; ParrFolio.lean:603): `¬ GenuineProof [φ]`. -/
theorem model_PF_acaab (φ : PF)
    (h1 : VacuousStatement φ) :
    ¬ GenuineProof φ := by
  exact debt_nonempty_of_tag h1

/-- PF-acaac (item 173; ParrFolio.lean:604): `UnpaidFabrication [φ]`. -/
theorem model_PF_acaac (φ : PF)
    (h1 : OverclaimedTheorem φ) :
    UnpaidFabrication φ := by
  exact debt_nonempty_of_tag h1

/-- PF-acaad (item 174; ParrFolio.lean:605): `Debt φ ≠ EmptyDebt`. -/
theorem model_PF_acaad (φ : PF)
    (h1 : UnformalizedDefinition φ) :
    debtOf φ ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-acaae (item 175; ParrFolio.lean:606): `¬ ValidDerivation [φ]`. -/
theorem model_PF_acaae (φ : PF)
    (h1 : MissingQuantifierBound φ) :
    ¬ ValidDerivation φ := by
  exact debt_nonempty_of_tag h1

/-- PF-acaba (item 176; ParrFolio.lean:607): `Debt φ ≠ EmptyDebt`. -/
theorem model_PF_acaba (φ : PF)
    (h1 : UncheckedHypothesis φ) :
    debtOf φ ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-acabb (item 177; ParrFolio.lean:608): `¬ ClosedProof [φ]`. -/
theorem model_PF_acabb (φ : PF)
    (h1 : PlaceholderProof φ) :
    ¬ ClosedProof φ := by
  exact debt_nonempty_of_tag h1

/-- PF-acabc (item 178; ParrFolio.lean:609): `UnpaidFabrication [φ]`. -/
theorem model_PF_acabc (φ : PF)
    (h1 : StubTheorem φ) :
    UnpaidFabrication φ := by
  exact debt_nonempty_of_tag h1

/-- PF-acabd (item 179; ParrFolio.lean:610): `Debt φ ≠ EmptyDebt`. -/
theorem model_PF_acabd (φ : PF)
    (h1 : HandWavedStep φ) :
    debtOf φ ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-acabe (item 180; ParrFolio.lean:611): `¬ PaperGrounded [φ]`. -/
theorem model_PF_acabe (φ : PF)
    (h1 : InformalLeap φ) :
    ¬ PaperGrounded φ := by
  exact debt_nonempty_of_tag h1

/-- PF-acaca (item 181; ParrFolio.lean:612): `Debt φ ≠ EmptyDebt`. -/
theorem model_PF_acaca (φ : PF)
    (h1 : UnverifiedClaim φ) :
    debtOf φ ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-acacb (item 182; ParrFolio.lean:613): `¬ ValidDerivation [φ]`. -/
theorem model_PF_acacb (φ : PF)
    (h1 : AssumedLemma φ) :
    ¬ ValidDerivation φ := by
  exact debt_nonempty_of_tag h1

/-- PF-acacc (item 183; ParrFolio.lean:614): `UnpaidFabrication [φ]`. -/
theorem model_PF_acacc (φ : PF)
    (h1 : PrematureTheorem φ) :
    UnpaidFabrication φ := by
  exact debt_nonempty_of_tag h1

/-- PF-acacd (item 184; ParrFolio.lean:615): `Debt φ ≠ EmptyDebt`. -/
theorem model_PF_acacd (φ : PF)
    (h1 : UngroundedConjecture φ) :
    debtOf φ ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-acace (item 185; ParrFolio.lean:616): `¬ ClosedProof [φ]`. -/
theorem model_PF_acace (φ : PF)
    (h1 : UnprovedGeneralization φ) :
    ¬ ClosedProof φ := by
  exact debt_nonempty_of_tag h1

/-- PF-acada (item 186; ParrFolio.lean:617): `Debt φ ≠ EmptyDebt`. -/
theorem model_PF_acada (φ : PF)
    (h1 : FabricatedTheorem φ) :
    debtOf φ ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-acadb (item 187; ParrFolio.lean:618): `¬ PaperGrounded [φ]`. -/
theorem model_PF_acadb (φ : PF)
    (h1 : SpeciousLemma φ) :
    ¬ PaperGrounded φ := by
  exact debt_nonempty_of_tag h1

/-- PF-acadc (item 188; ParrFolio.lean:619): `UnpaidFabrication [φ]`. -/
theorem model_PF_acadc (φ : PF)
    (h1 : FictiveTheorem φ) :
    UnpaidFabrication φ := by
  exact debt_nonempty_of_tag h1

/-- PF-acadd (item 189; ParrFolio.lean:620): `Debt φ ≠ EmptyDebt`. -/
theorem model_PF_acadd (φ : PF)
    (h1 : PhantomTheorem φ) :
    debtOf φ ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-acade (item 190; ParrFolio.lean:621): `¬ ValidDerivation [φ]`. -/
theorem model_PF_acade (φ : PF)
    (h1 : HollowTheorem φ) :
    ¬ ValidDerivation φ := by
  exact debt_nonempty_of_tag h1

/-- PF-acaea (item 191; ParrFolio.lean:622): `Debt φ ≠ EmptyDebt`. -/
theorem model_PF_acaea (φ : PF)
    (h1 : BlankTheorem φ) :
    debtOf φ ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-acaeb (item 192; ParrFolio.lean:623): `¬ ClosedProof [φ]`. -/
theorem model_PF_acaeb (φ : PF)
    (h1 : SpuriousTheorem φ) :
    ¬ ClosedProof φ := by
  exact debt_nonempty_of_tag h1

/-- PF-acaec (item 193; ParrFolio.lean:624): `UnpaidFabrication [φ]`. -/
theorem model_PF_acaec (φ : PF)
    (h1 : UnbackedTheorem φ) :
    UnpaidFabrication φ := by
  exact debt_nonempty_of_tag h1

/-- PF-acaed (item 194; ParrFolio.lean:625): `Debt φ ≠ EmptyDebt`. -/
theorem model_PF_acaed (φ : PF)
    (h1 : DetachedTheorem φ) :
    debtOf φ ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-acaee (item 195; ParrFolio.lean:626): `¬ PaperGrounded [φ]`. -/
theorem model_PF_acaee (φ : PF)
    (h1 : UnclosedTheorem φ) :
    ¬ PaperGrounded φ := by
  exact debt_nonempty_of_tag h1

/-- PF-acbaa (item 196; ParrFolio.lean:627): `¬ ValidDerivation [y]`. -/
theorem model_PF_acbaa (x y : PF)
    (h1 : CrossDomainLeap x y) :
    ¬ ValidDerivation y := by
  exact debt_nonempty_of_tag h1.2

/-- PF-acbab (item 197; ParrFolio.lean:628): `Debt y ≠ EmptyDebt`. -/
theorem model_PF_acbab (x y : PF)
    (h1 : UnjustifiedAnalogy x y) :
    debtOf y ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1.2

/-- PF-acbac (item 198; ParrFolio.lean:629): `UnpaidFabrication [y]`. -/
theorem model_PF_acbac (x y : PF)
    (h1 : FalseEquivalence x y) :
    UnpaidFabrication y := by
  exact debt_nonempty_of_tag h1.2

/-- PF-acbad (item 199; ParrFolio.lean:630): `¬ ClosedProof [y]`. -/
theorem model_PF_acbad (x y : PF)
    (h1 : UnprovedIsomorphism x y) :
    ¬ ClosedProof y := by
  exact debt_nonempty_of_tag h1.2

/-- PF-acbae (item 200; ParrFolio.lean:631): `Debt y ≠ EmptyDebt`. -/
theorem model_PF_acbae (x y : PF)
    (h1 : FabricatedBridge x y) :
    debtOf y ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1.2

/-- PF-acbba (item 201; ParrFolio.lean:632): `¬ PaperGrounded [y]`. -/
theorem model_PF_acbba (x y : PF)
    (h1 : MissingFunctor x y) :
    ¬ PaperGrounded y := by
  exact debt_nonempty_of_tag h1.2

/-- PF-acbbb (item 202; ParrFolio.lean:633): `Debt y ≠ EmptyDebt`. -/
theorem model_PF_acbbb (x y : PF)
    (h1 : UncheckedMorphism x y) :
    debtOf y ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1.2

/-- PF-acbbc (item 203; ParrFolio.lean:634): `UnpaidFabrication [y]`. -/
theorem model_PF_acbbc (x y : PF)
    (h1 : BrokenAdjunction x y) :
    UnpaidFabrication y := by
  exact debt_nonempty_of_tag h1.2

/-- PF-acbbd (item 204; ParrFolio.lean:635): `¬ ValidDerivation [y]`. -/
theorem model_PF_acbbd (x y : PF)
    (h1 : UnprovenReduction x y) :
    ¬ ValidDerivation y := by
  exact debt_nonempty_of_tag h1.2

/-- PF-acbbe (item 205; ParrFolio.lean:636): `Debt y ≠ EmptyDebt`. -/
theorem model_PF_acbbe (x y : PF)
    (h1 : HollowTranslation x y) :
    debtOf y ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1.2

/-- PF-acbca (item 206; ParrFolio.lean:637): `¬ ClosedProof [y]`. -/
theorem model_PF_acbca (x y : PF)
    (h1 : PhantomMap x y) :
    ¬ ClosedProof y := by
  exact debt_nonempty_of_tag h1.2

/-- PF-acbcb (item 207; ParrFolio.lean:638): `Debt y ≠ EmptyDebt`. -/
theorem model_PF_acbcb (x y : PF)
    (h1 : SpuriousLift x y) :
    debtOf y ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1.2

/-- PF-acbcc (item 208; ParrFolio.lean:639): `UnpaidFabrication [y]`. -/
theorem model_PF_acbcc (x y : PF)
    (h1 : UngroundedLowering x y) :
    UnpaidFabrication y := by
  exact debt_nonempty_of_tag h1.2

/-- PF-acbcd (item 209; ParrFolio.lean:640): `¬ PaperGrounded [y]`. -/
theorem model_PF_acbcd (x y : PF)
    (h1 : FictiveEmbedding x y) :
    ¬ PaperGrounded y := by
  exact debt_nonempty_of_tag h1.2

/-- PF-acbce (item 210; ParrFolio.lean:641): `Debt y ≠ EmptyDebt`. -/
theorem model_PF_acbce (x y : PF)
    (h1 : UnclosedBridge x y) :
    debtOf y ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1.2

/-- PF-acbda (item 211; ParrFolio.lean:642): `¬ ValidDerivation [y]`. -/
theorem model_PF_acbda (x y : PF)
    (h1 : LooseProjection x y) :
    ¬ ValidDerivation y := by
  exact debt_nonempty_of_tag h1.2

/-- PF-acbdb (item 212; ParrFolio.lean:643): `Debt y ≠ EmptyDebt`. -/
theorem model_PF_acbdb (x y : PF)
    (h1 : SkewedMap x y) :
    debtOf y ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1.2

/-- PF-acbdc (item 213; ParrFolio.lean:644): `UnpaidFabrication [y]`. -/
theorem model_PF_acbdc (x y : PF)
    (h1 : DriftFunctor x y) :
    UnpaidFabrication y := by
  exact debt_nonempty_of_tag h1.2

/-- PF-acbdd (item 214; ParrFolio.lean:645): `¬ ClosedProof [y]`. -/
theorem model_PF_acbdd (x y : PF)
    (h1 : VoidBridge x y) :
    ¬ ClosedProof y := by
  exact debt_nonempty_of_tag h1.2

/-- PF-acbde (item 215; ParrFolio.lean:646): `Debt y ≠ EmptyDebt`. -/
theorem model_PF_acbde (x y : PF)
    (h1 : UnverifiedMap x y) :
    debtOf y ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1.2

/-- PF-acbea (item 216; ParrFolio.lean:647): `¬ PaperGrounded [y]`. -/
theorem model_PF_acbea (x y : PF)
    (h1 : PrematureMap x y) :
    ¬ PaperGrounded y := by
  exact debt_nonempty_of_tag h1.2

/-- PF-acbeb (item 217; ParrFolio.lean:648): `Debt y ≠ EmptyDebt`. -/
theorem model_PF_acbeb (x y : PF)
    (h1 : DetachedMap x y) :
    debtOf y ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1.2

/-- PF-acbec (item 218; ParrFolio.lean:649): `UnpaidFabrication [y]`. -/
theorem model_PF_acbec (x y : PF)
    (h1 : OrphanMap x y) :
    UnpaidFabrication y := by
  exact debt_nonempty_of_tag h1.2

/-- PF-acbed (item 219; ParrFolio.lean:650): `¬ ValidDerivation [y]`. -/
theorem model_PF_acbed (x y : PF)
    (h1 : BlankMap x y) :
    ¬ ValidDerivation y := by
  exact debt_nonempty_of_tag h1.2

/-- PF-acbee (item 220; ParrFolio.lean:651): `Debt y ≠ EmptyDebt`. -/
theorem model_PF_acbee (x y : PF)
    (h1 : UnprovedMap x y) :
    debtOf y ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1.2

/-- PF-accaa (item 221; ParrFolio.lean:652): `Debt φ ≠ EmptyDebt`. -/
theorem model_PF_accaa (φ : PF)
    (h1 : UnstatedDomain φ) :
    debtOf φ ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-accab (item 222; ParrFolio.lean:653): `¬ ValidDerivation [φ]`. -/
theorem model_PF_accab (φ : PF)
    (h1 : UnstatedCodomain φ) :
    ¬ ValidDerivation φ := by
  exact debt_nonempty_of_tag h1

/-- PF-accac (item 223; ParrFolio.lean:654): `UnpaidFabrication [φ]`. -/
theorem model_PF_accac (φ : PF)
    (h1 : UnstatedCarrier φ) :
    UnpaidFabrication φ := by
  exact debt_nonempty_of_tag h1

/-- PF-accad (item 224; ParrFolio.lean:655): `Debt φ ≠ EmptyDebt`. -/
theorem model_PF_accad (φ : PF)
    (h1 : AmbiguousSymbol φ) :
    debtOf φ ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-accae (item 225; ParrFolio.lean:656): `¬ PaperGrounded [φ]`. -/
theorem model_PF_accae (φ : PF)
    (h1 : OverloadedTerm φ) :
    ¬ PaperGrounded φ := by
  exact debt_nonempty_of_tag h1

/-- PF-accba (item 226; ParrFolio.lean:657): `Debt φ ≠ EmptyDebt`. -/
theorem model_PF_accba (φ : PF)
    (h1 : ShiftOfMeaning φ) :
    debtOf φ ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-accbb (item 227; ParrFolio.lean:658): `¬ ClosedProof [φ]`. -/
theorem model_PF_accbb (φ : PF)
    (h1 : UnanchoredNotation φ) :
    ¬ ClosedProof φ := by
  exact debt_nonempty_of_tag h1

/-- PF-accbc (item 228; ParrFolio.lean:659): `UnpaidFabrication [φ]`. -/
theorem model_PF_accbc (φ : PF)
    (h1 : UndefinedPredicate φ) :
    UnpaidFabrication φ := by
  exact debt_nonempty_of_tag h1

/-- PF-accbd (item 229; ParrFolio.lean:660): `Debt φ ≠ EmptyDebt`. -/
theorem model_PF_accbd (φ : PF)
    (h1 : DanglingRelation φ) :
    debtOf φ ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-accbe (item 230; ParrFolio.lean:661): `¬ ValidDerivation [φ]`. -/
theorem model_PF_accbe (φ : PF)
    (h1 : UnboundVariable φ) :
    ¬ ValidDerivation φ := by
  exact debt_nonempty_of_tag h1

/-- PF-accca (item 231; ParrFolio.lean:662): `Debt φ ≠ EmptyDebt`. -/
theorem model_PF_accca (φ : PF)
    (h1 : IllTypedClaim φ) :
    debtOf φ ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-acccb (item 232; ParrFolio.lean:663): `¬ PaperGrounded [φ]`. -/
theorem model_PF_acccb (φ : PF)
    (h1 : SortMismatch φ) :
    ¬ PaperGrounded φ := by
  exact debt_nonempty_of_tag h1

/-- PF-acccc (item 233; ParrFolio.lean:664): `UnpaidFabrication [φ]`. -/
theorem model_PF_acccc (φ : PF)
    (h1 : CategoryError φ) :
    UnpaidFabrication φ := by
  exact debt_nonempty_of_tag h1

/-- PF-acccd (item 234; ParrFolio.lean:665): `Debt φ ≠ EmptyDebt`. -/
theorem model_PF_acccd (φ : PF)
    (h1 : ArityClash φ) :
    debtOf φ ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-accce (item 235; ParrFolio.lean:666): `¬ ClosedProof [φ]`. -/
theorem model_PF_accce (φ : PF)
    (h1 : UnresolvedName φ) :
    ¬ ClosedProof φ := by
  exact debt_nonempty_of_tag h1

/-- PF-accda (item 236; ParrFolio.lean:667): `Debt φ ≠ EmptyDebt`. -/
theorem model_PF_accda (φ : PF)
    (h1 : ShadowedSymbol φ) :
    debtOf φ ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-accdb (item 237; ParrFolio.lean:668): `¬ ValidDerivation [φ]`. -/
theorem model_PF_accdb (φ : PF)
    (h1 : CollidingLabel φ) :
    ¬ ValidDerivation φ := by
  exact debt_nonempty_of_tag h1

/-- PF-accdc (item 238; ParrFolio.lean:669): `UnpaidFabrication [φ]`. -/
theorem model_PF_accdc (φ : PF)
    (h1 : OpaqueDefinition φ) :
    UnpaidFabrication φ := by
  exact debt_nonempty_of_tag h1

/-- PF-accdd (item 239; ParrFolio.lean:670): `Debt φ ≠ EmptyDebt`. -/
theorem model_PF_accdd (φ : PF)
    (h1 : CircularDefinition φ) :
    debtOf φ ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-accde (item 240; ParrFolio.lean:671): `¬ PaperGrounded [φ]`. -/
theorem model_PF_accde (φ : PF)
    (h1 : ImpureDefinition φ) :
    ¬ PaperGrounded φ := by
  exact debt_nonempty_of_tag h1

/-- PF-accea (item 241; ParrFolio.lean:672): `Debt φ ≠ EmptyDebt`. -/
theorem model_PF_accea (φ : PF)
    (h1 : UncheckedDefinition φ) :
    debtOf φ ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-acceb (item 242; ParrFolio.lean:673): `¬ ClosedProof [φ]`. -/
theorem model_PF_acceb (φ : PF)
    (h1 : FabricatedDefinition φ) :
    ¬ ClosedProof φ := by
  exact debt_nonempty_of_tag h1

/-- PF-accec (item 243; ParrFolio.lean:674): `UnpaidFabrication [φ]`. -/
theorem model_PF_accec (φ : PF)
    (h1 : SpeciousDefinition φ) :
    UnpaidFabrication φ := by
  exact debt_nonempty_of_tag h1

/-- PF-acced (item 244; ParrFolio.lean:675): `Debt φ ≠ EmptyDebt`. -/
theorem model_PF_acced (φ : PF)
    (h1 : HollowDefinition φ) :
    debtOf φ ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-accee (item 245; ParrFolio.lean:676): `¬ ValidDerivation [φ]`. -/
theorem model_PF_accee (φ : PF)
    (h1 : UnclosedDefinition φ) :
    ¬ ValidDerivation φ := by
  exact debt_nonempty_of_tag h1

/-- PF-acdaa (item 246; ParrFolio.lean:677): `Debt f ≠ EmptyDebt`. -/
theorem model_PF_acdaa (f : PF)
    (h1 : UncheckedLedger f) :
    debtOf f ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-acdab (item 247; ParrFolio.lean:678): `¬ PaperGrounded [f]`. -/
theorem model_PF_acdab (f : PF)
    (h1 : FabricatedLedger f) :
    ¬ PaperGrounded f := by
  exact debt_nonempty_of_tag h1

/-- PF-acdac (item 248; ParrFolio.lean:679): `UnpaidFabrication [f]`. -/
theorem model_PF_acdac (f : PF)
    (h1 : BrokenAuditTrail f) :
    UnpaidFabrication f := by
  exact debt_nonempty_of_tag h1

/-- PF-acdad (item 249; ParrFolio.lean:680): `Debt f ≠ EmptyDebt`. -/
theorem model_PF_acdad (f : PF)
    (h1 : MissingReceipt f) :
    debtOf f ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-acdae (item 250; ParrFolio.lean:681): `¬ ClosedProof [f]`. -/
theorem model_PF_acdae (f : PF)
    (h1 : ForgedReceipt f) :
    ¬ ClosedProof f := by
  exact debt_nonempty_of_tag h1

/-- PF-acdba (item 251; ParrFolio.lean:682): `Debt f ≠ EmptyDebt`. -/
theorem model_PF_acdba (f : PF)
    (h1 : UnverifiedReceipt f) :
    debtOf f ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-acdbb (item 252; ParrFolio.lean:683): `¬ ValidDerivation [f]`. -/
theorem model_PF_acdbb (f : PF)
    (h1 : HollowReceipt f) :
    ¬ ValidDerivation f := by
  exact debt_nonempty_of_tag h1

/-- PF-acdbc (item 253; ParrFolio.lean:684): `UnpaidFabrication [f]`. -/
theorem model_PF_acdbc (f : PF)
    (h1 : PhantomReceipt f) :
    UnpaidFabrication f := by
  exact debt_nonempty_of_tag h1

/-- PF-acdbd (item 254; ParrFolio.lean:685): `Debt f ≠ EmptyDebt`. -/
theorem model_PF_acdbd (f : PF)
    (h1 : DetachedReceipt f) :
    debtOf f ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-acdbe (item 255; ParrFolio.lean:686): `¬ PaperGrounded [f]`. -/
theorem model_PF_acdbe (f : PF)
    (h1 : StaleReceipt f) :
    ¬ PaperGrounded f := by
  exact debt_nonempty_of_tag h1

/-- PF-acdca (item 256; ParrFolio.lean:687): `Debt f ≠ EmptyDebt`. -/
theorem model_PF_acdca (f : PF)
    (h1 : TruncatedLedger f) :
    debtOf f ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-acdcb (item 257; ParrFolio.lean:688): `¬ ClosedProof [f]`. -/
theorem model_PF_acdcb (f : PF)
    (h1 : GapInLedger f) :
    ¬ ClosedProof f := by
  exact debt_nonempty_of_tag h1

/-- PF-acdcc (item 258; ParrFolio.lean:689): `UnpaidFabrication [f]`. -/
theorem model_PF_acdcc (f : PF)
    (h1 : ForkedLedger f) :
    UnpaidFabrication f := by
  exact debt_nonempty_of_tag h1

/-- PF-acdcd (item 259; ParrFolio.lean:690): `Debt f ≠ EmptyDebt`. -/
theorem model_PF_acdcd (f : PF)
    (h1 : UnreconciledLedger f) :
    debtOf f ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-acdce (item 260; ParrFolio.lean:691): `¬ ValidDerivation [f]`. -/
theorem model_PF_acdce (f : PF)
    (h1 : SpeciousLedger f) :
    ¬ ValidDerivation f := by
  exact debt_nonempty_of_tag h1

/-- PF-acdda (item 261; ParrFolio.lean:692): `Debt f ≠ EmptyDebt`. -/
theorem model_PF_acdda (f : PF)
    (h1 : UnanchoredLedger f) :
    debtOf f ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-acddb (item 262; ParrFolio.lean:693): `¬ PaperGrounded [f]`. -/
theorem model_PF_acddb (f : PF)
    (h1 : BlindLedger f) :
    ¬ PaperGrounded f := by
  exact debt_nonempty_of_tag h1

/-- PF-acddc (item 263; ParrFolio.lean:694): `UnpaidFabrication [f]`. -/
theorem model_PF_acddc (f : PF)
    (h1 : FictiveLedger f) :
    UnpaidFabrication f := by
  exact debt_nonempty_of_tag h1

/-- PF-acddd (item 264; ParrFolio.lean:695): `Debt f ≠ EmptyDebt`. -/
theorem model_PF_acddd (f : PF)
    (h1 : UnsealedLedger f) :
    debtOf f ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-acdde (item 265; ParrFolio.lean:696): `¬ ClosedProof [f]`. -/
theorem model_PF_acdde (f : PF)
    (h1 : VoidLedger f) :
    ¬ ClosedProof f := by
  exact debt_nonempty_of_tag h1

/-- PF-aceaa (item 266; ParrFolio.lean:697): `Debt f ≠ EmptyDebt`. -/
theorem model_PF_aceaa (f : PF)
    (h1 : ErroneousLedger f) :
    debtOf f ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-aceab (item 267; ParrFolio.lean:698): `¬ ValidDerivation [f]`. -/
theorem model_PF_aceab (f : PF)
    (h1 : UnprovedLedger f) :
    ¬ ValidDerivation f := by
  exact debt_nonempty_of_tag h1

/-- PF-aceac (item 268; ParrFolio.lean:699): `UnpaidFabrication [f]`. -/
theorem model_PF_aceac (f : PF)
    (h1 : DisputedLedger f) :
    UnpaidFabrication f := by
  exact debt_nonempty_of_tag h1

/-- PF-acead (item 269; ParrFolio.lean:700): `Debt f ≠ EmptyDebt`. -/
theorem model_PF_acead (f : PF)
    (h1 : UncheckedTrail f) :
    debtOf f ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-aceee (item 270; ParrFolio.lean:701): `¬ PaperGrounded [f]`. -/
theorem model_PF_aceee (f : PF)
    (h1 : UnclosedLedger f) :
    ¬ PaperGrounded f := by
  exact debt_nonempty_of_tag h1

/-- PF-adaaa (item 271; ParrFolio.lean:702): `Debt φ ≠ EmptyDebt`. -/
theorem model_PF_adaaa (φ : PF)
    (h1 : AttestedWithoutProof φ) :
    debtOf φ ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-adaab (item 272; ParrFolio.lean:703): `¬ ClosedProof [φ]`. -/
theorem model_PF_adaab (φ : PF)
    (h1 : ClaimedClosedWithoutKernel φ) :
    ¬ ClosedProof φ := by
  exact debt_nonempty_of_tag h1

/-- PF-adaac (item 273; ParrFolio.lean:704): `UnpaidFabrication [φ]`. -/
theorem model_PF_adaac (φ : PF)
    (h1 : PrematureClosure φ) :
    UnpaidFabrication φ := by
  exact debt_nonempty_of_tag h1

/-- PF-adaad (item 274; ParrFolio.lean:705): `Debt φ ≠ EmptyDebt`. -/
theorem model_PF_adaad (φ : PF)
    (h1 : FalseClosure φ) :
    debtOf φ ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-adaae (item 275; ParrFolio.lean:706): `¬ ValidDerivation [φ]`. -/
theorem model_PF_adaae (φ : PF)
    (h1 : CosmeticClosure φ) :
    ¬ ValidDerivation φ := by
  exact debt_nonempty_of_tag h1

/-- PF-adaba (item 276; ParrFolio.lean:707): `Debt φ ≠ EmptyDebt`. -/
theorem model_PF_adaba (φ : PF)
    (h1 : SummaryDrift φ) :
    debtOf φ ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-adabb (item 277; ParrFolio.lean:708): `¬ PaperGrounded [φ]`. -/
theorem model_PF_adabb (φ : PF)
    (h1 : AbstractOverclaim φ) :
    ¬ PaperGrounded φ := by
  exact debt_nonempty_of_tag h1

/-- PF-adabc (item 278; ParrFolio.lean:709): `UnpaidFabrication [φ]`. -/
theorem model_PF_adabc (φ : PF)
    (h1 : IntroductionInflation φ) :
    UnpaidFabrication φ := by
  exact debt_nonempty_of_tag h1

/-- PF-adabd (item 279; ParrFolio.lean:710): `Debt φ ≠ EmptyDebt`. -/
theorem model_PF_adabd (φ : PF)
    (h1 : ConclusionBluff φ) :
    debtOf φ ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-adabe (item 280; ParrFolio.lean:711): `¬ ClosedProof [φ]`. -/
theorem model_PF_adabe (φ : PF)
    (h1 : UnbackedSummary φ) :
    ¬ ClosedProof φ := by
  exact debt_nonempty_of_tag h1

/-- PF-adaca (item 281; ParrFolio.lean:712): `Debt φ ≠ EmptyDebt`. -/
theorem model_PF_adaca (φ : PF)
    (h1 : InflatedClaim φ) :
    debtOf φ ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-adacb (item 282; ParrFolio.lean:713): `¬ ValidDerivation [φ]`. -/
theorem model_PF_adacb (φ : PF)
    (h1 : ExaggeratedScope φ) :
    ¬ ValidDerivation φ := by
  exact debt_nonempty_of_tag h1

/-- PF-adacc (item 283; ParrFolio.lean:714): `UnpaidFabrication [φ]`. -/
theorem model_PF_adacc (φ : PF)
    (h1 : UnwarrantedGenerality φ) :
    UnpaidFabrication φ := by
  exact debt_nonempty_of_tag h1

/-- PF-adacd (item 284; ParrFolio.lean:715): `Debt φ ≠ EmptyDebt`. -/
theorem model_PF_adacd (φ : PF)
    (h1 : UnprovedCompleteness φ) :
    debtOf φ ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-adace (item 285; ParrFolio.lean:716): `¬ PaperGrounded [φ]`. -/
theorem model_PF_adace (φ : PF)
    (h1 : FabricatedCompleteness φ) :
    ¬ PaperGrounded φ := by
  exact debt_nonempty_of_tag h1

/-- PF-adada (item 286; ParrFolio.lean:717): `Debt φ ≠ EmptyDebt`. -/
theorem model_PF_adada (φ : PF)
    (h1 : SpeciousSoundness φ) :
    debtOf φ ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-adadb (item 287; ParrFolio.lean:718): `¬ ClosedProof [φ]`. -/
theorem model_PF_adadb (φ : PF)
    (h1 : UnprovedSoundness φ) :
    ¬ ClosedProof φ := by
  exact debt_nonempty_of_tag h1

/-- PF-adadc (item 288; ParrFolio.lean:719): `UnpaidFabrication [φ]`. -/
theorem model_PF_adadc (φ : PF)
    (h1 : HollowSoundness φ) :
    UnpaidFabrication φ := by
  exact debt_nonempty_of_tag h1

/-- PF-adadd (item 289; ParrFolio.lean:720): `Debt φ ≠ EmptyDebt`. -/
theorem model_PF_adadd (φ : PF)
    (h1 : PhantomSoundness φ) :
    debtOf φ ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-adade (item 290; ParrFolio.lean:721): `¬ ValidDerivation [φ]`. -/
theorem model_PF_adade (φ : PF)
    (h1 : FictiveSoundness φ) :
    ¬ ValidDerivation φ := by
  exact debt_nonempty_of_tag h1

/-- PF-adaea (item 291; ParrFolio.lean:722): `Debt φ ≠ EmptyDebt`. -/
theorem model_PF_adaea (φ : PF)
    (h1 : UncheckedSoundness φ) :
    debtOf φ ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-adaeb (item 292; ParrFolio.lean:723): `¬ PaperGrounded [φ]`. -/
theorem model_PF_adaeb (φ : PF)
    (h1 : ClaimedTotality φ) :
    ¬ PaperGrounded φ := by
  exact debt_nonempty_of_tag h1

/-- PF-adaec (item 293; ParrFolio.lean:724): `UnpaidFabrication [φ]`. -/
theorem model_PF_adaec (φ : PF)
    (h1 : UnprovedTotality φ) :
    UnpaidFabrication φ := by
  exact debt_nonempty_of_tag h1

/-- PF-adaed (item 294; ParrFolio.lean:725): `Debt φ ≠ EmptyDebt`. -/
theorem model_PF_adaed (φ : PF)
    (h1 : FabricatedTotality φ) :
    debtOf φ ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-adaee (item 295; ParrFolio.lean:726): `¬ ClosedProof [φ]`. -/
theorem model_PF_adaee (φ : PF)
    (h1 : UnclosedTotality φ) :
    ¬ ClosedProof φ := by
  exact debt_nonempty_of_tag h1

/-- PF-adbaa (item 296; ParrFolio.lean:727): `Debt f ≠ EmptyDebt`. -/
theorem model_PF_adbaa (f : PF)
    (h1 : UncheckedFolio f) :
    debtOf f ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-adbab (item 297; ParrFolio.lean:728): `¬ ValidDerivation [f]`. -/
theorem model_PF_adbab (f : PF)
    (h1 : FabricatedFolio f) :
    ¬ ValidDerivation f := by
  exact debt_nonempty_of_tag h1

/-- PF-adbac (item 298; ParrFolio.lean:729): `UnpaidFabrication [f]`. -/
theorem model_PF_adbac (f : PF)
    (h1 : SpeciousFolio f) :
    UnpaidFabrication f := by
  exact debt_nonempty_of_tag h1

/-- PF-adbad (item 299; ParrFolio.lean:730): `Debt f ≠ EmptyDebt`. -/
theorem model_PF_adbad (f : PF)
    (h1 : FictiveFolio f) :
    debtOf f ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-adbae (item 300; ParrFolio.lean:731): `¬ PaperGrounded [f]`. -/
theorem model_PF_adbae (f : PF)
    (h1 : PhantomFolio f) :
    ¬ PaperGrounded f := by
  exact debt_nonempty_of_tag h1

/-- PF-adbba (item 301; ParrFolio.lean:732): `Debt f ≠ EmptyDebt`. -/
theorem model_PF_adbba (f : PF)
    (h1 : HollowFolio f) :
    debtOf f ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-adbbb (item 302; ParrFolio.lean:733): `¬ ClosedProof [f]`. -/
theorem model_PF_adbbb (f : PF)
    (h1 : UnprovedFolio f) :
    ¬ ClosedProof f := by
  exact debt_nonempty_of_tag h1

/-- PF-adbbc (item 303; ParrFolio.lean:734): `UnpaidFabrication [f]`. -/
theorem model_PF_adbbc (f : PF)
    (h1 : UngroundedFolio f) :
    UnpaidFabrication f := by
  exact debt_nonempty_of_tag h1

/-- PF-adbbd (item 304; ParrFolio.lean:735): `Debt f ≠ EmptyDebt`. -/
theorem model_PF_adbbd (f : PF)
    (h1 : DetachedFolio f) :
    debtOf f ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-adbbe (item 305; ParrFolio.lean:736): `¬ ValidDerivation [f]`. -/
theorem model_PF_adbbe (f : PF)
    (h1 : OrphanFolio f) :
    ¬ ValidDerivation f := by
  exact debt_nonempty_of_tag h1

/-- PF-adbca (item 306; ParrFolio.lean:737): `Debt f ≠ EmptyDebt`. -/
theorem model_PF_adbca (f : PF)
    (h1 : DriftFolio f) :
    debtOf f ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-adbcb (item 307; ParrFolio.lean:738): `¬ PaperGrounded [f]`. -/
theorem model_PF_adbcb (f : PF)
    (h1 : SkewedFolio f) :
    ¬ PaperGrounded f := by
  exact debt_nonempty_of_tag h1

/-- PF-adbcc (item 308; ParrFolio.lean:739): `UnpaidFabrication [f]`. -/
theorem model_PF_adbcc (f : PF)
    (h1 : LooseFolio f) :
    UnpaidFabrication f := by
  exact debt_nonempty_of_tag h1

/-- PF-adbcd (item 309; ParrFolio.lean:740): `Debt f ≠ EmptyDebt`. -/
theorem model_PF_adbcd (f : PF)
    (h1 : VoidFolio f) :
    debtOf f ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-adbce (item 310; ParrFolio.lean:741): `¬ ClosedProof [f]`. -/
theorem model_PF_adbce (f : PF)
    (h1 : UnclosedFolio f) :
    ¬ ClosedProof f := by
  exact debt_nonempty_of_tag h1

/-- PF-adbda (item 311; ParrFolio.lean:742): `Debt f ≠ EmptyDebt`. -/
theorem model_PF_adbda (f : PF)
    (h1 : UnverifiedFolio f) :
    debtOf f ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-adbdb (item 312; ParrFolio.lean:743): `¬ ValidDerivation [f]`. -/
theorem model_PF_adbdb (f : PF)
    (h1 : PrematureFolio f) :
    ¬ ValidDerivation f := by
  exact debt_nonempty_of_tag h1

/-- PF-adbdc (item 313; ParrFolio.lean:744): `UnpaidFabrication [f]`. -/
theorem model_PF_adbdc (f : PF)
    (h1 : StaleFolio f) :
    UnpaidFabrication f := by
  exact debt_nonempty_of_tag h1

/-- PF-adbdd (item 314; ParrFolio.lean:745): `Debt f ≠ EmptyDebt`. -/
theorem model_PF_adbdd (f : PF)
    (h1 : ErroneousFolio f) :
    debtOf f ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-adbde (item 315; ParrFolio.lean:746): `¬ PaperGrounded [f]`. -/
theorem model_PF_adbde (f : PF)
    (h1 : DisputedFolio f) :
    ¬ PaperGrounded f := by
  exact debt_nonempty_of_tag h1

/-- PF-adbea (item 316; ParrFolio.lean:747): `Debt f ≠ EmptyDebt`. -/
theorem model_PF_adbea (f : PF)
    (h1 : ClippedFolio f) :
    debtOf f ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-adbeb (item 317; ParrFolio.lean:748): `¬ ClosedProof [f]`. -/
theorem model_PF_adbeb (f : PF)
    (h1 : TruncatedFolio f) :
    ¬ ClosedProof f := by
  exact debt_nonempty_of_tag h1

/-- PF-adbec (item 318; ParrFolio.lean:749): `UnpaidFabrication [f]`. -/
theorem model_PF_adbec (f : PF)
    (h1 : BlurredFolio f) :
    UnpaidFabrication f := by
  exact debt_nonempty_of_tag h1

/-- PF-adbed (item 319; ParrFolio.lean:750): `Debt f ≠ EmptyDebt`. -/
theorem model_PF_adbed (f : PF)
    (h1 : FadedFolio f) :
    debtOf f ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-adbee (item 320; ParrFolio.lean:751): `¬ ValidDerivation [f]`. -/
theorem model_PF_adbee (f : PF)
    (h1 : UncheckedSource f) :
    ¬ ValidDerivation f := by
  exact debt_nonempty_of_tag h1

/-- PF-adcaa (item 321; ParrFolio.lean:752): `Debt φ ≠ EmptyDebt`. -/
theorem model_PF_adcaa (φ : PF)
    (h1 : FabricatedCitation φ) :
    debtOf φ ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-adcab (item 322; ParrFolio.lean:753): `¬ PaperGrounded [φ]`. -/
theorem model_PF_adcab (φ : PF)
    (h1 : MissingCitation φ) :
    ¬ PaperGrounded φ := by
  exact debt_nonempty_of_tag h1

/-- PF-adcac (item 323; ParrFolio.lean:754): `UnpaidFabrication [φ]`. -/
theorem model_PF_adcac (φ : PF)
    (h1 : MisquotedClaim φ) :
    UnpaidFabrication φ := by
  exact debt_nonempty_of_tag h1

/-- PF-adcad (item 324; ParrFolio.lean:755): `Debt φ ≠ EmptyDebt`. -/
theorem model_PF_adcad (φ : PF)
    (h1 : OutOfContextClaim φ) :
    debtOf φ ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-adcae (item 325; ParrFolio.lean:756): `¬ ClosedProof [φ]`. -/
theorem model_PF_adcae (φ : PF)
    (h1 : DistortedQuote φ) :
    ¬ ClosedProof φ := by
  exact debt_nonempty_of_tag h1

/-- PF-adcba (item 326; ParrFolio.lean:757): `Debt φ ≠ EmptyDebt`. -/
theorem model_PF_adcba (φ : PF)
    (h1 : UnverifiedReference φ) :
    debtOf φ ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-adcbb (item 327; ParrFolio.lean:758): `¬ ValidDerivation [φ]`. -/
theorem model_PF_adcbb (φ : PF)
    (h1 : PhantomReference φ) :
    ¬ ValidDerivation φ := by
  exact debt_nonempty_of_tag h1

/-- PF-adcbc (item 328; ParrFolio.lean:759): `UnpaidFabrication [φ]`. -/
theorem model_PF_adcbc (φ : PF)
    (h1 : HollowReference φ) :
    UnpaidFabrication φ := by
  exact debt_nonempty_of_tag h1

/-- PF-adcbd (item 329; ParrFolio.lean:760): `Debt φ ≠ EmptyDebt`. -/
theorem model_PF_adcbd (φ : PF)
    (h1 : FictiveReference φ) :
    debtOf φ ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-adcbe (item 330; ParrFolio.lean:761): `¬ PaperGrounded [φ]`. -/
theorem model_PF_adcbe (φ : PF)
    (h1 : SpuriousReference φ) :
    ¬ PaperGrounded φ := by
  exact debt_nonempty_of_tag h1

/-- PF-adcca (item 331; ParrFolio.lean:762): `Debt φ ≠ EmptyDebt`. -/
theorem model_PF_adcca (φ : PF)
    (h1 : DetachedReference φ) :
    debtOf φ ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-adccb (item 332; ParrFolio.lean:763): `¬ ClosedProof [φ]`. -/
theorem model_PF_adccb (φ : PF)
    (h1 : OrphanReference φ) :
    ¬ ClosedProof φ := by
  exact debt_nonempty_of_tag h1

/-- PF-adccc (item 333; ParrFolio.lean:764): `UnpaidFabrication [φ]`. -/
theorem model_PF_adccc (φ : PF)
    (h1 : CircularReference φ) :
    UnpaidFabrication φ := by
  exact debt_nonempty_of_tag h1

/-- PF-adccd (item 334; ParrFolio.lean:765): `Debt φ ≠ EmptyDebt`. -/
theorem model_PF_adccd (φ : PF)
    (h1 : UnbackedReference φ) :
    debtOf φ ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-adcce (item 335; ParrFolio.lean:766): `¬ ValidDerivation [φ]`. -/
theorem model_PF_adcce (φ : PF)
    (h1 : UngroundedReference φ) :
    ¬ ValidDerivation φ := by
  exact debt_nonempty_of_tag h1

/-- PF-adcda (item 336; ParrFolio.lean:767): `Debt φ ≠ EmptyDebt`. -/
theorem model_PF_adcda (φ : PF)
    (h1 : StaleReference φ) :
    debtOf φ ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-adcdb (item 337; ParrFolio.lean:768): `¬ PaperGrounded [φ]`. -/
theorem model_PF_adcdb (φ : PF)
    (h1 : PrematureReference φ) :
    ¬ PaperGrounded φ := by
  exact debt_nonempty_of_tag h1

/-- PF-adcdc (item 338; ParrFolio.lean:769): `UnpaidFabrication [φ]`. -/
theorem model_PF_adcdc (φ : PF)
    (h1 : AmbiguousReference φ) :
    UnpaidFabrication φ := by
  exact debt_nonempty_of_tag h1

/-- PF-adcdd (item 339; ParrFolio.lean:770): `Debt φ ≠ EmptyDebt`. -/
theorem model_PF_adcdd (φ : PF)
    (h1 : BrokenReference φ) :
    debtOf φ ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-adcde (item 340; ParrFolio.lean:771): `¬ ClosedProof [φ]`. -/
theorem model_PF_adcde (φ : PF)
    (h1 : VoidReference φ) :
    ¬ ClosedProof φ := by
  exact debt_nonempty_of_tag h1

/-- PF-adcea (item 341; ParrFolio.lean:772): `Debt φ ≠ EmptyDebt`. -/
theorem model_PF_adcea (φ : PF)
    (h1 : UncheckedReference φ) :
    debtOf φ ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-adceb (item 342; ParrFolio.lean:773): `¬ ValidDerivation [φ]`. -/
theorem model_PF_adceb (φ : PF)
    (h1 : FabricatedSourceRef φ) :
    ¬ ValidDerivation φ := by
  exact debt_nonempty_of_tag h1

/-- PF-adcec (item 343; ParrFolio.lean:774): `UnpaidFabrication [φ]`. -/
theorem model_PF_adcec (φ : PF)
    (h1 : SpeciousSourceRef φ) :
    UnpaidFabrication φ := by
  exact debt_nonempty_of_tag h1

/-- PF-adced (item 344; ParrFolio.lean:775): `Debt φ ≠ EmptyDebt`. -/
theorem model_PF_adced (φ : PF)
    (h1 : HollowSourceRef φ) :
    debtOf φ ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-adcee (item 345; ParrFolio.lean:776): `¬ PaperGrounded [φ]`. -/
theorem model_PF_adcee (φ : PF)
    (h1 : UnclosedReference φ) :
    ¬ PaperGrounded φ := by
  exact debt_nonempty_of_tag h1

/-- PF-addaa (item 346; ParrFolio.lean:777): `Debt φ ≠ EmptyDebt`. -/
theorem model_PF_addaa (φ : PF)
    (h1 : UncheckedStep φ) :
    debtOf φ ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-addab (item 347; ParrFolio.lean:778): `¬ ValidDerivation [φ]`. -/
theorem model_PF_addab (φ : PF)
    (h1 : SkippedStep φ) :
    ¬ ValidDerivation φ := by
  exact debt_nonempty_of_tag h1

/-- PF-addac (item 348; ParrFolio.lean:779): `UnpaidFabrication [φ]`. -/
theorem model_PF_addac (φ : PF)
    (h1 : FictiveStep φ) :
    UnpaidFabrication φ := by
  exact debt_nonempty_of_tag h1

/-- PF-addad (item 349; ParrFolio.lean:780): `Debt φ ≠ EmptyDebt`. -/
theorem model_PF_addad (φ : PF)
    (h1 : PhantomStep φ) :
    debtOf φ ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-addae (item 350; ParrFolio.lean:781): `¬ ClosedProof [φ]`. -/
theorem model_PF_addae (φ : PF)
    (h1 : HollowStep φ) :
    ¬ ClosedProof φ := by
  exact debt_nonempty_of_tag h1

/-- PF-addba (item 351; ParrFolio.lean:782): `Debt φ ≠ EmptyDebt`. -/
theorem model_PF_addba (φ : PF)
    (h1 : SpuriousStep φ) :
    debtOf φ ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-addbb (item 352; ParrFolio.lean:783): `¬ PaperGrounded [φ]`. -/
theorem model_PF_addbb (φ : PF)
    (h1 : BlankStep φ) :
    ¬ PaperGrounded φ := by
  exact debt_nonempty_of_tag h1

/-- PF-addbc (item 353; ParrFolio.lean:784): `UnpaidFabrication [φ]`. -/
theorem model_PF_addbc (φ : PF)
    (h1 : UnbackedStep φ) :
    UnpaidFabrication φ := by
  exact debt_nonempty_of_tag h1

/-- PF-addbd (item 354; ParrFolio.lean:785): `Debt φ ≠ EmptyDebt`. -/
theorem model_PF_addbd (φ : PF)
    (h1 : DetachedStep φ) :
    debtOf φ ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-addbe (item 355; ParrFolio.lean:786): `¬ ValidDerivation [φ]`. -/
theorem model_PF_addbe (φ : PF)
    (h1 : OrphanStep φ) :
    ¬ ValidDerivation φ := by
  exact debt_nonempty_of_tag h1

/-- PF-addca (item 356; ParrFolio.lean:787): `Debt φ ≠ EmptyDebt`. -/
theorem model_PF_addca (φ : PF)
    (h1 : UngroundedStep φ) :
    debtOf φ ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-addcb (item 357; ParrFolio.lean:788): `¬ ClosedProof [φ]`. -/
theorem model_PF_addcb (φ : PF)
    (h1 : PrematureStep φ) :
    ¬ ClosedProof φ := by
  exact debt_nonempty_of_tag h1

/-- PF-addcc (item 358; ParrFolio.lean:789): `UnpaidFabrication [φ]`. -/
theorem model_PF_addcc (φ : PF)
    (h1 : StaleStep φ) :
    UnpaidFabrication φ := by
  exact debt_nonempty_of_tag h1

/-- PF-addcd (item 359; ParrFolio.lean:790): `Debt φ ≠ EmptyDebt`. -/
theorem model_PF_addcd (φ : PF)
    (h1 : CircularStep φ) :
    debtOf φ ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-addce (item 360; ParrFolio.lean:791): `¬ PaperGrounded [φ]`. -/
theorem model_PF_addce (φ : PF)
    (h1 : ContradictoryStep φ) :
    ¬ PaperGrounded φ := by
  exact debt_nonempty_of_tag h1

/-- PF-addda (item 361; ParrFolio.lean:792): `Debt φ ≠ EmptyDebt`. -/
theorem model_PF_addda (φ : PF)
    (h1 : UnprovenStep φ) :
    debtOf φ ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-adddb (item 362; ParrFolio.lean:793): `¬ ValidDerivation [φ]`. -/
theorem model_PF_adddb (φ : PF)
    (h1 : SpeciousStep φ) :
    ¬ ValidDerivation φ := by
  exact debt_nonempty_of_tag h1

/-- PF-adddc (item 363; ParrFolio.lean:794): `UnpaidFabrication [φ]`. -/
theorem model_PF_adddc (φ : PF)
    (h1 : FabricatedInference φ) :
    UnpaidFabrication φ := by
  exact debt_nonempty_of_tag h1

/-- PF-adddd (item 364; ParrFolio.lean:795): `Debt φ ≠ EmptyDebt`. -/
theorem model_PF_adddd (φ : PF)
    (h1 : UnprovenInference φ) :
    debtOf φ ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-addde (item 365; ParrFolio.lean:796): `¬ ClosedProof [φ]`. -/
theorem model_PF_addde (φ : PF)
    (h1 : SpeciousInference φ) :
    ¬ ClosedProof φ := by
  exact debt_nonempty_of_tag h1

/-- PF-addea (item 366; ParrFolio.lean:797): `Debt φ ≠ EmptyDebt`. -/
theorem model_PF_addea (φ : PF)
    (h1 : FictiveInference φ) :
    debtOf φ ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-adeab (item 367; ParrFolio.lean:798): `¬ ValidDerivation [φ]`. -/
theorem model_PF_adeab (φ : PF)
    (h1 : PhantomInference φ) :
    ¬ ValidDerivation φ := by
  exact debt_nonempty_of_tag h1

/-- PF-adeac (item 368; ParrFolio.lean:799): `UnpaidFabrication [φ]`. -/
theorem model_PF_adeac (φ : PF)
    (h1 : HollowInferenceRule φ) :
    UnpaidFabrication φ := by
  exact debt_nonempty_of_tag h1

/-- PF-adead (item 369; ParrFolio.lean:800): `Debt φ ≠ EmptyDebt`. -/
theorem model_PF_adead (φ : PF)
    (h1 : UncheckedInference φ) :
    debtOf φ ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-adedd (item 370; ParrFolio.lean:801): `¬ CleanPaper [φ]`. -/
theorem model_PF_adedd (φ : PF)
    (h1 : OutOfContextClaim φ) :
    ¬ CleanPaper φ := by
  exact debt_nonempty_of_tag h1

/-- PF-adeee (item 371; ParrFolio.lean:802): `¬ PaperGrounded [φ]`. -/
theorem model_PF_adeee (φ : PF)
    (h1 : UnclosedInference φ) :
    ¬ PaperGrounded φ := by
  exact debt_nonempty_of_tag h1

/-- PF-aeaaa (item 372; ParrFolio.lean:803): `Debt Δ ≠ EmptyDebt`. -/
theorem model_PF_aeaaa (Δ : PF)
    (h1 : HasFabrication Δ) :
    debtOf Δ ≠ EmptyDebt := by
  rcases h1 with htag | htag
  · exact debt_nonempty_of_tag htag
  · exact debt_nonempty_of_tag htag

/-- PF-aeaab (item 373; ParrFolio.lean:804): `¬ CleanPaper [Δ]`. -/
theorem model_PF_aeaab (Δ : PF)
    (h1 : HasFabrication Δ) :
    ¬ CleanPaper Δ := by
  rcases h1 with htag | htag
  · exact debt_nonempty_of_tag htag
  · exact debt_nonempty_of_tag htag

/-- PF-aeaac (item 374; ParrFolio.lean:805): `UnpaidFabrication [Δ]`. -/
theorem model_PF_aeaac (Δ : PF)
    (h1 : HasFabrication Δ) :
    UnpaidFabrication Δ := by
  rcases h1 with htag | htag
  · exact debt_nonempty_of_tag htag
  · exact debt_nonempty_of_tag htag

/-- PF-aeaad (item 375; ParrFolio.lean:806): `¬ ValidDerivation [Δ]`. -/
theorem model_PF_aeaad (Δ : PF)
    (h1 : HasFabrication Δ) :
    ¬ ValidDerivation Δ := by
  rcases h1 with htag | htag
  · exact debt_nonempty_of_tag htag
  · exact debt_nonempty_of_tag htag

/-- PF-aeaae (item 376; ParrFolio.lean:807): `¬ PaperGrounded [Δ]`. -/
theorem model_PF_aeaae (Δ : PF)
    (h1 : HasFabrication Δ) :
    ¬ PaperGrounded Δ := by
  rcases h1 with htag | htag
  · exact debt_nonempty_of_tag htag
  · exact debt_nonempty_of_tag htag

/-- PF-aeaba (item 377; ParrFolio.lean:808): `¬ ClosedProof [Δ]`. -/
theorem model_PF_aeaba (Δ : PF)
    (h1 : HasFabrication Δ) :
    ¬ ClosedProof Δ := by
  rcases h1 with htag | htag
  · exact debt_nonempty_of_tag htag
  · exact debt_nonempty_of_tag htag

/-- PF-aeabb (item 378; ParrFolio.lean:809): `Debt Δ ≠ EmptyDebt`. -/
theorem model_PF_aeabb (Δ : PF)
    (h1 : HasPalimpsestDebt Δ) :
    debtOf Δ ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-aeabc (item 379; ParrFolio.lean:810): `¬ CleanPaper [Δ]`. -/
theorem model_PF_aeabc (Δ : PF)
    (h1 : HasPalimpsestDebt Δ) :
    ¬ CleanPaper Δ := by
  exact debt_nonempty_of_tag h1

/-- PF-aeabd (item 380; ParrFolio.lean:811): `Debt Δ ≠ EmptyDebt`. -/
theorem model_PF_aeabd (Δ : PF)
    (h1 : HasWeldClash Δ) :
    debtOf Δ ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-aeabe (item 381; ParrFolio.lean:812): `¬ CleanPaper [Δ]`. -/
theorem model_PF_aeabe (Δ : PF)
    (h1 : HasWeldClash Δ) :
    ¬ CleanPaper Δ := by
  exact debt_nonempty_of_tag h1

/-- PF-aeaca (item 382; ParrFolio.lean:813): `Debt Δ ≠ EmptyDebt`. -/
theorem model_PF_aeaca (Δ : PF)
    (h1 : HasVacuousSeal Δ) :
    debtOf Δ ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-aeacb (item 383; ParrFolio.lean:814): `¬ CleanPaper [Δ]`. -/
theorem model_PF_aeacb (Δ : PF)
    (h1 : HasVacuousSeal Δ) :
    ¬ CleanPaper Δ := by
  exact debt_nonempty_of_tag h1

/-- PF-aeacc (item 384; ParrFolio.lean:815): `Debt Δ ≠ EmptyDebt`. -/
theorem model_PF_aeacc (Δ : PF)
    (h1 : HasTwistDrift Δ) :
    debtOf Δ ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-aeacd (item 385; ParrFolio.lean:816): `¬ CleanPaper [Δ]`. -/
theorem model_PF_aeacd (Δ : PF)
    (h1 : HasTwistDrift Δ) :
    ¬ CleanPaper Δ := by
  exact debt_nonempty_of_tag h1

/-- PF-aeace (item 386; ParrFolio.lean:817): `Debt Δ ≠ EmptyDebt`. -/
theorem model_PF_aeace (Δ : PF)
    (h1 : HasFibreDebt Δ) :
    debtOf Δ ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-aeada (item 387; ParrFolio.lean:818): `¬ CleanPaper [Δ]`. -/
theorem model_PF_aeada (Δ : PF)
    (h1 : HasFibreDebt Δ) :
    ¬ CleanPaper Δ := by
  exact debt_nonempty_of_tag h1

/-- PF-aeadc (item 389; ParrFolio.lean:820): `¬ HasFabrication [Δ]`. -/
theorem model_PF_aeadc (Δ : PF)
    (h1 : CleanPaper Δ) :
    ¬ HasFabrication Δ := by
  intro hH
  rcases hH with htag | htag
  · exact debt_nonempty_of_tag htag h1
  · exact debt_nonempty_of_tag htag h1

/-- PF-aeadd (item 390; ParrFolio.lean:821): `¬ HasPalimpsestDebt [Δ]`. -/
theorem model_PF_aeadd (Δ : PF)
    (h1 : CleanPaper Δ) :
    ¬ HasPalimpsestDebt Δ := by
  intro hH
  exact debt_nonempty_of_tag hH h1

/-- PF-aeade (item 391; ParrFolio.lean:822): `¬ HasWeldClash [Δ]`. -/
theorem model_PF_aeade (Δ : PF)
    (h1 : CleanPaper Δ) :
    ¬ HasWeldClash Δ := by
  intro hH
  exact debt_nonempty_of_tag hH h1

/-- PF-aeaea (item 392; ParrFolio.lean:823): `¬ HasVacuousSeal [Δ]`. -/
theorem model_PF_aeaea (Δ : PF)
    (h1 : CleanPaper Δ) :
    ¬ HasVacuousSeal Δ := by
  intro hH
  exact debt_nonempty_of_tag hH h1

/-- PF-aeaeb (item 393; ParrFolio.lean:824): `¬ HasTwistDrift [Δ]`. -/
theorem model_PF_aeaeb (Δ : PF)
    (h1 : CleanPaper Δ) :
    ¬ HasTwistDrift Δ := by
  intro hH
  exact debt_nonempty_of_tag hH h1

/-- PF-aeaec (item 394; ParrFolio.lean:825): `¬ HasFibreDebt [Δ]`. -/
theorem model_PF_aeaec (Δ : PF)
    (h1 : CleanPaper Δ) :
    ¬ HasFibreDebt Δ := by
  intro hH
  exact debt_nonempty_of_tag hH h1

/-- PF-aeaed (item 395; ParrFolio.lean:826): `PaperGrounded [Δ]`. -/
theorem model_PF_aeaed (Δ : PF)
    (h1 : CleanPaper Δ) :
    PaperGrounded Δ := by
  exact h1

/-- PF-aeaee (item 396; ParrFolio.lean:827): `ClosedProof [Δ]`. -/
theorem model_PF_aeaee (Δ : PF)
    (h1 : CleanPaper Δ) :
    ClosedProof Δ := by
  exact h1

/-- PF-aebaa (item 397; ParrFolio.lean:828): `Debt (quillWeld a b) ≠ EmptyDebt`. -/
theorem model_PF_aebaa (a b : PF)
    (_h1 : QuillWeld a b)
    (h2 : HasFabrication a) :
    debtOf (quillWeld a b) ≠ EmptyDebt := by
  rcases h2 with htag | htag
  · exact debt_nonempty_of_tag (hasTagKind_quillWeld_of_left htag)
  · exact debt_nonempty_of_tag (hasTagKind_quillWeld_of_left htag)

/-- PF-aebab (item 398; ParrFolio.lean:829): `Debt (quillWeld a b) ≠ EmptyDebt`. -/
theorem model_PF_aebab (a b : PF)
    (_h1 : QuillWeld a b)
    (h2 : HasFabrication b) :
    debtOf (quillWeld a b) ≠ EmptyDebt := by
  rcases h2 with htag | htag
  · exact debt_nonempty_of_tag (hasTagKind_quillWeld_of_right htag)
  · exact debt_nonempty_of_tag (hasTagKind_quillWeld_of_right htag)

/-- PF-aebac (item 399; ParrFolio.lean:830): `Debt (fibreJoin a b) ≠ EmptyDebt`. -/
theorem model_PF_aebac (a b : PF)
    (h1 : FibreJoin a b)
    (_h2 : HasFabrication a) :
    debtOf (fibreJoin a b) ≠ EmptyDebt := by
  exact debt_nonempty_of_tag (hasTagKind_fibreJoin_of_left h1.1)

/-- PF-aebad (item 400; ParrFolio.lean:831): `Debt (fibreJoin a b) ≠ EmptyDebt`. -/
theorem model_PF_aebad (a b : PF)
    (h1 : FibreJoin a b)
    (_h2 : HasFabrication b) :
    debtOf (fibreJoin a b) ≠ EmptyDebt := by
  exact debt_nonempty_of_tag (hasTagKind_fibreJoin_of_left h1.1)

/-- PF-aebae (item 401; ParrFolio.lean:832): `Debt (sealStep σ φ) ≠ EmptyDebt`. -/
theorem model_PF_aebae (σ : String) (vacuous : Bool) (φ : PF)
    (h1 : SealStep σ φ)
    (_h2 : HasFabrication φ) :
    debtOf (sealStep σ vacuous φ) ≠ EmptyDebt := by
  exact debt_nonempty_of_tag (hasTagKind_sealStep_of_left h1)

/-- PF-aebba (item 402; ParrFolio.lean:833): `Debt f ≠ EmptyDebt`. -/
theorem model_PF_aebba (f g : PF)
    (h1 : PalimpsestErasure f g)
    (_h2 : HasFabrication f) :
    debtOf f ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1.1

/-- PF-aebbb (item 403; ParrFolio.lean:834): `Debt f ≠ EmptyDebt`. -/
theorem model_PF_aebbb (f g : PF)
    (h1 : PalimpsestErasure f g)
    (_h2 : HasFabrication g) :
    debtOf f ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1.1

/-- PF-aebbc (item 404; ParrFolio.lean:835): `Debt x ≠ EmptyDebt`. -/
theorem model_PF_aebbc (x : PF)
    (h1 : ParchmentTwist x)
    (_h2 : HasFabrication x) :
    debtOf x ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-aebbd (item 405; ParrFolio.lean:836): `CleanPaper [Δ]`. -/
theorem model_PF_aebbd (Δ : PF)
    (h1 : ¬ HasFabrication Δ)
    (h2 : ¬ HasPalimpsestDebt Δ)
    (h3 : ¬ HasWeldClash Δ)
    (h4 : ¬ HasVacuousSeal Δ)
    (h5 : ¬ HasTwistDrift Δ)
    (h6 : ¬ HasFibreDebt Δ) :
    CleanPaper Δ := by
  exact debt_empty_of_no_tags Δ h1 h2 h3 h4 h5 h6

/-- PF-aebbe (item 406; ParrFolio.lean:837): `ValidDerivation [Δ]`. -/
theorem model_PF_aebbe (Δ : PF)
    (h1 : CleanPaper Δ) :
    ValidDerivation Δ := by
  exact h1

/-- PF-aebca (item 407; ParrFolio.lean:838): `PaperGrounded [f, φ]`. -/
theorem model_PF_aebca (f : PF) (φ : StepProposal)
    (_h1 : QuillStep f φ)
    (h2 : CleanPaper (quillStep f φ)) :
    PaperGrounded (quillStep f φ) := by
  exact h2

/-- PF-aebcc (item 409; ParrFolio.lean:840): `HasAntecedentFolio [f, φ]`. -/
theorem model_PF_aebcc (f : PF) (φ : StepProposal)
    (_h1 : QuillStep f φ)
    (h2 : CleanPaper (quillStep f φ)) :
    HasAntecedentFolio f φ := by
  by_cases hAnt : φ.hasAntecedent = true
  · exact hAnt
  · exfalso
    exact model_PF_missing_antecedent f φ hAnt h2

/-- PF-aebcd (item 410; ParrFolio.lean:841): `¬ GhostQuill [f, φ]`. -/
theorem model_PF_aebcd (f : PF) (φ : StepProposal)
    (_h1 : QuillStep f φ)
    (h2 : CleanPaper (quillStep f φ)) :
    ¬ GhostQuill f φ := by
  intro hQ
  exact debt_nonempty_of_tag hQ h2

/-- PF-aebce (item 411; ParrFolio.lean:842): `¬ ForgedCitation [f, φ]`. -/
theorem model_PF_aebce (f : PF) (φ : StepProposal)
    (_h1 : QuillStep f φ)
    (h2 : CleanPaper (quillStep f φ)) :
    ¬ ForgedCitation f φ := by
  intro hQ
  exact debt_nonempty_of_tag hQ h2

/-- PF-aebda (item 412; ParrFolio.lean:843): `¬ CircularFolioChain [f, φ]`. -/
theorem model_PF_aebda (f : PF) (φ : StepProposal)
    (_h1 : QuillStep f φ)
    (h2 : CleanPaper (quillStep f φ)) :
    ¬ CircularFolioChain f φ := by
  intro hQ
  exact debt_nonempty_of_tag hQ h2

/-- PF-aebdb (item 413; ParrFolio.lean:844): `¬ OrphanTheorem [f, φ]`. -/
theorem model_PF_aebdb (f : PF) (φ : StepProposal)
    (_h1 : QuillStep f φ)
    (h2 : CleanPaper (quillStep f φ)) :
    ¬ OrphanTheorem f φ := by
  intro hQ
  exact debt_nonempty_of_tag hQ h2

/-- PF-aebdc (item 414; ParrFolio.lean:845): `¬ UninscribedPremise [f, φ]`. -/
theorem model_PF_aebdc (f : PF) (φ : StepProposal)
    (_h1 : QuillStep f φ)
    (h2 : CleanPaper (quillStep f φ)) :
    ¬ UninscribedPremise f φ := by
  intro hQ
  exact debt_nonempty_of_tag hQ h2

/-- PF-aebdd (item 415; ParrFolio.lean:846): `¬ PhantomLemma [f, φ]`. -/
theorem model_PF_aebdd (f : PF) (φ : StepProposal)
    (_h1 : QuillStep f φ)
    (h2 : CleanPaper (quillStep f φ)) :
    ¬ PhantomLemma f φ := by
  intro hQ
  exact debt_nonempty_of_tag hQ h2

/-- PF-aebde (item 416; ParrFolio.lean:847): `¬ DetachedCorollary [f, φ]`. -/
theorem model_PF_aebde (f : PF) (φ : StepProposal)
    (_h1 : QuillStep f φ)
    (h2 : CleanPaper (quillStep f φ)) :
    ¬ DetachedCorollary f φ := by
  intro hQ
  exact debt_nonempty_of_tag hQ h2

/-- PF-aebea (item 417; ParrFolio.lean:848): `¬ InventedScholium [f, φ]`. -/
theorem model_PF_aebea (f : PF) (φ : StepProposal)
    (_h1 : QuillStep f φ)
    (h2 : CleanPaper (quillStep f φ)) :
    ¬ InventedScholium f φ := by
  intro hQ
  exact debt_nonempty_of_tag hQ h2

/-- PF-aebeb (item 418; ParrFolio.lean:849): `¬ SpuriousGloss [f, φ]`. -/
theorem model_PF_aebeb (f : PF) (φ : StepProposal)
    (_h1 : QuillStep f φ)
    (h2 : CleanPaper (quillStep f φ)) :
    ¬ SpuriousGloss f φ := by
  intro hQ
  exact debt_nonempty_of_tag hQ h2

/-- PF-aebec (item 419; ParrFolio.lean:850): `¬ BlankFolioAssertion [f, φ]`. -/
theorem model_PF_aebec (f : PF) (φ : StepProposal)
    (_h1 : QuillStep f φ)
    (h2 : CleanPaper (quillStep f φ)) :
    ¬ BlankFolioAssertion f φ := by
  intro hQ
  exact debt_nonempty_of_tag hQ h2

/-- PF-aebed (item 420; ParrFolio.lean:851): `¬ FabricatedSource [f, φ]`. -/
theorem model_PF_aebed (f : PF) (φ : StepProposal)
    (_h1 : QuillStep f φ)
    (h2 : CleanPaper (quillStep f φ)) :
    ¬ FabricatedSource f φ := by
  intro hQ
  exact debt_nonempty_of_tag hQ h2

/-- PF-aebee (item 421; ParrFolio.lean:852): `¬ SeveredChain [f, φ]`. -/
theorem model_PF_aebee (f : PF) (φ : StepProposal)
    (_h1 : QuillStep f φ)
    (h2 : CleanPaper (quillStep f φ)) :
    ¬ SeveredChain f φ := by
  intro hQ
  exact debt_nonempty_of_tag hQ h2

/-- PF-aecaa (item 422; ParrFolio.lean:853): `¬ UnlinkedAxiom [f, φ]`. -/
theorem model_PF_aecaa (f : PF) (φ : StepProposal)
    (_h1 : QuillStep f φ)
    (h2 : CleanPaper (quillStep f φ)) :
    ¬ UnlinkedAxiom f φ := by
  intro hQ
  exact debt_nonempty_of_tag hQ h2

/-- PF-aecab (item 423; ParrFolio.lean:854): `¬ FictiveProofStep [f, φ]`. -/
theorem model_PF_aecab (f : PF) (φ : StepProposal)
    (_h1 : QuillStep f φ)
    (h2 : CleanPaper (quillStep f φ)) :
    ¬ FictiveProofStep f φ := by
  intro hQ
  exact debt_nonempty_of_tag hQ h2

/-- PF-aecac (item 424; ParrFolio.lean:855): `¬ HollowInference [f, φ]`. -/
theorem model_PF_aecac (f : PF) (φ : StepProposal)
    (_h1 : QuillStep f φ)
    (h2 : CleanPaper (quillStep f φ)) :
    ¬ HollowInference f φ := by
  intro hQ
  exact debt_nonempty_of_tag hQ h2

/-- PF-aecad (item 425; ParrFolio.lean:856): `¬ AbsentWitness [f, φ]`. -/
theorem model_PF_aecad (f : PF) (φ : StepProposal)
    (_h1 : QuillStep f φ)
    (h2 : CleanPaper (quillStep f φ)) :
    ¬ AbsentWitness f φ := by
  intro hQ
  exact debt_nonempty_of_tag hQ h2

/-- PF-aecae (item 426; ParrFolio.lean:857): `¬ BrokenFolioLink [f, φ]`. -/
theorem model_PF_aecae (f : PF) (φ : StepProposal)
    (_h1 : QuillStep f φ)
    (h2 : CleanPaper (quillStep f φ)) :
    ¬ BrokenFolioLink f φ := by
  intro hQ
  exact debt_nonempty_of_tag hQ h2

/-- PF-aecba (item 427; ParrFolio.lean:858): `¬ UnbackedClaim [f, φ]`. -/
theorem model_PF_aecba (f : PF) (φ : StepProposal)
    (_h1 : QuillStep f φ)
    (h2 : CleanPaper (quillStep f φ)) :
    ¬ UnbackedClaim f φ := by
  intro hQ
  exact debt_nonempty_of_tag hQ h2

/-- PF-aecbb (item 428; ParrFolio.lean:859): `¬ FabricatedAttribution [f, φ]`. -/
theorem model_PF_aecbb (f : PF) (φ : StepProposal)
    (_h1 : QuillStep f φ)
    (h2 : CleanPaper (quillStep f φ)) :
    ¬ FabricatedAttribution f φ := by
  intro hQ
  exact debt_nonempty_of_tag hQ h2

/-- PF-aecbc (item 429; ParrFolio.lean:860): `¬ MissingProofBody [f, φ]`. -/
theorem model_PF_aecbc (f : PF) (φ : StepProposal)
    (_h1 : QuillStep f φ)
    (h2 : CleanPaper (quillStep f φ)) :
    ¬ MissingProofBody f φ := by
  intro hQ
  exact debt_nonempty_of_tag hQ h2

/-- PF-aecbd (item 430; ParrFolio.lean:861): `¬ SpeculativeFolio [f, φ]`. -/
theorem model_PF_aecbd (f : PF) (φ : StepProposal)
    (_h1 : QuillStep f φ)
    (h2 : CleanPaper (quillStep f φ)) :
    ¬ SpeculativeFolio f φ := by
  intro hQ
  exact debt_nonempty_of_tag hQ h2

/-- PF-aecbe (item 431; ParrFolio.lean:862): `¬ UngroundedConclusion [f, φ]`. -/
theorem model_PF_aecbe (f : PF) (φ : StepProposal)
    (_h1 : QuillStep f φ)
    (h2 : CleanPaper (quillStep f φ)) :
    ¬ UngroundedConclusion f φ := by
  intro hQ
  exact debt_nonempty_of_tag hQ h2

/-- PF-aecca (item 432; ParrFolio.lean:863): `¬ FabricatedDerivation [f, φ]`. -/
theorem model_PF_aecca (f : PF) (φ : StepProposal)
    (_h1 : QuillStep f φ)
    (h2 : CleanPaper (quillStep f φ)) :
    ¬ FabricatedDerivation f φ := by
  intro hQ
  exact debt_nonempty_of_tag hQ h2

/-- PF-aeccb (item 433; ParrFolio.lean:864): `¬ GhostTrace [f, g, φ]`. -/
theorem model_PF_aeccb (f g : PF) (φ : StepProposal)
    (_h1 : PalimpsestErasure f g)
    (h2 : CleanPaper f) :
    ¬ GhostTrace f g φ := by
  intro hQ
  exact debt_nonempty_of_tag hQ.1 h2

/-- PF-aeccc (item 434; ParrFolio.lean:865): `¬ UnattestedRemainder [f, g]`. -/
theorem model_PF_aeccc (f g : PF) (_φ : StepProposal)
    (_h1 : PalimpsestErasure f g)
    (h2 : CleanPaper f) :
    ¬ UnattestedRemainder f g := by
  intro hQ
  exact debt_nonempty_of_tag hQ.1 h2

/-- PF-aeccd (item 435; ParrFolio.lean:866): `¬ Clash [c, d]`. -/
theorem model_PF_aeccd (c d : PF)
    (_h1 : QuillWeld c d)
    (h2 : CleanPaper (quillWeld c d)) :
    ¬ Clash c d := by
  intro hQ
  exact debt_nonempty_of_tag hQ h2

/-- PF-aecce (item 436; ParrFolio.lean:867): `¬ BrokenSeam [c, d]`. -/
theorem model_PF_aecce (c d : PF)
    (_h1 : QuillWeld c d)
    (h2 : CleanPaper (quillWeld c d)) :
    ¬ BrokenSeam c d := by
  intro hQ
  exact debt_nonempty_of_tag hQ h2

/-- PF-aecda (item 437; ParrFolio.lean:868): `¬ VacuousSeal [σ]`. -/
theorem model_PF_aecda (σ : String) (vacuous : Bool) (φ : PF)
    (_h1 : SealStep σ φ)
    (h2 : CleanPaper (sealStep σ vacuous φ)) :
    ¬ VacuousSeal σ vacuous := by
  intro hV
  have hv : vacuous = true := hV
  rw [hv] at h2
  simp [CleanPaper, debtOf, sealStep, EmptyDebt] at h2

/-- PF-aecdb (item 438; ParrFolio.lean:869): `¬ TrivialAssertion [φ]`. -/
theorem model_PF_aecdb (σ : String) (vacuous : Bool) (φ : PF)
    (_h1 : SealStep σ φ)
    (h2 : CleanPaper (sealStep σ vacuous φ)) :
    ¬ TrivialAssertion φ := by
  intro hQ
  exact debt_nonempty_of_tag (hasTagKind_sealStep_of_left hQ) h2

/-- PF-aecdc (item 439; ParrFolio.lean:870): `¬ ForgedSeal [σ]`. -/
theorem model_PF_aecdc (σ : String) (vacuous : Bool) (φ : PF)
    (_h1 : SealStep σ φ)
    (h2 : CleanPaper (sealStep σ vacuous φ)) :
    ¬ ForgedSeal σ vacuous := by
  intro hV
  have hv : vacuous = true := hV
  rw [hv] at h2
  simp [CleanPaper, debtOf, sealStep, EmptyDebt] at h2

/-- PF-aecdd (item 440; ParrFolio.lean:871): `¬ InvertedAttribution [x]`. -/
theorem model_PF_aecdd (x : PF)
    (_h1 : ParchmentTwist x)
    (h2 : CleanPaper x) :
    ¬ InvertedAttribution x := by
  intro hQ
  exact debt_nonempty_of_tag hQ h2

/-- PF-aecde (item 441; ParrFolio.lean:872): `¬ MisattributedClaim [x]`. -/
theorem model_PF_aecde (x : PF)
    (_h1 : ParchmentTwist x)
    (h2 : CleanPaper x) :
    ¬ MisattributedClaim x := by
  intro hQ
  exact debt_nonempty_of_tag hQ h2

/-- PF-aecea (item 442; ParrFolio.lean:873): `CleanPaper [a]`. -/
theorem model_PF_aecea (a b : PF)
    (_h1 : MarginaliaFibre a b)
    (h2 : CleanPaper (fibreJoin a b)) :
    CleanPaper a := by
  have happ : a.debt ++ b.debt = [] := by simpa [CleanPaper, debtOf, fibreJoin, EmptyDebt] using h2
  exact (List.append_eq_nil_iff.mp happ).1

/-- PF-aeceb (item 443; ParrFolio.lean:874): `CleanPaper [b]`. -/
theorem model_PF_aeceb (a b : PF)
    (_h1 : MarginaliaFibre a b)
    (h2 : CleanPaper (fibreJoin a b)) :
    CleanPaper b := by
  have happ : a.debt ++ b.debt = [] := by simpa [CleanPaper, debtOf, fibreJoin, EmptyDebt] using h2
  exact (List.append_eq_nil_iff.mp happ).2

/-- PF-aecec (item 444; ParrFolio.lean:875): `¬ UnanchoredGloss [a, b]`. -/
theorem model_PF_aecec (a b : PF)
    (_h1 : MarginaliaFibre a b)
    (h2 : CleanPaper (fibreJoin a b)) :
    ¬ UnanchoredGloss a b := by
  intro hQ
  exact debt_nonempty_of_tag (hasTagKind_fibreJoin_of_left hQ.1) h2

/-- PF-aeced (item 445; ParrFolio.lean:876): `¬ FloatingScholium [a, b]`. -/
theorem model_PF_aeced (a b : PF)
    (_h1 : MarginaliaFibre a b)
    (h2 : CleanPaper (fibreJoin a b)) :
    ¬ FloatingScholium a b := by
  intro hQ
  exact debt_nonempty_of_tag (hasTagKind_fibreJoin_of_left hQ.1) h2

/-- PF-aecee (item 446; ParrFolio.lean:877): `¬ DisconnectedNote [a, b]`. -/
theorem model_PF_aecee (a b : PF)
    (_h1 : MarginaliaFibre a b)
    (h2 : CleanPaper (fibreJoin a b)) :
    ¬ DisconnectedNote a b := by
  intro hQ
  exact debt_nonempty_of_tag (hasTagKind_fibreJoin_of_left hQ.1) h2

/-- PF-aedaa (item 447; ParrFolio.lean:878): `¬ CleanPaper [φ]`. -/
theorem model_PF_aedaa (φ : PF)
    (h1 : UnprovedConjecture φ) :
    ¬ CleanPaper φ := by
  exact debt_nonempty_of_tag h1

/-- PF-aedab (item 448; ParrFolio.lean:879): `¬ CleanPaper [φ]`. -/
theorem model_PF_aedab (φ : PF)
    (h1 : VacuousStatement φ) :
    ¬ CleanPaper φ := by
  exact debt_nonempty_of_tag h1

/-- PF-aedac (item 449; ParrFolio.lean:880): `¬ CleanPaper [φ]`. -/
theorem model_PF_aedac (φ : PF)
    (h1 : OverclaimedTheorem φ) :
    ¬ CleanPaper φ := by
  exact debt_nonempty_of_tag h1

/-- PF-aedad (item 450; ParrFolio.lean:881): `¬ CleanPaper [φ]`. -/
theorem model_PF_aedad (φ : PF)
    (h1 : UnformalizedDefinition φ) :
    ¬ CleanPaper φ := by
  exact debt_nonempty_of_tag h1

/-- PF-aedae (item 451; ParrFolio.lean:882): `¬ CleanPaper [φ]`. -/
theorem model_PF_aedae (φ : PF)
    (h1 : MissingQuantifierBound φ) :
    ¬ CleanPaper φ := by
  exact debt_nonempty_of_tag h1

/-- PF-aedba (item 452; ParrFolio.lean:883): `¬ CleanPaper [φ]`. -/
theorem model_PF_aedba (φ : PF)
    (h1 : UncheckedHypothesis φ) :
    ¬ CleanPaper φ := by
  exact debt_nonempty_of_tag h1

/-- PF-aedbb (item 453; ParrFolio.lean:884): `¬ CleanPaper [φ]`. -/
theorem model_PF_aedbb (φ : PF)
    (h1 : PlaceholderProof φ) :
    ¬ CleanPaper φ := by
  exact debt_nonempty_of_tag h1

/-- PF-aedbc (item 454; ParrFolio.lean:885): `¬ CleanPaper [φ]`. -/
theorem model_PF_aedbc (φ : PF)
    (h1 : StubTheorem φ) :
    ¬ CleanPaper φ := by
  exact debt_nonempty_of_tag h1

/-- PF-aedbd (item 455; ParrFolio.lean:886): `¬ CleanPaper [φ]`. -/
theorem model_PF_aedbd (φ : PF)
    (h1 : HandWavedStep φ) :
    ¬ CleanPaper φ := by
  exact debt_nonempty_of_tag h1

/-- PF-aedbe (item 456; ParrFolio.lean:887): `¬ CleanPaper [φ]`. -/
theorem model_PF_aedbe (φ : PF)
    (h1 : InformalLeap φ) :
    ¬ CleanPaper φ := by
  exact debt_nonempty_of_tag h1

/-- PF-aedca (item 457; ParrFolio.lean:888): `¬ CleanPaper [φ]`. -/
theorem model_PF_aedca (φ : PF)
    (h1 : AttestedWithoutProof φ) :
    ¬ CleanPaper φ := by
  exact debt_nonempty_of_tag h1

/-- PF-aedcb (item 458; ParrFolio.lean:889): `¬ CleanPaper [φ]`. -/
theorem model_PF_aedcb (φ : PF)
    (h1 : ClaimedClosedWithoutKernel φ) :
    ¬ CleanPaper φ := by
  exact debt_nonempty_of_tag h1

/-- PF-aedcc (item 459; ParrFolio.lean:890): `¬ CleanPaper [φ]`. -/
theorem model_PF_aedcc (φ : PF)
    (h1 : PrematureClosure φ) :
    ¬ CleanPaper φ := by
  exact debt_nonempty_of_tag h1

/-- PF-aedcd (item 460; ParrFolio.lean:891): `¬ CleanPaper [φ]`. -/
theorem model_PF_aedcd (φ : PF)
    (h1 : FalseClosure φ) :
    ¬ CleanPaper φ := by
  exact debt_nonempty_of_tag h1

/-- PF-aedce (item 461; ParrFolio.lean:892): `¬ CleanPaper [φ]`. -/
theorem model_PF_aedce (φ : PF)
    (h1 : CosmeticClosure φ) :
    ¬ CleanPaper φ := by
  exact debt_nonempty_of_tag h1

/-- PF-aedda (item 462; ParrFolio.lean:893): `¬ CleanPaper [φ]`. -/
theorem model_PF_aedda (φ : PF)
    (h1 : SummaryDrift φ) :
    ¬ CleanPaper φ := by
  exact debt_nonempty_of_tag h1

/-- PF-aeddb (item 463; ParrFolio.lean:894): `¬ CleanPaper [φ]`. -/
theorem model_PF_aeddb (φ : PF)
    (h1 : AbstractOverclaim φ) :
    ¬ CleanPaper φ := by
  exact debt_nonempty_of_tag h1

/-- PF-aeddc (item 464; ParrFolio.lean:895): `¬ CleanPaper [φ]`. -/
theorem model_PF_aeddc (φ : PF)
    (h1 : IntroductionInflation φ) :
    ¬ CleanPaper φ := by
  exact debt_nonempty_of_tag h1

/-- PF-aeddd (item 465; ParrFolio.lean:896): `¬ CleanPaper [φ]`. -/
theorem model_PF_aeddd (φ : PF)
    (h1 : ConclusionBluff φ) :
    ¬ CleanPaper φ := by
  exact debt_nonempty_of_tag h1

/-- PF-aedde (item 466; ParrFolio.lean:897): `¬ CleanPaper [φ]`. -/
theorem model_PF_aedde (φ : PF)
    (h1 : UnbackedSummary φ) :
    ¬ CleanPaper φ := by
  exact debt_nonempty_of_tag h1

/-- PF-aedea (item 467; ParrFolio.lean:898): `¬ CleanPaper [φ]`. -/
theorem model_PF_aedea (φ : PF)
    (h1 : FabricatedCitation φ) :
    ¬ CleanPaper φ := by
  exact debt_nonempty_of_tag h1

/-- PF-aedeb (item 468; ParrFolio.lean:899): `¬ CleanPaper [φ]`. -/
theorem model_PF_aedeb (φ : PF)
    (h1 : MissingCitation φ) :
    ¬ CleanPaper φ := by
  exact debt_nonempty_of_tag h1

/-- PF-aedec (item 469; ParrFolio.lean:900): `¬ CleanPaper [φ]`. -/
theorem model_PF_aedec (φ : PF)
    (h1 : MisquotedClaim φ) :
    ¬ CleanPaper φ := by
  exact debt_nonempty_of_tag h1

/-- PF-aeeee (item 470; ParrFolio.lean:901): `¬ CleanPaper [φ]`. -/
theorem model_PF_aeeee (φ : PF)
    (h1 : DistortedQuote φ) :
    ¬ CleanPaper φ := by
  exact debt_nonempty_of_tag h1

end ParrFolioModel
