/-!
# Typeclass Interpretation & Bridge Lemmas for `ParrFolioModel`
Zero `axiom` declarations.
Maps each predicate family to its semantic carrier/projection and `DebtTag` constructor,
then proves bridge lemmas discharging debt non-emptiness and provenance obligations.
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

abbrev Debt := List DebtTag

def EmptyDebt : Debt := []

structure StepProposal where
  label : String
  hasAntecedent : Bool
  isFabricated : Bool
  deriving DecidableEq, Repr

structure PF where
  folioId : String
  antecedentIds : List String
  debt : Debt
  paperGrounded : Bool
  validDerivation : Bool
  closedProof : Bool
  deriving DecidableEq, Repr

def debtOf (f : PF) : Debt := f.debt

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

def quillWeld (c d : PF) : PF :=
  let clashTags : Debt :=
    if c.paperGrounded != d.paperGrounded then [DebtTag.weldClash c.folioId d.folioId] else []
  { folioId := "(" ++ c.folioId ++ "⋈" ++ d.folioId ++ ")"
    antecedentIds := c.antecedentIds ++ d.antecedentIds
    debt := c.debt ++ d.debt ++ clashTags
    paperGrounded := c.paperGrounded && d.paperGrounded
    validDerivation := c.validDerivation && d.validDerivation
    closedProof := false }

def fibreJoin (a b : PF) : PF :=
  { folioId := a.folioId ++ "[" ++ b.folioId ++ "]"
    antecedentIds := a.antecedentIds ++ b.antecedentIds
    debt := a.debt ++ b.debt
    paperGrounded := a.paperGrounded && b.paperGrounded
    validDerivation := a.validDerivation && b.validDerivation
    closedProof := a.closedProof && b.closedProof }

def sealStep (sealId : String) (vacuous : Bool) (f : PF) : PF :=
  let sealTags : Debt := if vacuous then [DebtTag.vacuousSeal sealId] else []
  { f with
    debt := f.debt ++ sealTags
    closedProof := !vacuous && f.debt.isEmpty && f.validDerivation && f.paperGrounded }

def Fabricated (_f : PF) (φ : StepProposal) : Prop :=
  φ.isFabricated = true

def PaperGrounded (f : PF) : Prop :=
  f.paperGrounded = true

def ValidDerivation (f : PF) : Prop :=
  f.validDerivation = true

def CleanPaper (f : PF) : Prop :=
  f.debt = EmptyDebt ∧ f.paperGrounded = true ∧ f.validDerivation = true

/-! ## Predicate Family Interpretation Typeclass -/

/-- Typeclass connecting the seven predicate families in `ParrFolio` to concrete
    carriers, projections, and `DebtTag` constructors without adding axioms. -/
class ParrFolioInterpretation (α : Type) where
  debtProj : α → Debt
  folioOf : α → PF
  debtProj_eq : ∀ x, debtProj x = (folioOf x).debt

  -- 1. GhostQuill
  ghostQuill : α → Prop
  ghostQuillLabel : α → String
  ghostQuill_injects_debt : ∀ x, ghostQuill x → DebtTag.fabrication (ghostQuillLabel x) ∈ debtProj x
  ghostQuill_not_grounded : ∀ x, ghostQuill x → ¬ PaperGrounded (folioOf x)

  -- 2. ForgedCitation
  forgedCitation : α → Prop
  forgedCitationLabel : α → String
  forgedCitation_injects_debt : ∀ x, forgedCitation x → DebtTag.fabrication (forgedCitationLabel x) ∈ debtProj x
  forgedCitation_not_valid : ∀ x, forgedCitation x → ¬ ValidDerivation (folioOf x)

  -- 3. PalimpsestErasure (binary `(f, g)` -> target folio `f`)
  palimpsestErasure : α → α → Prop
  palimpsestSourceId : α → α → String
  palimpsest_injects_debt : ∀ f g, palimpsestErasure f g → DebtTag.palimpsestTrace (palimpsestSourceId f g) ∈ debtProj f

  -- 4. QuillWeld (binary `(c, d)` -> welded folio `quillWeld c d`)
  quillWeldPred : α → α → Prop
  weldFolio : α → α → PF
  weldClashTag : α → α → DebtTag
  weld_injects_debt : ∀ c d, quillWeldPred c d → weldClashTag c d ∈ debtOf (weldFolio c d)

  -- 5. VacuousSeal (unary `σ` -> sealed folio `sealFolio σ`)
  vacuousSealPred : α → Prop
  sealIdOf : α → String
  sealFolio : α → PF
  vacuousSeal_injects_debt : ∀ σ, vacuousSealPred σ → DebtTag.vacuousSeal (sealIdOf σ) ∈ debtOf (sealFolio σ)

  -- 6. ParchmentTwist (unary `x` -> twisted folio `twistFolio x`)
  parchmentTwist : α → Prop
  twistClaimId : α → String
  twistFolio : α → PF
  twist_injects_debt : ∀ x, parchmentTwist x → DebtTag.twistDrift (twistClaimId x) ∈ debtOf (twistFolio x)

  -- 7. MarginaliaFibre (binary `(a, b)` -> joined folio `fibreFolio a b`)
  marginaliaFibre : α → α → Prop
  fibreGlossId : α → α → String
  fibreFolio : α → α → PF
  fibre_injects_debt : ∀ a b, marginaliaFibre a b → DebtTag.fibreDefect (fibreGlossId a b) ∈ debtOf (fibreFolio a b)

/-! ## Helper: Any List Containing a Member Is Non-Empty -/

theorem list_ne_nil_of_mem {β : Type} {x : β} {xs : List β} (hMem : x ∈ xs) : xs ≠ [] := by
  cases xs with
  | nil => simp at hMem
  | cons _ _ => simp

/-! ## Bridge Lemmas Across All Seven Predicate Families -/

/-- Bridge 1 (`GhostQuill`): a ghost quill produces non-empty debt and breaks `CleanPaper`. -/
theorem bridge_ghostQuill_nonempty_debt {α : Type} [ParrFolioInterpretation α]
    (x : α) (h : ParrFolioInterpretation.ghostQuill x) :
    ParrFolioInterpretation.debtProj x ≠ EmptyDebt := by
  have hMem := ParrFolioInterpretation.ghostQuill_injects_debt x h
  exact list_ne_nil_of_mem hMem

theorem bridge_ghostQuill_not_clean {α : Type} [ParrFolioInterpretation α]
    (x : α) (h : ParrFolioInterpretation.ghostQuill x) :
    ¬ CleanPaper (ParrFolioInterpretation.folioOf x) := by
  intro hClean
  have hne := bridge_ghostQuill_nonempty_debt x h
  rw [ParrFolioInterpretation.debtProj_eq x] at hne
  exact hne hClean.1

/-- Bridge 2 (`ForgedCitation`): a forged citation produces non-empty debt and breaks `ValidDerivation`. -/
theorem bridge_forgedCitation_nonempty_debt {α : Type} [ParrFolioInterpretation α]
    (x : α) (h : ParrFolioInterpretation.forgedCitation x) :
    ParrFolioInterpretation.debtProj x ≠ EmptyDebt := by
  have hMem := ParrFolioInterpretation.forgedCitation_injects_debt x h
  exact list_ne_nil_of_mem hMem

theorem bridge_forgedCitation_not_valid {α : Type} [ParrFolioInterpretation α]
    (x : α) (h : ParrFolioInterpretation.forgedCitation x) :
    ¬ ValidDerivation (ParrFolioInterpretation.folioOf x) :=
  ParrFolioInterpretation.forgedCitation_not_valid x h

/-- Bridge 3 (`PalimpsestErasure`): erasure on `(f, g)` forces non-empty debt on `f`. -/
theorem bridge_palimpsestErasure_nonempty_debt {α : Type} [ParrFolioInterpretation α]
    (f g : α) (h : ParrFolioInterpretation.palimpsestErasure f g) :
    ParrFolioInterpretation.debtProj f ≠ EmptyDebt := by
  have hMem := ParrFolioInterpretation.palimpsest_injects_debt f g h
  exact list_ne_nil_of_mem hMem

/-- Bridge 4 (`QuillWeld`): a defective weld on `(c, d)` forces non-empty debt on the welded folio. -/
theorem bridge_quillWeld_nonempty_debt {α : Type} [ParrFolioInterpretation α]
    (c d : α) (h : ParrFolioInterpretation.quillWeldPred c d) :
    debtOf (ParrFolioInterpretation.weldFolio c d) ≠ EmptyDebt := by
  have hMem := ParrFolioInterpretation.weld_injects_debt c d h
  exact list_ne_nil_of_mem hMem

/-- Bridge 5 (`VacuousSeal`): a vacuous seal `σ` forces non-empty debt on `sealFolio σ`. -/
theorem bridge_vacuousSeal_nonempty_debt {α : Type} [ParrFolioInterpretation α]
    (σ : α) (h : ParrFolioInterpretation.vacuousSealPred σ) :
    debtOf (ParrFolioInterpretation.sealFolio σ) ≠ EmptyDebt := by
  have hMem := ParrFolioInterpretation.vacuousSeal_injects_debt σ h
  exact list_ne_nil_of_mem hMem

/-- Bridge 6 (`ParchmentTwist`): a twisted claim `x` forces non-empty debt on `twistFolio x`. -/
theorem bridge_parchmentTwist_nonempty_debt {α : Type} [ParrFolioInterpretation α]
    (x : α) (h : ParrFolioInterpretation.parchmentTwist x) :
    debtOf (ParrFolioInterpretation.twistFolio x) ≠ EmptyDebt := by
  have hMem := ParrFolioInterpretation.twist_injects_debt x h
  exact list_ne_nil_of_mem hMem

/-- Bridge 7 (`MarginaliaFibre`): a defective marginalia fibre on `(a, b)` forces non-empty debt on `fibreFolio a b`. -/
theorem bridge_marginaliaFibre_nonempty_debt {α : Type} [ParrFolioInterpretation α]
    (a b : α) (h : ParrFolioInterpretation.marginaliaFibre a b) :
    debtOf (ParrFolioInterpretation.fibreFolio a b) ≠ EmptyDebt := by
  have hMem := ParrFolioInterpretation.fibre_injects_debt a b h
  exact list_ne_nil_of_mem hMem

/-! ## Concrete Instantiation & Non-Triviality Check -/

/-- Example carrier pairing a `PF` state with a string claim/step label. -/
structure AnnotatedFolio where
  folio : PF
  label : String
  defective : Bool
  deriving DecidableEq, Repr

private def mkWeldFolio (c d : AnnotatedFolio) : PF :=
  quillWeld c.folio d.folio

private def mkSealFolio (σ : AnnotatedFolio) : PF :=
  sealStep σ.label σ.defective σ.folio

private def mkTwistFolio (x : AnnotatedFolio) : PF :=
  { x.folio with
    folioId := x.folio.folioId ++ "~twist(" ++ x.label ++ ")"
    debt := x.folio.debt ++ (if x.defective then [DebtTag.twistDrift x.label] else [])
    validDerivation := x.folio.validDerivation && !x.defective }

private def mkFibreFolio (a b : AnnotatedFolio) : PF :=
  let joined := fibreJoin a.folio b.folio
  { joined with
    debt := joined.debt ++ (if b.defective then [DebtTag.fibreDefect b.label] else []) }

instance : ParrFolioInterpretation AnnotatedFolio where
  debtProj x := x.folio.debt
  folioOf x := x.folio
  debtProj_eq _x := rfl

  ghostQuill x := DebtTag.fabrication x.label ∈ x.folio.debt ∧ x.folio.paperGrounded = false
  ghostQuillLabel x := x.label
  ghostQuill_injects_debt x h := h.1
  ghostQuill_not_grounded x h := by simp [PaperGrounded, h.2]

  forgedCitation x := DebtTag.fabrication x.label ∈ x.folio.debt ∧ x.folio.validDerivation = false
  forgedCitationLabel x := x.label
  forgedCitation_injects_debt x h := h.1
  forgedCitation_not_valid x h := by simp [ValidDerivation, h.2]

  palimpsestErasure f g := DebtTag.palimpsestTrace g.label ∈ f.folio.debt
  palimpsestSourceId _f g := g.label
  palimpsest_injects_debt f _g h := h

  quillWeldPred c d := c.folio.paperGrounded != d.folio.paperGrounded
  weldFolio := mkWeldFolio
  weldClashTag c d := DebtTag.weldClash c.folio.folioId d.folio.folioId
  weld_injects_debt c d h := by
    simp [debtOf, mkWeldFolio, quillWeld, h]

  vacuousSealPred σ := σ.defective = true
  sealIdOf σ := σ.label
  sealFolio := mkSealFolio
  vacuousSeal_injects_debt σ h := by
    simp [debtOf, mkSealFolio, sealStep, h]

  parchmentTwist x := x.defective = true
  twistClaimId x := x.label
  twistFolio := mkTwistFolio
  twist_injects_debt x h := by
    simp [debtOf, mkTwistFolio, h]

  marginaliaFibre _a b := b.defective = true
  fibreGlossId _a b := b.label
  fibreFolio := mkFibreFolio
  fibre_injects_debt a b h := by
    simp [debtOf, mkFibreFolio, fibreJoin, h]

end ParrFolioModel
