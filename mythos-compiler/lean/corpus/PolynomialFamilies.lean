namespace PolynomialFamilies

theorem shift_sq_1 (x : Nat) : (x + 1)^2 = x^2 + 2*x + 1 := by
  ring

theorem shift_sq_2 (x : Nat) : (x + 2)^2 = x^2 + 4*x + 4 := by
  ring

theorem shift_sq_3 (x : Nat) : (x + 3)^2 = x^2 + 6*x + 9 := by
  ring

theorem shift_sq_4 (x : Nat) : (x + 4)^2 = x^2 + 8*x + 16 := by
  ring

theorem shift_sq_5 (x : Nat) : (x + 5)^2 = x^2 + 10*x + 25 := by
  ring

end PolynomialFamilies
