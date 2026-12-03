import Mathlib
import HawkGalois

namespace CyclotomicGalois
open HawkGalois

/-- The sign in `signedPower` is `(-1) ^ (e / n)`. -/
theorem sign_pow (e n : Nat) :
    (if (e / n) % 2 = 0 then (1 : Int) else -1) = (-1 : Int) ^ (e / n) := by
  by_cases h : (e / n) % 2 = 0
  · rw [if_pos h]
    have hev : Even (e / n) := Nat.even_iff.mpr h
    exact (Even.neg_one_pow hev).symm
  · rw [if_neg h]
    have h1 : (e / n) % 2 = 1 := (Nat.mod_two_eq_zero_or_one (e / n)).resolve_left h
    have hod : Odd (e / n) := Nat.odd_iff.mpr h1
    exact (Odd.neg_one_pow hod).symm

/-- Division of a scaled exponent: `(k * x) / n` splits into the scaled
    quotient plus the division of the scaled remainder. -/
theorem div_mul_add (n k x : Nat) (hn : 0 < n) :
    (k * x) / n = k * (x / n) + (k * (x % n)) / n := by
  have hx : x = n * (x / n) + x % n := (Nat.div_add_mod x n).symm
  have hkr : k * (x % n) = n * ((k * (x % n)) / n) + (k * (x % n)) % n :=
    (Nat.div_add_mod _ n).symm
  have hmod : (k * x) % n = (k * (x % n)) % n := by
    rw [Nat.mul_mod, Nat.mul_mod, Nat.mod_mod]
  have h1 : k * x = n * ((k * x) / n) + (k * x) % n := (Nat.div_add_mod _ n).symm
  have h2 : k * x = n * (k * (x / n) + (k * (x % n)) / n) + (k * (x % n)) % n := by
    calc k * x = k * (n * (x / n) + x % n) := by rw [hx]
      _ = n * (k * (x / n)) + k * (x % n) := by ring
      _ = n * (k * (x / n)) + (n * ((k * (x % n)) / n) + (k * (x % n)) % n) := by rw [hkr]
      _ = n * (k * (x / n) + (k * (x % n)) / n) + (k * (x % n)) % n := by ring
  have h3 : n * ((k * x) / n) + (k * (x % n)) % n
      = n * (k * (x / n) + (k * (x % n)) / n) + (k * (x % n)) % n := by
    rw [← hmod, ← h1]
    exact h2
  have h4 := Nat.add_right_cancel h3
  exact Nat.eq_of_mul_eq_mul_left hn h4

/-- Division of a sum: the quotient splits into the two quotients plus the
    division of the summed remainders. -/
theorem div_add (n x y : Nat) (hn : 0 < n) :
    (x + y) / n = x / n + y / n + (x % n + y % n) / n := by
  have hx : x = n * (x / n) + x % n := (Nat.div_add_mod x n).symm
  have hy : y = n * (y / n) + y % n := (Nat.div_add_mod y n).symm
  have hr : x % n + y % n = n * ((x % n + y % n) / n) + (x % n + y % n) % n :=
    (Nat.div_add_mod _ n).symm
  have hlt : (x % n + y % n) % n < n := Nat.mod_lt _ hn
  have hsum : x + y = n * (x / n + y / n + (x % n + y % n) / n)
      + (x % n + y % n) % n := by
    calc x + y = (n * (x / n) + x % n) + (n * (y / n) + y % n) := by rw [hx, hy]
      _ = n * (x / n + y / n) + (x % n + y % n) := by ring
      _ = n * (x / n + y / n)
          + (n * ((x % n + y % n) / n) + (x % n + y % n) % n) := by rw [hr]
      _ = n * (x / n + y / n + (x % n + y % n) / n) + (x % n + y % n) % n := by ring
  rw [hsum, Nat.add_comm (n * _) _, Nat.add_mul_div_left _ _ hn,
    Nat.div_eq_of_lt hlt, Nat.zero_add]

/-- Scaled division of a sum. -/
theorem div_mul_add' (n k a b : Nat) (hn : 0 < n) :
    (k * (a + b)) / n = (k * a) / n + (k * b) / n + ((k * a) % n + (k * b) % n) / n := by
  rw [Nat.mul_add, div_add n _ _ hn]

/-- The sign identity behind the monomial homomorphism: for odd `k` the two
    sign exponents differ by `(k - 1) * ((a + b) / n)`, an even number. -/
theorem sign_hom (n k a b : Nat) (hn : 0 < n) (hk : Odd k) :
    (-1 : Int) ^ ((a + b) / n + (k * ((a + b) % n)) / n)
      = (-1 : Int) ^ ((k * a) / n + (k * b) / n
        + ((k * a) % n + (k * b) % n) / n) := by
  obtain ⟨m, hm⟩ := hk
  have hI := div_mul_add n k (a + b) hn
  have hII := div_mul_add' n k a b hn
  have hkq : k * ((a + b) / n) = (a + b) / n + 2 * (m * ((a + b) / n)) := by
    rw [hm]; ring
  have hkey : (k * a) / n + (k * b) / n + ((k * a) % n + (k * b) % n) / n
      = ((a + b) / n + (k * ((a + b) % n)) / n) + 2 * (m * ((a + b) / n)) := by
    rw [← hII, hI, hkq]; ring
  rw [hkey, pow_add, pow_mul]
  norm_num

end CyclotomicGalois
