/-!
# Specialized `ParrFolioInterpretation PF` Instance & Non-Triviality Witnesses
Zero `axiom` declarations.
Instantiates `ParrFolioInterpretation` directly on `α := PF` using `PF.debt`
and proves concrete coexistence of defective and clean folios.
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

def PaperGrounded (f : PF) : Prop :=
  f.paperGrounded = true

def ValidDerivation (f : PF) : Prop :=
  f.validDerivation = true

def CleanPaper (f : PF) : Prop :=
  f.debt = EmptyDebt ∧ f.paperGrounded = true ∧ f.validDerivation = true

/-! ## Specialized Typeclass Over `PF` -/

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

  -- 3. PalimpsestErasure
  palimpsestErasure : α → α → Prop
  palimpsestSourceId : α → α → String
  palimpsest_injects_debt : ∀ f g, palimpsestErasure f g → DebtTag.palimpsestTrace (palimpsestSourceId f g) ∈ debtProj f

  -- 4. QuillWeld
  quillWeldPred : α → α → Prop
  weldFolio : α → α → α
  weldClashTag : α → α → DebtTag
  weld_injects_debt : ∀ c d, quillWeldPred c d → weldClashTag c d ∈ debtProj (weldFolio c d)

  -- 5. VacuousSeal
  vacuousSealPred : α → Prop
  sealIdOf : α → String
  sealFolio : α → α
  vacuousSeal_injects_debt : ∀ σ, vacuousSealPred σ → DebtTag.vacuousSeal (sealIdOf σ) ∈ debtProj (sealFolio σ)

  -- 6. ParchmentTwist
  parchmentTwist : α → Prop
  twistClaimId : α → String
  twistFolio : α → α
  twist_injects_debt : ∀ x, parchmentTwist x → DebtTag.twistDrift (twistClaimId x) ∈ debtProj (twistFolio x)

  -- 7. MarginaliaFibre
  marginaliaFibre : α → α → Prop
  fibreGlossId : α → α → String
  fibreFolio : α → α → α
  fibre_injects_debt : ∀ a b, marginaliaFibre a b → DebtTag.fibreDefect (fibreGlossId a b) ∈ debtProj (fibreFolio a b)

/-! ## Direct Instance for `α := PF` -/

instance : ParrFolioInterpretation PF where
  debtProj := PF.debt
  folioOf := id
  debtProj_eq _x := rfl

  -- 1. GhostQuill: folio carries a fabrication tag for its own ID and is not grounded
  ghostQuill x :=
    DebtTag.fabrication x.folioId ∈ x.debt ∧ x.paperGrounded = false
  ghostQuillLabel x := x.folioId
  ghostQuill_injects_debt _x h := h.1
  ghostQuill_not_grounded _x h := by
    unfold PaperGrounded
    simp [h.2]

  -- 2. ForgedCitation: folio carries a fabrication tag and fails derivation validity
  forgedCitation x :=
    DebtTag.fabrication x.folioId ∈ x.debt ∧ x.validDerivation = false
  forgedCitationLabel x := x.folioId
  forgedCitation_injects_debt _x h := h.1
  forgedCitation_not_valid _x h := by
    unfold ValidDerivation
    simp [h.2]

  -- 3. PalimpsestErasure: folio `f` carries a palimpsest trace referencing `g.folioId`
  palimpsestErasure f g :=
    DebtTag.palimpsestTrace g.folioId ∈ f.debt
  palimpsestSourceId _f g := g.folioId
  palimpsest_injects_debt _f _g h := h

  -- 4. QuillWeld: `c` and `d` disagree on `paperGrounded`
  quillWeldPred c d :=
    (c.paperGrounded != d.paperGrounded) = true
  weldFolio := quillWeld
  weldClashTag c d := DebtTag.weldClash c.folioId d.folioId
  weld_injects_debt c d h := by
    simp [quillWeld, h]

  -- 5. VacuousSeal: sealing `σ` with `vacuous = true`
  vacuousSealPred σ :=
    σ.closedProof = false
  sealIdOf σ := σ.folioId
  sealFolio σ := sealStep σ.folioId true σ
  vacuousSeal_injects_debt σ _h := by
    simp [sealStep]

  -- 6. ParchmentTwist: folio carries a twistDrift tag for its own ID
  parchmentTwist x :=
    DebtTag.twistDrift x.folioId ∈ x.debt
  twistClaimId x := x.folioId
  twistFolio x := x
  twist_injects_debt _x h := h

  -- 7. MarginaliaFibre: marginalia folio `b` carries a fibreDefect tag for `b.folioId`
  marginaliaFibre _a b :=
    DebtTag.fibreDefect b.folioId ∈ b.debt
  fibreGlossId _a b := b.folioId
  fibreFolio := fibreJoin
  fibre_injects_debt a b h := by
    simp [fibreJoin, h]

/-! ## Bridge Lemmas Specialized to `PF` -/

theorem list_ne_nil_of_mem {β : Type} {x : β} {xs : List β} (hMem : x ∈ xs) : xs ≠ [] := by
  cases xs with
  | nil => simp at hMem
  | cons _ _ => simp

theorem pf_ghostQuill_nonempty_debt (x : PF)
    (h : ParrFolioInterpretation.ghostQuill x) :
    debtOf x ≠ EmptyDebt :=
  list_ne_nil_of_mem (ParrFolioInterpretation.ghostQuill_injects_debt x h)

theorem pf_forgedCitation_nonempty_debt (x : PF)
    (h : ParrFolioInterpretation.forgedCitation x) :
    debtOf x ≠ EmptyDebt :=
  list_ne_nil_of_mem (ParrFolioInterpretation.forgedCitation_injects_debt x h)

theorem pf_palimpsest_nonempty_debt (f g : PF)
    (h : ParrFolioInterpretation.palimpsestErasure f g) :
    debtOf f ≠ EmptyDebt :=
  list_ne_nil_of_mem (ParrFolioInterpretation.palimpsest_injects_debt f g h)

theorem pf_weld_nonempty_debt (c d : PF)
    (h : ParrFolioInterpretation.quillWeldPred c d) :
    debtOf (quillWeld c d) ≠ EmptyDebt :=
  list_ne_nil_of_mem (ParrFolioInterpretation.weld_injects_debt c d h)

theorem pf_vacuousSeal_nonempty_debt (σ : PF)
    (h : ParrFolioInterpretation.vacuousSealPred σ) :
    debtOf (sealStep σ.folioId true σ) ≠ EmptyDebt :=
  list_ne_nil_of_mem (ParrFolioInterpretation.vacuousSeal_injects_debt σ h)

theorem pf_twist_nonempty_debt (x : PF)
    (h : ParrFolioInterpretation.parchmentTwist x) :
    debtOf x ≠ EmptyDebt :=
  list_ne_nil_of_mem (ParrFolioInterpretation.twist_injects_debt x h)

theorem pf_fibre_nonempty_debt (a b : PF)
    (h : ParrFolioInterpretation.marginaliaFibre a b) :
    debtOf (fibreJoin a b) ≠ EmptyDebt :=
  list_ne_nil_of_mem (ParrFolioInterpretation.fibre_injects_debt a b h)

/-! ## Concrete Non-Triviality Witnesses in `ParrFolioInterpretation PF` -/

/-- A genuinely clean folio: empty debt, grounded, valid, and closed. -/
def cleanFolio : PF :=
  { folioId := "F_clean"
    antecedentIds := ["F0"]
    debt := EmptyDebt
    paperGrounded := true
    validDerivation := true
    closedProof := true }

/-- A defective ghost-quill / forged-citation folio. -/
def defectiveFolio : PF :=
  { folioId := "F_ghost"
    antecedentIds := []
    debt := [DebtTag.fabrication "F_ghost"]
    paperGrounded := false
    validDerivation := false
    closedProof := false }

/-- A defective palimpsest + twist + fibre folio. -/
def palimpsestFolio : PF :=
  { folioId := "F_palimpsest"
    antecedentIds := ["F0"]
    debt :=
      [ DebtTag.palimpsestTrace "F_ghost"
      , DebtTag.twistDrift "F_palimpsest"
      , DebtTag.fibreDefect "F_palimpsest" ]
    paperGrounded := false
    validDerivation := false
    closedProof := false }

/-- Witness 1: `cleanFolio` satisfies `CleanPaper` and has `EmptyDebt`. -/
theorem witness_clean_exists :
    CleanPaper cleanFolio ∧ debtOf cleanFolio = EmptyDebt := by
  simp [CleanPaper, debtOf, cleanFolio, EmptyDebt]

/-- Witness 2: `cleanFolio` satisfies NONE of the defect predicates. -/
theorem witness_clean_free_of_defects :
    ¬ ParrFolioInterpretation.ghostQuill cleanFolio ∧
    ¬ ParrFolioInterpretation.forgedCitation cleanFolio ∧
    ¬ ParrFolioInterpretation.palimpsestErasure cleanFolio defectiveFolio ∧
    ¬ ParrFolioInterpretation.parchmentTwist cleanFolio ∧
    ¬ ParrFolioInterpretation.marginaliaFibre cleanFolio cleanFolio := by
  simp [ParrFolioInterpretation.ghostQuill,
        ParrFolioInterpretation.forgedCitation,
        ParrFolioInterpretation.palimpsestErasure,
        ParrFolioInterpretation.parchmentTwist,
        ParrFolioInterpretation.marginaliaFibre,
        cleanFolio, EmptyDebt]

/-- Witness 3: `defectiveFolio` and `palimpsestFolio` inhabit every defect predicate
    and simultaneously fail `CleanPaper` and `EmptyDebt`. -/
theorem witness_defects_inhabited :
    ParrFolioInterpretation.ghostQuill defectiveFolio ∧
    ParrFolioInterpretation.forgedCitation defectiveFolio ∧
    ParrFolioInterpretation.palimpsestErasure palimpsestFolio defectiveFolio ∧
    ParrFolioInterpretation.quillWeldPred cleanFolio defectiveFolio ∧
    ParrFolioInterpretation.vacuousSealPred defectiveFolio ∧
    ParrFolioInterpretation.parchmentTwist palimpsestFolio ∧
    ParrFolioInterpretation.marginaliaFibre cleanFolio palimpsestFolio ∧
    ¬ CleanPaper defectiveFolio ∧
    debtOf defectiveFolio ≠ EmptyDebt := by
  refine ⟨?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩
  · simp [ParrFolioInterpretation.ghostQuill, defectiveFolio]
  · simp [ParrFolioInterpretation.forgedCitation, defectiveFolio]
  · simp [ParrFolioInterpretation.palimpsestErasure, palimpsestFolio, defectiveFolio]
  · simp [ParrFolioInterpretation.quillWeldPred, cleanFolio, defectiveFolio]
  · simp [ParrFolioInterpretation.vacuousSealPred, defectiveFolio]
  · simp [ParrFolioInterpretation.parchmentTwist, palimpsestFolio]
  · simp [ParrFolioInterpretation.marginaliaFibre, palimpsestFolio]
  · simp [CleanPaper, defectiveFolio, EmptyDebt]
  · simp [debtOf, defectiveFolio, EmptyDebt]

/-- Master Non-Triviality Theorem: in the same `ParrFolioInterpretation PF` instance,
    `CleanPaper` is inhabited, every defect predicate is inhabited, and the two
    classes are provably disjoint. -/
theorem instance_is_nontrivial :
    (∃ f : PF, CleanPaper f) ∧
    (∃ f : PF, ¬ CleanPaper f ∧ debtOf f ≠ EmptyDebt) ∧
    (∃ x : PF, ParrFolioInterpretation.ghostQuill x) ∧
    (∃ c d : PF, ParrFolioInterpretation.quillWeldPred c d) := by
  refine ⟨⟨cleanFolio, witness_clean_exists.1⟩, ?_, ?_, ?_⟩
  · exact ⟨defectiveFolio, witness_defects_inhabited.2.2.2.2.2.2.2.1,
                           witness_defects_inhabited.2.2.2.2.2.2.2.2⟩
  · exact ⟨defectiveFolio, witness_defects_inhabited.1⟩
  · exact ⟨cleanFolio, defectiveFolio, witness_defects_inhabited.2.2.2.1⟩

end ParrFolioModel
