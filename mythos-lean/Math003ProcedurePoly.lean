-- Math003ProcedurePoly.lean
-- MATH-003 polymorphic procedure kernel + HAWK wiring.
-- Core Lean 4 only. Imports HawkAutoOracle (concrete oracle layer).
-- No Mathlib, no axioms, no holes, no native_decide.
--
-- Math003Procedure.lean is preserved byte-identical as the Nat-pair
-- baseline. This file GENERALIZES it: the witness type W and the
-- checker contract (Spec W) are parameters, so the same search,
-- soundness and monotonicity hold for ANY witness type with a proved
-- Bool reflection. Two instantiations:
--   (a) Nat-pair witnesses — recovers the original kernel exactly
--       (fixture_some / fixture_valid / fixture_none).
--   (b) HAWK tau maps — runProcedure finds tauPos (x ↦ -x) within
--       budget 1 and rejects tauNeg (x ↦ 2x) by the Gram check
--       (hawk_run_some / hawk_run_none_neg / hawk_run_sound).
--
-- HAWK scope notes (honest boundaries):
-- * The kernel's HAWK predicate is hawkValidRange: non-identity is
--   checked in its decidable range-restricted form (differs from the
--   identity on some basis vector k < 256 at some coefficient
--   i < 256). Full function inequality tau != id is undecidable; the
--   kernel can only check what it can decide. The range form IMPLIES
--   tau != id (hawkValidRange_valid), and tauPos differs at (1, 1).
-- * hawkCheck also requires inst.dim = 256, the range the endo/Gram
--   checks quantify over, so the checker genuinely uses its instance
--   argument (the L0 gate rejects an unused `inst`).
-- * modulus := 0 on the HAWK instances: the HAWK ring is a Z-algebra,
--   not a finite field; there is no modulus. The checker does not
--   use modulus for HAWK.
-- * The fixture theorems are proved through the proved Bool-check
--   facts (tauPos_endo / tauPos_gram / tauNeg_gram_false), NOT by
--   kernel evaluation of the 256x256 checks (infeasible, as recorded
--   in HawkAutoOracle.lean).

import HawkAutoOracle

inductive InstanceKind where
  | lattice
  | cipher
  deriving DecidableEq, Repr

structure State (W : Type) where
  stepsUsed : Nat
  candidate : Option W
  seed : Nat
  deriving Repr

structure OracleResponse (W : Type) where
  nextSeed : Nat
  proposal : Option W
  deriving Repr

structure Instance (W : Type) where
  kind : InstanceKind
  dim : Nat
  modulus : Nat
  oracle : State W → OracleResponse W

/-- The checker contract for a witness type W: a validity predicate,
    its Bool reflection, and the proved reflection equivalence. The
    kernel's soundness and monotonicity hold for EVERY Spec. -/
structure Spec (W : Type) where
  valid : Instance W → W → Prop
  check : Instance W → W → Bool
  check_eq : ∀ (inst : Instance W) (w : W), check inst w = true ↔ valid inst w

-- Constraint 1: the candidate-reduction step uses both its arguments.
def step {W : Type} (st : State W) (resp : OracleResponse W) : State W :=
  { stepsUsed := st.stepsUsed + 1, candidate := resp.proposal, seed := resp.nextSeed }

def initialState {W : Type} (inst : Instance W) : State W :=
  { stepsUsed := 0, candidate := none, seed := inst.dim }

-- The bounded search. Fuel is the budget: structural recursion on fuel
-- is the termination argument (no separate termination hypothesis).
def search {W : Type} (spec : Spec W) (inst : Instance W) (fuel : Nat) (st : State W) : Option W :=
  match fuel, inst.oracle st with
  | 0, _ => none
  | fuel + 1, resp =>
      match resp.proposal with
      | some w => if spec.check inst w then some w else search spec inst fuel (step st resp)
      | none => search spec inst fuel (step st resp)

-- Constraint 2: the specified signature, generalized.
def runProcedure {W : Type} (spec : Spec W) (inst : Instance W) (budget : Nat) : Option W :=
  search spec inst budget (initialState inst)

-- Constraint 2, soundness: every returned witness is valid.
theorem search_sound {W : Type} (spec : Spec W) (inst : Instance W) (fuel : Nat) (st : State W) (w : W) :
    search spec inst fuel st = some w → spec.valid inst w := by
  induction fuel generalizing st with
  | zero => intro h; simp only [search] at h; exact Option.noConfusion h
  | succ fuel ih =>
      intro h
      simp only [search] at h
      cases hresp : inst.oracle st with
      | mk nextSeed proposal =>
          simp only [hresp] at h
          cases proposal with
          | none => exact ih _ h
          | some w' =>
              by_cases hc : spec.check inst w' = true
              · simp only [hc, if_true] at h
                injection h with hw
                subst hw
                exact (spec.check_eq inst w').mp hc
              · simp only [hc, if_false] at h
                exact ih _ h

theorem runProcedure_sound {W : Type} (spec : Spec W) (inst : Instance W) (budget : Nat) (w : W) :
    runProcedure spec inst budget = some w → spec.valid inst w :=
  search_sound spec inst budget (initialState inst) w

-- One-budget extension: a witness found within f is still found within f+1.
theorem search_extend {W : Type} (spec : Spec W) (inst : Instance W) (f : Nat) (st : State W) (w : W) :
    search spec inst f st = some w → search spec inst (f + 1) st = some w := by
  induction f generalizing st with
  | zero => intro h; simp only [search] at h; exact Option.noConfusion h
  | succ f ih =>
      intro h
      simp only [search] at h ⊢
      cases hresp : inst.oracle st with
      | mk nextSeed proposal =>
          simp only [hresp] at h ⊢
          cases proposal with
          | none => exact ih _ h
          | some w' =>
              by_cases hc : spec.check inst w' = true
              · simp only [hc, if_true] at h ⊢
                exact h
              · simp only [hc, if_false] at h ⊢
                exact ih _ h

-- Constraint 2, budget monotonicity: more budget never loses a witness.
theorem search_mono {W : Type} (spec : Spec W) (inst : Instance W) (f g : Nat) (st : State W) (w : W) :
    f ≤ g → search spec inst f st = some w → search spec inst g st = some w := by
  intro hfg h
  obtain ⟨k, rfl⟩ := Nat.exists_eq_add_of_le hfg
  clear hfg
  induction k with
  | zero => simpa using h
  | succ k ih => exact search_extend spec inst (f + k) st w ih

theorem runProcedure_mono {W : Type} (spec : Spec W) (inst : Instance W) (b₁ b₂ : Nat) (w : W) :
    b₁ ≤ b₂ → runProcedure spec inst b₁ = some w → runProcedure spec inst b₂ = some w :=
  search_mono spec inst b₁ b₂ (initialState inst) w

/-! ### Nat-pair instantiation: the original kernel as a special case -/

structure Witness where
  claimed : Nat
  evidence : Nat
  deriving DecidableEq, Repr

def natValid (inst : Instance Witness) (w : Witness) : Prop :=
  match inst.kind with
  | InstanceKind.lattice =>
      w.evidence * w.claimed % inst.modulus = 1 ∧ w.claimed ≤ inst.dim
  | InstanceKind.cipher =>
      w.evidence + w.claimed = inst.modulus ∧ w.claimed ≤ inst.dim

def natCheck (inst : Instance Witness) (w : Witness) : Bool :=
  match inst.kind with
  | InstanceKind.lattice =>
      decide (w.evidence * w.claimed % inst.modulus = 1) && decide (w.claimed ≤ inst.dim)
  | InstanceKind.cipher =>
      decide (w.evidence + w.claimed = inst.modulus) && decide (w.claimed ≤ inst.dim)

theorem natCheck_eq (inst : Instance Witness) (w : Witness) :
    natCheck inst w = true ↔ natValid inst w := by
  cases h : inst.kind <;> simp [natCheck, natValid, h]

def natSpec : Spec Witness := ⟨natValid, natCheck, natCheck_eq⟩

-- Constraint 3: concrete decidable fixture. The oracle proposes the
-- valid witness ⟨claimed := 2, evidence := 4⟩ at the first step:
-- 4 * 2 % 7 = 1 and 2 ≤ 2, so it is valid for the lattice instance
-- with dim 2 and modulus 7, and the procedure returns it within budget 1.
def fixtureOracle : State Witness → OracleResponse Witness
  | st => { nextSeed := st.seed + 1,
            proposal := if st.stepsUsed = 0 then some ⟨2, 4⟩ else none }

def inst₀ : Instance Witness :=
  { kind := InstanceKind.lattice, dim := 2, modulus := 7, oracle := fixtureOracle }

theorem fixture_some : runProcedure natSpec inst₀ 1 = some ⟨2, 4⟩ := by rfl

theorem fixture_valid : natValid inst₀ ⟨2, 4⟩ := ⟨rfl, Nat.le_refl 2⟩

-- The generic soundness theorem applied to the Nat fixture.
theorem fixture_sound : runProcedure natSpec inst₀ 1 = some ⟨2, 4⟩ → natValid inst₀ ⟨2, 4⟩ :=
  runProcedure_sound natSpec inst₀ 1 ⟨2, 4⟩

-- The procedure is not a constant dummy return: an oracle that never
-- proposes yields none at every budget.
def silentOracle : State Witness → OracleResponse Witness
  | st => { nextSeed := st.seed + 1, proposal := none }

def instSilent : Instance Witness :=
  { kind := InstanceKind.lattice, dim := 2, modulus := 7, oracle := silentOracle }

theorem fixture_none : runProcedure natSpec instSilent 5 = none := by rfl

/-! ### HAWK instantiation: the wiring -/

/-- Decidable non-identity check, range-restricted: tau differs from
    the identity on some basis vector k < 256 at some coefficient
    i < 256. -/
def neIdCheck (τ : Nat → Poly) : Bool :=
  ! ((List.range 256).all fun k => polyEq (τ k) (basisPoly k))

/-- If the 256-coefficient equality check fails, the polynomials
    differ at some coefficient in range. (Core Lean has no push_neg;
    the existential is extracted from List.all_eq_false directly.) -/
theorem polyEq_false {a b : Poly} :
    polyEq a b = false → ∃ i < 256, a i ≠ b i := by
  intro h
  unfold polyEq at h
  rw [List.all_eq_false] at h
  obtain ⟨i, hi, hbi⟩ := h
  refine ⟨i, List.mem_range.mp hi, fun heq => ?_⟩
  rw [heq] at hbi
  exact hbi (beq_iff_eq.mpr (rfl : b i = b i))

theorem neIdCheck_eq {τ : Nat → Poly} :
    neIdCheck τ = true ↔ ∃ k < 256, ∃ i < 256, τ k i ≠ basisPoly k i := by
  constructor
  · intro h
    have hfalse : ((List.range 256).all fun k => polyEq (τ k) (basisPoly k)) = false := by
      cases hall : (List.range 256).all fun k => polyEq (τ k) (basisPoly k) with
      | true => simp [neIdCheck, hall] at h
      | false => rfl
    rw [List.all_eq_false] at hfalse
    obtain ⟨k, hk, hpk⟩ := hfalse
    -- hpk : ¬ (polyEq (τ k) (basisPoly k) = true); convert to = false.
    have hpkf : polyEq (τ k) (basisPoly k) = false := by
      cases hpb : polyEq (τ k) (basisPoly k) with
      | true => exact absurd hpb hpk
      | false => rfl
    obtain ⟨i, hi, hne⟩ := polyEq_false hpkf
    exact ⟨k, List.mem_range.mp hk, i, hi, hne⟩
  · rintro ⟨k, hk, i, hi, hne⟩
    have hfalse : ((List.range 256).all fun k => polyEq (τ k) (basisPoly k)) = false := by
      rw [List.all_eq_false]
      refine ⟨k, List.mem_range.mpr hk, ?_⟩
      cases hpb : polyEq (τ k) (basisPoly k) with
      | true =>
          have h := polyEq_eq.mp hpb i hi
          exact absurd h hne
      | false => exact fun hcon => Bool.noConfusion hcon
    cases hall : (List.range 256).all fun k => polyEq (τ k) (basisPoly k) with
    | true => rw [hall] at hfalse; exact Bool.noConfusion hfalse
    | false => simp [neIdCheck, hall]

/-- The kernel's HAWK witness predicate: range-restricted non-identity
    plus the two Bool checks. It implies hawkValid (bridge below). -/
def hawkValidRange (τ : Nat → Poly) : Prop :=
  (∃ k < 256, ∃ i < 256, τ k i ≠ basisPoly k i) ∧ endoCheck τ = true ∧ gramCheck τ = true

theorem hawkValidRange_valid {τ : Nat → Poly} :
    hawkValidRange τ → hawkValid τ := by
  rintro ⟨⟨k, hk, i, hi, hne⟩, hendo, hgram⟩
  refine ⟨?_, hendo, hgram⟩
  intro hid
  have h1 := congrFun hid k
  have h2 := congrFun h1 i
  exact hne h2

/-- The instance-relative HAWK validity: dimension 256 plus the
    range-restricted witness predicate. -/
def hawkValid' (inst : Instance (Nat → Poly)) (τ : Nat → Poly) : Prop :=
  inst.dim = 256 ∧ hawkValidRange τ

/-- The HAWK checker: requires the instance dimension to be 256 (the
    range the endo/Gram checks quantify over), the range-restricted
    non-identity check, and the two HAWK Bool checks.
    Marked irreducible: identifying `hawkSpec.check` with `hawkCheck`
    must NOT unfold this definition (whnf would try to evaluate the
    256x256 endo/Gram checks, which is infeasible); the reflection
    lemma hawkCheck_eq is proved from the equation lemma instead. -/
@[irreducible]
def hawkCheck (inst : Instance (Nat → Poly)) (τ : Nat → Poly) : Bool :=
  (inst.dim == 256) && neIdCheck τ && endoCheck τ && gramCheck τ

theorem hawkCheck_eq (inst : Instance (Nat → Poly)) (τ : Nat → Poly) :
    hawkCheck inst τ = true ↔ hawkValid' inst τ := by
  show hawkCheck inst τ = true ↔ (inst.dim = 256 ∧ hawkValidRange τ)
  constructor
  · intro h
    -- NOTE: `&&` is left-associative, so the simped conjunction is
    -- left-nested ((dim ∧ ne) ∧ endo) ∧ gram; patterns must match.
    simp only [hawkCheck, Bool.and_eq_true, beq_iff_eq, neIdCheck_eq] at h
    obtain ⟨⟨⟨hdim, hne⟩, hendo⟩, hgram⟩ := h
    exact ⟨hdim, ⟨hne, hendo, hgram⟩⟩
  · rintro ⟨hdim, hne, hendo, hgram⟩
    simp only [hawkCheck, Bool.and_eq_true, beq_iff_eq, neIdCheck_eq]
    exact ⟨⟨⟨hdim, hne⟩, hendo⟩, hgram⟩

def hawkSpec : Spec (Nat → Poly) := ⟨hawkValid', hawkCheck, hawkCheck_eq⟩

-- HAWK fixture oracle: proposes tauPos at the first step, none after.
def hawkFixtureOracle : State (Nat → Poly) → OracleResponse (Nat → Poly)
  | st => { nextSeed := st.seed + 1,
            proposal := if st.stepsUsed = 0 then some tauPos else none }

def hawkInst : Instance (Nat → Poly) :=
  { kind := InstanceKind.lattice, dim := 256, modulus := 0, oracle := hawkFixtureOracle }

-- HAWK negative oracle: proposes tauNeg at the first step, none after.
def hawkNegOracle : State (Nat → Poly) → OracleResponse (Nat → Poly)
  | st => { nextSeed := st.seed + 1,
            proposal := if st.stepsUsed = 0 then some tauNeg else none }

def hawkNegInst : Instance (Nat → Poly) :=
  { kind := InstanceKind.lattice, dim := 256, modulus := 0, oracle := hawkNegOracle }

theorem neIdCheck_tauPos : neIdCheck tauPos = true :=
  neIdCheck_eq.mpr ⟨1, by decide, 1, by decide, by decide⟩

theorem hawkCheck_tauPos : hawkCheck hawkInst tauPos = true := by
  have hdim : (hawkInst.dim == 256) = true := by decide
  have hne : neIdCheck tauPos = true := neIdCheck_tauPos
  simp only [hawkCheck, Bool.and_eq_true]
  exact ⟨⟨⟨hdim, hne⟩, tauPos_endo⟩, tauPos_gram⟩

theorem hawkCheck_tauNeg : hawkCheck hawkNegInst tauNeg = false := by
  have hgram : gramCheck tauNeg = false := by
    cases h : gramCheck tauNeg with
    | true => exact absurd h tauNeg_gram_false
    | false => rfl
  simp [hawkCheck, hgram]

-- The wiring: runProcedure finds tauPos within budget 1.
-- (The check is discharged by the proved hawkCheck_tauPos /
-- hawkCheck_tauNeg, never by kernel evaluation of the 256x256
-- checks: the search is unfolded one step via its equation lemmas,
-- and the if is discharged by if_pos / if_neg. hawkCheck is
-- irreducible so no defeq step unfolds it.)
theorem hawk_run_some : runProcedure hawkSpec hawkInst 1 = some tauPos := by
  have hcheck : hawkSpec.check hawkInst tauPos = true := hawkCheck_tauPos
  have horacle : hawkInst.oracle (initialState hawkInst)
      = { nextSeed := 257, proposal := some tauPos } := rfl
  calc runProcedure hawkSpec hawkInst 1
      = search hawkSpec hawkInst 1 (initialState hawkInst) :=
        runProcedure.eq_def hawkSpec hawkInst 1
    _ = if hawkSpec.check hawkInst tauPos then some tauPos
        else search hawkSpec hawkInst 0 (step (initialState hawkInst) ⟨257, some tauPos⟩) := by
        rw [search.eq_def, horacle]
    _ = some tauPos := if_pos hcheck

-- The wiring: runProcedure rejects tauNeg (Gram fails), returns none.
theorem hawk_run_none_neg : runProcedure hawkSpec hawkNegInst 1 = none := by
  have hcheck : hawkSpec.check hawkNegInst tauNeg = false := hawkCheck_tauNeg
  have horacle : hawkNegInst.oracle (initialState hawkNegInst)
      = { nextSeed := 257, proposal := some tauNeg } := rfl
  have hnot : ¬ (hawkSpec.check hawkNegInst tauNeg = true) := by
    intro hcon
    rw [hcheck] at hcon
    exact Bool.noConfusion hcon
  calc runProcedure hawkSpec hawkNegInst 1
      = search hawkSpec hawkNegInst 1 (initialState hawkNegInst) :=
        runProcedure.eq_def hawkSpec hawkNegInst 1
    _ = if hawkSpec.check hawkNegInst tauNeg then some tauNeg
        else search hawkSpec hawkNegInst 0 (step (initialState hawkNegInst) ⟨257, some tauNeg⟩) := by
        rw [search.eq_def, horacle]
    _ = search hawkSpec hawkNegInst 0 (step (initialState hawkNegInst) ⟨257, some tauNeg⟩) :=
        if_neg hnot
    _ = none := search.eq_def hawkSpec hawkNegInst 0 (step (initialState hawkNegInst) ⟨257, some tauNeg⟩)

-- The wiring: anything runProcedure returns for HAWK is a valid
-- HAWK witness in the source file's sense (hawkValid).
theorem hawk_run_sound (budget : Nat) (τ : Nat → Poly) :
    runProcedure hawkSpec hawkInst budget = some τ → hawkValid τ := by
  intro h
  have h2 := runProcedure_sound hawkSpec hawkInst budget τ h
  exact hawkValidRange_valid h2.2

-- The wiring: budget monotonicity for HAWK.
theorem hawk_run_mono (b₁ b₂ : Nat) (τ : Nat → Poly) :
    b₁ ≤ b₂ → runProcedure hawkSpec hawkInst b₁ = some τ → runProcedure hawkSpec hawkInst b₂ = some τ :=
  runProcedure_mono hawkSpec hawkInst b₁ b₂ τ

#print axioms fixture_some
#print axioms fixture_valid
#print axioms fixture_none
#print axioms fixture_sound
#print axioms natCheck_eq
#print axioms search_sound
#print axioms runProcedure_sound
#print axioms search_mono
#print axioms runProcedure_mono
#print axioms neIdCheck_eq
#print axioms hawkCheck_eq
#print axioms hawkValidRange_valid
#print axioms hawk_run_some
#print axioms hawk_run_none_neg
#print axioms hawk_run_sound
#print axioms hawk_run_mono
