import Std

/- New standalone candidate, not a patch to the unavailable original. -/
namespace Math003Procedure

/-- Budget counts candidate checks, not the cost of constructing the list. -/
def runProcedure {W : Type} (check : W → Bool) : Nat → List W → Option W
  | 0, _ => none
  | _ + 1, [] => none
  | n + 1, w :: ws =>
    match check w with
    | true => some w
    | false => runProcedure check n ws

theorem sound {W : Type} (check : W → Bool) (Valid : W → Prop)
    (checker_sound : ∀ w, check w = true → Valid w) :
    ∀ n ws w, runProcedure check n ws = some w → Valid w := by
  intro n
  induction n with
  | zero =>
    intro ws w h
    cases h
  | succ n ih =>
    intro ws w h
    cases ws with
    | nil => cases h
    | cons x xs =>
      cases hx : check x with
      | false =>
        rw [runProcedure, hx] at h
        exact ih xs w h
      | true =>
        rw [runProcedure, hx] at h
        cases h
        exact checker_sound w hx

theorem budget_mono {W : Type} (check : W → Bool) :
    ∀ n extra ws w, runProcedure check n ws = some w →
      runProcedure check (n + extra) ws = some w := by
  intro n
  induction n with
  | zero =>
    intro extra ws w h
    cases h
  | succ n ih =>
    intro extra ws w h
    cases ws with
    | nil => cases h
    | cons x xs =>
      cases hx : check x with
      | false =>
        rw [runProcedure, hx] at h
        rw [Nat.succ_add, runProcedure, hx]
        exact ih extra xs w h
      | true =>
        rw [runProcedure, hx] at h
        rw [Nat.succ_add, runProcedure, hx]
        exact h

theorem in_domain {W : Type} (check : W → Bool) :
    ∀ n ws w, runProcedure check n ws = some w → w ∈ ws := by
  intro n
  induction n with
  | zero =>
    intro ws w h
    cases h
  | succ n ih =>
    intro ws w h
    cases ws with
    | nil => cases h
    | cons x xs =>
      cases hx : check x with
      | false =>
        rw [runProcedure, hx] at h
        exact List.Mem.tail x (ih xs w h)
      | true =>
        rw [runProcedure, hx] at h
        cases h
        exact List.Mem.head xs

#print axioms sound
#print axioms budget_mono
#print axioms in_domain
end Math003Procedure
