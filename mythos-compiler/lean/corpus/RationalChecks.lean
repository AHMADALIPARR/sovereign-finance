namespace RationalChecks

theorem cancel_linear (x : Real) (hx : x ≠ 1) : (x^2 - 1) / (x - 1) = x + 1 := by
  field_simp

theorem false_freshman_dream (x y : Real) : (x + y)^2 = x^2 + y^2 := by
  ring

end RationalChecks
