import Std

/-
Integral Gram-form automorphism certificate checker.
This is a generic mathematical interface for a supplied Gram matrix,
not a claim about HAWK parameters, security or key recovery.
The caller must establish the provenance and positive definiteness of G.
All products use exact integer arithmetic and checked square dimensions.
-/
namespace HawkAutoOracle

abbrev Mat := List (List Int)

structure Candidate where
  transform : Mat
  inverse : Mat
  deriving Repr, DecidableEq

def entry (M : Mat) (i j : Nat) : Int :=
  (((M[i]?).getD [])[j]?).getD 0

def square (n : Nat) (M : Mat) : Bool :=
  decide (M.length = n) && M.all (fun row => decide (row.length = n))

def identity (n : Nat) : Mat :=
  (List.range n).map (fun i =>
    (List.range n).map (fun j => if i = j then 1 else 0))

def transpose (n : Nat) (M : Mat) : Mat :=
  (List.range n).map (fun i =>
    (List.range n).map (fun j => entry M j i))

def mul (n : Nat) (A B : Mat) : Mat :=
  (List.range n).map (fun i =>
    (List.range n).map (fun j =>
      (List.range n).foldl
        (fun acc k => acc + entry A i k * entry B k j) 0))

-- Each candidate supplies an integral inverse as well as a transformation.
-- The shape constraints make the zero fallback in entry unreachable for
-- the bounded matrix operations on admitted inputs.
def Valid (n : Nat) (G : Mat) (c : Candidate) : Prop :=
  n ≠ 0 ∧
  square n G = true ∧
  square n c.transform = true ∧
  square n c.inverse = true ∧
  transpose n G = G ∧
  mul n c.transform c.inverse = identity n ∧
  mul n c.inverse c.transform = identity n ∧
  mul n (mul n (transpose n c.transform) G) c.transform = G ∧
  c.transform ≠ identity n

instance validDecidable (n : Nat) (G : Mat) (c : Candidate) :
    Decidable (Valid n G c) := by
  unfold Valid
  infer_instance

def check (n : Nat) (G : Mat) (c : Candidate) : Bool :=
  decide (Valid n G c)

theorem check_sound (n : Nat) (G : Mat) (c : Candidate)
    (h : check n G c = true) : Valid n G c :=
  of_decide_eq_true h

theorem check_complete (n : Nat) (G : Mat) (c : Candidate)
    (h : Valid n G c) : check n G c = true :=
  decide_eq_true h

-- Bounded selection over caller-provided candidates. No claim that this
-- list exhausts the lattice automorphism group.
def firstValid (n : Nat) (G : Mat) : List Candidate → Option Candidate
  | [] => none
  | c :: cs =>
    match check n G c with
    | true => some c
    | false => firstValid n G cs

theorem firstValid_sound (n : Nat) (G : Mat) :
    ∀ (cs : List Candidate) (w : Candidate),
      firstValid n G cs = some w → Valid n G w := by
  intro cs
  induction cs with
  | nil =>
    intro w h
    cases h
  | cons c cs ih =>
    intro w h
    cases hc : check n G c with
    | false =>
      have h' : firstValid n G cs = some w := by
        simpa only [firstValid, hc] using h
      exact ih w h'
    | true =>
      have h' : some c = some w := by
        simpa only [firstValid, hc] using h
      cases h'
      exact check_sound n G c hc

-- Positive and negative controls; these are not HAWK instances.
def controlG : Mat := [[2, 0], [0, 3]]
def signChange : Candidate := ⟨[[-1, 0], [0, 1]], [[-1, 0], [0, 1]]⟩
def trivialCandidate : Candidate := ⟨identity 2, identity 2⟩
def badInverse : Candidate := ⟨signChange.transform, identity 2⟩

example : check 2 controlG signChange = true := by decide
example : check 2 controlG trivialCandidate = false := by decide
example : check 2 controlG badInverse = false := by decide
example : check 2 [[2]] signChange = false := by decide

#print axioms check_sound
#print axioms check_complete
#print axioms firstValid_sound

end HawkAutoOracle
