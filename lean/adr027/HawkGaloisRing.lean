import Mathlib.Tactic.Ring

/- Concrete rank-four coefficient ring model. This companion requires Mathlib.
   The general-degree quotient and arbitrary Gram correspondence are not asserted. -/
namespace HawkGaloisRing
structure P4 where
  a : Int
  b : Int
  c : Int
  d : Int
  deriving DecidableEq

def add (x y : P4) : P4 := ⟨x.a+y.a, x.b+y.b, x.c+y.c, x.d+y.d⟩
def mul (x y : P4) : P4 :=
  ⟨x.a*y.a-x.b*y.d-x.c*y.c-x.d*y.b,
   x.a*y.b+x.b*y.a-x.c*y.d-x.d*y.c,
   x.a*y.c+x.b*y.b+x.c*y.a-x.d*y.d,
   x.a*y.d+x.b*y.c+x.c*y.b+x.d*y.a⟩

def one : P4 := ⟨1,0,0,0⟩
-- X³ ↦ X⁹ = X; X² ↦ X⁶ = -X².
def sigma (x : P4) : P4 := ⟨x.a,x.d,-x.c,x.b⟩

def dot (x y : P4) : Int := x.a*y.a+x.b*y.b+x.c*y.c+x.d*y.d

theorem sigma_add (x y : P4) : sigma (add x y) = add (sigma x) (sigma y) := by
  cases x; cases y
  simp only [sigma, add]
  congr 1 <;> ring

theorem sigma_mul (x y : P4) : sigma (mul x y) = mul (sigma x) (sigma y) := by
  cases x; cases y
  simp only [sigma, mul]
  congr 1 <;> ring

theorem sigma_one : sigma one = one := by decide

theorem sigma_involutive (x : P4) : sigma (sigma x) = x := by
  cases x
  simp only [sigma]
  congr 1 <;> ring

theorem sigma_dot (x y : P4) : dot (sigma x) (sigma y) = dot x y := by
  cases x; cases y
  simp only [sigma, dot]
  ring

#print axioms sigma_add
#print axioms sigma_mul
#print axioms sigma_one
#print axioms sigma_involutive
#print axioms sigma_dot
end HawkGaloisRing
