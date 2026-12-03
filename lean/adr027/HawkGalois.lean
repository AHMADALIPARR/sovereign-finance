import HawkAutoOracle
import Math003Procedure

namespace HawkGalois
open HawkAutoOracle

/-- X^e reduced modulo X^n + 1, for positive n. -/
def signedPower (n e : Nat) : Nat × Int :=
  (e % n, if (e / n) % 2 = 0 then 1 else -1)

def mulMonomial (n : Nat) (a b : Nat × Int) : Nat × Int :=
  let r := signedPower n (a.1 + b.1)
  (r.1, a.2 * b.2 * r.2)

def mapMonomial (n k : Nat) (a : Nat × Int) : Nat × Int :=
  let r := signedPower n (k * a.1)
  (r.1, a.2 * r.2)

/-- Column j contains the image of X^j under X ↦ X^k. -/
def galoisMatrix (n k : Nat) : Mat :=
  (List.range n).map fun i =>
    (List.range n).map fun j =>
      let r := signedPower n (k * j)
      if i = r.1 then r.2 else 0

def candidate (n k kinv : Nat) : Candidate :=
  ⟨galoisMatrix n k, galoisMatrix n kinv⟩

/-- Enumerate cyclotomic substitutions whose exponents are inverse mod 2n.
    This is not an exhaustive enumeration of all lattice isometries. -/
def domain (n : Nat) : List Candidate :=
  if n = 0 then [] else
    (List.range (2*n)).flatMap fun k =>
      ((List.range (2*n)).filter fun l => (k*l) % (2*n) == 1).map
        fun l => candidate n k l

def search (n : Nat) (G : Mat) (fuel : Nat) : Option Candidate :=
  Math003Procedure.runProcedure (check n G) fuel (domain n)

theorem search_sound (n : Nat) (G : Mat) (fuel : Nat) (w : Candidate)
    (h : search n G fuel = some w) : Valid n G w :=
  Math003Procedure.sound (check n G) (Valid n G)
    (check_sound n G) fuel (domain n) w h

theorem search_budget_mono (n : Nat) (G : Mat) (fuel extra : Nat) (w : Candidate)
    (h : search n G fuel = some w) : search n G (fuel + extra) = some w :=
  Math003Procedure.budget_mono (check n G) fuel extra (domain n) w h

/-- Exact basis multiplication test for X ↦ X³ in Z[X]/(X⁴+1).
    This finite theorem covers all sixteen pairs of basis monomials. -/
theorem galois3_basis_mul : ∀ i j : Fin 4,
    mapMonomial 4 3 (mulMonomial 4 (i.val, 1) (j.val, 1)) =
    mulMonomial 4 (mapMonomial 4 3 (i.val, 1))
      (mapMonomial 4 3 (j.val, 1)) := by decide

theorem galois3_gram : Valid 4 (identity 4) (candidate 4 3 3) := by decide

example : search 4 (identity 4) 0 = none := by decide
example : search 4 (identity 4) 1 = none := by decide
example : search 4 (identity 4) 2 = some (candidate 4 3 3) := by decide

-- Linear scaling is not multiplication-preserving, even on Z.
theorem double_not_multiplicative : ¬ ∀ x y : Int,
    2 * (x*y) = (2*x)*(2*y) := by
  intro h
  exact (by decide : ¬ (2 * ((1:Int)*1) = (2*1)*(2*1))) (h 1 1)

#print axioms search_sound
#print axioms search_budget_mono
#print axioms galois3_basis_mul
#print axioms galois3_gram
#print axioms double_not_multiplicative
end HawkGalois
