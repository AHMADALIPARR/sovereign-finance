/-!
# Non-Trivial Semantic Model for `ParrFolioAlgebra` (the 500)
Zero `axiom` declarations. Every carrier, operation, predicate, and non-triviality
witness is constructed explicitly in Lean 4's core type theory.
Same model scaffolding as `hkdsl/ParrFolioModel.lean` (the 470); this file discharges
the 500 `ParrFabricationDebt_*` statements of `hkdsl/ParrFolioAlgebra.lean` as
`model_PFAlg_<id>` theorems. Three statements are REFUTED in this model
(PF-aaaac, PF-aaddc, PF-abbce; see their `model_PFAlg_*_refuted` theorems);
they are not claimed.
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

/-! ## The 500 Model Theorems (ParrFolioAlgebra)

Each `ParrFabricationDebt_*` statement of `hkdsl/ParrFolioAlgebra.lean`, proved in this
model. `model_PFAlg_<id>` discharges PF-`<id>` of the Algebra file. Only kernel-checked proofs; no axioms
beyond Lean's standard `propext` (see the `#print axioms` audit).
-/

/-- PF-aaaaa (Algebra item 1; ParrFolioAlgebra.lean:429): `Debt (quillStep f φ) ≠ EmptyDebt`. -/
theorem model_PFAlg_aaaaa (f : PF) (φ : StepProposal)
    (h1 : Fabricated f φ) :
    debtOf (quillStep f φ) ≠ EmptyDebt := by
  exact model_PF_aaaaa f φ h1

/-- PF-aaaab (Algebra item 2; ParrFolioAlgebra.lean:431): `UnpaidFabrication [f, φ]`. -/
theorem model_PFAlg_aaaab (f : PF) (φ : StepProposal)
    (h1 : ¬ HasAntecedentFolio f φ) :
    UnpaidFabrication (quillStep f φ) := by
  exact model_PF_missing_antecedent f φ h1

/-- PF-aaaac (Algebra item 3; ParrFolioAlgebra.lean:433): `¬ PaperGrounded [f, φ]`.
    REFUTED in this model: `HasAntecedentFolio` is what makes a step grounded, so the claim is backwards, refuted by `rootFolio` + `validStep`.
    The negation below is proved; the statement itself is NOT claimed. -/
theorem model_PFAlg_aaaac_refuted :
    ¬ (∀ (f : PF) (φ : StepProposal), HasAntecedentFolio f φ → ¬ PaperGrounded (quillStep f φ)) := by
  intro h
  have hc := h rootFolio validStep rfl
  exact hc (by simp [PaperGrounded, quillStep, rootFolio, validStep])

/-- PF-aaaad (Algebra item 4; ParrFolioAlgebra.lean:435): `¬ ClosedProof [f, φ]`. -/
theorem model_PFAlg_aaaad (f : PF) (φ : StepProposal)
    (h1 : ForgedCitation f φ) :
    ¬ ClosedProof (quillStep f φ) := by
  exact debt_nonempty_of_tag h1

/-- PF-aaaae (Algebra item 5; ParrFolioAlgebra.lean:437): `¬ ValidDerivation [f, φ]`. -/
theorem model_PFAlg_aaaae (f : PF) (φ : StepProposal)
    (h1 : CircularFolioChain f φ) :
    ¬ ValidDerivation (quillStep f φ) := by
  exact debt_nonempty_of_tag h1

/-- PF-aaaba (Algebra item 6; ParrFolioAlgebra.lean:439): `Debt (quillStep f φ) ≠ EmptyDebt`. -/
theorem model_PFAlg_aaaba (f g : PF) (φ : StepProposal)
    (h1 : PalimpsestErasure f g)
    (_h2 : GhostTrace f g φ) :
    debtOf (quillStep f φ) ≠ EmptyDebt := by
  exact debt_nonempty_of_tag (hasTagKind_quillStep_of_left h1.1)

/-- PF-aaabb (Algebra item 7; ParrFolioAlgebra.lean:441): `¬ PaperGrounded [f, φ]`. -/
theorem model_PFAlg_aaabb (f g : PF) (φ : StepProposal)
    (h1 : ScrapedInk f g) :
    ¬ PaperGrounded (quillStep f φ) := by
  exact debt_nonempty_of_tag (hasTagKind_quillStep_of_left h1.1)

/-- PF-aaabc (Algebra item 8; ParrFolioAlgebra.lean:443): `UnpaidFabrication [f, φ]`. -/
theorem model_PFAlg_aaabc (f g : PF) (φ : StepProposal)
    (h1 : OverwrittenFolio f g) :
    UnpaidFabrication (quillStep f φ) := by
  exact debt_nonempty_of_tag (hasTagKind_quillStep_of_left h1.1)

/-- PF-aaabd (Algebra item 9; ParrFolioAlgebra.lean:445): `Debt (quillWeld c d) ≠ EmptyDebt`. -/
theorem model_PFAlg_aaabd (c d : PF)
    (_h1 : QuillWeld c d)
    (h2 : Clash c d) :
    debtOf (quillWeld c d) ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h2

/-- PF-aaabe (Algebra item 10; ParrFolioAlgebra.lean:447): `¬ ValidDerivation [φ]`. -/
theorem model_PFAlg_aaabe (c d _φ : PF)
    (h1 : BrokenSeam c d) :
    ¬ ValidDerivation (quillWeld c d) := by
  exact debt_nonempty_of_tag h1

/-- PF-aaaca (Algebra item 11; ParrFolioAlgebra.lean:449): `UnpaidFabrication [φ]`. -/
theorem model_PFAlg_aaaca (c d _φ : PF)
    (h1 : UnalignedQuill c d) :
    UnpaidFabrication (quillWeld c d) := by
  exact debt_nonempty_of_tag (hasTagKind_quillWeld_of_left h1.1)

/-- PF-aaacb (Algebra item 12; ParrFolioAlgebra.lean:451): `¬ PaperGrounded [φ]`. -/
theorem model_PFAlg_aaacb (c d _φ : PF)
    (h1 : SkewedFolioWeld c d) :
    ¬ PaperGrounded (quillWeld c d) := by
  exact debt_nonempty_of_tag (hasTagKind_quillWeld_of_left h1.1)

/-- PF-aaacc (Algebra item 13; ParrFolioAlgebra.lean:453): `Debt (sealStep σ φ) ≠ EmptyDebt`. -/
theorem model_PFAlg_aaacc (σ : String) (vacuous : Bool) (φ : PF)
    (h1 : VacuousSeal σ vacuous)
    (_h2 : Asserts σ φ) :
    debtOf (sealStep σ vacuous φ) ≠ EmptyDebt := by
  have hv : vacuous = true := h1
  intro hE
  simp [ValidDerivation, PaperGrounded, ClosedProof, CleanPaper, UnpaidFabrication, debtOf, sealStep, hv, EmptyDebt] at hE

/-- PF-aaacd (Algebra item 14; ParrFolioAlgebra.lean:455): `¬ PaperGrounded [φ]`. -/
theorem model_PFAlg_aaacd (σ : String) (vacuous : Bool) (φ : PF)
    (h1 : ForgedSeal σ vacuous) :
    ¬ PaperGrounded (sealStep σ vacuous φ) := by
  have hv : vacuous = true := h1
  intro hE
  simp [ValidDerivation, PaperGrounded, ClosedProof, CleanPaper, UnpaidFabrication, debtOf, sealStep, hv, EmptyDebt] at hE

/-- PF-aaace (Algebra item 15; ParrFolioAlgebra.lean:457): `UnpaidFabrication [φ]`. -/
theorem model_PFAlg_aaace (σ : String) (vacuous : Bool) (φ : PF)
    (h1 : UnverifiedStamp σ vacuous) :
    UnpaidFabrication (sealStep σ vacuous φ) := by
  have hv : vacuous = true := h1
  intro hE
  simp [ValidDerivation, PaperGrounded, ClosedProof, CleanPaper, UnpaidFabrication, debtOf, sealStep, hv, EmptyDebt] at hE

/-- PF-aaada (Algebra item 16; ParrFolioAlgebra.lean:459): `Debt x ≠ EmptyDebt`. -/
theorem model_PFAlg_aaada (x : PF)
    (h1 : InvertedAttribution x) :
    debtOf x ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-aaadb (Algebra item 17; ParrFolioAlgebra.lean:461): `¬ PaperGrounded [x]`. -/
theorem model_PFAlg_aaadb (x : PF)
    (h1 : MisattributedClaim x) :
    ¬ PaperGrounded x := by
  exact debt_nonempty_of_tag h1

/-- PF-aaadc (Algebra item 18; ParrFolioAlgebra.lean:463): `UnpaidFabrication [x]`. -/
theorem model_PFAlg_aaadc (x : PF)
    (h1 : SwappedAuthorship x) :
    UnpaidFabrication x := by
  exact debt_nonempty_of_tag h1

/-- PF-aaadd (Algebra item 19; ParrFolioAlgebra.lean:465): `Debt (quillStep f φ) ≠ EmptyDebt`. -/
theorem model_PFAlg_aaadd (f : PF) (φ : StepProposal)
    (h1 : OrphanTheorem f φ) :
    debtOf (quillStep f φ) ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-aaade (Algebra item 20; ParrFolioAlgebra.lean:467): `UnpaidFabrication [f, φ]`. -/
theorem model_PFAlg_aaade (f : PF) (φ : StepProposal)
    (h1 : ¬ HasAntecedentFolio f φ) :
    UnpaidFabrication (quillStep f φ) := by
  exact model_PF_missing_antecedent f φ h1

/-- PF-aaaea (Algebra item 21; ParrFolioAlgebra.lean:469): `¬ PaperGrounded [f, φ]`. -/
theorem model_PFAlg_aaaea (f : PF) (φ : StepProposal)
    (h1 : PhantomLemma f φ) :
    ¬ PaperGrounded (quillStep f φ) := by
  exact debt_nonempty_of_tag h1

/-- PF-aaaeb (Algebra item 22; ParrFolioAlgebra.lean:471): `¬ ClosedProof [f, φ]`. -/
theorem model_PFAlg_aaaeb (f : PF) (φ : StepProposal)
    (h1 : DetachedCorollary f φ) :
    ¬ ClosedProof (quillStep f φ) := by
  exact debt_nonempty_of_tag h1

/-- PF-aaaec (Algebra item 23; ParrFolioAlgebra.lean:473): `¬ ValidDerivation [f, φ]`. -/
theorem model_PFAlg_aaaec (f : PF) (φ : StepProposal)
    (h1 : InventedScholium f φ) :
    ¬ ValidDerivation (quillStep f φ) := by
  exact debt_nonempty_of_tag h1

/-- PF-aaaed (Algebra item 24; ParrFolioAlgebra.lean:475): `Debt (quillStep f φ) ≠ EmptyDebt`. -/
theorem model_PFAlg_aaaed (f g : PF) (φ : StepProposal)
    (h1 : ErasedPremise f g)
    (_h2 : GhostTrace f g φ) :
    debtOf (quillStep f φ) ≠ EmptyDebt := by
  exact debt_nonempty_of_tag (hasTagKind_quillStep_of_left h1.1)

/-- PF-aaaee (Algebra item 25; ParrFolioAlgebra.lean:477): `¬ PaperGrounded [f, φ]`. -/
theorem model_PFAlg_aaaee (f g : PF) (φ : StepProposal)
    (h1 : UnrepairedPalimpsest f g) :
    ¬ PaperGrounded (quillStep f φ) := by
  exact debt_nonempty_of_tag (hasTagKind_quillStep_of_left h1.1)

/-- PF-aabaa (Algebra item 26; ParrFolioAlgebra.lean:479): `UnpaidFabrication [f, φ]`. -/
theorem model_PFAlg_aabaa (f g : PF) (φ : StepProposal)
    (h1 : HiddenErasure f g) :
    UnpaidFabrication (quillStep f φ) := by
  exact debt_nonempty_of_tag (hasTagKind_quillStep_of_left h1.1)

/-- PF-aabab (Algebra item 27; ParrFolioAlgebra.lean:481): `Debt (quillWeld c d) ≠ EmptyDebt`. -/
theorem model_PFAlg_aabab (c d : PF)
    (_h1 : QuillWeld c d)
    (h2 : DisjointMargin c d) :
    debtOf (quillWeld c d) ≠ EmptyDebt := by
  exact debt_nonempty_of_tag (hasTagKind_quillWeld_of_left h2.1)

/-- PF-aabac (Algebra item 28; ParrFolioAlgebra.lean:483): `¬ ValidDerivation [φ]`. -/
theorem model_PFAlg_aabac (c d _φ : PF)
    (h1 : PrematureWeld c d) :
    ¬ ValidDerivation (quillWeld c d) := by
  exact debt_nonempty_of_tag (hasTagKind_quillWeld_of_left h1.1)

/-- PF-aabad (Algebra item 29; ParrFolioAlgebra.lean:485): `UnpaidFabrication [φ]`. -/
theorem model_PFAlg_aabad (c d _φ : PF)
    (h1 : UnprovedBridge c d) :
    UnpaidFabrication (quillWeld c d) := by
  exact debt_nonempty_of_tag (hasTagKind_quillWeld_of_left h1.1)

/-- PF-aabae (Algebra item 30; ParrFolioAlgebra.lean:487): `¬ PaperGrounded [φ]`. -/
theorem model_PFAlg_aabae (c d _φ : PF)
    (h1 : FalseSeam c d) :
    ¬ PaperGrounded (quillWeld c d) := by
  exact debt_nonempty_of_tag (hasTagKind_quillWeld_of_left h1.1)

/-- PF-aabba (Algebra item 31; ParrFolioAlgebra.lean:489): `Debt (sealStep σ φ) ≠ EmptyDebt`. -/
theorem model_PFAlg_aabba (σ : String) (vacuous : Bool) (φ : PF)
    (h1 : DetachedSeal σ vacuous)
    (_h2 : Asserts σ φ) :
    debtOf (sealStep σ vacuous φ) ≠ EmptyDebt := by
  have hv : vacuous = true := h1
  intro hE
  simp [ValidDerivation, PaperGrounded, ClosedProof, CleanPaper, UnpaidFabrication, debtOf, sealStep, hv, EmptyDebt] at hE

/-- PF-aabbb (Algebra item 32; ParrFolioAlgebra.lean:491): `¬ PaperGrounded [φ]`. -/
theorem model_PFAlg_aabbb (σ : String) (vacuous : Bool) (φ : PF)
    (h1 : PrematureSeal σ vacuous) :
    ¬ PaperGrounded (sealStep σ vacuous φ) := by
  have hv : vacuous = true := h1
  intro hE
  simp [ValidDerivation, PaperGrounded, ClosedProof, CleanPaper, UnpaidFabrication, debtOf, sealStep, hv, EmptyDebt] at hE

/-- PF-aabbc (Algebra item 33; ParrFolioAlgebra.lean:493): `UnpaidFabrication [φ]`. -/
theorem model_PFAlg_aabbc (σ : String) (vacuous : Bool) (φ : PF)
    (h1 : CosmeticSeal σ vacuous) :
    UnpaidFabrication (sealStep σ vacuous φ) := by
  have hv : vacuous = true := h1
  intro hE
  simp [ValidDerivation, PaperGrounded, ClosedProof, CleanPaper, UnpaidFabrication, debtOf, sealStep, hv, EmptyDebt] at hE

/-- PF-aabbd (Algebra item 34; ParrFolioAlgebra.lean:495): `Debt x ≠ EmptyDebt`. -/
theorem model_PFAlg_aabbd (x : PF)
    (h1 : TwistedPremise x) :
    debtOf x ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-aabbe (Algebra item 35; ParrFolioAlgebra.lean:497): `¬ PaperGrounded [x]`. -/
theorem model_PFAlg_aabbe (x : PF)
    (h1 : FlippedConverse x) :
    ¬ PaperGrounded x := by
  exact debt_nonempty_of_tag h1

/-- PF-aabca (Algebra item 36; ParrFolioAlgebra.lean:499): `UnpaidFabrication [x]`. -/
theorem model_PFAlg_aabca (x : PF)
    (h1 : UnverifiedTwist x) :
    UnpaidFabrication x := by
  exact debt_nonempty_of_tag h1

/-- PF-aabcb (Algebra item 37; ParrFolioAlgebra.lean:501): `Debt (quillStep f φ) ≠ EmptyDebt`. -/
theorem model_PFAlg_aabcb (f : PF) (φ : StepProposal)
    (h1 : SpuriousGloss f φ) :
    debtOf (quillStep f φ) ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-aabcc (Algebra item 38; ParrFolioAlgebra.lean:503): `UnpaidFabrication [f, φ]`. -/
theorem model_PFAlg_aabcc (f : PF) (φ : StepProposal)
    (h1 : ¬ HasAntecedentFolio f φ) :
    UnpaidFabrication (quillStep f φ) := by
  exact model_PF_missing_antecedent f φ h1

/-- PF-aabcd (Algebra item 39; ParrFolioAlgebra.lean:505): `¬ PaperGrounded [f, φ]`. -/
theorem model_PFAlg_aabcd (f : PF) (φ : StepProposal)
    (h1 : FabricatedSource f φ) :
    ¬ PaperGrounded (quillStep f φ) := by
  exact debt_nonempty_of_tag h1

/-- PF-aabce (Algebra item 40; ParrFolioAlgebra.lean:507): `¬ ClosedProof [f, φ]`. -/
theorem model_PFAlg_aabce (f : PF) (φ : StepProposal)
    (h1 : SeveredChain f φ) :
    ¬ ClosedProof (quillStep f φ) := by
  exact debt_nonempty_of_tag h1

/-- PF-aabda (Algebra item 41; ParrFolioAlgebra.lean:509): `¬ ValidDerivation [f, φ]`. -/
theorem model_PFAlg_aabda (f : PF) (φ : StepProposal)
    (h1 : UnlinkedAxiom f φ) :
    ¬ ValidDerivation (quillStep f φ) := by
  exact debt_nonempty_of_tag h1

/-- PF-aabdb (Algebra item 42; ParrFolioAlgebra.lean:511): `Debt (quillStep f φ) ≠ EmptyDebt`. -/
theorem model_PFAlg_aabdb (f g : PF) (φ : StepProposal)
    (h1 : MaskedCorrection f g)
    (_h2 : GhostTrace f g φ) :
    debtOf (quillStep f φ) ≠ EmptyDebt := by
  exact debt_nonempty_of_tag (hasTagKind_quillStep_of_left h1.1)

/-- PF-aabdc (Algebra item 43; ParrFolioAlgebra.lean:513): `¬ PaperGrounded [f, φ]`. -/
theorem model_PFAlg_aabdc (f g : PF) (φ : StepProposal)
    (h1 : StrippedJustification f g) :
    ¬ PaperGrounded (quillStep f φ) := by
  exact debt_nonempty_of_tag (hasTagKind_quillStep_of_left h1.1)

/-- PF-aabdd (Algebra item 44; ParrFolioAlgebra.lean:515): `UnpaidFabrication [f, φ]`. -/
theorem model_PFAlg_aabdd (f g : PF) (φ : StepProposal)
    (h1 : SuppressedCounterexample f g) :
    UnpaidFabrication (quillStep f φ) := by
  exact debt_nonempty_of_tag (hasTagKind_quillStep_of_left h1.1)

/-- PF-aabde (Algebra item 45; ParrFolioAlgebra.lean:517): `Debt (quillWeld c d) ≠ EmptyDebt`. -/
theorem model_PFAlg_aabde (c d : PF)
    (_h1 : QuillWeld c d)
    (h2 : ContradictoryFolio c d) :
    debtOf (quillWeld c d) ≠ EmptyDebt := by
  exact debt_nonempty_of_tag (hasTagKind_quillWeld_of_left h2.1)

/-- PF-aabea (Algebra item 46; ParrFolioAlgebra.lean:519): `¬ ValidDerivation [φ]`. -/
theorem model_PFAlg_aabea (c d _φ : PF)
    (h1 : HollowWeld c d) :
    ¬ ValidDerivation (quillWeld c d) := by
  exact debt_nonempty_of_tag (hasTagKind_quillWeld_of_left h1.1)

/-- PF-aabeb (Algebra item 47; ParrFolioAlgebra.lean:521): `UnpaidFabrication [φ]`. -/
theorem model_PFAlg_aabeb (c d _φ : PF)
    (h1 : SyntheticJoin c d) :
    UnpaidFabrication (quillWeld c d) := by
  exact debt_nonempty_of_tag (hasTagKind_quillWeld_of_left h1.1)

/-- PF-aabec (Algebra item 48; ParrFolioAlgebra.lean:523): `¬ PaperGrounded [φ]`. -/
theorem model_PFAlg_aabec (c d _φ : PF)
    (h1 : UnverifiedGlue c d) :
    ¬ PaperGrounded (quillWeld c d) := by
  exact debt_nonempty_of_tag (hasTagKind_quillWeld_of_left h1.1)

/-- PF-aabed (Algebra item 49; ParrFolioAlgebra.lean:525): `Debt (sealStep σ φ) ≠ EmptyDebt`. -/
theorem model_PFAlg_aabed (σ : String) (vacuous : Bool) (φ : PF)
    (h1 : HollowSeal σ vacuous)
    (_h2 : Asserts σ φ) :
    debtOf (sealStep σ vacuous φ) ≠ EmptyDebt := by
  have hv : vacuous = true := h1
  intro hE
  simp [ValidDerivation, PaperGrounded, ClosedProof, CleanPaper, UnpaidFabrication, debtOf, sealStep, hv, EmptyDebt] at hE

/-- PF-aabee (Algebra item 50; ParrFolioAlgebra.lean:527): `¬ PaperGrounded [φ]`. -/
theorem model_PFAlg_aabee (σ : String) (vacuous : Bool) (φ : PF)
    (h1 : UncheckedStamp σ vacuous) :
    ¬ PaperGrounded (sealStep σ vacuous φ) := by
  have hv : vacuous = true := h1
  intro hE
  simp [ValidDerivation, PaperGrounded, ClosedProof, CleanPaper, UnpaidFabrication, debtOf, sealStep, hv, EmptyDebt] at hE

/-- PF-aacaa (Algebra item 51; ParrFolioAlgebra.lean:529): `UnpaidFabrication [φ]`. -/
theorem model_PFAlg_aacaa (σ : String) (vacuous : Bool) (φ : PF)
    (h1 : PhantomSeal σ vacuous) :
    UnpaidFabrication (sealStep σ vacuous φ) := by
  have hv : vacuous = true := h1
  intro hE
  simp [ValidDerivation, PaperGrounded, ClosedProof, CleanPaper, UnpaidFabrication, debtOf, sealStep, hv, EmptyDebt] at hE

/-- PF-aacab (Algebra item 52; ParrFolioAlgebra.lean:531): `Debt x ≠ EmptyDebt`. -/
theorem model_PFAlg_aacab (x : PF)
    (h1 : SpeciousConverse x) :
    debtOf x ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-aacac (Algebra item 53; ParrFolioAlgebra.lean:533): `¬ PaperGrounded [x]`. -/
theorem model_PFAlg_aacac (x : PF)
    (h1 : ReversedFolio x) :
    ¬ PaperGrounded x := by
  exact debt_nonempty_of_tag h1

/-- PF-aacad (Algebra item 54; ParrFolioAlgebra.lean:535): `UnpaidFabrication [x]`. -/
theorem model_PFAlg_aacad (x : PF)
    (h1 : DistortedProvenance x) :
    UnpaidFabrication x := by
  exact debt_nonempty_of_tag h1

/-- PF-aacae (Algebra item 55; ParrFolioAlgebra.lean:537): `Debt (quillStep f φ) ≠ EmptyDebt`. -/
theorem model_PFAlg_aacae (f : PF) (φ : StepProposal)
    (h1 : FictiveProofStep f φ) :
    debtOf (quillStep f φ) ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-aacba (Algebra item 56; ParrFolioAlgebra.lean:539): `UnpaidFabrication [f, φ]`. -/
theorem model_PFAlg_aacba (f : PF) (φ : StepProposal)
    (h1 : ¬ HasAntecedentFolio f φ) :
    UnpaidFabrication (quillStep f φ) := by
  exact model_PF_missing_antecedent f φ h1

/-- PF-aacbb (Algebra item 57; ParrFolioAlgebra.lean:541): `¬ PaperGrounded [f, φ]`. -/
theorem model_PFAlg_aacbb (f : PF) (φ : StepProposal)
    (h1 : AbsentWitness f φ) :
    ¬ PaperGrounded (quillStep f φ) := by
  exact debt_nonempty_of_tag h1

/-- PF-aacbc (Algebra item 58; ParrFolioAlgebra.lean:543): `¬ ClosedProof [f, φ]`. -/
theorem model_PFAlg_aacbc (f : PF) (φ : StepProposal)
    (h1 : BrokenFolioLink f φ) :
    ¬ ClosedProof (quillStep f φ) := by
  exact debt_nonempty_of_tag h1

/-- PF-aacbd (Algebra item 59; ParrFolioAlgebra.lean:545): `¬ ValidDerivation [f, φ]`. -/
theorem model_PFAlg_aacbd (f : PF) (φ : StepProposal)
    (h1 : UnbackedClaim f φ) :
    ¬ ValidDerivation (quillStep f φ) := by
  exact debt_nonempty_of_tag h1

/-- PF-aacbe (Algebra item 60; ParrFolioAlgebra.lean:547): `Debt (quillStep f φ) ≠ EmptyDebt`. -/
theorem model_PFAlg_aacbe (f g : PF) (φ : StepProposal)
    (h1 : DeletedHypothesis f g)
    (_h2 : GhostTrace f g φ) :
    debtOf (quillStep f φ) ≠ EmptyDebt := by
  exact debt_nonempty_of_tag (hasTagKind_quillStep_of_left h1.1)

/-- PF-aacca (Algebra item 61; ParrFolioAlgebra.lean:549): `¬ PaperGrounded [f, φ]`. -/
theorem model_PFAlg_aacca (f g : PF) (φ : StepProposal)
    (h1 : OmittedStep f g) :
    ¬ PaperGrounded (quillStep f φ) := by
  exact debt_nonempty_of_tag (hasTagKind_quillStep_of_left h1.1)

/-- PF-aaccb (Algebra item 62; ParrFolioAlgebra.lean:551): `UnpaidFabrication [f, φ]`. -/
theorem model_PFAlg_aaccb (f g : PF) (φ : StepProposal)
    (h1 : TruncatedProof f g) :
    UnpaidFabrication (quillStep f φ) := by
  exact debt_nonempty_of_tag (hasTagKind_quillStep_of_left h1.1)

/-- PF-aaccc (Algebra item 63; ParrFolioAlgebra.lean:553): `Debt (quillWeld c d) ≠ EmptyDebt`. -/
theorem model_PFAlg_aaccc (c d : PF)
    (_h1 : QuillWeld c d)
    (h2 : ForcedFolioJoin c d) :
    debtOf (quillWeld c d) ≠ EmptyDebt := by
  exact debt_nonempty_of_tag (hasTagKind_quillWeld_of_left h2.1)

/-- PF-aaccd (Algebra item 64; ParrFolioAlgebra.lean:555): `¬ ValidDerivation [φ]`. -/
theorem model_PFAlg_aaccd (c d _φ : PF)
    (h1 : MismatchedCarrier c d) :
    ¬ ValidDerivation (quillWeld c d) := by
  exact debt_nonempty_of_tag (hasTagKind_quillWeld_of_left h1.1)

/-- PF-aacce (Algebra item 65; ParrFolioAlgebra.lean:557): `UnpaidFabrication [φ]`. -/
theorem model_PFAlg_aacce (c d _φ : PF)
    (h1 : UncheckedComposition c d) :
    UnpaidFabrication (quillWeld c d) := by
  exact debt_nonempty_of_tag (hasTagKind_quillWeld_of_left h1.1)

/-- PF-aacda (Algebra item 66; ParrFolioAlgebra.lean:559): `¬ PaperGrounded [φ]`. -/
theorem model_PFAlg_aacda (c d _φ : PF)
    (h1 : PhantomWeld c d) :
    ¬ PaperGrounded (quillWeld c d) := by
  exact debt_nonempty_of_tag (hasTagKind_quillWeld_of_left h1.1)

/-- PF-aacdb (Algebra item 67; ParrFolioAlgebra.lean:561): `Debt (sealStep σ φ) ≠ EmptyDebt`. -/
theorem model_PFAlg_aacdb (σ : String) (vacuous : Bool) (φ : PF)
    (h1 : StaleSeal σ vacuous)
    (_h2 : Asserts σ φ) :
    debtOf (sealStep σ vacuous φ) ≠ EmptyDebt := by
  have hv : vacuous = true := h1
  intro hE
  simp [ValidDerivation, PaperGrounded, ClosedProof, CleanPaper, UnpaidFabrication, debtOf, sealStep, hv, EmptyDebt] at hE

/-- PF-aacdc (Algebra item 68; ParrFolioAlgebra.lean:563): `¬ PaperGrounded [φ]`. -/
theorem model_PFAlg_aacdc (σ : String) (vacuous : Bool) (φ : PF)
    (h1 : OverclaimedSeal σ vacuous) :
    ¬ PaperGrounded (sealStep σ vacuous φ) := by
  have hv : vacuous = true := h1
  intro hE
  simp [ValidDerivation, PaperGrounded, ClosedProof, CleanPaper, UnpaidFabrication, debtOf, sealStep, hv, EmptyDebt] at hE

/-- PF-aacdd (Algebra item 69; ParrFolioAlgebra.lean:565): `UnpaidFabrication [φ]`. -/
theorem model_PFAlg_aacdd (σ : String) (vacuous : Bool) (φ : PF)
    (h1 : BrokenWax σ vacuous) :
    UnpaidFabrication (sealStep σ vacuous φ) := by
  have hv : vacuous = true := h1
  intro hE
  simp [ValidDerivation, PaperGrounded, ClosedProof, CleanPaper, UnpaidFabrication, debtOf, sealStep, hv, EmptyDebt] at hE

/-- PF-aacde (Algebra item 70; ParrFolioAlgebra.lean:567): `Debt x ≠ EmptyDebt`. -/
theorem model_PFAlg_aacde (x : PF)
    (h1 : UncheckedTwist x) :
    debtOf x ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-aacea (Algebra item 71; ParrFolioAlgebra.lean:569): `¬ PaperGrounded [x]`. -/
theorem model_PFAlg_aacea (x : PF)
    (h1 : FalseProvenance x) :
    ¬ PaperGrounded x := by
  exact debt_nonempty_of_tag h1

/-- PF-aaceb (Algebra item 72; ParrFolioAlgebra.lean:571): `UnpaidFabrication [x]`. -/
theorem model_PFAlg_aaceb (x : PF)
    (h1 : HollowAttribution x) :
    UnpaidFabrication x := by
  exact debt_nonempty_of_tag h1

/-- PF-aacec (Algebra item 73; ParrFolioAlgebra.lean:573): `Debt (quillStep f φ) ≠ EmptyDebt`. -/
theorem model_PFAlg_aacec (f : PF) (φ : StepProposal)
    (h1 : FabricatedAttribution f φ) :
    debtOf (quillStep f φ) ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-aaced (Algebra item 74; ParrFolioAlgebra.lean:575): `UnpaidFabrication [f, φ]`. -/
theorem model_PFAlg_aaced (f : PF) (φ : StepProposal)
    (h1 : ¬ HasAntecedentFolio f φ) :
    UnpaidFabrication (quillStep f φ) := by
  exact model_PF_missing_antecedent f φ h1

/-- PF-aacee (Algebra item 75; ParrFolioAlgebra.lean:577): `¬ PaperGrounded [f, φ]`. -/
theorem model_PFAlg_aacee (f : PF) (φ : StepProposal)
    (h1 : SpeculativeFolio f φ) :
    ¬ PaperGrounded (quillStep f φ) := by
  exact debt_nonempty_of_tag h1

/-- PF-aadaa (Algebra item 76; ParrFolioAlgebra.lean:579): `¬ ClosedProof [f, φ]`. -/
theorem model_PFAlg_aadaa (f : PF) (φ : StepProposal)
    (h1 : UngroundedConclusion f φ) :
    ¬ ClosedProof (quillStep f φ) := by
  exact debt_nonempty_of_tag h1

/-- PF-aadab (Algebra item 77; ParrFolioAlgebra.lean:581): `¬ ValidDerivation [f, φ]`. -/
theorem model_PFAlg_aadab (f : PF) (φ : StepProposal)
    (h1 : FabricatedDerivation f φ) :
    ¬ ValidDerivation (quillStep f φ) := by
  exact debt_nonempty_of_tag h1

/-- PF-aadac (Algebra item 78; ParrFolioAlgebra.lean:583): `Debt (quillStep f φ) ≠ EmptyDebt`. -/
theorem model_PFAlg_aadac (f g : PF) (φ : StepProposal)
    (h1 : ClippedDerivation f g)
    (_h2 : GhostTrace f g φ) :
    debtOf (quillStep f φ) ≠ EmptyDebt := by
  exact debt_nonempty_of_tag (hasTagKind_quillStep_of_left h1.1)

/-- PF-aadad (Algebra item 79; ParrFolioAlgebra.lean:585): `¬ PaperGrounded [f, φ]`. -/
theorem model_PFAlg_aadad (f g : PF) (φ : StepProposal)
    (h1 : SilentRevision f g) :
    ¬ PaperGrounded (quillStep f φ) := by
  exact debt_nonempty_of_tag (hasTagKind_quillStep_of_left h1.1)

/-- PF-aadae (Algebra item 80; ParrFolioAlgebra.lean:587): `UnpaidFabrication [f, φ]`. -/
theorem model_PFAlg_aadae (f g : PF) (φ : StepProposal)
    (h1 : UnrecordedEdit f g) :
    UnpaidFabrication (quillStep f φ) := by
  exact debt_nonempty_of_tag (hasTagKind_quillStep_of_left h1.1)

/-- PF-aadba (Algebra item 81; ParrFolioAlgebra.lean:589): `Debt (quillWeld c d) ≠ EmptyDebt`. -/
theorem model_PFAlg_aadba (c d : PF)
    (_h1 : QuillWeld c d)
    (h2 : UnanchoredLink c d) :
    debtOf (quillWeld c d) ≠ EmptyDebt := by
  exact debt_nonempty_of_tag (hasTagKind_quillWeld_of_left h2.1)

/-- PF-aadbb (Algebra item 82; ParrFolioAlgebra.lean:591): `¬ ValidDerivation [φ]`. -/
theorem model_PFAlg_aadbb (c d _φ : PF)
    (h1 : DriftFolioJoin c d) :
    ¬ ValidDerivation (quillWeld c d) := by
  exact debt_nonempty_of_tag (hasTagKind_quillWeld_of_left h1.1)

/-- PF-aadbc (Algebra item 83; ParrFolioAlgebra.lean:593): `UnpaidFabrication [φ]`. -/
theorem model_PFAlg_aadbc (c d _φ : PF)
    (h1 : FracturedChain c d) :
    UnpaidFabrication (quillWeld c d) := by
  exact debt_nonempty_of_tag (hasTagKind_quillWeld_of_left h1.1)

/-- PF-aadbd (Algebra item 84; ParrFolioAlgebra.lean:595): `¬ PaperGrounded [φ]`. -/
theorem model_PFAlg_aadbd (c d _φ : PF)
    (h1 : UnsettledGlue c d) :
    ¬ PaperGrounded (quillWeld c d) := by
  exact debt_nonempty_of_tag (hasTagKind_quillWeld_of_left h1.1)

/-- PF-aadbe (Algebra item 85; ParrFolioAlgebra.lean:597): `Debt (sealStep σ φ) ≠ EmptyDebt`. -/
theorem model_PFAlg_aadbe (σ : String) (vacuous : Bool) (φ : PF)
    (h1 : UnprovenSeal σ vacuous)
    (_h2 : Asserts σ φ) :
    debtOf (sealStep σ vacuous φ) ≠ EmptyDebt := by
  have hv : vacuous = true := h1
  intro hE
  simp [ValidDerivation, PaperGrounded, ClosedProof, CleanPaper, UnpaidFabrication, debtOf, sealStep, hv, EmptyDebt] at hE

/-- PF-aadca (Algebra item 86; ParrFolioAlgebra.lean:599): `¬ PaperGrounded [φ]`. -/
theorem model_PFAlg_aadca (σ : String) (vacuous : Bool) (φ : PF)
    (h1 : ReusedSeal σ vacuous) :
    ¬ PaperGrounded (sealStep σ vacuous φ) := by
  have hv : vacuous = true := h1
  intro hE
  simp [ValidDerivation, PaperGrounded, ClosedProof, CleanPaper, UnpaidFabrication, debtOf, sealStep, hv, EmptyDebt] at hE

/-- PF-aadcb (Algebra item 87; ParrFolioAlgebra.lean:601): `UnpaidFabrication [φ]`. -/
theorem model_PFAlg_aadcb (σ : String) (vacuous : Bool) (φ : PF)
    (h1 : UnanchoredSeal σ vacuous) :
    UnpaidFabrication (sealStep σ vacuous φ) := by
  have hv : vacuous = true := h1
  intro hE
  simp [ValidDerivation, PaperGrounded, ClosedProof, CleanPaper, UnpaidFabrication, debtOf, sealStep, hv, EmptyDebt] at hE

/-- PF-aadcc (Algebra item 88; ParrFolioAlgebra.lean:603): `Debt x ≠ EmptyDebt`. -/
theorem model_PFAlg_aadcc (x : PF)
    (h1 : GhostAuthor x) :
    debtOf x ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-aadcd (Algebra item 89; ParrFolioAlgebra.lean:605): `¬ PaperGrounded [x]`. -/
theorem model_PFAlg_aadcd (x : PF)
    (h1 : DisplacedClaim x) :
    ¬ PaperGrounded x := by
  exact debt_nonempty_of_tag h1

/-- PF-aadce (Algebra item 90; ParrFolioAlgebra.lean:607): `UnpaidFabrication [x]`. -/
theorem model_PFAlg_aadce (x : PF)
    (h1 : UnprovedConverse x) :
    UnpaidFabrication x := by
  exact debt_nonempty_of_tag h1

/-- PF-aadda (Algebra item 91; ParrFolioAlgebra.lean:609): `Debt (quillStep f φ) ≠ EmptyDebt`. -/
theorem model_PFAlg_aadda (f : PF) (φ : StepProposal)
    (h1 : Fabricated f φ) :
    debtOf (quillStep f φ) ≠ EmptyDebt := by
  exact model_PF_aaaaa f φ h1

/-- PF-aaddb (Algebra item 92; ParrFolioAlgebra.lean:611): `UnpaidFabrication [f, φ]`. -/
theorem model_PFAlg_aaddb (f : PF) (φ : StepProposal)
    (h1 : ¬ HasAntecedentFolio f φ) :
    UnpaidFabrication (quillStep f φ) := by
  exact model_PF_missing_antecedent f φ h1

/-- PF-aaddc (Algebra item 93; ParrFolioAlgebra.lean:613): `¬ PaperGrounded [f, φ]`.
    REFUTED in this model: `HasAntecedentFolio` is what makes a step grounded, so the claim is backwards, refuted by `rootFolio` + `validStep`.
    The negation below is proved; the statement itself is NOT claimed. -/
theorem model_PFAlg_aaddc_refuted :
    ¬ (∀ (f : PF) (φ : StepProposal), HasAntecedentFolio f φ → ¬ PaperGrounded (quillStep f φ)) := by
  intro h
  have hc := h rootFolio validStep rfl
  exact hc (by simp [PaperGrounded, quillStep, rootFolio, validStep])

/-- PF-aaddd (Algebra item 94; ParrFolioAlgebra.lean:615): `¬ ClosedProof [f, φ]`. -/
theorem model_PFAlg_aaddd (f : PF) (φ : StepProposal)
    (h1 : ForgedCitation f φ) :
    ¬ ClosedProof (quillStep f φ) := by
  exact debt_nonempty_of_tag h1

/-- PF-aadde (Algebra item 95; ParrFolioAlgebra.lean:617): `¬ ValidDerivation [f, φ]`. -/
theorem model_PFAlg_aadde (f : PF) (φ : StepProposal)
    (h1 : CircularFolioChain f φ) :
    ¬ ValidDerivation (quillStep f φ) := by
  exact debt_nonempty_of_tag h1

/-- PF-aadea (Algebra item 96; ParrFolioAlgebra.lean:619): `Debt (quillStep f φ) ≠ EmptyDebt`. -/
theorem model_PFAlg_aadea (f g : PF) (φ : StepProposal)
    (h1 : BlurredQuill f g)
    (_h2 : GhostTrace f g φ) :
    debtOf (quillStep f φ) ≠ EmptyDebt := by
  exact debt_nonempty_of_tag (hasTagKind_quillStep_of_left h1.1)

/-- PF-aadeb (Algebra item 97; ParrFolioAlgebra.lean:621): `¬ PaperGrounded [f, φ]`. -/
theorem model_PFAlg_aadeb (f g : PF) (φ : StepProposal)
    (h1 : FadedInscription f g) :
    ¬ PaperGrounded (quillStep f φ) := by
  exact debt_nonempty_of_tag (hasTagKind_quillStep_of_left h1.1)

/-- PF-aadec (Algebra item 98; ParrFolioAlgebra.lean:623): `UnpaidFabrication [f, φ]`. -/
theorem model_PFAlg_aadec (f g : PF) (φ : StepProposal)
    (h1 : IllegibleBridge f g) :
    UnpaidFabrication (quillStep f φ) := by
  exact debt_nonempty_of_tag (hasTagKind_quillStep_of_left h1.1)

/-- PF-aaded (Algebra item 99; ParrFolioAlgebra.lean:625): `Debt (quillWeld c d) ≠ EmptyDebt`. -/
theorem model_PFAlg_aaded (c d : PF)
    (_h1 : QuillWeld c d)
    (h2 : LooseFolioSeam c d) :
    debtOf (quillWeld c d) ≠ EmptyDebt := by
  exact debt_nonempty_of_tag (hasTagKind_quillWeld_of_left h2.1)

/-- PF-aadee (Algebra item 100; ParrFolioAlgebra.lean:627): `¬ ValidDerivation [φ]`. -/
theorem model_PFAlg_aadee (c d _φ : PF)
    (h1 : UngroundedBridge c d) :
    ¬ ValidDerivation (quillWeld c d) := by
  exact debt_nonempty_of_tag (hasTagKind_quillWeld_of_left h1.1)

/-- PF-aaeaa (Algebra item 101; ParrFolioAlgebra.lean:629): `Debt x ≠ EmptyDebt`. -/
theorem model_PFAlg_aaeaa (x : PF)
    (h1 : FabricatedOrigin x) :
    debtOf x ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-aaeab (Algebra item 102; ParrFolioAlgebra.lean:631): `¬ ClosedProof [x]`. -/
theorem model_PFAlg_aaeab (x : PF)
    (h1 : SkewedAttribution x) :
    ¬ ClosedProof x := by
  exact debt_nonempty_of_tag h1

/-- PF-aaeac (Algebra item 103; ParrFolioAlgebra.lean:633): `UnpaidFabrication [x]`. -/
theorem model_PFAlg_aaeac (x : PF)
    (h1 : PhantomOrigin x) :
    UnpaidFabrication x := by
  exact debt_nonempty_of_tag h1

/-- PF-aaead (Algebra item 104; ParrFolioAlgebra.lean:635): `¬ ValidDerivation [x]`. -/
theorem model_PFAlg_aaead (x : PF)
    (h1 : UngroundedTwist x) :
    ¬ ValidDerivation x := by
  exact debt_nonempty_of_tag h1

/-- PF-aaeae (Algebra item 105; ParrFolioAlgebra.lean:637): `Debt (fibreJoin a b) ≠ EmptyDebt`. -/
theorem model_PFAlg_aaeae (a b : PF)
    (_h1 : MarginaliaFibre a b)
    (h2 : HasDebt a) :
    debtOf (fibreJoin a b) ≠ EmptyDebt := by
  intro hE
  apply h2
  simp only [debtOf, fibreJoin, EmptyDebt] at hE
  exact (List.append_eq_nil_iff.mp hE).1

/-- PF-aaeba (Algebra item 106; ParrFolioAlgebra.lean:639): `Debt (fibreJoin a b) ≠ EmptyDebt`. -/
theorem model_PFAlg_aaeba (a b : PF)
    (h1 : UnanchoredGloss a b)
    (_h2 : HasDebt b) :
    debtOf (fibreJoin a b) ≠ EmptyDebt := by
  exact debt_nonempty_of_tag (hasTagKind_fibreJoin_of_left h1.1)

/-- PF-aaebb (Algebra item 107; ParrFolioAlgebra.lean:641): `¬ PaperGrounded [a]`. -/
theorem model_PFAlg_aaebb (a b : PF)
    (h1 : FloatingScholium a b) :
    ¬ PaperGrounded a := by
  exact debt_nonempty_of_tag h1.1

/-- PF-aaebc (Algebra item 108; ParrFolioAlgebra.lean:643): `UnpaidFabrication [b]`. -/
theorem model_PFAlg_aaebc (a b : PF)
    (h1 : DisconnectedNote a b) :
    UnpaidFabrication b := by
  exact debt_nonempty_of_tag h1.2

/-- PF-aaebd (Algebra item 109; ParrFolioAlgebra.lean:645): `¬ ClosedProof [a]`. -/
theorem model_PFAlg_aaebd (a b : PF)
    (h1 : ExtraneousGloss a b) :
    ¬ ClosedProof a := by
  exact debt_nonempty_of_tag h1.1

/-- PF-aaebe (Algebra item 110; ParrFolioAlgebra.lean:647): `¬ ValidDerivation [f]`. -/
theorem model_PFAlg_aaebe (f g : PF)
    (h1 : BleachedFolio f g) :
    ¬ ValidDerivation f := by
  exact debt_nonempty_of_tag h1.1

/-- PF-aaeca (Algebra item 111; ParrFolioAlgebra.lean:649): `Debt f ≠ EmptyDebt`. -/
theorem model_PFAlg_aaeca (f g : PF)
    (h1 : RedactedLemma f g) :
    debtOf f ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1.1

/-- PF-aaecb (Algebra item 112; ParrFolioAlgebra.lean:651): `UnpaidFabrication [g]`. -/
theorem model_PFAlg_aaecb (f g : PF)
    (h1 : SmudgedProof f g) :
    UnpaidFabrication g := by
  exact debt_nonempty_of_tag h1.2

/-- PF-aaecc (Algebra item 113; ParrFolioAlgebra.lean:653): `¬ ClosedProof [f]`. -/
theorem model_PFAlg_aaecc (f g : PF)
    (h1 : ScorchedMargin f g) :
    ¬ ClosedProof f := by
  exact debt_nonempty_of_tag h1.1

/-- PF-aaecd (Algebra item 114; ParrFolioAlgebra.lean:655): `¬ PaperGrounded [g]`. -/
theorem model_PFAlg_aaecd (f g : PF)
    (h1 : TornFolio f g) :
    ¬ PaperGrounded g := by
  exact debt_nonempty_of_tag h1.2

/-- PF-aaece (Algebra item 115; ParrFolioAlgebra.lean:657): `Debt x ≠ EmptyDebt`. -/
theorem model_PFAlg_aaece (x : PF)
    (h1 : SeveredProvenance x) :
    debtOf x ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-aaeda (Algebra item 116; ParrFolioAlgebra.lean:659): `¬ ClosedProof [x]`. -/
theorem model_PFAlg_aaeda (x : PF)
    (h1 : UnclosedTwist x) :
    ¬ ClosedProof x := by
  exact debt_nonempty_of_tag h1

/-- PF-aaedb (Algebra item 117; ParrFolioAlgebra.lean:661): `UnpaidFabrication [x]`. -/
theorem model_PFAlg_aaedb (x : PF)
    (h1 : BorrowedClaim x) :
    UnpaidFabrication x := by
  exact debt_nonempty_of_tag h1

/-- PF-aaedc (Algebra item 118; ParrFolioAlgebra.lean:663): `¬ ValidDerivation [x]`. -/
theorem model_PFAlg_aaedc (x : PF)
    (h1 : UnverifiedAuthorship x) :
    ¬ ValidDerivation x := by
  exact debt_nonempty_of_tag h1

/-- PF-aaedd (Algebra item 119; ParrFolioAlgebra.lean:665): `Debt (fibreJoin a b) ≠ EmptyDebt`. -/
theorem model_PFAlg_aaedd (a b : PF)
    (h1 : UnprovedGloss a b)
    (_h2 : HasDebt a) :
    debtOf (fibreJoin a b) ≠ EmptyDebt := by
  exact debt_nonempty_of_tag (hasTagKind_fibreJoin_of_left h1.1)

/-- PF-aaede (Algebra item 120; ParrFolioAlgebra.lean:667): `Debt (fibreJoin a b) ≠ EmptyDebt`. -/
theorem model_PFAlg_aaede (a b : PF)
    (h1 : CircularGloss a b)
    (_h2 : HasDebt b) :
    debtOf (fibreJoin a b) ≠ EmptyDebt := by
  exact debt_nonempty_of_tag (hasTagKind_fibreJoin_of_left h1.1)

/-- PF-aaeea (Algebra item 121; ParrFolioAlgebra.lean:669): `¬ PaperGrounded [a]`. -/
theorem model_PFAlg_aaeea (a b : PF)
    (h1 : FabricatedNote a b) :
    ¬ PaperGrounded a := by
  exact debt_nonempty_of_tag h1.1

/-- PF-aaeeb (Algebra item 122; ParrFolioAlgebra.lean:671): `UnpaidFabrication [b]`. -/
theorem model_PFAlg_aaeeb (a b : PF)
    (h1 : LooseGloss a b) :
    UnpaidFabrication b := by
  exact debt_nonempty_of_tag h1.2

/-- PF-aaeec (Algebra item 123; ParrFolioAlgebra.lean:673): `¬ ClosedProof [a]`. -/
theorem model_PFAlg_aaeec (a b : PF)
    (h1 : OrphanGloss a b) :
    ¬ ClosedProof a := by
  exact debt_nonempty_of_tag h1.1

/-- PF-aaeed (Algebra item 124; ParrFolioAlgebra.lean:675): `¬ ValidDerivation [f]`. -/
theorem model_PFAlg_aaeed (f g : PF)
    (h1 : SeveredMargin f g) :
    ¬ ValidDerivation f := by
  exact debt_nonempty_of_tag h1.1

/-- PF-aaeee (Algebra item 125; ParrFolioAlgebra.lean:677): `Debt f ≠ EmptyDebt`. -/
theorem model_PFAlg_aaeee (f g : PF)
    (h1 : UnhealedPalimpsest f g) :
    debtOf f ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1.1

/-- PF-abaaa (Algebra item 126; ParrFolioAlgebra.lean:679): `UnpaidFabrication [g]`. -/
theorem model_PFAlg_abaaa (f g : PF)
    (h1 : OutOfOrderFolio f g) :
    UnpaidFabrication g := by
  exact debt_nonempty_of_tag h1.2

/-- PF-abaab (Algebra item 127; ParrFolioAlgebra.lean:681): `¬ ClosedProof [f]`. -/
theorem model_PFAlg_abaab (f g : PF)
    (h1 : RetroactiveFolio f g) :
    ¬ ClosedProof f := by
  exact debt_nonempty_of_tag h1.1

/-- PF-abaac (Algebra item 128; ParrFolioAlgebra.lean:683): `¬ PaperGrounded [g]`. -/
theorem model_PFAlg_abaac (f g : PF)
    (h1 : BackdatedClaim f g) :
    ¬ PaperGrounded g := by
  exact debt_nonempty_of_tag h1.2

/-- PF-abaad (Algebra item 129; ParrFolioAlgebra.lean:685): `Debt x ≠ EmptyDebt`. -/
theorem model_PFAlg_abaad (x : PF)
    (h1 : SpoofedOrigin x) :
    debtOf x ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-abaae (Algebra item 130; ParrFolioAlgebra.lean:687): `¬ ClosedProof [x]`. -/
theorem model_PFAlg_abaae (x : PF)
    (h1 : UnprovedOrigin x) :
    ¬ ClosedProof x := by
  exact debt_nonempty_of_tag h1

/-- PF-ababa (Algebra item 131; ParrFolioAlgebra.lean:689): `UnpaidFabrication [x]`. -/
theorem model_PFAlg_ababa (x : PF)
    (h1 : ParchmentTwist x) :
    UnpaidFabrication x := by
  exact debt_nonempty_of_tag h1

/-- PF-ababb (Algebra item 132; ParrFolioAlgebra.lean:691): `¬ ValidDerivation [x]`. -/
theorem model_PFAlg_ababb (x : PF)
    (h1 : InvertedAttribution x) :
    ¬ ValidDerivation x := by
  exact debt_nonempty_of_tag h1

/-- PF-ababc (Algebra item 133; ParrFolioAlgebra.lean:693): `Debt (fibreJoin a b) ≠ EmptyDebt`. -/
theorem model_PFAlg_ababc (a b : PF)
    (h1 : UngroundedNote a b)
    (_h2 : HasDebt a) :
    debtOf (fibreJoin a b) ≠ EmptyDebt := by
  exact debt_nonempty_of_tag (hasTagKind_fibreJoin_of_left h1.1)

/-- PF-ababd (Algebra item 134; ParrFolioAlgebra.lean:695): `Debt (fibreJoin a b) ≠ EmptyDebt`. -/
theorem model_PFAlg_ababd (a b : PF)
    (h1 : BlankGloss a b)
    (_h2 : HasDebt b) :
    debtOf (fibreJoin a b) ≠ EmptyDebt := by
  exact debt_nonempty_of_tag (hasTagKind_fibreJoin_of_left h1.1)

/-- PF-ababe (Algebra item 135; ParrFolioAlgebra.lean:697): `¬ PaperGrounded [a]`. -/
theorem model_PFAlg_ababe (a b : PF)
    (h1 : SpuriousNote a b) :
    ¬ PaperGrounded a := by
  exact debt_nonempty_of_tag h1.1

/-- PF-abaca (Algebra item 136; ParrFolioAlgebra.lean:699): `UnpaidFabrication [b]`. -/
theorem model_PFAlg_abaca (a b : PF)
    (h1 : BrokenGloss a b) :
    UnpaidFabrication b := by
  exact debt_nonempty_of_tag h1.2

/-- PF-abacb (Algebra item 137; ParrFolioAlgebra.lean:701): `¬ ClosedProof [a]`. -/
theorem model_PFAlg_abacb (a b : PF)
    (h1 : UncheckedNote a b) :
    ¬ ClosedProof a := by
  exact debt_nonempty_of_tag h1.1

/-- PF-abacc (Algebra item 138; ParrFolioAlgebra.lean:703): `¬ ValidDerivation [f]`. -/
theorem model_PFAlg_abacc (f g : PF)
    (h1 : AnachronisticFolio f g) :
    ¬ ValidDerivation f := by
  exact debt_nonempty_of_tag h1.1

/-- PF-abacd (Algebra item 139; ParrFolioAlgebra.lean:705): `Debt f ≠ EmptyDebt`. -/
theorem model_PFAlg_abacd (f g : PF)
    (h1 : PrematureConclusion f g) :
    debtOf f ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1.1

/-- PF-abace (Algebra item 140; ParrFolioAlgebra.lean:707): `UnpaidFabrication [g]`. -/
theorem model_PFAlg_abace (f g : PF)
    (h1 : UnorderedPremise f g) :
    UnpaidFabrication g := by
  exact debt_nonempty_of_tag h1.2

/-- PF-abada (Algebra item 141; ParrFolioAlgebra.lean:709): `¬ ClosedProof [f]`. -/
theorem model_PFAlg_abada (f g : PF)
    (h1 : InvertedSequence f g) :
    ¬ ClosedProof f := by
  exact debt_nonempty_of_tag h1.1

/-- PF-abadb (Algebra item 142; ParrFolioAlgebra.lean:711): `¬ PaperGrounded [g]`. -/
theorem model_PFAlg_abadb (f g : PF)
    (h1 : ShiftedFolio f g) :
    ¬ PaperGrounded g := by
  exact debt_nonempty_of_tag h1.2

/-- PF-abadc (Algebra item 143; ParrFolioAlgebra.lean:713): `Debt x ≠ EmptyDebt`. -/
theorem model_PFAlg_abadc (x : PF)
    (h1 : MisattributedClaim x) :
    debtOf x ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-abadd (Algebra item 144; ParrFolioAlgebra.lean:715): `¬ ClosedProof [x]`. -/
theorem model_PFAlg_abadd (x : PF)
    (h1 : SwappedAuthorship x) :
    ¬ ClosedProof x := by
  exact debt_nonempty_of_tag h1

/-- PF-abade (Algebra item 145; ParrFolioAlgebra.lean:717): `UnpaidFabrication [x]`. -/
theorem model_PFAlg_abade (x : PF)
    (h1 : TwistedPremise x) :
    UnpaidFabrication x := by
  exact debt_nonempty_of_tag h1

/-- PF-abaea (Algebra item 146; ParrFolioAlgebra.lean:719): `¬ ValidDerivation [x]`. -/
theorem model_PFAlg_abaea (x : PF)
    (h1 : FlippedConverse x) :
    ¬ ValidDerivation x := by
  exact debt_nonempty_of_tag h1

/-- PF-abaeb (Algebra item 147; ParrFolioAlgebra.lean:721): `Debt (fibreJoin a b) ≠ EmptyDebt`. -/
theorem model_PFAlg_abaeb (a b : PF)
    (h1 : PhantomGloss a b)
    (_h2 : HasDebt a) :
    debtOf (fibreJoin a b) ≠ EmptyDebt := by
  exact debt_nonempty_of_tag (hasTagKind_fibreJoin_of_left h1.1)

/-- PF-abaec (Algebra item 148; ParrFolioAlgebra.lean:723): `Debt (fibreJoin a b) ≠ EmptyDebt`. -/
theorem model_PFAlg_abaec (a b : PF)
    (h1 : HollowNote a b)
    (_h2 : HasDebt b) :
    debtOf (fibreJoin a b) ≠ EmptyDebt := by
  exact debt_nonempty_of_tag (hasTagKind_fibreJoin_of_left h1.1)

/-- PF-abaed (Algebra item 149; ParrFolioAlgebra.lean:725): `¬ PaperGrounded [a]`. -/
theorem model_PFAlg_abaed (a b : PF)
    (h1 : DetachedGloss a b) :
    ¬ PaperGrounded a := by
  exact debt_nonempty_of_tag h1.1

/-- PF-abaee (Algebra item 150; ParrFolioAlgebra.lean:727): `UnpaidFabrication [b]`. -/
theorem model_PFAlg_abaee (a b : PF)
    (h1 : UnverifiedGloss a b) :
    UnpaidFabrication b := by
  exact debt_nonempty_of_tag h1.2

/-- PF-abbaa (Algebra item 151; ParrFolioAlgebra.lean:729): `¬ ClosedProof [a]`. -/
theorem model_PFAlg_abbaa (a b : PF)
    (h1 : SkewedGloss a b) :
    ¬ ClosedProof a := by
  exact debt_nonempty_of_tag h1.1

/-- PF-abbab (Algebra item 152; ParrFolioAlgebra.lean:731): `¬ ValidDerivation [f]`. -/
theorem model_PFAlg_abbab (f g : PF)
    (h1 : DisplacedFolio f g) :
    ¬ ValidDerivation f := by
  exact debt_nonempty_of_tag h1.1

/-- PF-abbac (Algebra item 153; ParrFolioAlgebra.lean:733): `Debt f ≠ EmptyDebt`. -/
theorem model_PFAlg_abbac (f g : PF)
    (h1 : JumpedStep f g) :
    debtOf f ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1.1

/-- PF-abbad (Algebra item 154; ParrFolioAlgebra.lean:735): `UnpaidFabrication [g]`. -/
theorem model_PFAlg_abbad (f g : PF)
    (h1 : SkippedLemma f g) :
    UnpaidFabrication g := by
  exact debt_nonempty_of_tag h1.2

/-- PF-abbae (Algebra item 155; ParrFolioAlgebra.lean:737): `¬ ClosedProof [f]`. -/
theorem model_PFAlg_abbae (f g : PF)
    (h1 : HoppedPremise f g) :
    ¬ ClosedProof f := by
  exact debt_nonempty_of_tag h1.1

/-- PF-abbba (Algebra item 156; ParrFolioAlgebra.lean:739): `¬ PaperGrounded [g]`. -/
theorem model_PFAlg_abbba (f g : PF)
    (h1 : LeapedProof f g) :
    ¬ PaperGrounded g := by
  exact debt_nonempty_of_tag h1.2

/-- PF-abbbb (Algebra item 157; ParrFolioAlgebra.lean:741): `Debt x ≠ EmptyDebt`. -/
theorem model_PFAlg_abbbb (x : PF)
    (h1 : UnverifiedTwist x) :
    debtOf x ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-abbbc (Algebra item 158; ParrFolioAlgebra.lean:743): `¬ ClosedProof [x]`. -/
theorem model_PFAlg_abbbc (x : PF)
    (h1 : SpeciousConverse x) :
    ¬ ClosedProof x := by
  exact debt_nonempty_of_tag h1

/-- PF-abbbd (Algebra item 159; ParrFolioAlgebra.lean:745): `UnpaidFabrication [x]`. -/
theorem model_PFAlg_abbbd (x : PF)
    (h1 : ReversedFolio x) :
    UnpaidFabrication x := by
  exact debt_nonempty_of_tag h1

/-- PF-abbbe (Algebra item 160; ParrFolioAlgebra.lean:747): `¬ ValidDerivation [x]`. -/
theorem model_PFAlg_abbbe (x : PF)
    (h1 : DistortedProvenance x) :
    ¬ ValidDerivation x := by
  exact debt_nonempty_of_tag h1

/-- PF-abbca (Algebra item 161; ParrFolioAlgebra.lean:749): `Debt (fibreJoin a b) ≠ EmptyDebt`. -/
theorem model_PFAlg_abbca (a b : PF)
    (h1 : FictiveGloss a b)
    (_h2 : HasDebt a) :
    debtOf (fibreJoin a b) ≠ EmptyDebt := by
  exact debt_nonempty_of_tag (hasTagKind_fibreJoin_of_left h1.1)

/-- PF-abbcb (Algebra item 162; ParrFolioAlgebra.lean:751): `Debt (fibreJoin a b) ≠ EmptyDebt`. -/
theorem model_PFAlg_abbcb (a b : PF)
    (h1 : DriftGloss a b)
    (_h2 : HasDebt b) :
    debtOf (fibreJoin a b) ≠ EmptyDebt := by
  exact debt_nonempty_of_tag (hasTagKind_fibreJoin_of_left h1.1)

/-- PF-abbcc (Algebra item 163; ParrFolioAlgebra.lean:753): `¬ PaperGrounded [a]`. -/
theorem model_PFAlg_abbcc (a b : PF)
    (h1 : VoidGloss a b) :
    ¬ PaperGrounded a := by
  exact debt_nonempty_of_tag h1.1

/-- PF-abbcd (Algebra item 164; ParrFolioAlgebra.lean:755): `UnpaidFabrication [b]`. -/
theorem model_PFAlg_abbcd (a b : PF)
    (h1 : UnclosedGloss a b) :
    UnpaidFabrication b := by
  exact debt_nonempty_of_tag h1.2

/-- PF-abbce (Algebra item 165; ParrFolioAlgebra.lean:757): `¬ ClosedProof [a]`.
    REFUTED in this model: `MarginaliaFibre` is a structural (True) predicate, so the claim is `∀ a b, ¬ ClosedProof a`, refuted by the clean `rootFolio`.
    The negation below is proved; the statement itself is NOT claimed. -/
theorem model_PFAlg_abbce_refuted :
    ¬ (∀ (a b : PF), MarginaliaFibre a b → ¬ ClosedProof a) := by
  intro h
  have hc := h rootFolio rootFolio trivial
  exact hc (by simp [ClosedProof, rootFolio, EmptyDebt])

/-- PF-abbda (Algebra item 166; ParrFolioAlgebra.lean:759): `¬ ValidDerivation [f]`. -/
theorem model_PFAlg_abbda (f g : PF)
    (h1 : TransposedFolio f g) :
    ¬ ValidDerivation f := by
  exact debt_nonempty_of_tag h1.1

/-- PF-abbdb (Algebra item 167; ParrFolioAlgebra.lean:761): `Debt f ≠ EmptyDebt`. -/
theorem model_PFAlg_abbdb (f g : PF)
    (h1 : ScrambledOrder f g) :
    debtOf f ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1.1

/-- PF-abbdc (Algebra item 168; ParrFolioAlgebra.lean:763): `UnpaidFabrication [g]`. -/
theorem model_PFAlg_abbdc (f g : PF)
    (h1 : UnprovenOrder f g) :
    UnpaidFabrication g := by
  exact debt_nonempty_of_tag h1.2

/-- PF-abbdd (Algebra item 169; ParrFolioAlgebra.lean:765): `¬ ClosedProof [f]`. -/
theorem model_PFAlg_abbdd (f g : PF)
    (h1 : FabricatedOrder f g) :
    ¬ ClosedProof f := by
  exact debt_nonempty_of_tag h1.1

/-- PF-abbde (Algebra item 170; ParrFolioAlgebra.lean:767): `¬ PaperGrounded [g]`. -/
theorem model_PFAlg_abbde (f g : PF)
    (h1 : SpeciousOrder f g) :
    ¬ PaperGrounded g := by
  exact debt_nonempty_of_tag h1.2

/-- PF-abbea (Algebra item 171; ParrFolioAlgebra.lean:769): `Debt x ≠ EmptyDebt`. -/
theorem model_PFAlg_abbea (x : PF)
    (h1 : UncheckedTwist x) :
    debtOf x ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-abbeb (Algebra item 172; ParrFolioAlgebra.lean:771): `¬ ClosedProof [x]`. -/
theorem model_PFAlg_abbeb (x : PF)
    (h1 : FalseProvenance x) :
    ¬ ClosedProof x := by
  exact debt_nonempty_of_tag h1

/-- PF-abbec (Algebra item 173; ParrFolioAlgebra.lean:773): `UnpaidFabrication [x]`. -/
theorem model_PFAlg_abbec (x : PF)
    (h1 : HollowAttribution x) :
    UnpaidFabrication x := by
  exact debt_nonempty_of_tag h1

/-- PF-abbed (Algebra item 174; ParrFolioAlgebra.lean:775): `¬ ValidDerivation [x]`. -/
theorem model_PFAlg_abbed (x : PF)
    (h1 : GhostAuthor x) :
    ¬ ValidDerivation x := by
  exact debt_nonempty_of_tag h1

/-- PF-abbee (Algebra item 175; ParrFolioAlgebra.lean:777): `Debt (fibreJoin a b) ≠ EmptyDebt`. -/
theorem model_PFAlg_abbee (a b : PF)
    (h1 : UnanchoredGloss a b)
    (_h2 : HasDebt a) :
    debtOf (fibreJoin a b) ≠ EmptyDebt := by
  exact debt_nonempty_of_tag (hasTagKind_fibreJoin_of_left h1.1)

/-- PF-abcaa (Algebra item 176; ParrFolioAlgebra.lean:779): `Debt (fibreJoin a b) ≠ EmptyDebt`. -/
theorem model_PFAlg_abcaa (a b : PF)
    (h1 : FloatingScholium a b)
    (_h2 : HasDebt b) :
    debtOf (fibreJoin a b) ≠ EmptyDebt := by
  exact debt_nonempty_of_tag (hasTagKind_fibreJoin_of_left h1.1)

/-- PF-abcab (Algebra item 177; ParrFolioAlgebra.lean:781): `¬ PaperGrounded [a]`. -/
theorem model_PFAlg_abcab (a b : PF)
    (h1 : DisconnectedNote a b) :
    ¬ PaperGrounded a := by
  exact debt_nonempty_of_tag h1.1

/-- PF-abcac (Algebra item 178; ParrFolioAlgebra.lean:783): `UnpaidFabrication [b]`. -/
theorem model_PFAlg_abcac (a b : PF)
    (h1 : ExtraneousGloss a b) :
    UnpaidFabrication b := by
  exact debt_nonempty_of_tag h1.2

/-- PF-abcad (Algebra item 179; ParrFolioAlgebra.lean:785): `¬ ClosedProof [a]`. -/
theorem model_PFAlg_abcad (a b : PF)
    (h1 : UnprovedGloss a b) :
    ¬ ClosedProof a := by
  exact debt_nonempty_of_tag h1.1

/-- PF-abcae (Algebra item 180; ParrFolioAlgebra.lean:787): `¬ ValidDerivation [f]`. -/
theorem model_PFAlg_abcae (f g : PF)
    (h1 : UngroundedOrder f g) :
    ¬ ValidDerivation f := by
  exact debt_nonempty_of_tag h1.1

/-- PF-abcba (Algebra item 181; ParrFolioAlgebra.lean:789): `Debt f ≠ EmptyDebt`. -/
theorem model_PFAlg_abcba (f g : PF)
    (h1 : UnclosedOrder f g) :
    debtOf f ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1.1

/-- PF-abcbb (Algebra item 182; ParrFolioAlgebra.lean:791): `UnpaidFabrication [g]`. -/
theorem model_PFAlg_abcbb (f g : PF)
    (h1 : PalimpsestErasure f g) :
    UnpaidFabrication g := by
  exact debt_nonempty_of_tag h1.2

/-- PF-abcbc (Algebra item 183; ParrFolioAlgebra.lean:793): `¬ ClosedProof [f]`. -/
theorem model_PFAlg_abcbc (f g : PF)
    (h1 : ScrapedInk f g) :
    ¬ ClosedProof f := by
  exact debt_nonempty_of_tag h1.1

/-- PF-abcbd (Algebra item 184; ParrFolioAlgebra.lean:795): `¬ PaperGrounded [g]`. -/
theorem model_PFAlg_abcbd (f g : PF)
    (h1 : OverwrittenFolio f g) :
    ¬ PaperGrounded g := by
  exact debt_nonempty_of_tag h1.2

/-- PF-abcbe (Algebra item 185; ParrFolioAlgebra.lean:797): `Debt x ≠ EmptyDebt`. -/
theorem model_PFAlg_abcbe (x : PF)
    (h1 : DisplacedClaim x) :
    debtOf x ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-abcca (Algebra item 186; ParrFolioAlgebra.lean:799): `¬ ClosedProof [x]`. -/
theorem model_PFAlg_abcca (x : PF)
    (h1 : UnprovedConverse x) :
    ¬ ClosedProof x := by
  exact debt_nonempty_of_tag h1

/-- PF-abccb (Algebra item 187; ParrFolioAlgebra.lean:801): `UnpaidFabrication [x]`. -/
theorem model_PFAlg_abccb (x : PF)
    (h1 : FabricatedOrigin x) :
    UnpaidFabrication x := by
  exact debt_nonempty_of_tag h1

/-- PF-abccc (Algebra item 188; ParrFolioAlgebra.lean:803): `¬ ValidDerivation [x]`. -/
theorem model_PFAlg_abccc (x : PF)
    (h1 : SkewedAttribution x) :
    ¬ ValidDerivation x := by
  exact debt_nonempty_of_tag h1

/-- PF-abccd (Algebra item 189; ParrFolioAlgebra.lean:805): `Debt (fibreJoin a b) ≠ EmptyDebt`. -/
theorem model_PFAlg_abccd (a b : PF)
    (h1 : CircularGloss a b)
    (_h2 : HasDebt a) :
    debtOf (fibreJoin a b) ≠ EmptyDebt := by
  exact debt_nonempty_of_tag (hasTagKind_fibreJoin_of_left h1.1)

/-- PF-abcce (Algebra item 190; ParrFolioAlgebra.lean:807): `Debt (fibreJoin a b) ≠ EmptyDebt`. -/
theorem model_PFAlg_abcce (a b : PF)
    (h1 : FabricatedNote a b)
    (_h2 : HasDebt b) :
    debtOf (fibreJoin a b) ≠ EmptyDebt := by
  exact debt_nonempty_of_tag (hasTagKind_fibreJoin_of_left h1.1)

/-- PF-abcda (Algebra item 191; ParrFolioAlgebra.lean:809): `¬ PaperGrounded [a]`. -/
theorem model_PFAlg_abcda (a b : PF)
    (h1 : LooseGloss a b) :
    ¬ PaperGrounded a := by
  exact debt_nonempty_of_tag h1.1

/-- PF-abcdb (Algebra item 192; ParrFolioAlgebra.lean:811): `UnpaidFabrication [b]`. -/
theorem model_PFAlg_abcdb (a b : PF)
    (h1 : OrphanGloss a b) :
    UnpaidFabrication b := by
  exact debt_nonempty_of_tag h1.2

/-- PF-abcdc (Algebra item 193; ParrFolioAlgebra.lean:813): `¬ ClosedProof [a]`. -/
theorem model_PFAlg_abcdc (a b : PF)
    (h1 : UngroundedNote a b) :
    ¬ ClosedProof a := by
  exact debt_nonempty_of_tag h1.1

/-- PF-abcdd (Algebra item 194; ParrFolioAlgebra.lean:815): `¬ ValidDerivation [f]`. -/
theorem model_PFAlg_abcdd (f g : PF)
    (h1 : ErasedPremise f g) :
    ¬ ValidDerivation f := by
  exact debt_nonempty_of_tag h1.1

/-- PF-abcde (Algebra item 195; ParrFolioAlgebra.lean:817): `Debt f ≠ EmptyDebt`. -/
theorem model_PFAlg_abcde (f g : PF)
    (h1 : UnrepairedPalimpsest f g) :
    debtOf f ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1.1

/-- PF-abcea (Algebra item 196; ParrFolioAlgebra.lean:819): `UnpaidFabrication [g]`. -/
theorem model_PFAlg_abcea (f g : PF)
    (h1 : HiddenErasure f g) :
    UnpaidFabrication g := by
  exact debt_nonempty_of_tag h1.2

/-- PF-abceb (Algebra item 197; ParrFolioAlgebra.lean:821): `¬ ClosedProof [f]`. -/
theorem model_PFAlg_abceb (f g : PF)
    (h1 : MaskedCorrection f g) :
    ¬ ClosedProof f := by
  exact debt_nonempty_of_tag h1.1

/-- PF-abcec (Algebra item 198; ParrFolioAlgebra.lean:823): `¬ PaperGrounded [g]`. -/
theorem model_PFAlg_abcec (f g : PF)
    (h1 : StrippedJustification f g) :
    ¬ PaperGrounded g := by
  exact debt_nonempty_of_tag h1.2

/-- PF-abced (Algebra item 199; ParrFolioAlgebra.lean:825): `Debt x ≠ EmptyDebt`. -/
theorem model_PFAlg_abced (x : PF)
    (h1 : PhantomOrigin x) :
    debtOf x ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-abcee (Algebra item 200; ParrFolioAlgebra.lean:827): `¬ ClosedProof [x]`. -/
theorem model_PFAlg_abcee (x : PF)
    (h1 : UngroundedTwist x) :
    ¬ ClosedProof x := by
  exact debt_nonempty_of_tag h1

/-- PF-abdaa (Algebra item 201; ParrFolioAlgebra.lean:829): `Debt φ ≠ EmptyDebt`. -/
theorem model_PFAlg_abdaa (φ : PF)
    (h1 : TrivialAssertion φ) :
    debtOf φ ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-abdab (Algebra item 202; ParrFolioAlgebra.lean:831): `¬ GenuineProof [φ]`. -/
theorem model_PFAlg_abdab (φ : PF)
    (h1 : TautologicalClaim φ) :
    ¬ GenuineProof φ := by
  exact debt_nonempty_of_tag h1

/-- PF-abdac (Algebra item 203; ParrFolioAlgebra.lean:833): `UnpaidFabrication [φ]`. -/
theorem model_PFAlg_abdac (φ : PF)
    (h1 : UnprovedConjecture φ) :
    UnpaidFabrication φ := by
  exact debt_nonempty_of_tag h1

/-- PF-abdad (Algebra item 204; ParrFolioAlgebra.lean:835): `¬ ValidDerivation [φ]`. -/
theorem model_PFAlg_abdad (φ : PF)
    (h1 : VacuousStatement φ) :
    ¬ ValidDerivation φ := by
  exact debt_nonempty_of_tag h1

/-- PF-abdae (Algebra item 205; ParrFolioAlgebra.lean:837): `¬ ClosedProof [φ]`. -/
theorem model_PFAlg_abdae (φ : PF)
    (h1 : OverclaimedTheorem φ) :
    ¬ ClosedProof φ := by
  exact debt_nonempty_of_tag h1

/-- PF-abdba (Algebra item 206; ParrFolioAlgebra.lean:839): `¬ PaperGrounded [φ]`. -/
theorem model_PFAlg_abdba (φ : PF)
    (h1 : UnformalizedDefinition φ) :
    ¬ PaperGrounded φ := by
  exact debt_nonempty_of_tag h1

/-- PF-abdbb (Algebra item 207; ParrFolioAlgebra.lean:841): `¬ ValidDerivation [y]`. -/
theorem model_PFAlg_abdbb (x y : PF)
    (h1 : CrossDomainLeap x y) :
    ¬ ValidDerivation y := by
  exact debt_nonempty_of_tag h1.2

/-- PF-abdbc (Algebra item 208; ParrFolioAlgebra.lean:843): `Debt y ≠ EmptyDebt`. -/
theorem model_PFAlg_abdbc (x y : PF)
    (h1 : UnjustifiedAnalogy x y) :
    debtOf y ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1.2

/-- PF-abdbd (Algebra item 209; ParrFolioAlgebra.lean:845): `UnpaidFabrication [y]`. -/
theorem model_PFAlg_abdbd (x y : PF)
    (h1 : FalseEquivalence x y) :
    UnpaidFabrication y := by
  exact debt_nonempty_of_tag h1.2

/-- PF-abdbe (Algebra item 210; ParrFolioAlgebra.lean:847): `¬ ClosedProof [y]`. -/
theorem model_PFAlg_abdbe (x y : PF)
    (h1 : UnprovedIsomorphism x y) :
    ¬ ClosedProof y := by
  exact debt_nonempty_of_tag h1.2

/-- PF-abdca (Algebra item 211; ParrFolioAlgebra.lean:849): `¬ PaperGrounded [y]`. -/
theorem model_PFAlg_abdca (x y : PF)
    (h1 : FabricatedBridge x y) :
    ¬ PaperGrounded y := by
  exact debt_nonempty_of_tag h1.2

/-- PF-abdcb (Algebra item 212; ParrFolioAlgebra.lean:851): `Debt f ≠ EmptyDebt`. -/
theorem model_PFAlg_abdcb (f : PF)
    (h1 : UncheckedLedger f) :
    debtOf f ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-abdcc (Algebra item 213; ParrFolioAlgebra.lean:853): `¬ PaperGrounded [f]`. -/
theorem model_PFAlg_abdcc (f : PF)
    (h1 : FabricatedLedger f) :
    ¬ PaperGrounded f := by
  exact debt_nonempty_of_tag h1

/-- PF-abdcd (Algebra item 214; ParrFolioAlgebra.lean:855): `UnpaidFabrication [f]`. -/
theorem model_PFAlg_abdcd (f : PF)
    (h1 : BrokenAuditTrail f) :
    UnpaidFabrication f := by
  exact debt_nonempty_of_tag h1

/-- PF-abdce (Algebra item 215; ParrFolioAlgebra.lean:857): `¬ ValidDerivation [f]`. -/
theorem model_PFAlg_abdce (f : PF)
    (h1 : MissingReceipt f) :
    ¬ ValidDerivation f := by
  exact debt_nonempty_of_tag h1

/-- PF-abdda (Algebra item 216; ParrFolioAlgebra.lean:859): `¬ ClosedProof [f]`. -/
theorem model_PFAlg_abdda (f : PF)
    (h1 : ForgedReceipt f) :
    ¬ ClosedProof f := by
  exact debt_nonempty_of_tag h1

/-- PF-abddb (Algebra item 217; ParrFolioAlgebra.lean:861): `Debt φ ≠ EmptyDebt`. -/
theorem model_PFAlg_abddb (φ : PF)
    (h1 : MissingQuantifierBound φ) :
    debtOf φ ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-abddc (Algebra item 218; ParrFolioAlgebra.lean:863): `¬ GenuineProof [φ]`. -/
theorem model_PFAlg_abddc (φ : PF)
    (h1 : UncheckedHypothesis φ) :
    ¬ GenuineProof φ := by
  exact debt_nonempty_of_tag h1

/-- PF-abddd (Algebra item 219; ParrFolioAlgebra.lean:865): `UnpaidFabrication [φ]`. -/
theorem model_PFAlg_abddd (φ : PF)
    (h1 : PlaceholderProof φ) :
    UnpaidFabrication φ := by
  exact debt_nonempty_of_tag h1

/-- PF-abdde (Algebra item 220; ParrFolioAlgebra.lean:867): `¬ ValidDerivation [φ]`. -/
theorem model_PFAlg_abdde (φ : PF)
    (h1 : StubTheorem φ) :
    ¬ ValidDerivation φ := by
  exact debt_nonempty_of_tag h1

/-- PF-abdea (Algebra item 221; ParrFolioAlgebra.lean:869): `¬ ClosedProof [φ]`. -/
theorem model_PFAlg_abdea (φ : PF)
    (h1 : HandWavedStep φ) :
    ¬ ClosedProof φ := by
  exact debt_nonempty_of_tag h1

/-- PF-abdeb (Algebra item 222; ParrFolioAlgebra.lean:871): `¬ PaperGrounded [φ]`. -/
theorem model_PFAlg_abdeb (φ : PF)
    (h1 : InformalLeap φ) :
    ¬ PaperGrounded φ := by
  exact debt_nonempty_of_tag h1

/-- PF-abdec (Algebra item 223; ParrFolioAlgebra.lean:873): `¬ ValidDerivation [y]`. -/
theorem model_PFAlg_abdec (x y : PF)
    (h1 : MissingFunctor x y) :
    ¬ ValidDerivation y := by
  exact debt_nonempty_of_tag h1.2

/-- PF-abded (Algebra item 224; ParrFolioAlgebra.lean:875): `Debt y ≠ EmptyDebt`. -/
theorem model_PFAlg_abded (x y : PF)
    (h1 : UncheckedMorphism x y) :
    debtOf y ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1.2

/-- PF-abdee (Algebra item 225; ParrFolioAlgebra.lean:877): `UnpaidFabrication [y]`. -/
theorem model_PFAlg_abdee (x y : PF)
    (h1 : BrokenAdjunction x y) :
    UnpaidFabrication y := by
  exact debt_nonempty_of_tag h1.2

/-- PF-abeaa (Algebra item 226; ParrFolioAlgebra.lean:879): `¬ ClosedProof [y]`. -/
theorem model_PFAlg_abeaa (x y : PF)
    (h1 : UnprovenReduction x y) :
    ¬ ClosedProof y := by
  exact debt_nonempty_of_tag h1.2

/-- PF-abeab (Algebra item 227; ParrFolioAlgebra.lean:881): `¬ PaperGrounded [y]`. -/
theorem model_PFAlg_abeab (x y : PF)
    (h1 : HollowTranslation x y) :
    ¬ PaperGrounded y := by
  exact debt_nonempty_of_tag h1.2

/-- PF-abeac (Algebra item 228; ParrFolioAlgebra.lean:883): `Debt f ≠ EmptyDebt`. -/
theorem model_PFAlg_abeac (f : PF)
    (h1 : UnverifiedReceipt f) :
    debtOf f ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-abead (Algebra item 229; ParrFolioAlgebra.lean:885): `¬ PaperGrounded [f]`. -/
theorem model_PFAlg_abead (f : PF)
    (h1 : HollowReceipt f) :
    ¬ PaperGrounded f := by
  exact debt_nonempty_of_tag h1

/-- PF-abeae (Algebra item 230; ParrFolioAlgebra.lean:887): `UnpaidFabrication [f]`. -/
theorem model_PFAlg_abeae (f : PF)
    (h1 : PhantomReceipt f) :
    UnpaidFabrication f := by
  exact debt_nonempty_of_tag h1

/-- PF-abeba (Algebra item 231; ParrFolioAlgebra.lean:889): `¬ ValidDerivation [f]`. -/
theorem model_PFAlg_abeba (f : PF)
    (h1 : DetachedReceipt f) :
    ¬ ValidDerivation f := by
  exact debt_nonempty_of_tag h1

/-- PF-abebb (Algebra item 232; ParrFolioAlgebra.lean:891): `¬ ClosedProof [f]`. -/
theorem model_PFAlg_abebb (f : PF)
    (h1 : StaleReceipt f) :
    ¬ ClosedProof f := by
  exact debt_nonempty_of_tag h1

/-- PF-abebc (Algebra item 233; ParrFolioAlgebra.lean:893): `Debt φ ≠ EmptyDebt`. -/
theorem model_PFAlg_abebc (φ : PF)
    (h1 : UnverifiedClaim φ) :
    debtOf φ ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-abebd (Algebra item 234; ParrFolioAlgebra.lean:895): `¬ GenuineProof [φ]`. -/
theorem model_PFAlg_abebd (φ : PF)
    (h1 : AssumedLemma φ) :
    ¬ GenuineProof φ := by
  exact debt_nonempty_of_tag h1

/-- PF-abebe (Algebra item 235; ParrFolioAlgebra.lean:897): `UnpaidFabrication [φ]`. -/
theorem model_PFAlg_abebe (φ : PF)
    (h1 : PrematureTheorem φ) :
    UnpaidFabrication φ := by
  exact debt_nonempty_of_tag h1

/-- PF-abeca (Algebra item 236; ParrFolioAlgebra.lean:899): `¬ ValidDerivation [φ]`. -/
theorem model_PFAlg_abeca (φ : PF)
    (h1 : UngroundedConjecture φ) :
    ¬ ValidDerivation φ := by
  exact debt_nonempty_of_tag h1

/-- PF-abecb (Algebra item 237; ParrFolioAlgebra.lean:901): `¬ ClosedProof [φ]`. -/
theorem model_PFAlg_abecb (φ : PF)
    (h1 : UnprovedGeneralization φ) :
    ¬ ClosedProof φ := by
  exact debt_nonempty_of_tag h1

/-- PF-abecc (Algebra item 238; ParrFolioAlgebra.lean:903): `¬ PaperGrounded [φ]`. -/
theorem model_PFAlg_abecc (φ : PF)
    (h1 : FabricatedTheorem φ) :
    ¬ PaperGrounded φ := by
  exact debt_nonempty_of_tag h1

/-- PF-abecd (Algebra item 239; ParrFolioAlgebra.lean:905): `¬ ValidDerivation [y]`. -/
theorem model_PFAlg_abecd (x y : PF)
    (h1 : PhantomMap x y) :
    ¬ ValidDerivation y := by
  exact debt_nonempty_of_tag h1.2

/-- PF-abece (Algebra item 240; ParrFolioAlgebra.lean:907): `Debt y ≠ EmptyDebt`. -/
theorem model_PFAlg_abece (x y : PF)
    (h1 : SpuriousLift x y) :
    debtOf y ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1.2

/-- PF-abeda (Algebra item 241; ParrFolioAlgebra.lean:909): `UnpaidFabrication [y]`. -/
theorem model_PFAlg_abeda (x y : PF)
    (h1 : UngroundedLowering x y) :
    UnpaidFabrication y := by
  exact debt_nonempty_of_tag h1.2

/-- PF-abedb (Algebra item 242; ParrFolioAlgebra.lean:911): `¬ ClosedProof [y]`. -/
theorem model_PFAlg_abedb (x y : PF)
    (h1 : FictiveEmbedding x y) :
    ¬ ClosedProof y := by
  exact debt_nonempty_of_tag h1.2

/-- PF-abedc (Algebra item 243; ParrFolioAlgebra.lean:913): `¬ PaperGrounded [y]`. -/
theorem model_PFAlg_abedc (x y : PF)
    (h1 : UnclosedBridge x y) :
    ¬ PaperGrounded y := by
  exact debt_nonempty_of_tag h1.2

/-- PF-abedd (Algebra item 244; ParrFolioAlgebra.lean:915): `Debt f ≠ EmptyDebt`. -/
theorem model_PFAlg_abedd (f : PF)
    (h1 : TruncatedLedger f) :
    debtOf f ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-abede (Algebra item 245; ParrFolioAlgebra.lean:917): `¬ PaperGrounded [f]`. -/
theorem model_PFAlg_abede (f : PF)
    (h1 : GapInLedger f) :
    ¬ PaperGrounded f := by
  exact debt_nonempty_of_tag h1

/-- PF-abeea (Algebra item 246; ParrFolioAlgebra.lean:919): `UnpaidFabrication [f]`. -/
theorem model_PFAlg_abeea (f : PF)
    (h1 : ForkedLedger f) :
    UnpaidFabrication f := by
  exact debt_nonempty_of_tag h1

/-- PF-abeeb (Algebra item 247; ParrFolioAlgebra.lean:921): `¬ ValidDerivation [f]`. -/
theorem model_PFAlg_abeeb (f : PF)
    (h1 : UnreconciledLedger f) :
    ¬ ValidDerivation f := by
  exact debt_nonempty_of_tag h1

/-- PF-abeec (Algebra item 248; ParrFolioAlgebra.lean:923): `¬ ClosedProof [f]`. -/
theorem model_PFAlg_abeec (f : PF)
    (h1 : SpeciousLedger f) :
    ¬ ClosedProof f := by
  exact debt_nonempty_of_tag h1

/-- PF-abeed (Algebra item 249; ParrFolioAlgebra.lean:925): `Debt φ ≠ EmptyDebt`. -/
theorem model_PFAlg_abeed (φ : PF)
    (h1 : SpeciousLemma φ) :
    debtOf φ ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-abeee (Algebra item 250; ParrFolioAlgebra.lean:927): `¬ GenuineProof [φ]`. -/
theorem model_PFAlg_abeee (φ : PF)
    (h1 : FictiveTheorem φ) :
    ¬ GenuineProof φ := by
  exact debt_nonempty_of_tag h1

/-- PF-acaaa (Algebra item 251; ParrFolioAlgebra.lean:929): `UnpaidFabrication [φ]`. -/
theorem model_PFAlg_acaaa (φ : PF)
    (h1 : PhantomTheorem φ) :
    UnpaidFabrication φ := by
  exact debt_nonempty_of_tag h1

/-- PF-acaab (Algebra item 252; ParrFolioAlgebra.lean:931): `¬ ValidDerivation [φ]`. -/
theorem model_PFAlg_acaab (φ : PF)
    (h1 : HollowTheorem φ) :
    ¬ ValidDerivation φ := by
  exact debt_nonempty_of_tag h1

/-- PF-acaac (Algebra item 253; ParrFolioAlgebra.lean:933): `¬ ClosedProof [φ]`. -/
theorem model_PFAlg_acaac (φ : PF)
    (h1 : BlankTheorem φ) :
    ¬ ClosedProof φ := by
  exact debt_nonempty_of_tag h1

/-- PF-acaad (Algebra item 254; ParrFolioAlgebra.lean:935): `¬ PaperGrounded [φ]`. -/
theorem model_PFAlg_acaad (φ : PF)
    (h1 : SpuriousTheorem φ) :
    ¬ PaperGrounded φ := by
  exact debt_nonempty_of_tag h1

/-- PF-acaae (Algebra item 255; ParrFolioAlgebra.lean:937): `¬ ValidDerivation [y]`. -/
theorem model_PFAlg_acaae (x y : PF)
    (h1 : LooseProjection x y) :
    ¬ ValidDerivation y := by
  exact debt_nonempty_of_tag h1.2

/-- PF-acaba (Algebra item 256; ParrFolioAlgebra.lean:939): `Debt y ≠ EmptyDebt`. -/
theorem model_PFAlg_acaba (x y : PF)
    (h1 : SkewedMap x y) :
    debtOf y ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1.2

/-- PF-acabb (Algebra item 257; ParrFolioAlgebra.lean:941): `UnpaidFabrication [y]`. -/
theorem model_PFAlg_acabb (x y : PF)
    (h1 : DriftFunctor x y) :
    UnpaidFabrication y := by
  exact debt_nonempty_of_tag h1.2

/-- PF-acabc (Algebra item 258; ParrFolioAlgebra.lean:943): `¬ ClosedProof [y]`. -/
theorem model_PFAlg_acabc (x y : PF)
    (h1 : VoidBridge x y) :
    ¬ ClosedProof y := by
  exact debt_nonempty_of_tag h1.2

/-- PF-acabd (Algebra item 259; ParrFolioAlgebra.lean:945): `¬ PaperGrounded [y]`. -/
theorem model_PFAlg_acabd (x y : PF)
    (h1 : UnverifiedMap x y) :
    ¬ PaperGrounded y := by
  exact debt_nonempty_of_tag h1.2

/-- PF-acabe (Algebra item 260; ParrFolioAlgebra.lean:947): `Debt f ≠ EmptyDebt`. -/
theorem model_PFAlg_acabe (f : PF)
    (h1 : UnanchoredLedger f) :
    debtOf f ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-acaca (Algebra item 261; ParrFolioAlgebra.lean:949): `¬ PaperGrounded [f]`. -/
theorem model_PFAlg_acaca (f : PF)
    (h1 : BlindLedger f) :
    ¬ PaperGrounded f := by
  exact debt_nonempty_of_tag h1

/-- PF-acacb (Algebra item 262; ParrFolioAlgebra.lean:951): `UnpaidFabrication [f]`. -/
theorem model_PFAlg_acacb (f : PF)
    (h1 : FictiveLedger f) :
    UnpaidFabrication f := by
  exact debt_nonempty_of_tag h1

/-- PF-acacc (Algebra item 263; ParrFolioAlgebra.lean:953): `¬ ValidDerivation [f]`. -/
theorem model_PFAlg_acacc (f : PF)
    (h1 : UnsealedLedger f) :
    ¬ ValidDerivation f := by
  exact debt_nonempty_of_tag h1

/-- PF-acacd (Algebra item 264; ParrFolioAlgebra.lean:955): `¬ ClosedProof [f]`. -/
theorem model_PFAlg_acacd (f : PF)
    (h1 : VoidLedger f) :
    ¬ ClosedProof f := by
  exact debt_nonempty_of_tag h1

/-- PF-acace (Algebra item 265; ParrFolioAlgebra.lean:957): `Debt φ ≠ EmptyDebt`. -/
theorem model_PFAlg_acace (φ : PF)
    (h1 : UnbackedTheorem φ) :
    debtOf φ ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-acada (Algebra item 266; ParrFolioAlgebra.lean:959): `¬ GenuineProof [φ]`. -/
theorem model_PFAlg_acada (φ : PF)
    (h1 : DetachedTheorem φ) :
    ¬ GenuineProof φ := by
  exact debt_nonempty_of_tag h1

/-- PF-acadb (Algebra item 267; ParrFolioAlgebra.lean:961): `UnpaidFabrication [φ]`. -/
theorem model_PFAlg_acadb (φ : PF)
    (h1 : UnclosedTheorem φ) :
    UnpaidFabrication φ := by
  exact debt_nonempty_of_tag h1

/-- PF-acadc (Algebra item 268; ParrFolioAlgebra.lean:963): `¬ ValidDerivation [φ]`. -/
theorem model_PFAlg_acadc (φ : PF)
    (h1 : UnstatedDomain φ) :
    ¬ ValidDerivation φ := by
  exact debt_nonempty_of_tag h1

/-- PF-acadd (Algebra item 269; ParrFolioAlgebra.lean:965): `¬ ClosedProof [φ]`. -/
theorem model_PFAlg_acadd (φ : PF)
    (h1 : UnstatedCodomain φ) :
    ¬ ClosedProof φ := by
  exact debt_nonempty_of_tag h1

/-- PF-acade (Algebra item 270; ParrFolioAlgebra.lean:967): `¬ PaperGrounded [φ]`. -/
theorem model_PFAlg_acade (φ : PF)
    (h1 : UnstatedCarrier φ) :
    ¬ PaperGrounded φ := by
  exact debt_nonempty_of_tag h1

/-- PF-acaea (Algebra item 271; ParrFolioAlgebra.lean:969): `¬ ValidDerivation [y]`. -/
theorem model_PFAlg_acaea (x y : PF)
    (h1 : PrematureMap x y) :
    ¬ ValidDerivation y := by
  exact debt_nonempty_of_tag h1.2

/-- PF-acaeb (Algebra item 272; ParrFolioAlgebra.lean:971): `Debt y ≠ EmptyDebt`. -/
theorem model_PFAlg_acaeb (x y : PF)
    (h1 : DetachedMap x y) :
    debtOf y ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1.2

/-- PF-acaec (Algebra item 273; ParrFolioAlgebra.lean:973): `UnpaidFabrication [y]`. -/
theorem model_PFAlg_acaec (x y : PF)
    (h1 : OrphanMap x y) :
    UnpaidFabrication y := by
  exact debt_nonempty_of_tag h1.2

/-- PF-acaed (Algebra item 274; ParrFolioAlgebra.lean:975): `¬ ClosedProof [y]`. -/
theorem model_PFAlg_acaed (x y : PF)
    (h1 : BlankMap x y) :
    ¬ ClosedProof y := by
  exact debt_nonempty_of_tag h1.2

/-- PF-acaee (Algebra item 275; ParrFolioAlgebra.lean:977): `¬ PaperGrounded [y]`. -/
theorem model_PFAlg_acaee (x y : PF)
    (h1 : UnprovedMap x y) :
    ¬ PaperGrounded y := by
  exact debt_nonempty_of_tag h1.2

/-- PF-acbaa (Algebra item 276; ParrFolioAlgebra.lean:979): `Debt f ≠ EmptyDebt`. -/
theorem model_PFAlg_acbaa (f : PF)
    (h1 : ErroneousLedger f) :
    debtOf f ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-acbab (Algebra item 277; ParrFolioAlgebra.lean:981): `¬ PaperGrounded [f]`. -/
theorem model_PFAlg_acbab (f : PF)
    (h1 : UnprovedLedger f) :
    ¬ PaperGrounded f := by
  exact debt_nonempty_of_tag h1

/-- PF-acbac (Algebra item 278; ParrFolioAlgebra.lean:983): `UnpaidFabrication [f]`. -/
theorem model_PFAlg_acbac (f : PF)
    (h1 : DisputedLedger f) :
    UnpaidFabrication f := by
  exact debt_nonempty_of_tag h1

/-- PF-acbad (Algebra item 279; ParrFolioAlgebra.lean:985): `¬ ValidDerivation [f]`. -/
theorem model_PFAlg_acbad (f : PF)
    (h1 : UncheckedTrail f) :
    ¬ ValidDerivation f := by
  exact debt_nonempty_of_tag h1

/-- PF-acbae (Algebra item 280; ParrFolioAlgebra.lean:987): `¬ ClosedProof [f]`. -/
theorem model_PFAlg_acbae (f : PF)
    (h1 : UnclosedLedger f) :
    ¬ ClosedProof f := by
  exact debt_nonempty_of_tag h1

/-- PF-acbba (Algebra item 281; ParrFolioAlgebra.lean:989): `Debt φ ≠ EmptyDebt`. -/
theorem model_PFAlg_acbba (φ : PF)
    (h1 : AmbiguousSymbol φ) :
    debtOf φ ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-acbbb (Algebra item 282; ParrFolioAlgebra.lean:991): `¬ GenuineProof [φ]`. -/
theorem model_PFAlg_acbbb (φ : PF)
    (h1 : OverloadedTerm φ) :
    ¬ GenuineProof φ := by
  exact debt_nonempty_of_tag h1

/-- PF-acbbc (Algebra item 283; ParrFolioAlgebra.lean:993): `UnpaidFabrication [φ]`. -/
theorem model_PFAlg_acbbc (φ : PF)
    (h1 : ShiftOfMeaning φ) :
    UnpaidFabrication φ := by
  exact debt_nonempty_of_tag h1

/-- PF-acbbd (Algebra item 284; ParrFolioAlgebra.lean:995): `¬ ValidDerivation [φ]`. -/
theorem model_PFAlg_acbbd (φ : PF)
    (h1 : UnanchoredNotation φ) :
    ¬ ValidDerivation φ := by
  exact debt_nonempty_of_tag h1

/-- PF-acbbe (Algebra item 285; ParrFolioAlgebra.lean:997): `¬ ClosedProof [φ]`. -/
theorem model_PFAlg_acbbe (φ : PF)
    (h1 : UndefinedPredicate φ) :
    ¬ ClosedProof φ := by
  exact debt_nonempty_of_tag h1

/-- PF-acbca (Algebra item 286; ParrFolioAlgebra.lean:999): `¬ PaperGrounded [φ]`. -/
theorem model_PFAlg_acbca (φ : PF)
    (h1 : DanglingRelation φ) :
    ¬ PaperGrounded φ := by
  exact debt_nonempty_of_tag h1

/-- PF-acbcb (Algebra item 287; ParrFolioAlgebra.lean:1001): `¬ ValidDerivation [y]`. -/
theorem model_PFAlg_acbcb (x y : PF)
    (h1 : CrossDomainLeap x y) :
    ¬ ValidDerivation y := by
  exact debt_nonempty_of_tag h1.2

/-- PF-acbcc (Algebra item 288; ParrFolioAlgebra.lean:1003): `Debt y ≠ EmptyDebt`. -/
theorem model_PFAlg_acbcc (x y : PF)
    (h1 : UnjustifiedAnalogy x y) :
    debtOf y ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1.2

/-- PF-acbcd (Algebra item 289; ParrFolioAlgebra.lean:1005): `UnpaidFabrication [y]`. -/
theorem model_PFAlg_acbcd (x y : PF)
    (h1 : FalseEquivalence x y) :
    UnpaidFabrication y := by
  exact debt_nonempty_of_tag h1.2

/-- PF-acbce (Algebra item 290; ParrFolioAlgebra.lean:1007): `¬ ClosedProof [y]`. -/
theorem model_PFAlg_acbce (x y : PF)
    (h1 : UnprovedIsomorphism x y) :
    ¬ ClosedProof y := by
  exact debt_nonempty_of_tag h1.2

/-- PF-acbda (Algebra item 291; ParrFolioAlgebra.lean:1009): `¬ PaperGrounded [y]`. -/
theorem model_PFAlg_acbda (x y : PF)
    (h1 : FabricatedBridge x y) :
    ¬ PaperGrounded y := by
  exact debt_nonempty_of_tag h1.2

/-- PF-acbdb (Algebra item 292; ParrFolioAlgebra.lean:1011): `Debt f ≠ EmptyDebt`. -/
theorem model_PFAlg_acbdb (f : PF)
    (h1 : UncheckedFolio f) :
    debtOf f ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-acbdc (Algebra item 293; ParrFolioAlgebra.lean:1013): `¬ PaperGrounded [f]`. -/
theorem model_PFAlg_acbdc (f : PF)
    (h1 : FabricatedFolio f) :
    ¬ PaperGrounded f := by
  exact debt_nonempty_of_tag h1

/-- PF-acbdd (Algebra item 294; ParrFolioAlgebra.lean:1015): `UnpaidFabrication [f]`. -/
theorem model_PFAlg_acbdd (f : PF)
    (h1 : SpeciousFolio f) :
    UnpaidFabrication f := by
  exact debt_nonempty_of_tag h1

/-- PF-acbde (Algebra item 295; ParrFolioAlgebra.lean:1017): `¬ ValidDerivation [f]`. -/
theorem model_PFAlg_acbde (f : PF)
    (h1 : FictiveFolio f) :
    ¬ ValidDerivation f := by
  exact debt_nonempty_of_tag h1

/-- PF-acbea (Algebra item 296; ParrFolioAlgebra.lean:1019): `¬ ClosedProof [f]`. -/
theorem model_PFAlg_acbea (f : PF)
    (h1 : PhantomFolio f) :
    ¬ ClosedProof f := by
  exact debt_nonempty_of_tag h1

/-- PF-acbeb (Algebra item 297; ParrFolioAlgebra.lean:1021): `Debt φ ≠ EmptyDebt`. -/
theorem model_PFAlg_acbeb (φ : PF)
    (h1 : UnboundVariable φ) :
    debtOf φ ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-acbec (Algebra item 298; ParrFolioAlgebra.lean:1023): `¬ GenuineProof [φ]`. -/
theorem model_PFAlg_acbec (φ : PF)
    (h1 : IllTypedClaim φ) :
    ¬ GenuineProof φ := by
  exact debt_nonempty_of_tag h1

/-- PF-acbed (Algebra item 299; ParrFolioAlgebra.lean:1025): `UnpaidFabrication [φ]`. -/
theorem model_PFAlg_acbed (φ : PF)
    (h1 : SortMismatch φ) :
    UnpaidFabrication φ := by
  exact debt_nonempty_of_tag h1

/-- PF-acbee (Algebra item 300; ParrFolioAlgebra.lean:1027): `¬ ValidDerivation [φ]`. -/
theorem model_PFAlg_acbee (φ : PF)
    (h1 : CategoryError φ) :
    ¬ ValidDerivation φ := by
  exact debt_nonempty_of_tag h1

/-- PF-accaa (Algebra item 301; ParrFolioAlgebra.lean:1029): `Debt φ ≠ EmptyDebt`. -/
theorem model_PFAlg_accaa (φ : PF)
    (h1 : ArityClash φ) :
    debtOf φ ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-accab (Algebra item 302; ParrFolioAlgebra.lean:1031): `¬ ClosedProof [φ]`. -/
theorem model_PFAlg_accab (φ : PF)
    (h1 : UnresolvedName φ) :
    ¬ ClosedProof φ := by
  exact debt_nonempty_of_tag h1

/-- PF-accac (Algebra item 303; ParrFolioAlgebra.lean:1033): `UnpaidFabrication [φ]`. -/
theorem model_PFAlg_accac (φ : PF)
    (h1 : ShadowedSymbol φ) :
    UnpaidFabrication φ := by
  exact debt_nonempty_of_tag h1

/-- PF-accad (Algebra item 304; ParrFolioAlgebra.lean:1035): `¬ ValidDerivation [φ]`. -/
theorem model_PFAlg_accad (φ : PF)
    (h1 : CollidingLabel φ) :
    ¬ ValidDerivation φ := by
  exact debt_nonempty_of_tag h1

/-- PF-accae (Algebra item 305; ParrFolioAlgebra.lean:1037): `¬ PaperGrounded [φ]`. -/
theorem model_PFAlg_accae (φ : PF)
    (h1 : OpaqueDefinition φ) :
    ¬ PaperGrounded φ := by
  exact debt_nonempty_of_tag h1

/-- PF-accba (Algebra item 306; ParrFolioAlgebra.lean:1039): `Debt f ≠ EmptyDebt`. -/
theorem model_PFAlg_accba (f : PF)
    (h1 : HollowFolio f) :
    debtOf f ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-accbb (Algebra item 307; ParrFolioAlgebra.lean:1041): `¬ ValidDerivation [f]`. -/
theorem model_PFAlg_accbb (f : PF)
    (h1 : UnprovedFolio f) :
    ¬ ValidDerivation f := by
  exact debt_nonempty_of_tag h1

/-- PF-accbc (Algebra item 308; ParrFolioAlgebra.lean:1043): `UnpaidFabrication [f]`. -/
theorem model_PFAlg_accbc (f : PF)
    (h1 : UngroundedFolio f) :
    UnpaidFabrication f := by
  exact debt_nonempty_of_tag h1

/-- PF-accbd (Algebra item 309; ParrFolioAlgebra.lean:1045): `¬ PaperGrounded [f]`. -/
theorem model_PFAlg_accbd (f : PF)
    (h1 : DetachedFolio f) :
    ¬ PaperGrounded f := by
  exact debt_nonempty_of_tag h1

/-- PF-accbe (Algebra item 310; ParrFolioAlgebra.lean:1047): `¬ ClosedProof [f]`. -/
theorem model_PFAlg_accbe (f : PF)
    (h1 : OrphanFolio f) :
    ¬ ClosedProof f := by
  exact debt_nonempty_of_tag h1

/-- PF-accca (Algebra item 311; ParrFolioAlgebra.lean:1049): `Debt φ ≠ EmptyDebt`. -/
theorem model_PFAlg_accca (φ : PF)
    (h1 : CircularDefinition φ) :
    debtOf φ ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-acccb (Algebra item 312; ParrFolioAlgebra.lean:1051): `¬ ClosedProof [φ]`. -/
theorem model_PFAlg_acccb (φ : PF)
    (h1 : ImpureDefinition φ) :
    ¬ ClosedProof φ := by
  exact debt_nonempty_of_tag h1

/-- PF-acccc (Algebra item 313; ParrFolioAlgebra.lean:1053): `UnpaidFabrication [φ]`. -/
theorem model_PFAlg_acccc (φ : PF)
    (h1 : UncheckedDefinition φ) :
    UnpaidFabrication φ := by
  exact debt_nonempty_of_tag h1

/-- PF-acccd (Algebra item 314; ParrFolioAlgebra.lean:1055): `¬ ValidDerivation [φ]`. -/
theorem model_PFAlg_acccd (φ : PF)
    (h1 : FabricatedDefinition φ) :
    ¬ ValidDerivation φ := by
  exact debt_nonempty_of_tag h1

/-- PF-accce (Algebra item 315; ParrFolioAlgebra.lean:1057): `¬ PaperGrounded [φ]`. -/
theorem model_PFAlg_accce (φ : PF)
    (h1 : SpeciousDefinition φ) :
    ¬ PaperGrounded φ := by
  exact debt_nonempty_of_tag h1

/-- PF-accda (Algebra item 316; ParrFolioAlgebra.lean:1059): `Debt f ≠ EmptyDebt`. -/
theorem model_PFAlg_accda (f : PF)
    (h1 : DriftFolio f) :
    debtOf f ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-accdb (Algebra item 317; ParrFolioAlgebra.lean:1061): `¬ ValidDerivation [f]`. -/
theorem model_PFAlg_accdb (f : PF)
    (h1 : SkewedFolio f) :
    ¬ ValidDerivation f := by
  exact debt_nonempty_of_tag h1

/-- PF-accdc (Algebra item 318; ParrFolioAlgebra.lean:1063): `UnpaidFabrication [f]`. -/
theorem model_PFAlg_accdc (f : PF)
    (h1 : LooseFolio f) :
    UnpaidFabrication f := by
  exact debt_nonempty_of_tag h1

/-- PF-accdd (Algebra item 319; ParrFolioAlgebra.lean:1065): `¬ PaperGrounded [f]`. -/
theorem model_PFAlg_accdd (f : PF)
    (h1 : VoidFolio f) :
    ¬ PaperGrounded f := by
  exact debt_nonempty_of_tag h1

/-- PF-accde (Algebra item 320; ParrFolioAlgebra.lean:1067): `¬ ClosedProof [f]`. -/
theorem model_PFAlg_accde (f : PF)
    (h1 : UnclosedFolio f) :
    ¬ ClosedProof f := by
  exact debt_nonempty_of_tag h1

/-- PF-accea (Algebra item 321; ParrFolioAlgebra.lean:1069): `Debt φ ≠ EmptyDebt`. -/
theorem model_PFAlg_accea (φ : PF)
    (h1 : HollowDefinition φ) :
    debtOf φ ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-acceb (Algebra item 322; ParrFolioAlgebra.lean:1071): `¬ ClosedProof [φ]`. -/
theorem model_PFAlg_acceb (φ : PF)
    (h1 : UnclosedDefinition φ) :
    ¬ ClosedProof φ := by
  exact debt_nonempty_of_tag h1

/-- PF-accec (Algebra item 323; ParrFolioAlgebra.lean:1073): `UnpaidFabrication [φ]`. -/
theorem model_PFAlg_accec (φ : PF)
    (h1 : AttestedWithoutProof φ) :
    UnpaidFabrication φ := by
  exact debt_nonempty_of_tag h1

/-- PF-acced (Algebra item 324; ParrFolioAlgebra.lean:1075): `¬ ValidDerivation [φ]`. -/
theorem model_PFAlg_acced (φ : PF)
    (h1 : ClaimedClosedWithoutKernel φ) :
    ¬ ValidDerivation φ := by
  exact debt_nonempty_of_tag h1

/-- PF-accee (Algebra item 325; ParrFolioAlgebra.lean:1077): `¬ PaperGrounded [φ]`. -/
theorem model_PFAlg_accee (φ : PF)
    (h1 : PrematureClosure φ) :
    ¬ PaperGrounded φ := by
  exact debt_nonempty_of_tag h1

/-- PF-acdaa (Algebra item 326; ParrFolioAlgebra.lean:1079): `Debt f ≠ EmptyDebt`. -/
theorem model_PFAlg_acdaa (f : PF)
    (h1 : UnverifiedFolio f) :
    debtOf f ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-acdab (Algebra item 327; ParrFolioAlgebra.lean:1081): `¬ ValidDerivation [f]`. -/
theorem model_PFAlg_acdab (f : PF)
    (h1 : PrematureFolio f) :
    ¬ ValidDerivation f := by
  exact debt_nonempty_of_tag h1

/-- PF-acdac (Algebra item 328; ParrFolioAlgebra.lean:1083): `UnpaidFabrication [f]`. -/
theorem model_PFAlg_acdac (f : PF)
    (h1 : StaleFolio f) :
    UnpaidFabrication f := by
  exact debt_nonempty_of_tag h1

/-- PF-acdad (Algebra item 329; ParrFolioAlgebra.lean:1085): `¬ PaperGrounded [f]`. -/
theorem model_PFAlg_acdad (f : PF)
    (h1 : ErroneousFolio f) :
    ¬ PaperGrounded f := by
  exact debt_nonempty_of_tag h1

/-- PF-acdae (Algebra item 330; ParrFolioAlgebra.lean:1087): `¬ ClosedProof [f]`. -/
theorem model_PFAlg_acdae (f : PF)
    (h1 : DisputedFolio f) :
    ¬ ClosedProof f := by
  exact debt_nonempty_of_tag h1

/-- PF-acdba (Algebra item 331; ParrFolioAlgebra.lean:1089): `Debt φ ≠ EmptyDebt`. -/
theorem model_PFAlg_acdba (φ : PF)
    (h1 : FalseClosure φ) :
    debtOf φ ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-acdbb (Algebra item 332; ParrFolioAlgebra.lean:1091): `¬ ClosedProof [φ]`. -/
theorem model_PFAlg_acdbb (φ : PF)
    (h1 : CosmeticClosure φ) :
    ¬ ClosedProof φ := by
  exact debt_nonempty_of_tag h1

/-- PF-acdbc (Algebra item 333; ParrFolioAlgebra.lean:1093): `UnpaidFabrication [φ]`. -/
theorem model_PFAlg_acdbc (φ : PF)
    (h1 : SummaryDrift φ) :
    UnpaidFabrication φ := by
  exact debt_nonempty_of_tag h1

/-- PF-acdbd (Algebra item 334; ParrFolioAlgebra.lean:1095): `¬ ValidDerivation [φ]`. -/
theorem model_PFAlg_acdbd (φ : PF)
    (h1 : AbstractOverclaim φ) :
    ¬ ValidDerivation φ := by
  exact debt_nonempty_of_tag h1

/-- PF-acdbe (Algebra item 335; ParrFolioAlgebra.lean:1097): `¬ PaperGrounded [φ]`. -/
theorem model_PFAlg_acdbe (φ : PF)
    (h1 : IntroductionInflation φ) :
    ¬ PaperGrounded φ := by
  exact debt_nonempty_of_tag h1

/-- PF-acdca (Algebra item 336; ParrFolioAlgebra.lean:1099): `Debt f ≠ EmptyDebt`. -/
theorem model_PFAlg_acdca (f : PF)
    (h1 : ClippedFolio f) :
    debtOf f ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-acdcb (Algebra item 337; ParrFolioAlgebra.lean:1101): `¬ ValidDerivation [f]`. -/
theorem model_PFAlg_acdcb (f : PF)
    (h1 : TruncatedFolio f) :
    ¬ ValidDerivation f := by
  exact debt_nonempty_of_tag h1

/-- PF-acdcc (Algebra item 338; ParrFolioAlgebra.lean:1103): `UnpaidFabrication [f]`. -/
theorem model_PFAlg_acdcc (f : PF)
    (h1 : BlurredFolio f) :
    UnpaidFabrication f := by
  exact debt_nonempty_of_tag h1

/-- PF-acdcd (Algebra item 339; ParrFolioAlgebra.lean:1105): `¬ PaperGrounded [f]`. -/
theorem model_PFAlg_acdcd (f : PF)
    (h1 : FadedFolio f) :
    ¬ PaperGrounded f := by
  exact debt_nonempty_of_tag h1

/-- PF-acdce (Algebra item 340; ParrFolioAlgebra.lean:1107): `¬ ClosedProof [f]`. -/
theorem model_PFAlg_acdce (f : PF)
    (h1 : UncheckedSource f) :
    ¬ ClosedProof f := by
  exact debt_nonempty_of_tag h1

/-- PF-acdda (Algebra item 341; ParrFolioAlgebra.lean:1109): `Debt φ ≠ EmptyDebt`. -/
theorem model_PFAlg_acdda (φ : PF)
    (h1 : ConclusionBluff φ) :
    debtOf φ ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-acddb (Algebra item 342; ParrFolioAlgebra.lean:1111): `¬ ClosedProof [φ]`. -/
theorem model_PFAlg_acddb (φ : PF)
    (h1 : UnbackedSummary φ) :
    ¬ ClosedProof φ := by
  exact debt_nonempty_of_tag h1

/-- PF-acddc (Algebra item 343; ParrFolioAlgebra.lean:1113): `UnpaidFabrication [φ]`. -/
theorem model_PFAlg_acddc (φ : PF)
    (h1 : InflatedClaim φ) :
    UnpaidFabrication φ := by
  exact debt_nonempty_of_tag h1

/-- PF-acddd (Algebra item 344; ParrFolioAlgebra.lean:1115): `¬ ValidDerivation [φ]`. -/
theorem model_PFAlg_acddd (φ : PF)
    (h1 : ExaggeratedScope φ) :
    ¬ ValidDerivation φ := by
  exact debt_nonempty_of_tag h1

/-- PF-acdde (Algebra item 345; ParrFolioAlgebra.lean:1117): `¬ PaperGrounded [φ]`. -/
theorem model_PFAlg_acdde (φ : PF)
    (h1 : UnwarrantedGenerality φ) :
    ¬ PaperGrounded φ := by
  exact debt_nonempty_of_tag h1

/-- PF-acdea (Algebra item 346; ParrFolioAlgebra.lean:1119): `Debt f ≠ EmptyDebt`. -/
theorem model_PFAlg_acdea (f : PF)
    (h1 : UncheckedLedger f) :
    debtOf f ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-acdeb (Algebra item 347; ParrFolioAlgebra.lean:1121): `¬ ValidDerivation [f]`. -/
theorem model_PFAlg_acdeb (f : PF)
    (h1 : FabricatedLedger f) :
    ¬ ValidDerivation f := by
  exact debt_nonempty_of_tag h1

/-- PF-acdec (Algebra item 348; ParrFolioAlgebra.lean:1123): `UnpaidFabrication [f]`. -/
theorem model_PFAlg_acdec (f : PF)
    (h1 : BrokenAuditTrail f) :
    UnpaidFabrication f := by
  exact debt_nonempty_of_tag h1

/-- PF-acded (Algebra item 349; ParrFolioAlgebra.lean:1125): `¬ PaperGrounded [f]`. -/
theorem model_PFAlg_acded (f : PF)
    (h1 : MissingReceipt f) :
    ¬ PaperGrounded f := by
  exact debt_nonempty_of_tag h1

/-- PF-acdee (Algebra item 350; ParrFolioAlgebra.lean:1127): `¬ ClosedProof [f]`. -/
theorem model_PFAlg_acdee (f : PF)
    (h1 : ForgedReceipt f) :
    ¬ ClosedProof f := by
  exact debt_nonempty_of_tag h1

/-- PF-aceaa (Algebra item 351; ParrFolioAlgebra.lean:1129): `Debt φ ≠ EmptyDebt`. -/
theorem model_PFAlg_aceaa (φ : PF)
    (h1 : UnprovedCompleteness φ) :
    debtOf φ ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-aceab (Algebra item 352; ParrFolioAlgebra.lean:1131): `¬ ClosedProof [φ]`. -/
theorem model_PFAlg_aceab (φ : PF)
    (h1 : FabricatedCompleteness φ) :
    ¬ ClosedProof φ := by
  exact debt_nonempty_of_tag h1

/-- PF-aceac (Algebra item 353; ParrFolioAlgebra.lean:1133): `UnpaidFabrication [φ]`. -/
theorem model_PFAlg_aceac (φ : PF)
    (h1 : SpeciousSoundness φ) :
    UnpaidFabrication φ := by
  exact debt_nonempty_of_tag h1

/-- PF-acead (Algebra item 354; ParrFolioAlgebra.lean:1135): `¬ ValidDerivation [φ]`. -/
theorem model_PFAlg_acead (φ : PF)
    (h1 : UnprovedSoundness φ) :
    ¬ ValidDerivation φ := by
  exact debt_nonempty_of_tag h1

/-- PF-aceae (Algebra item 355; ParrFolioAlgebra.lean:1137): `¬ PaperGrounded [φ]`. -/
theorem model_PFAlg_aceae (φ : PF)
    (h1 : HollowSoundness φ) :
    ¬ PaperGrounded φ := by
  exact debt_nonempty_of_tag h1

/-- PF-aceba (Algebra item 356; ParrFolioAlgebra.lean:1139): `Debt f ≠ EmptyDebt`. -/
theorem model_PFAlg_aceba (f : PF)
    (h1 : UnverifiedReceipt f) :
    debtOf f ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-acebb (Algebra item 357; ParrFolioAlgebra.lean:1141): `¬ ValidDerivation [f]`. -/
theorem model_PFAlg_acebb (f : PF)
    (h1 : HollowReceipt f) :
    ¬ ValidDerivation f := by
  exact debt_nonempty_of_tag h1

/-- PF-acebc (Algebra item 358; ParrFolioAlgebra.lean:1143): `UnpaidFabrication [f]`. -/
theorem model_PFAlg_acebc (f : PF)
    (h1 : PhantomReceipt f) :
    UnpaidFabrication f := by
  exact debt_nonempty_of_tag h1

/-- PF-acebd (Algebra item 359; ParrFolioAlgebra.lean:1145): `¬ PaperGrounded [f]`. -/
theorem model_PFAlg_acebd (f : PF)
    (h1 : DetachedReceipt f) :
    ¬ PaperGrounded f := by
  exact debt_nonempty_of_tag h1

/-- PF-acebe (Algebra item 360; ParrFolioAlgebra.lean:1147): `¬ ClosedProof [f]`. -/
theorem model_PFAlg_acebe (f : PF)
    (h1 : StaleReceipt f) :
    ¬ ClosedProof f := by
  exact debt_nonempty_of_tag h1

/-- PF-aceca (Algebra item 361; ParrFolioAlgebra.lean:1149): `Debt φ ≠ EmptyDebt`. -/
theorem model_PFAlg_aceca (φ : PF)
    (h1 : PhantomSoundness φ) :
    debtOf φ ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-acecb (Algebra item 362; ParrFolioAlgebra.lean:1151): `¬ ClosedProof [φ]`. -/
theorem model_PFAlg_acecb (φ : PF)
    (h1 : FictiveSoundness φ) :
    ¬ ClosedProof φ := by
  exact debt_nonempty_of_tag h1

/-- PF-acecc (Algebra item 363; ParrFolioAlgebra.lean:1153): `UnpaidFabrication [φ]`. -/
theorem model_PFAlg_acecc (φ : PF)
    (h1 : UncheckedSoundness φ) :
    UnpaidFabrication φ := by
  exact debt_nonempty_of_tag h1

/-- PF-acecd (Algebra item 364; ParrFolioAlgebra.lean:1155): `¬ ValidDerivation [φ]`. -/
theorem model_PFAlg_acecd (φ : PF)
    (h1 : ClaimedTotality φ) :
    ¬ ValidDerivation φ := by
  exact debt_nonempty_of_tag h1

/-- PF-acece (Algebra item 365; ParrFolioAlgebra.lean:1157): `¬ PaperGrounded [φ]`. -/
theorem model_PFAlg_acece (φ : PF)
    (h1 : UnprovedTotality φ) :
    ¬ PaperGrounded φ := by
  exact debt_nonempty_of_tag h1

/-- PF-aceda (Algebra item 366; ParrFolioAlgebra.lean:1159): `Debt f ≠ EmptyDebt`. -/
theorem model_PFAlg_aceda (f : PF)
    (h1 : TruncatedLedger f) :
    debtOf f ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-acedb (Algebra item 367; ParrFolioAlgebra.lean:1161): `¬ ValidDerivation [f]`. -/
theorem model_PFAlg_acedb (f : PF)
    (h1 : GapInLedger f) :
    ¬ ValidDerivation f := by
  exact debt_nonempty_of_tag h1

/-- PF-acedc (Algebra item 368; ParrFolioAlgebra.lean:1163): `UnpaidFabrication [f]`. -/
theorem model_PFAlg_acedc (f : PF)
    (h1 : ForkedLedger f) :
    UnpaidFabrication f := by
  exact debt_nonempty_of_tag h1

/-- PF-acedd (Algebra item 369; ParrFolioAlgebra.lean:1165): `¬ PaperGrounded [f]`. -/
theorem model_PFAlg_acedd (f : PF)
    (h1 : UnreconciledLedger f) :
    ¬ PaperGrounded f := by
  exact debt_nonempty_of_tag h1

/-- PF-acede (Algebra item 370; ParrFolioAlgebra.lean:1167): `¬ ClosedProof [f]`. -/
theorem model_PFAlg_acede (f : PF)
    (h1 : SpeciousLedger f) :
    ¬ ClosedProof f := by
  exact debt_nonempty_of_tag h1

/-- PF-aceea (Algebra item 371; ParrFolioAlgebra.lean:1169): `Debt φ ≠ EmptyDebt`. -/
theorem model_PFAlg_aceea (φ : PF)
    (h1 : FabricatedTotality φ) :
    debtOf φ ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-aceeb (Algebra item 372; ParrFolioAlgebra.lean:1171): `¬ ClosedProof [φ]`. -/
theorem model_PFAlg_aceeb (φ : PF)
    (h1 : UnclosedTotality φ) :
    ¬ ClosedProof φ := by
  exact debt_nonempty_of_tag h1

/-- PF-aceec (Algebra item 373; ParrFolioAlgebra.lean:1173): `UnpaidFabrication [φ]`. -/
theorem model_PFAlg_aceec (φ : PF)
    (h1 : FabricatedCitation φ) :
    UnpaidFabrication φ := by
  exact debt_nonempty_of_tag h1

/-- PF-aceed (Algebra item 374; ParrFolioAlgebra.lean:1175): `¬ ValidDerivation [φ]`. -/
theorem model_PFAlg_aceed (φ : PF)
    (h1 : MissingCitation φ) :
    ¬ ValidDerivation φ := by
  exact debt_nonempty_of_tag h1

/-- PF-aceee (Algebra item 375; ParrFolioAlgebra.lean:1177): `¬ PaperGrounded [φ]`. -/
theorem model_PFAlg_aceee (φ : PF)
    (h1 : MisquotedClaim φ) :
    ¬ PaperGrounded φ := by
  exact debt_nonempty_of_tag h1

/-- PF-adaaa (Algebra item 376; ParrFolioAlgebra.lean:1179): `Debt f ≠ EmptyDebt`. -/
theorem model_PFAlg_adaaa (f : PF)
    (h1 : UnanchoredLedger f) :
    debtOf f ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-adaab (Algebra item 377; ParrFolioAlgebra.lean:1181): `¬ ValidDerivation [f]`. -/
theorem model_PFAlg_adaab (f : PF)
    (h1 : BlindLedger f) :
    ¬ ValidDerivation f := by
  exact debt_nonempty_of_tag h1

/-- PF-adaac (Algebra item 378; ParrFolioAlgebra.lean:1183): `UnpaidFabrication [f]`. -/
theorem model_PFAlg_adaac (f : PF)
    (h1 : FictiveLedger f) :
    UnpaidFabrication f := by
  exact debt_nonempty_of_tag h1

/-- PF-adaad (Algebra item 379; ParrFolioAlgebra.lean:1185): `¬ PaperGrounded [f]`. -/
theorem model_PFAlg_adaad (f : PF)
    (h1 : UnsealedLedger f) :
    ¬ PaperGrounded f := by
  exact debt_nonempty_of_tag h1

/-- PF-adaae (Algebra item 380; ParrFolioAlgebra.lean:1187): `¬ ClosedProof [f]`. -/
theorem model_PFAlg_adaae (f : PF)
    (h1 : VoidLedger f) :
    ¬ ClosedProof f := by
  exact debt_nonempty_of_tag h1

/-- PF-adaba (Algebra item 381; ParrFolioAlgebra.lean:1189): `Debt φ ≠ EmptyDebt`. -/
theorem model_PFAlg_adaba (φ : PF)
    (h1 : OutOfContextClaim φ) :
    debtOf φ ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-adabb (Algebra item 382; ParrFolioAlgebra.lean:1191): `¬ ClosedProof [φ]`. -/
theorem model_PFAlg_adabb (φ : PF)
    (h1 : DistortedQuote φ) :
    ¬ ClosedProof φ := by
  exact debt_nonempty_of_tag h1

/-- PF-adabc (Algebra item 383; ParrFolioAlgebra.lean:1193): `UnpaidFabrication [φ]`. -/
theorem model_PFAlg_adabc (φ : PF)
    (h1 : UnverifiedReference φ) :
    UnpaidFabrication φ := by
  exact debt_nonempty_of_tag h1

/-- PF-adabd (Algebra item 384; ParrFolioAlgebra.lean:1195): `¬ ValidDerivation [φ]`. -/
theorem model_PFAlg_adabd (φ : PF)
    (h1 : PhantomReference φ) :
    ¬ ValidDerivation φ := by
  exact debt_nonempty_of_tag h1

/-- PF-adabe (Algebra item 385; ParrFolioAlgebra.lean:1197): `¬ PaperGrounded [φ]`. -/
theorem model_PFAlg_adabe (φ : PF)
    (h1 : HollowReference φ) :
    ¬ PaperGrounded φ := by
  exact debt_nonempty_of_tag h1

/-- PF-adaca (Algebra item 386; ParrFolioAlgebra.lean:1199): `Debt f ≠ EmptyDebt`. -/
theorem model_PFAlg_adaca (f : PF)
    (h1 : ErroneousLedger f) :
    debtOf f ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-adacb (Algebra item 387; ParrFolioAlgebra.lean:1201): `¬ ValidDerivation [f]`. -/
theorem model_PFAlg_adacb (f : PF)
    (h1 : UnprovedLedger f) :
    ¬ ValidDerivation f := by
  exact debt_nonempty_of_tag h1

/-- PF-adacc (Algebra item 388; ParrFolioAlgebra.lean:1203): `UnpaidFabrication [f]`. -/
theorem model_PFAlg_adacc (f : PF)
    (h1 : DisputedLedger f) :
    UnpaidFabrication f := by
  exact debt_nonempty_of_tag h1

/-- PF-adacd (Algebra item 389; ParrFolioAlgebra.lean:1205): `¬ PaperGrounded [f]`. -/
theorem model_PFAlg_adacd (f : PF)
    (h1 : UncheckedTrail f) :
    ¬ PaperGrounded f := by
  exact debt_nonempty_of_tag h1

/-- PF-adace (Algebra item 390; ParrFolioAlgebra.lean:1207): `¬ ClosedProof [f]`. -/
theorem model_PFAlg_adace (f : PF)
    (h1 : UnclosedLedger f) :
    ¬ ClosedProof f := by
  exact debt_nonempty_of_tag h1

/-- PF-adada (Algebra item 391; ParrFolioAlgebra.lean:1209): `Debt φ ≠ EmptyDebt`. -/
theorem model_PFAlg_adada (φ : PF)
    (h1 : FictiveReference φ) :
    debtOf φ ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-adadb (Algebra item 392; ParrFolioAlgebra.lean:1211): `¬ ClosedProof [φ]`. -/
theorem model_PFAlg_adadb (φ : PF)
    (h1 : SpuriousReference φ) :
    ¬ ClosedProof φ := by
  exact debt_nonempty_of_tag h1

/-- PF-adadc (Algebra item 393; ParrFolioAlgebra.lean:1213): `UnpaidFabrication [φ]`. -/
theorem model_PFAlg_adadc (φ : PF)
    (h1 : DetachedReference φ) :
    UnpaidFabrication φ := by
  exact debt_nonempty_of_tag h1

/-- PF-adadd (Algebra item 394; ParrFolioAlgebra.lean:1215): `¬ ValidDerivation [φ]`. -/
theorem model_PFAlg_adadd (φ : PF)
    (h1 : OrphanReference φ) :
    ¬ ValidDerivation φ := by
  exact debt_nonempty_of_tag h1

/-- PF-adade (Algebra item 395; ParrFolioAlgebra.lean:1217): `¬ PaperGrounded [φ]`. -/
theorem model_PFAlg_adade (φ : PF)
    (h1 : CircularReference φ) :
    ¬ PaperGrounded φ := by
  exact debt_nonempty_of_tag h1

/-- PF-adaea (Algebra item 396; ParrFolioAlgebra.lean:1219): `Debt f ≠ EmptyDebt`. -/
theorem model_PFAlg_adaea (f : PF)
    (h1 : UncheckedFolio f) :
    debtOf f ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-adaeb (Algebra item 397; ParrFolioAlgebra.lean:1221): `¬ ValidDerivation [f]`. -/
theorem model_PFAlg_adaeb (f : PF)
    (h1 : FabricatedFolio f) :
    ¬ ValidDerivation f := by
  exact debt_nonempty_of_tag h1

/-- PF-adaec (Algebra item 398; ParrFolioAlgebra.lean:1223): `UnpaidFabrication [f]`. -/
theorem model_PFAlg_adaec (f : PF)
    (h1 : SpeciousFolio f) :
    UnpaidFabrication f := by
  exact debt_nonempty_of_tag h1

/-- PF-adaed (Algebra item 399; ParrFolioAlgebra.lean:1225): `¬ PaperGrounded [f]`. -/
theorem model_PFAlg_adaed (f : PF)
    (h1 : FictiveFolio f) :
    ¬ PaperGrounded f := by
  exact debt_nonempty_of_tag h1

/-- PF-adaee (Algebra item 400; ParrFolioAlgebra.lean:1227): `¬ ClosedProof [f]`. -/
theorem model_PFAlg_adaee (f : PF)
    (h1 : PhantomFolio f) :
    ¬ ClosedProof f := by
  exact debt_nonempty_of_tag h1

/-- PF-adbaa (Algebra item 401; ParrFolioAlgebra.lean:1229): `CleanPaper [Δ]`. -/
theorem model_PFAlg_adbaa (Δ : PF)
    (h1 : ¬ HasFabrication Δ)
    (h2 : ¬ HasPalimpsestDebt Δ)
    (h3 : ¬ HasWeldClash Δ)
    (h4 : ¬ HasVacuousSeal Δ)
    (h5 : ¬ HasTwistDrift Δ)
    (h6 : ¬ HasFibreDebt Δ) :
    CleanPaper Δ := by
  exact debt_empty_of_no_tags Δ h1 h2 h3 h4 h5 h6

/-- PF-adbab (Algebra item 402; ParrFolioAlgebra.lean:1231): `Debt Δ ≠ EmptyDebt`. -/
theorem model_PFAlg_adbab (Δ : PF)
    (h1 : HasPalimpsestDebt Δ) :
    debtOf Δ ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-adbac (Algebra item 403; ParrFolioAlgebra.lean:1233): `¬ CleanPaper [Δ]`. -/
theorem model_PFAlg_adbac (Δ : PF)
    (h1 : HasWeldClash Δ) :
    ¬ CleanPaper Δ := by
  exact debt_nonempty_of_tag h1

/-- PF-adbad (Algebra item 404; ParrFolioAlgebra.lean:1235): `UnpaidFabrication [Δ]`. -/
theorem model_PFAlg_adbad (Δ : PF)
    (h1 : HasVacuousSeal Δ) :
    UnpaidFabrication Δ := by
  exact debt_nonempty_of_tag h1

/-- PF-adbae (Algebra item 405; ParrFolioAlgebra.lean:1237): `¬ ValidDerivation [Δ]`. -/
theorem model_PFAlg_adbae (Δ : PF)
    (h1 : HasTwistDrift Δ) :
    ¬ ValidDerivation Δ := by
  exact debt_nonempty_of_tag h1

/-- PF-adbba (Algebra item 406; ParrFolioAlgebra.lean:1239): `¬ PaperGrounded [Δ]`. -/
theorem model_PFAlg_adbba (Δ : PF)
    (h1 : HasFibreDebt Δ) :
    ¬ PaperGrounded Δ := by
  exact debt_nonempty_of_tag h1

/-- PF-adbbb (Algebra item 407; ParrFolioAlgebra.lean:1241): `¬ ClosedProof [Δ]`. -/
theorem model_PFAlg_adbbb (Δ : PF)
    (h1 : HasFabrication Δ) :
    ¬ ClosedProof Δ := by
  rcases h1 with htag | htag
  · exact debt_nonempty_of_tag htag
  · exact debt_nonempty_of_tag htag

/-- PF-adbbc (Algebra item 408; ParrFolioAlgebra.lean:1243): `Debt Δ = EmptyDebt`. -/
theorem model_PFAlg_adbbc (Δ : PF)
    (h1 : CleanPaper Δ) :
    debtOf Δ = EmptyDebt := by
  exact h1

/-- PF-adbbd (Algebra item 409; ParrFolioAlgebra.lean:1245): `¬ HasFabrication [Δ]`. -/
theorem model_PFAlg_adbbd (Δ : PF)
    (h1 : CleanPaper Δ) :
    ¬ HasFabrication Δ := by
  intro hH
  rcases hH with htag | htag
  · exact debt_nonempty_of_tag htag h1
  · exact debt_nonempty_of_tag htag h1

/-- PF-adbbe (Algebra item 410; ParrFolioAlgebra.lean:1247): `PaperGrounded [Δ]`. -/
theorem model_PFAlg_adbbe (Δ : PF)
    (h1 : CleanPaper Δ) :
    PaperGrounded Δ := by
  exact h1

/-- PF-adbca (Algebra item 411; ParrFolioAlgebra.lean:1249): `ClosedProof [Δ]`. -/
theorem model_PFAlg_adbca (Δ : PF)
    (h1 : CleanPaper Δ) :
    ClosedProof Δ := by
  exact h1

/-- PF-adbcb (Algebra item 412; ParrFolioAlgebra.lean:1251): `ValidDerivation [Δ]`. -/
theorem model_PFAlg_adbcb (Δ : PF)
    (h1 : CleanPaper Δ) :
    ValidDerivation Δ := by
  exact h1

/-- PF-adbcc (Algebra item 413; ParrFolioAlgebra.lean:1253): `Debt (quillWeld a b) ≠ EmptyDebt`. -/
theorem model_PFAlg_adbcc (a b : PF)
    (_h1 : QuillWeld a b)
    (h2 : HasFabrication a) :
    debtOf (quillWeld a b) ≠ EmptyDebt := by
  rcases h2 with htag | htag
  · exact debt_nonempty_of_tag (hasTagKind_quillWeld_of_left htag)
  · exact debt_nonempty_of_tag (hasTagKind_quillWeld_of_left htag)

/-- PF-adbcd (Algebra item 414; ParrFolioAlgebra.lean:1255): `Debt (fibreJoin a b) ≠ EmptyDebt`. -/
theorem model_PFAlg_adbcd (a b : PF)
    (h1 : FibreJoin a b)
    (_h2 : HasPalimpsestDebt a) :
    debtOf (fibreJoin a b) ≠ EmptyDebt := by
  exact debt_nonempty_of_tag (hasTagKind_fibreJoin_of_left h1.1)

/-- PF-adbce (Algebra item 415; ParrFolioAlgebra.lean:1257): `Debt (sealStep σ φ) ≠ EmptyDebt`. -/
theorem model_PFAlg_adbce (σ : String) (vacuous : Bool) (φ : PF)
    (h1 : SealStep σ φ)
    (_h2 : HasWeldClash φ) :
    debtOf (sealStep σ vacuous φ) ≠ EmptyDebt := by
  exact debt_nonempty_of_tag (hasTagKind_sealStep_of_left h1)

/-- PF-adbda (Algebra item 416; ParrFolioAlgebra.lean:1259): `Debt f ≠ EmptyDebt`. -/
theorem model_PFAlg_adbda (f g : PF)
    (h1 : PalimpsestErasure f g)
    (_h2 : HasVacuousSeal f) :
    debtOf f ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1.1

/-- PF-adbdb (Algebra item 417; ParrFolioAlgebra.lean:1261): `Debt x ≠ EmptyDebt`. -/
theorem model_PFAlg_adbdb (x : PF)
    (h1 : ParchmentTwist x)
    (_h2 : HasTwistDrift x) :
    debtOf x ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-adbdc (Algebra item 418; ParrFolioAlgebra.lean:1263): `¬ Fabricated [f, φ]`. -/
theorem model_PFAlg_adbdc (f : PF) (φ : StepProposal)
    (_h1 : QuillStep f φ)
    (h2 : CleanPaper (quillStep f φ)) :
    ¬ Fabricated f φ := by
  intro hFab
  exact model_PF_aaaaa f φ hFab h2

/-- PF-adbdd (Algebra item 419; ParrFolioAlgebra.lean:1265): `PaperGrounded [f, φ]`. -/
theorem model_PFAlg_adbdd (f : PF) (φ : StepProposal)
    (_h1 : QuillStep f φ)
    (h2 : CleanPaper (quillStep f φ)) :
    PaperGrounded (quillStep f φ) := by
  exact h2

/-- PF-adbde (Algebra item 420; ParrFolioAlgebra.lean:1267): `HasAntecedentFolio [f, φ]`. -/
theorem model_PFAlg_adbde (f : PF) (φ : StepProposal)
    (_h1 : QuillStep f φ)
    (h2 : CleanPaper (quillStep f φ)) :
    HasAntecedentFolio f φ := by
  cases hφ : φ.hasAntecedent with
  | false =>
    exfalso
    have hNoAnt : ¬ HasAntecedentFolio f φ := by simp [HasAntecedentFolio, hφ]
    have htag := missingAntecedent_tag_of_step f φ hNoAnt
    exact debt_nonempty_of_tag htag h2
  | true => exact hφ

/-- PF-adbea (Algebra item 421; ParrFolioAlgebra.lean:1269): `¬ GhostTrace [f, g, φ]`. -/
theorem model_PFAlg_adbea (f g : PF) (φ : StepProposal)
    (_h1 : PalimpsestErasure f g)
    (h2 : CleanPaper f) :
    ¬ GhostTrace f g φ := by
  intro hQ
  exact debt_nonempty_of_tag hQ.1 h2

/-- PF-adbeb (Algebra item 422; ParrFolioAlgebra.lean:1271): `¬ Clash [c, d]`. -/
theorem model_PFAlg_adbeb (c d : PF)
    (_h1 : QuillWeld c d)
    (h2 : CleanPaper (quillWeld c d)) :
    ¬ Clash c d := by
  intro hQ
  exact debt_nonempty_of_tag hQ h2

/-- PF-adbec (Algebra item 423; ParrFolioAlgebra.lean:1273): `¬ VacuousSeal [σ]`. -/
theorem model_PFAlg_adbec (σ : String) (vacuous : Bool) (φ : PF)
    (_h1 : SealStep σ φ)
    (h2 : CleanPaper (sealStep σ vacuous φ)) :
    ¬ VacuousSeal σ vacuous := by
  intro hV
  have hv : vacuous = true := hV
  rw [hv] at h2
  simp [CleanPaper, debtOf, sealStep, EmptyDebt] at h2

/-- PF-adbed (Algebra item 424; ParrFolioAlgebra.lean:1275): `¬ InvertedAttribution [x]`. -/
theorem model_PFAlg_adbed (x : PF)
    (_h1 : ParchmentTwist x)
    (h2 : CleanPaper x) :
    ¬ InvertedAttribution x := by
  intro hQ
  exact debt_nonempty_of_tag hQ h2

/-- PF-adbee (Algebra item 425; ParrFolioAlgebra.lean:1277): `CleanPaper [a]`. -/
theorem model_PFAlg_adbee (a b : PF)
    (_h1 : MarginaliaFibre a b)
    (h2 : CleanPaper (fibreJoin a b)) :
    CleanPaper a := by
  have happ : a.debt ++ b.debt = [] := by simpa [CleanPaper, debtOf, fibreJoin, EmptyDebt] using h2
  exact (List.append_eq_nil_iff.mp happ).1

/-- PF-adcaa (Algebra item 426; ParrFolioAlgebra.lean:1279): `CleanPaper [b]`. -/
theorem model_PFAlg_adcaa (a b : PF)
    (_h1 : MarginaliaFibre a b)
    (h2 : CleanPaper (fibreJoin a b)) :
    CleanPaper b := by
  have happ : a.debt ++ b.debt = [] := by simpa [CleanPaper, debtOf, fibreJoin, EmptyDebt] using h2
  exact (List.append_eq_nil_iff.mp happ).2

/-- PF-adcab (Algebra item 427; ParrFolioAlgebra.lean:1281): `¬ UnanchoredGloss [a, b]`. -/
theorem model_PFAlg_adcab (a b : PF)
    (_h1 : MarginaliaFibre a b)
    (h2 : CleanPaper (fibreJoin a b)) :
    ¬ UnanchoredGloss a b := by
  intro hQ
  exact debt_nonempty_of_tag (hasTagKind_fibreJoin_of_left hQ.1) h2

/-- PF-adcac (Algebra item 428; ParrFolioAlgebra.lean:1283): `¬ CleanPaper [φ]`. -/
theorem model_PFAlg_adcac (φ : PF)
    (h1 : UnbackedReference φ) :
    ¬ CleanPaper φ := by
  exact debt_nonempty_of_tag h1

/-- PF-adcad (Algebra item 429; ParrFolioAlgebra.lean:1285): `Debt Δ ≠ EmptyDebt`. -/
theorem model_PFAlg_adcad (Δ : PF)
    (h1 : HasFibreDebt Δ) :
    debtOf Δ ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-adcae (Algebra item 430; ParrFolioAlgebra.lean:1287): `¬ CleanPaper [Δ]`. -/
theorem model_PFAlg_adcae (Δ : PF)
    (h1 : HasFabrication Δ) :
    ¬ CleanPaper Δ := by
  rcases h1 with htag | htag
  · exact debt_nonempty_of_tag htag
  · exact debt_nonempty_of_tag htag

/-- PF-adcba (Algebra item 431; ParrFolioAlgebra.lean:1289): `UnpaidFabrication [Δ]`. -/
theorem model_PFAlg_adcba (Δ : PF)
    (h1 : HasPalimpsestDebt Δ) :
    UnpaidFabrication Δ := by
  exact debt_nonempty_of_tag h1

/-- PF-adcbb (Algebra item 432; ParrFolioAlgebra.lean:1291): `¬ ValidDerivation [Δ]`. -/
theorem model_PFAlg_adcbb (Δ : PF)
    (h1 : HasWeldClash Δ) :
    ¬ ValidDerivation Δ := by
  exact debt_nonempty_of_tag h1

/-- PF-adcbc (Algebra item 433; ParrFolioAlgebra.lean:1293): `¬ PaperGrounded [Δ]`. -/
theorem model_PFAlg_adcbc (Δ : PF)
    (h1 : HasVacuousSeal Δ) :
    ¬ PaperGrounded Δ := by
  exact debt_nonempty_of_tag h1

/-- PF-adcbd (Algebra item 434; ParrFolioAlgebra.lean:1295): `¬ ClosedProof [Δ]`. -/
theorem model_PFAlg_adcbd (Δ : PF)
    (h1 : HasTwistDrift Δ) :
    ¬ ClosedProof Δ := by
  exact debt_nonempty_of_tag h1

/-- PF-adcbe (Algebra item 435; ParrFolioAlgebra.lean:1297): `Debt Δ = EmptyDebt`. -/
theorem model_PFAlg_adcbe (Δ : PF)
    (h1 : CleanPaper Δ) :
    debtOf Δ = EmptyDebt := by
  exact h1

/-- PF-adcca (Algebra item 436; ParrFolioAlgebra.lean:1299): `¬ HasFabrication [Δ]`. -/
theorem model_PFAlg_adcca (Δ : PF)
    (h1 : CleanPaper Δ) :
    ¬ HasFabrication Δ := by
  intro hH
  rcases hH with htag | htag
  · exact debt_nonempty_of_tag htag h1
  · exact debt_nonempty_of_tag htag h1

/-- PF-adccb (Algebra item 437; ParrFolioAlgebra.lean:1301): `PaperGrounded [Δ]`. -/
theorem model_PFAlg_adccb (Δ : PF)
    (h1 : CleanPaper Δ) :
    PaperGrounded Δ := by
  exact h1

/-- PF-adccc (Algebra item 438; ParrFolioAlgebra.lean:1303): `ClosedProof [Δ]`. -/
theorem model_PFAlg_adccc (Δ : PF)
    (h1 : CleanPaper Δ) :
    ClosedProof Δ := by
  exact h1

/-- PF-adccd (Algebra item 439; ParrFolioAlgebra.lean:1305): `ValidDerivation [Δ]`. -/
theorem model_PFAlg_adccd (Δ : PF)
    (h1 : CleanPaper Δ) :
    ValidDerivation Δ := by
  exact h1

/-- PF-adcce (Algebra item 440; ParrFolioAlgebra.lean:1307): `Debt (quillWeld a b) ≠ EmptyDebt`. -/
theorem model_PFAlg_adcce (a b : PF)
    (_h1 : QuillWeld a b)
    (h2 : HasTwistDrift a) :
    debtOf (quillWeld a b) ≠ EmptyDebt := by
  exact debt_nonempty_of_tag (hasTagKind_quillWeld_of_left h2)

/-- PF-adcda (Algebra item 441; ParrFolioAlgebra.lean:1309): `Debt (fibreJoin a b) ≠ EmptyDebt`. -/
theorem model_PFAlg_adcda (a b : PF)
    (h1 : FibreJoin a b)
    (_h2 : HasFibreDebt a) :
    debtOf (fibreJoin a b) ≠ EmptyDebt := by
  exact debt_nonempty_of_tag (hasTagKind_fibreJoin_of_left h1.1)

/-- PF-adcdb (Algebra item 442; ParrFolioAlgebra.lean:1311): `Debt (sealStep σ φ) ≠ EmptyDebt`. -/
theorem model_PFAlg_adcdb (σ : String) (vacuous : Bool) (φ : PF)
    (h1 : SealStep σ φ)
    (_h2 : HasFabrication φ) :
    debtOf (sealStep σ vacuous φ) ≠ EmptyDebt := by
  exact debt_nonempty_of_tag (hasTagKind_sealStep_of_left h1)

/-- PF-adcdc (Algebra item 443; ParrFolioAlgebra.lean:1313): `Debt f ≠ EmptyDebt`. -/
theorem model_PFAlg_adcdc (f g : PF)
    (h1 : PalimpsestErasure f g)
    (_h2 : HasPalimpsestDebt f) :
    debtOf f ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1.1

/-- PF-adcdd (Algebra item 444; ParrFolioAlgebra.lean:1315): `Debt x ≠ EmptyDebt`. -/
theorem model_PFAlg_adcdd (x : PF)
    (h1 : ParchmentTwist x)
    (_h2 : HasWeldClash x) :
    debtOf x ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-adcde (Algebra item 445; ParrFolioAlgebra.lean:1317): `¬ Fabricated [f, φ]`. -/
theorem model_PFAlg_adcde (f : PF) (φ : StepProposal)
    (_h1 : QuillStep f φ)
    (h2 : CleanPaper (quillStep f φ)) :
    ¬ Fabricated f φ := by
  intro hFab
  exact model_PF_aaaaa f φ hFab h2

/-- PF-adcea (Algebra item 446; ParrFolioAlgebra.lean:1319): `PaperGrounded [f, φ]`. -/
theorem model_PFAlg_adcea (f : PF) (φ : StepProposal)
    (_h1 : QuillStep f φ)
    (h2 : CleanPaper (quillStep f φ)) :
    PaperGrounded (quillStep f φ) := by
  exact h2

/-- PF-adceb (Algebra item 447; ParrFolioAlgebra.lean:1321): `HasAntecedentFolio [f, φ]`. -/
theorem model_PFAlg_adceb (f : PF) (φ : StepProposal)
    (_h1 : QuillStep f φ)
    (h2 : CleanPaper (quillStep f φ)) :
    HasAntecedentFolio f φ := by
  cases hφ : φ.hasAntecedent with
  | false =>
    exfalso
    have hNoAnt : ¬ HasAntecedentFolio f φ := by simp [HasAntecedentFolio, hφ]
    have htag := missingAntecedent_tag_of_step f φ hNoAnt
    exact debt_nonempty_of_tag htag h2
  | true => exact hφ

/-- PF-adcec (Algebra item 448; ParrFolioAlgebra.lean:1323): `¬ GhostTrace [f, g, φ]`. -/
theorem model_PFAlg_adcec (f g : PF) (φ : StepProposal)
    (_h1 : PalimpsestErasure f g)
    (h2 : CleanPaper f) :
    ¬ GhostTrace f g φ := by
  intro hQ
  exact debt_nonempty_of_tag hQ.1 h2

/-- PF-adced (Algebra item 449; ParrFolioAlgebra.lean:1325): `¬ Clash [c, d]`. -/
theorem model_PFAlg_adced (c d : PF)
    (_h1 : QuillWeld c d)
    (h2 : CleanPaper (quillWeld c d)) :
    ¬ Clash c d := by
  intro hQ
  exact debt_nonempty_of_tag hQ h2

/-- PF-adcee (Algebra item 450; ParrFolioAlgebra.lean:1327): `¬ VacuousSeal [σ]`. -/
theorem model_PFAlg_adcee (σ : String) (vacuous : Bool) (φ : PF)
    (_h1 : SealStep σ φ)
    (h2 : CleanPaper (sealStep σ vacuous φ)) :
    ¬ VacuousSeal σ vacuous := by
  intro hV
  have hv : vacuous = true := hV
  rw [hv] at h2
  simp [CleanPaper, debtOf, sealStep, EmptyDebt] at h2

/-- PF-addaa (Algebra item 451; ParrFolioAlgebra.lean:1329): `¬ InvertedAttribution [x]`. -/
theorem model_PFAlg_addaa (x : PF)
    (_h1 : ParchmentTwist x)
    (h2 : CleanPaper x) :
    ¬ InvertedAttribution x := by
  intro hQ
  exact debt_nonempty_of_tag hQ h2

/-- PF-addab (Algebra item 452; ParrFolioAlgebra.lean:1331): `CleanPaper [a]`. -/
theorem model_PFAlg_addab (a b : PF)
    (_h1 : MarginaliaFibre a b)
    (h2 : CleanPaper (fibreJoin a b)) :
    CleanPaper a := by
  have happ : a.debt ++ b.debt = [] := by simpa [CleanPaper, debtOf, fibreJoin, EmptyDebt] using h2
  exact (List.append_eq_nil_iff.mp happ).1

/-- PF-addac (Algebra item 453; ParrFolioAlgebra.lean:1333): `CleanPaper [b]`. -/
theorem model_PFAlg_addac (a b : PF)
    (_h1 : MarginaliaFibre a b)
    (h2 : CleanPaper (fibreJoin a b)) :
    CleanPaper b := by
  have happ : a.debt ++ b.debt = [] := by simpa [CleanPaper, debtOf, fibreJoin, EmptyDebt] using h2
  exact (List.append_eq_nil_iff.mp happ).2

/-- PF-addad (Algebra item 454; ParrFolioAlgebra.lean:1335): `¬ UnanchoredGloss [a, b]`. -/
theorem model_PFAlg_addad (a b : PF)
    (_h1 : MarginaliaFibre a b)
    (h2 : CleanPaper (fibreJoin a b)) :
    ¬ UnanchoredGloss a b := by
  intro hQ
  exact debt_nonempty_of_tag (hasTagKind_fibreJoin_of_left hQ.1) h2

/-- PF-addae (Algebra item 455; ParrFolioAlgebra.lean:1337): `¬ CleanPaper [φ]`. -/
theorem model_PFAlg_addae (φ : PF)
    (h1 : UngroundedReference φ) :
    ¬ CleanPaper φ := by
  exact debt_nonempty_of_tag h1

/-- PF-addba (Algebra item 456; ParrFolioAlgebra.lean:1339): `Debt Δ ≠ EmptyDebt`. -/
theorem model_PFAlg_addba (Δ : PF)
    (h1 : HasVacuousSeal Δ) :
    debtOf Δ ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-addbb (Algebra item 457; ParrFolioAlgebra.lean:1341): `¬ CleanPaper [Δ]`. -/
theorem model_PFAlg_addbb (Δ : PF)
    (h1 : HasTwistDrift Δ) :
    ¬ CleanPaper Δ := by
  exact debt_nonempty_of_tag h1

/-- PF-addbc (Algebra item 458; ParrFolioAlgebra.lean:1343): `UnpaidFabrication [Δ]`. -/
theorem model_PFAlg_addbc (Δ : PF)
    (h1 : HasFibreDebt Δ) :
    UnpaidFabrication Δ := by
  exact debt_nonempty_of_tag h1

/-- PF-addbd (Algebra item 459; ParrFolioAlgebra.lean:1345): `¬ ValidDerivation [Δ]`. -/
theorem model_PFAlg_addbd (Δ : PF)
    (h1 : HasFabrication Δ) :
    ¬ ValidDerivation Δ := by
  rcases h1 with htag | htag
  · exact debt_nonempty_of_tag htag
  · exact debt_nonempty_of_tag htag

/-- PF-addbe (Algebra item 460; ParrFolioAlgebra.lean:1347): `¬ PaperGrounded [Δ]`. -/
theorem model_PFAlg_addbe (Δ : PF)
    (h1 : HasPalimpsestDebt Δ) :
    ¬ PaperGrounded Δ := by
  exact debt_nonempty_of_tag h1

/-- PF-addca (Algebra item 461; ParrFolioAlgebra.lean:1349): `¬ ClosedProof [Δ]`. -/
theorem model_PFAlg_addca (Δ : PF)
    (h1 : HasWeldClash Δ) :
    ¬ ClosedProof Δ := by
  exact debt_nonempty_of_tag h1

/-- PF-addcb (Algebra item 462; ParrFolioAlgebra.lean:1351): `Debt Δ = EmptyDebt`. -/
theorem model_PFAlg_addcb (Δ : PF)
    (h1 : CleanPaper Δ) :
    debtOf Δ = EmptyDebt := by
  exact h1

/-- PF-addcc (Algebra item 463; ParrFolioAlgebra.lean:1353): `¬ HasFabrication [Δ]`. -/
theorem model_PFAlg_addcc (Δ : PF)
    (h1 : CleanPaper Δ) :
    ¬ HasFabrication Δ := by
  intro hH
  rcases hH with htag | htag
  · exact debt_nonempty_of_tag htag h1
  · exact debt_nonempty_of_tag htag h1

/-- PF-addcd (Algebra item 464; ParrFolioAlgebra.lean:1355): `PaperGrounded [Δ]`. -/
theorem model_PFAlg_addcd (Δ : PF)
    (h1 : CleanPaper Δ) :
    PaperGrounded Δ := by
  exact h1

/-- PF-addce (Algebra item 465; ParrFolioAlgebra.lean:1357): `ClosedProof [Δ]`. -/
theorem model_PFAlg_addce (Δ : PF)
    (h1 : CleanPaper Δ) :
    ClosedProof Δ := by
  exact h1

/-- PF-addda (Algebra item 466; ParrFolioAlgebra.lean:1359): `ValidDerivation [Δ]`. -/
theorem model_PFAlg_addda (Δ : PF)
    (h1 : CleanPaper Δ) :
    ValidDerivation Δ := by
  exact h1

/-- PF-adddb (Algebra item 467; ParrFolioAlgebra.lean:1361): `Debt (quillWeld a b) ≠ EmptyDebt`. -/
theorem model_PFAlg_adddb (a b : PF)
    (_h1 : QuillWeld a b)
    (h2 : HasWeldClash a) :
    debtOf (quillWeld a b) ≠ EmptyDebt := by
  exact debt_nonempty_of_tag (hasTagKind_quillWeld_of_left h2)

/-- PF-adddc (Algebra item 468; ParrFolioAlgebra.lean:1363): `Debt (fibreJoin a b) ≠ EmptyDebt`. -/
theorem model_PFAlg_adddc (a b : PF)
    (h1 : FibreJoin a b)
    (_h2 : HasVacuousSeal a) :
    debtOf (fibreJoin a b) ≠ EmptyDebt := by
  exact debt_nonempty_of_tag (hasTagKind_fibreJoin_of_left h1.1)

/-- PF-adddd (Algebra item 469; ParrFolioAlgebra.lean:1365): `Debt (sealStep σ φ) ≠ EmptyDebt`. -/
theorem model_PFAlg_adddd (σ : String) (vacuous : Bool) (φ : PF)
    (h1 : SealStep σ φ)
    (_h2 : HasTwistDrift φ) :
    debtOf (sealStep σ vacuous φ) ≠ EmptyDebt := by
  exact debt_nonempty_of_tag (hasTagKind_sealStep_of_left h1)

/-- PF-addde (Algebra item 470; ParrFolioAlgebra.lean:1367): `Debt f ≠ EmptyDebt`. -/
theorem model_PFAlg_addde (f g : PF)
    (h1 : PalimpsestErasure f g)
    (_h2 : HasFibreDebt f) :
    debtOf f ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1.1

/-- PF-addea (Algebra item 471; ParrFolioAlgebra.lean:1369): `Debt x ≠ EmptyDebt`. -/
theorem model_PFAlg_addea (x : PF)
    (h1 : ParchmentTwist x)
    (_h2 : HasFabrication x) :
    debtOf x ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-addeb (Algebra item 472; ParrFolioAlgebra.lean:1371): `¬ Fabricated [f, φ]`. -/
theorem model_PFAlg_addeb (f : PF) (φ : StepProposal)
    (_h1 : QuillStep f φ)
    (h2 : CleanPaper (quillStep f φ)) :
    ¬ Fabricated f φ := by
  intro hFab
  exact model_PF_aaaaa f φ hFab h2

/-- PF-addec (Algebra item 473; ParrFolioAlgebra.lean:1373): `PaperGrounded [f, φ]`. -/
theorem model_PFAlg_addec (f : PF) (φ : StepProposal)
    (_h1 : QuillStep f φ)
    (h2 : CleanPaper (quillStep f φ)) :
    PaperGrounded (quillStep f φ) := by
  exact h2

/-- PF-added (Algebra item 474; ParrFolioAlgebra.lean:1375): `HasAntecedentFolio [f, φ]`. -/
theorem model_PFAlg_added (f : PF) (φ : StepProposal)
    (_h1 : QuillStep f φ)
    (h2 : CleanPaper (quillStep f φ)) :
    HasAntecedentFolio f φ := by
  cases hφ : φ.hasAntecedent with
  | false =>
    exfalso
    have hNoAnt : ¬ HasAntecedentFolio f φ := by simp [HasAntecedentFolio, hφ]
    have htag := missingAntecedent_tag_of_step f φ hNoAnt
    exact debt_nonempty_of_tag htag h2
  | true => exact hφ

/-- PF-addee (Algebra item 475; ParrFolioAlgebra.lean:1377): `¬ GhostTrace [f, g, φ]`. -/
theorem model_PFAlg_addee (f g : PF) (φ : StepProposal)
    (_h1 : PalimpsestErasure f g)
    (h2 : CleanPaper f) :
    ¬ GhostTrace f g φ := by
  intro hQ
  exact debt_nonempty_of_tag hQ.1 h2

/-- PF-adeaa (Algebra item 476; ParrFolioAlgebra.lean:1379): `¬ Clash [c, d]`. -/
theorem model_PFAlg_adeaa (c d : PF)
    (_h1 : QuillWeld c d)
    (h2 : CleanPaper (quillWeld c d)) :
    ¬ Clash c d := by
  intro hQ
  exact debt_nonempty_of_tag hQ h2

/-- PF-adeab (Algebra item 477; ParrFolioAlgebra.lean:1381): `¬ VacuousSeal [σ]`. -/
theorem model_PFAlg_adeab (σ : String) (vacuous : Bool) (φ : PF)
    (_h1 : SealStep σ φ)
    (h2 : CleanPaper (sealStep σ vacuous φ)) :
    ¬ VacuousSeal σ vacuous := by
  intro hV
  have hv : vacuous = true := hV
  rw [hv] at h2
  simp [CleanPaper, debtOf, sealStep, EmptyDebt] at h2

/-- PF-adeac (Algebra item 478; ParrFolioAlgebra.lean:1383): `¬ InvertedAttribution [x]`. -/
theorem model_PFAlg_adeac (x : PF)
    (_h1 : ParchmentTwist x)
    (h2 : CleanPaper x) :
    ¬ InvertedAttribution x := by
  intro hQ
  exact debt_nonempty_of_tag hQ h2

/-- PF-adead (Algebra item 479; ParrFolioAlgebra.lean:1385): `CleanPaper [a]`. -/
theorem model_PFAlg_adead (a b : PF)
    (_h1 : MarginaliaFibre a b)
    (h2 : CleanPaper (fibreJoin a b)) :
    CleanPaper a := by
  have happ : a.debt ++ b.debt = [] := by simpa [CleanPaper, debtOf, fibreJoin, EmptyDebt] using h2
  exact (List.append_eq_nil_iff.mp happ).1

/-- PF-adeae (Algebra item 480; ParrFolioAlgebra.lean:1387): `CleanPaper [b]`. -/
theorem model_PFAlg_adeae (a b : PF)
    (_h1 : MarginaliaFibre a b)
    (h2 : CleanPaper (fibreJoin a b)) :
    CleanPaper b := by
  have happ : a.debt ++ b.debt = [] := by simpa [CleanPaper, debtOf, fibreJoin, EmptyDebt] using h2
  exact (List.append_eq_nil_iff.mp happ).2

/-- PF-adeba (Algebra item 481; ParrFolioAlgebra.lean:1389): `¬ UnanchoredGloss [a, b]`. -/
theorem model_PFAlg_adeba (a b : PF)
    (_h1 : MarginaliaFibre a b)
    (h2 : CleanPaper (fibreJoin a b)) :
    ¬ UnanchoredGloss a b := by
  intro hQ
  exact debt_nonempty_of_tag (hasTagKind_fibreJoin_of_left hQ.1) h2

/-- PF-adebb (Algebra item 482; ParrFolioAlgebra.lean:1391): `¬ CleanPaper [φ]`. -/
theorem model_PFAlg_adebb (φ : PF)
    (h1 : StaleReference φ) :
    ¬ CleanPaper φ := by
  exact debt_nonempty_of_tag h1

/-- PF-adebc (Algebra item 483; ParrFolioAlgebra.lean:1393): `Debt Δ ≠ EmptyDebt`. -/
theorem model_PFAlg_adebc (Δ : PF)
    (h1 : HasPalimpsestDebt Δ) :
    debtOf Δ ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-adebd (Algebra item 484; ParrFolioAlgebra.lean:1395): `¬ CleanPaper [Δ]`. -/
theorem model_PFAlg_adebd (Δ : PF)
    (h1 : HasWeldClash Δ) :
    ¬ CleanPaper Δ := by
  exact debt_nonempty_of_tag h1

/-- PF-adebe (Algebra item 485; ParrFolioAlgebra.lean:1397): `UnpaidFabrication [Δ]`. -/
theorem model_PFAlg_adebe (Δ : PF)
    (h1 : HasVacuousSeal Δ) :
    UnpaidFabrication Δ := by
  exact debt_nonempty_of_tag h1

/-- PF-adeca (Algebra item 486; ParrFolioAlgebra.lean:1399): `¬ ValidDerivation [Δ]`. -/
theorem model_PFAlg_adeca (Δ : PF)
    (h1 : HasTwistDrift Δ) :
    ¬ ValidDerivation Δ := by
  exact debt_nonempty_of_tag h1

/-- PF-adecb (Algebra item 487; ParrFolioAlgebra.lean:1401): `¬ PaperGrounded [Δ]`. -/
theorem model_PFAlg_adecb (Δ : PF)
    (h1 : HasFibreDebt Δ) :
    ¬ PaperGrounded Δ := by
  exact debt_nonempty_of_tag h1

/-- PF-adecc (Algebra item 488; ParrFolioAlgebra.lean:1403): `¬ ClosedProof [Δ]`. -/
theorem model_PFAlg_adecc (Δ : PF)
    (h1 : HasFabrication Δ) :
    ¬ ClosedProof Δ := by
  rcases h1 with htag | htag
  · exact debt_nonempty_of_tag htag
  · exact debt_nonempty_of_tag htag

/-- PF-adecd (Algebra item 489; ParrFolioAlgebra.lean:1405): `Debt Δ = EmptyDebt`. -/
theorem model_PFAlg_adecd (Δ : PF)
    (h1 : CleanPaper Δ) :
    debtOf Δ = EmptyDebt := by
  exact h1

/-- PF-adece (Algebra item 490; ParrFolioAlgebra.lean:1407): `¬ HasFabrication [Δ]`. -/
theorem model_PFAlg_adece (Δ : PF)
    (h1 : CleanPaper Δ) :
    ¬ HasFabrication Δ := by
  intro hH
  rcases hH with htag | htag
  · exact debt_nonempty_of_tag htag h1
  · exact debt_nonempty_of_tag htag h1

/-- PF-adeda (Algebra item 491; ParrFolioAlgebra.lean:1409): `PaperGrounded [Δ]`. -/
theorem model_PFAlg_adeda (Δ : PF)
    (h1 : CleanPaper Δ) :
    PaperGrounded Δ := by
  exact h1

/-- PF-adedb (Algebra item 492; ParrFolioAlgebra.lean:1411): `ClosedProof [Δ]`. -/
theorem model_PFAlg_adedb (Δ : PF)
    (h1 : CleanPaper Δ) :
    ClosedProof Δ := by
  exact h1

/-- PF-adedc (Algebra item 493; ParrFolioAlgebra.lean:1413): `ValidDerivation [Δ]`. -/
theorem model_PFAlg_adedc (Δ : PF)
    (h1 : CleanPaper Δ) :
    ValidDerivation Δ := by
  exact h1

/-- PF-adedd (Algebra item 494; ParrFolioAlgebra.lean:1415): `Debt (quillWeld a b) ≠ EmptyDebt`. -/
theorem model_PFAlg_adedd (a b : PF)
    (_h1 : QuillWeld a b)
    (h2 : HasFabrication a) :
    debtOf (quillWeld a b) ≠ EmptyDebt := by
  rcases h2 with htag | htag
  · exact debt_nonempty_of_tag (hasTagKind_quillWeld_of_left htag)
  · exact debt_nonempty_of_tag (hasTagKind_quillWeld_of_left htag)

/-- PF-adede (Algebra item 495; ParrFolioAlgebra.lean:1417): `Debt (fibreJoin a b) ≠ EmptyDebt`. -/
theorem model_PFAlg_adede (a b : PF)
    (h1 : FibreJoin a b)
    (_h2 : HasPalimpsestDebt a) :
    debtOf (fibreJoin a b) ≠ EmptyDebt := by
  exact debt_nonempty_of_tag (hasTagKind_fibreJoin_of_left h1.1)

/-- PF-adeea (Algebra item 496; ParrFolioAlgebra.lean:1419): `Debt (sealStep σ φ) ≠ EmptyDebt`. -/
theorem model_PFAlg_adeea (σ : String) (vacuous : Bool) (φ : PF)
    (h1 : SealStep σ φ)
    (_h2 : HasWeldClash φ) :
    debtOf (sealStep σ vacuous φ) ≠ EmptyDebt := by
  exact debt_nonempty_of_tag (hasTagKind_sealStep_of_left h1)

/-- PF-adeeb (Algebra item 497; ParrFolioAlgebra.lean:1421): `Debt f ≠ EmptyDebt`. -/
theorem model_PFAlg_adeeb (f g : PF)
    (h1 : PalimpsestErasure f g)
    (_h2 : HasVacuousSeal f) :
    debtOf f ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1.1

/-- PF-adeec (Algebra item 498; ParrFolioAlgebra.lean:1423): `Debt x ≠ EmptyDebt`. -/
theorem model_PFAlg_adeec (x : PF)
    (h1 : ParchmentTwist x)
    (_h2 : HasTwistDrift x) :
    debtOf x ≠ EmptyDebt := by
  exact debt_nonempty_of_tag h1

/-- PF-adeed (Algebra item 499; ParrFolioAlgebra.lean:1425): `¬ Fabricated [f, φ]`. -/
theorem model_PFAlg_adeed (f : PF) (φ : StepProposal)
    (_h1 : QuillStep f φ)
    (h2 : CleanPaper (quillStep f φ)) :
    ¬ Fabricated f φ := by
  intro hFab
  exact model_PF_aaaaa f φ hFab h2

/-- PF-adeee (Algebra item 500; ParrFolioAlgebra.lean:1427): `PaperGrounded [f, φ]`. -/
theorem model_PFAlg_adeee (f : PF) (φ : StepProposal)
    (_h1 : QuillStep f φ)
    (h2 : CleanPaper (quillStep f φ)) :
    PaperGrounded (quillStep f φ) := by
  exact h2

end ParrFolioModel
