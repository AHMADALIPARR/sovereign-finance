namespace AlgebraIdentities

theorem sq_add_one (x : Real) : (x + 1)^2 = x^2 + 2*x + 1 := by
  ring

theorem diff_of_squares (x y : Real) : (x - y) * (x + y) = x^2 - y^2 := by
  ring

theorem cube_add_one (x : Real) : (x + 1)^3 = x^3 + 3*x^2 + 3*x + 1 := by
  ring

theorem sophie_germain (x y : Real) : x^4 + 4*y^4 = (x^2 + 2*y^2 + 2*x*y) * (x^2 + 2*y^2 - 2*x*y) := by
  ring

end AlgebraIdentities
