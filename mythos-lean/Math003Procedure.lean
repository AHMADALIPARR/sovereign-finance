-- Math003Procedure.lean
-- MATH-003 research-procedure kernel (Constraints 1-4, Non-Vacuous Kernel Contract).
-- Core Lean 4 only. No Mathlib, no axioms, no holes, no native_decide.
--
-- The procedure searches for a reduction witness over an ABSTRACT oracle:
-- termination (structural recursion on the budget) and soundness hold for
-- EVERY oracle. Whether a real oracle finds a witness is a hypothesis
-- about that oracle, never a global axiom (Constraint 4).
-- The concrete fixture (inst0, b0, w0) proves the procedure is neither
-- identically none nor a constant dummy return (Constraint 3).

inductive InstanceKind where
  | lattice
  | cipher
  deriving DecidableEq, Repr

structure Witness where
  claimed : Nat
  evidence : Nat
  deriving DecidableEq, Repr

structure State where
  stepsUsed : Nat
  candidate : Option Witness
  seed : Nat
  deriving Repr

structure OracleResponse where
  nextSeed : Nat
  proposal : Option Witness
  deriving Repr

structure Instance where
  kind : InstanceKind
  dim : Nat
  modulus : Nat
  oracle : State → OracleResponse

-- Constraint 1: the witness predicate depends non-trivially on the
-- target instance (kind, modulus, dim) and on the witness (claimed,
-- evidence). Every parameter is used; there is no constant return.
def isValidWitness (inst : Instance) (w : Witness) : Prop :=
  match inst.kind with
  | InstanceKind.lattice =>
      w.evidence * w.claimed % inst.modulus = 1 ∧ w.claimed ≤ inst.dim
  | InstanceKind.cipher =>
      w.evidence + w.claimed = inst.modulus ∧ w.claimed ≤ inst.dim

-- Decidable reflection of the predicate, proved (not assumed).
def checkWitness (inst : Instance) (w : Witness) : Bool :=
  match inst.kind with
  | InstanceKind.lattice =>
      decide (w.evidence * w.claimed % inst.modulus = 1) && decide (w.claimed ≤ inst.dim)
  | InstanceKind.cipher =>
      decide (w.evidence + w.claimed = inst.modulus) && decide (w.claimed ≤ inst.dim)

theorem checkWitness_eq (inst : Instance) (w : Witness) :
    checkWitness inst w = true ↔ isValidWitness inst w := by
  cases h : inst.kind <;> simp [checkWitness, isValidWitness, h]

-- Constraint 1: the candidate-reduction step uses both its arguments.
def step (st : State) (resp : OracleResponse) : State :=
  { stepsUsed := st.stepsUsed + 1, candidate := resp.proposal, seed := resp.nextSeed }

def initialState (inst : Instance) : State :=
  { stepsUsed := 0, candidate := none, seed := inst.dim }

-- The bounded search. Fuel is the budget: structural recursion on fuel
-- is the termination argument (no separate termination hypothesis).
def search (inst : Instance) (fuel : Nat) (st : State) : Option Witness :=
  match fuel, inst.oracle st with
  | 0, _ => none
  | fuel + 1, resp =>
      match resp.proposal with
      | some w => if checkWitness inst w then some w else search inst fuel (step st resp)
      | none => search inst fuel (step st resp)

-- Constraint 2: the specified signature.
def runProcedure (inst : Instance) (budget : Nat) : Option Witness :=
  search inst budget (initialState inst)

-- Constraint 2, soundness: every returned witness is valid.
theorem search_sound (inst : Instance) (fuel : Nat) (st : State) (w : Witness) :
    search inst fuel st = some w → isValidWitness inst w := by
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
              by_cases hc : checkWitness inst w' = true
              · simp only [hc, if_true] at h
                injection h with hw
                subst hw
                exact (checkWitness_eq inst w').mp hc
              · simp only [hc, if_false] at h
                exact ih _ h

theorem runProcedure_sound (inst : Instance) (budget : Nat) (w : Witness) :
    runProcedure inst budget = some w → isValidWitness inst w :=
  search_sound inst budget (initialState inst) w

-- One-budget extension: a witness found within f is still found within f+1.
theorem search_extend (inst : Instance) (f : Nat) (st : State) (w : Witness) :
    search inst f st = some w → search inst (f + 1) st = some w := by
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
              by_cases hc : checkWitness inst w' = true
              · simp only [hc, if_true] at h ⊢
                exact h
              · simp only [hc, if_false] at h ⊢
                exact ih _ h

-- Constraint 2, budget monotonicity: more budget never loses a witness.
theorem search_mono (inst : Instance) (f g : Nat) (st : State) (w : Witness) :
    f ≤ g → search inst f st = some w → search inst g st = some w := by
  intro hfg h
  obtain ⟨k, rfl⟩ := Nat.exists_eq_add_of_le hfg
  clear hfg
  induction k with
  | zero => simpa using h
  | succ k ih => exact search_extend inst (f + k) st w ih

theorem runProcedure_mono (inst : Instance) (b₁ b₂ : Nat) (w : Witness) :
    b₁ ≤ b₂ → runProcedure inst b₁ = some w → runProcedure inst b₂ = some w :=
  search_mono inst b₁ b₂ (initialState inst) w

-- Constraint 3: concrete decidable fixture. The oracle proposes the
-- valid witness ⟨claimed := 2, evidence := 4⟩ at the first step:
-- 4 * 2 % 7 = 1 and 2 ≤ 2, so it is valid for the lattice instance
-- with dim 2 and modulus 7, and the procedure returns it within budget 1.
def fixtureOracle : State → OracleResponse
  | st => { nextSeed := st.seed + 1,
            proposal := if st.stepsUsed = 0 then some ⟨2, 4⟩ else none }

def inst₀ : Instance :=
  { kind := InstanceKind.lattice, dim := 2, modulus := 7, oracle := fixtureOracle }

theorem fixture_some : runProcedure inst₀ 1 = some ⟨2, 4⟩ := by rfl

theorem fixture_valid : isValidWitness inst₀ ⟨2, 4⟩ := ⟨rfl, Nat.le_refl 2⟩

-- The procedure is not a constant dummy return: an oracle that never
-- proposes yields none at every budget.
def silentOracle : State → OracleResponse
  | st => { nextSeed := st.seed + 1, proposal := none }

def instSilent : Instance :=
  { kind := InstanceKind.lattice, dim := 2, modulus := 7, oracle := silentOracle }

theorem fixture_none : runProcedure instSilent 5 = none := by rfl

#print axioms fixture_some
#print axioms fixture_valid
#print axioms fixture_none
#print axioms checkWitness_eq
#print axioms runProcedure_sound
#print axioms runProcedure_mono
#print axioms search_sound
#print axioms search_mono
#print axioms search_extend
