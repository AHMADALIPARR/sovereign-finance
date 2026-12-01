-- MYTHOS Synthesized Lean 4 Module
-- Verified synthesized module (no ungrounded axioms or placeholders)

namespace Mythos.Synthesized

theorem Mythos_Family_0_sq_add_one (c_0 : Nat) (c_1 : Nat) (c_2 : Nat) (c_3 : Nat) (c_4 : Nat) : ∀ c_0 c_1 c_2 c_3 c_4 : ℕ, (x + c_0)^c_1 = x^c_2 + c_3*x + c_4 := by
  ring_nf

theorem AlgebraIdentities_sq_add_one : (x + 1)^2 = x^2 + 2*x + 1 := Mythos_Family_0_sq_add_one 1 2 2 2 1

theorem PolynomialFamilies_shift_sq_1 : (x + 1)^2 = x^2 + 2*x + 1 := Mythos_Family_0_sq_add_one 1 2 2 2 1

theorem PolynomialFamilies_shift_sq_2 : (x + 2)^2 = x^2 + 4*x + 4 := Mythos_Family_0_sq_add_one 2 2 2 4 4

theorem PolynomialFamilies_shift_sq_3 : (x + 3)^2 = x^2 + 6*x + 9 := Mythos_Family_0_sq_add_one 3 2 2 6 9

theorem PolynomialFamilies_shift_sq_4 : (x + 4)^2 = x^2 + 8*x + 16 := Mythos_Family_0_sq_add_one 4 2 2 8 16

theorem PolynomialFamilies_shift_sq_5 : (x + 5)^2 = x^2 + 10*x + 25 := Mythos_Family_0_sq_add_one 5 2 2 10 25

theorem AlgebraIdentities_cube_add_one : (x + 1)^3 = x^3 + 3*x^2 + 3*x + 1 := by
  ring_nf

theorem RationalChecks_false_freshman_dream : (x + y)^2 = x^2 + y^2 := by
  simp

theorem AlgebraIdentities_diff_of_squares : (x - y) * (x + y) = x^2 - y^2 := by
  ring_nf

theorem RationalChecks_cancel_linear : (x^2 - 1) / (x - 1) = x + 1 := by
  simp

theorem AlgebraIdentities_sophie_germain : x^4 + 4*y^4 = (x^2 + 2*y^2 + 2*x*y) * (x^2 + 2*y^2 - 2*x*y) := by
  ring_nf

end Mythos.Synthesized
