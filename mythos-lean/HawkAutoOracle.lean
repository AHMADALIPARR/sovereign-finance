-- HawkAutoOracle.lean
-- Concrete HAWK oracle (hawkAutoOracle) + witness for MATH-003.
-- Ahmad, 2026-12-02 23:18-23:19 PST. Core Lean 4 only, no imports.
--
-- Ring R = Z[x]/(x^256+1). A polynomial is a coefficient function
--   Poly := Nat -> Int
-- (only values at 0..255 are used; every check quantifies over
-- List.range 256, so behaviour outside that range is irrelevant).
-- A candidate automorphism τ is given by its values on the basis:
--   τ : Nat -> Poly, τ k = image of x^k (k < 256).
-- Checks (decidable, Bool):
--   endoCheck τ : τ k = (τ 1)^k for all k < 256, and τ 0 = 1.
--   gramCheck τ : dot (τ i) (τ j) = (if i = j then 1 else 0) for i, j < 256.
-- Witness predicate: τ ≠ id ∧ endo ∧ gram.
-- Fixtures: τ₊ (x ↦ -x) VALID; τ₋ (x ↦ 2x) INVALID (Gram fails at (1,1)).
--
-- ADR-020 CORRECTION (2026-12-03): τ₋ passes the monomial-preservation
-- check endoCheck, but it is NOT a ring endomorphism: it is a Z-linear
-- endomorphism only (diagonal, τ(x^k) = 2^k • x^k). It fails descent to
-- the quotient: τ(x·x^255) = τ(-1) = -1, but τ(x)·τ(x^255) = -2^256
-- (see tauNeg_not_ring_endo). The monomial-preservation check is
-- NECESSARY but NOT SUFFICIENT for a ring endomorphism of R — it does
-- not test the relation x^256 = -1. The Gram-isometry rejection of τ₋
-- (tauNeg_invalid) is unaffected and is preserved.
--
-- SCOPE: this file is the concrete oracle + witness layer. Wiring it
-- into runProcedure needs the polymorphic-kernel refactor (the kernel's
-- Witness type is a Nat pair and does not fit a τ map); that wiring is
-- a named next step, NOT done by fiat. The fixture theorems here are
-- proved symbolically through the diagonal-map lemmas, not by kernel
-- evaluation of the 256x256 checks (kernel evaluation of the full
-- checks is infeasible; the Bool checks are the executable oracle).

def polyDim : Nat := 256

abbrev Poly := Nat → Int

def polyAdd (a b : Poly) : Poly := fun k => a k + b k

/-- Negacyclic convolution: x^256 = -1, so coefficients wrap with a
    sign flip. result[k] = Σ_{i≤k} a i * b (k-i) - Σ_{i>k} a i * b (k+256-i). -/
def polyMul (a b : Poly) : Poly := fun k =>
  if k < 256 then
    ((List.range 256).map fun i =>
      if i ≤ k then a i * b (k - i)
      else - (a i * b (k + 256 - i))).sum
  else 0

/-- Coefficient dot product (the Gram form on the standard basis). -/
def polyDot (a b : Poly) : Int :=
  ((List.range 256).map fun i => a i * b i).sum

/-- Standard basis vector e_k (coefficient 1 at k, 0 elsewhere). -/
def basisPoly (k : Nat) : Poly := fun i => if i = k then 1 else 0

def onePoly : Poly := basisPoly 0

def scalePoly (c : Int) (p : Poly) : Poly := fun i => c * p i

def polyPow (a : Poly) : Nat → Poly
  | 0 => onePoly
  | n + 1 => polyMul a (polyPow a n)

def polyEq (a b : Poly) : Bool :=
  (List.range 256).all fun i => a i == b i

/-- Endomorphism check: τ k = (τ 1)^k for all k < 256, and τ 0 = 1. -/
def endoCheck (τ : Nat → Poly) : Bool :=
  ((List.range 256).all fun k => polyEq (τ k) (polyPow (τ 1) k))
    && polyEq (τ 0) onePoly

/-- Gram-isometry check on basis generators. -/
def gramCheck (τ : Nat → Poly) : Bool :=
  ((List.range 256).all fun i =>
    (List.range 256).all fun j =>
      polyDot (τ i) (τ j) == (if i = j then 1 else 0))

/-- The MATH-003 witness predicate for a HAWK candidate: non-trivial
    automorphism with exact basis Gram invariance. -/
def hawkValid (τ : Nat → Poly) : Prop :=
  τ ≠ (fun k => basisPoly k) ∧ endoCheck τ = true ∧ gramCheck τ = true

/-! ### List-sum helpers (core Lean has no List.sum_append / List.map_congr) -/

theorem sum_append' {l₁ l₂ : List Int} :
    (l₁ ++ l₂).sum = l₁.sum + l₂.sum := by
  induction l₁ with
  | nil => simp
  | cons a l₁ ih => simp [List.sum_cons, ih, Int.add_assoc]

theorem map_congr' {l : List Nat} {f g : Nat → Int}
    (h : ∀ t ∈ l, f t = g t) : l.map f = l.map g := by
  induction l with
  | nil => rfl
  | cons a l ih =>
      simp only [List.map_cons]
      rw [h a (List.mem_cons.mpr (Or.inl rfl)),
          ih (fun t ht => h t (List.mem_cons.mpr (Or.inr ht)))]

theorem sum_map_mul_left {l : List Nat} {c : Int} {f : Nat → Int} :
    ((l.map fun i => c * f i)).sum = c * (l.map f).sum := by
  induction l with
  | nil => simp
  | cons a l ih =>
      simp only [List.map_cons, List.sum_cons, ih]
      rw [Int.mul_add]

theorem sum_map_eq_zero_of_mem {l : List Nat} {g : Nat → Int}
    (h : ∀ t ∈ l, g t = 0) :
    (l.map g).sum = 0 := by
  induction l with
  | nil => rfl
  | cons a l ih =>
      simp only [List.map_cons, List.sum_cons]
      rw [h a (List.mem_cons.mpr (Or.inl rfl)),
          ih (fun t ht => h t (List.mem_cons.mpr (Or.inr ht)))]
      rfl

/-- A sum over `List.range n` with a single possibly-nonzero term. -/
theorem sum_range_single {f : Nat → Int} {k n : Nat} (hk : k < n) :
    ((List.range n).map fun t => if t = k then f t else 0).sum = f k := by
  induction n with
  | zero => exact absurd hk (Nat.not_lt_zero k)
  | succ n ih =>
      rw [List.range_succ, List.map_append, sum_append']
      by_cases hkn : k = n
      · subst hkn
        have hz : ((List.range k).map fun t => if t = k then f t else 0).sum = 0 := by
          apply sum_map_eq_zero_of_mem
          intro t ht
          have htlt : t < k := List.mem_range.mp ht
          simp [Nat.ne_of_lt htlt]
        rw [hz]
        simp
      · have hkn' : n ≠ k := fun h => hkn h.symm
        have hlt : k < n := Nat.lt_of_le_of_ne (Nat.le_of_lt_succ hk) (Ne.symm hkn')
        rw [ih hlt]
        simp [hkn']

/-! ### Integer product rearrangements (core has no `ring`) -/

theorem mul_rearrange {c d p q : Int} :
    (c * p) * (d * q) = (c * d) * (p * q) := by
  calc (c * p) * (d * q)
      = c * (p * (d * q)) := Int.mul_assoc c p (d * q)
    _ = c * ((p * d) * q) := by rw [← Int.mul_assoc p d q]
    _ = c * ((d * p) * q) := by rw [Int.mul_comm p d]
    _ = c * (d * (p * q)) := by rw [Int.mul_assoc d p q]
    _ = (c * d) * (p * q) := (Int.mul_assoc c d (p * q)).symm

theorem mul_rearrange_neg {c d p q : Int} :
    -((c * p) * (d * q)) = (c * d) * (-(p * q)) := by
  rw [mul_rearrange, Int.mul_neg]

/-! ### Basis lemmas -/

/-- Dot product of two scaled basis vectors. -/
theorem polyDot_scale_basis {c d : Int} {i j : Nat}
    (hi : i < 256) (hj : j < 256) :
    polyDot (scalePoly c (basisPoly i)) (scalePoly d (basisPoly j))
      = if i = j then c * d else 0 := by
  unfold polyDot scalePoly basisPoly
  by_cases hij : i = j
  · subst hij
    have hmap : ((List.range 256).map fun t =>
        (c * (if t = i then 1 else 0)) * (d * (if t = i then 1 else 0)))
        = (List.range 256).map fun t => if t = i then c * d else 0 := by
      apply map_congr'
      intro t _
      by_cases ht : t = i <;> simp [ht, Int.mul_one, Int.mul_zero]
    rw [hmap, sum_range_single hi]
    simp
  · have hzero : ∀ t ∈ List.range 256,
        (c * (if t = i then 1 else 0)) * (d * (if t = j then 1 else 0)) = 0 := by
      intro t _
      by_cases ht : t = i
      · subst ht
        simp [hij]
      · simp [ht]
    rw [sum_map_eq_zero_of_mem hzero]
    simp [hij]

theorem scalePoly_one (p : Poly) : scalePoly 1 p = p := by
  funext i
  simp [scalePoly]

/-- Scalar pull-out through multiplication. -/
theorem polyMul_scale {c d : Int} {p q : Poly} :
    polyMul (scalePoly c p) (scalePoly d q) = scalePoly (c * d) (polyMul p q) := by
  funext m
  by_cases hm : m < 256
  · simp only [polyMul, hm, ↓reduceIte, scalePoly]
    have hmap : ((List.range 256).map fun i =>
        if i ≤ m then (c * p i) * (d * q (m - i))
        else - ((c * p i) * (d * q (m + 256 - i))))
        = (List.range 256).map fun i =>
          (c * d) * (if i ≤ m then p i * q (m - i)
            else - (p i * q (m + 256 - i))) := by
      apply map_congr'
      intro t _
      by_cases ht : t ≤ m
      · simp only [ht, ↓reduceIte]
        exact mul_rearrange
      · simp only [ht, ↓reduceIte]
        exact mul_rearrange_neg
    rw [hmap, sum_map_mul_left]
  · simp [polyMul, hm, scalePoly, Int.mul_zero]

/-- e_1 * e_k = e_{k+1} for k+1 < 256 (no wrap). -/
theorem mul_basis_one {k : Nat} (hk : k + 1 < 256) :
    polyMul (basisPoly 1) (basisPoly k) = basisPoly (k + 1) := by
  funext m
  by_cases hm : m < 256
  · simp only [polyMul, hm, ↓reduceIte, basisPoly]
    -- The convolution sum has its only possibly-nonzero term at i = 1.
    have hmap : ((List.range 256).map fun i =>
        if i ≤ m then (if i = 1 then 1 else 0) * (if m - i = k then 1 else 0)
        else - ((if i = 1 then 1 else 0) * (if m + 256 - i = k then 1 else 0)))
        = (List.range 256).map fun i =>
          if i = 1 then
            (if 1 ≤ m then (if m - 1 = k then 1 else 0)
             else - (if m + 256 - 1 = k then 1 else 0))
          else 0 := by
      apply map_congr'
      intro t _
      by_cases ht : t = 1
      · subst ht
        simp
      · simp [ht]
    rw [hmap, sum_range_single (by decide : (1 : Nat) < 256)]
    by_cases hmk : m = k + 1
    · subst hmk
      have h1m : 1 ≤ k + 1 := by omega
      have hsub : k + 1 - 1 = k := Nat.add_sub_cancel k 1
      simp [h1m, hsub]
    · by_cases hle : 1 ≤ m
      · have hne : m - 1 ≠ k := by intro h; exact hmk (by omega)
        simp [hle, hne, hmk]
      · have hm0 : m = 0 := by omega
        subst hm0
        have hk255 : (255 : Nat) ≠ k := by omega
        have h0 : (0 : Nat) ≠ k + 1 := by omega
        simp [hk255, h0]
  · simp only [polyMul, hm, ↓reduceIte, basisPoly]
    have hmk : m ≠ k + 1 := by omega
    simp [hmk]

/-- (c • e_1)^k = c^k • e_k for k < 256. -/
theorem scale_pow_basis {c : Int} {k : Nat} (hk : k < 256) :
    polyPow (scalePoly c (basisPoly 1)) k = scalePoly (c ^ k) (basisPoly k) := by
  induction k with
  | zero =>
      simp [polyPow, onePoly, scalePoly_one, Int.pow_zero]
  | succ k ih =>
      have hk' : k < 256 := Nat.lt_of_succ_lt hk
      have hk1 : k + 1 < 256 := hk
      rw [show polyPow (scalePoly c (basisPoly 1)) (k + 1)
          = polyMul (scalePoly c (basisPoly 1))
              (polyPow (scalePoly c (basisPoly 1)) k) from rfl,
        ih hk', polyMul_scale, mul_basis_one hk1,
        show c * c ^ k = c ^ (k + 1) from
          (Int.mul_comm c (c ^ k)).trans (Int.pow_succ c k).symm]

/-- x^2 = x * x (core has no `pow_two`). -/
theorem pow_two (x : Int) : x ^ 2 = x * x := by
  rw [show (2 : Nat) = 1 + 1 from rfl, Int.pow_succ,
      show (1 : Nat) = 0 + 1 from rfl, Int.pow_succ, Int.pow_zero, Int.one_mul]

/-- (-1)^i squared is 1. -/
theorem neg_one_pow_sq (i : Nat) : ((-1 : Int) ^ i) ^ 2 = 1 := by
  induction i with
  | zero => decide
  | succ k ih =>
      have h1 : ((-1 : Int) * (-1)) = 1 := by decide
      rw [Int.pow_succ (-1) k, pow_two, mul_rearrange, ← pow_two, ih, h1, Int.mul_one]

/-! ### Basis multiplication law (with negacyclic wrap) -/

/-- Product of two basis vectors: e_i * e_j = e_{i+j} when i+j < 256,
    and -e_{i+j-256} when the product wraps past x^256 = -1. -/
theorem polyMul_basis {i j : Nat} (hi : i < 256) (hj : j < 256) :
    polyMul (basisPoly i) (basisPoly j)
      = if i + j < 256 then basisPoly (i + j)
        else scalePoly (-1) (basisPoly (i + j - 256)) := by
  funext m
  by_cases hm : m < 256
  · simp only [polyMul, hm, ↓reduceIte, basisPoly]
    -- The convolution sum has its only possibly-nonzero term at t = i.
    have hmap : ((List.range 256).map fun t =>
        if t ≤ m then (if t = i then 1 else 0) * (if m - t = j then 1 else 0)
        else - ((if t = i then 1 else 0) * (if m + 256 - t = j then 1 else 0)))
        = (List.range 256).map fun t =>
          if t = i then
            (if i ≤ m then (if m - i = j then 1 else 0)
             else - (if m + 256 - i = j then 1 else 0))
          else 0 := by
      apply map_congr'
      intro t _
      by_cases ht : t = i
      · subst ht
        simp
      · simp [ht]
    rw [hmap, sum_range_single hi]
    by_cases hij : i + j < 256
    · simp only [hij, ↓reduceIte]
      by_cases him : i ≤ m
      · simp only [him, ↓reduceIte]
        by_cases hmj : m - i = j
        · have hmeq : m = i + j := by omega
          have hsub : i + j - i = j := by omega
          simp [hmeq, basisPoly, hsub]
        · have hne : m ≠ i + j := by omega
          simp [hne, hmj, basisPoly]
      · simp only [him, ↓reduceIte]
        have hne1 : m + 256 - i ≠ j := by omega
        have hne2 : m ≠ i + j := by omega
        simp [hne1, hne2, basisPoly]
    · simp only [hij, ↓reduceIte]
      by_cases him : i ≤ m
      · simp only [him, ↓reduceIte]
        have hne1 : m - i ≠ j := by omega
        have hne2 : m ≠ i + j - 256 := by omega
        simp [hne1, hne2, scalePoly, basisPoly]
      · simp only [him, ↓reduceIte]
        by_cases hmj : m + 256 - i = j
        · have hmeq : m = i + j - 256 := by omega
          have hsub : i + j - 256 + 256 - i = j := by omega
          simp [hmeq, scalePoly, basisPoly, hsub]
        · have hne : m ≠ i + j - 256 := by omega
          simp [hmj, hne, scalePoly, basisPoly]
  · simp only [polyMul, hm, ↓reduceIte]
    by_cases hij : i + j < 256
    · simp only [hij, ↓reduceIte, basisPoly]
      have hne : m ≠ i + j := by omega
      simp [hne]
    · simp only [hij, ↓reduceIte, scalePoly, basisPoly]
      have hne : m ≠ i + j - 256 := by omega
      simp [hne]

/-! ### Diagonal maps -/

/-- A diagonal candidate: τ k = c k • e_k. -/
def diagTau (c : Nat → Int) : Nat → Poly :=
  fun k => scalePoly (c k) (basisPoly k)

/-- If the coefficients satisfy the power recurrence, the diagonal
    map passes the monomial-preservation check (τ k = (τ 1)^k).
    This is NECESSARY but NOT SUFFICIENT for a ring endomorphism of
    the quotient R: it does not test descent at x^256 = -1. -/
theorem diagTau_endo {c : Nat → Int}
    (hc0 : c 0 = 1)
    (hrec : ∀ k, c (k + 1) = c 1 * c k) :
    ∀ k < 256, diagTau c k = polyPow (diagTau c 1) k := by
  have hpow : ∀ k, c k = (c 1) ^ k := by
    intro k
    induction k with
    | zero => simp [hc0, Int.pow_zero]
    | succ k ih =>
        rw [hrec k, ih, Int.pow_succ]
        exact Int.mul_comm _ _
  intro k hk
  have h1 : diagTau c 1 = scalePoly (c 1) (basisPoly 1) := rfl
  rw [h1, scale_pow_basis hk, ← hpow k]
  rfl

/-- For a diagonal map, Gram invariance is exactly c i ^ 2 = 1 for all i. -/
theorem diagTau_gram {c : Nat → Int}
    (hsq : ∀ i < 256, (c i) ^ 2 = 1) :
    ∀ i < 256, ∀ j < 256,
      polyDot (diagTau c i) (diagTau c j) = if i = j then 1 else 0 := by
  intro i hi j hj
  show polyDot (scalePoly (c i) (basisPoly i)) (scalePoly (c j) (basisPoly j))
    = if i = j then 1 else 0
  rw [polyDot_scale_basis hi hj]
  by_cases hij : i = j
  · subst hij
    rw [← pow_two]
    simp [hsq i hi]
  · simp [hij]

/-! ### Linear extension of a diagonal map -/

/-- The Z-linear extension of a diagonal map: (applyDiag c p) i = c i * p i.
    A diagonal map is a linear endomorphism of R (as a Z-module) via
    this extension; it is a ring endomorphism only if it also respects
    multiplication, which the diagonal 2^k map does not (see below). -/
def applyDiag (c : Nat → Int) (p : Poly) : Poly :=
  fun i => if i < 256 then c i * p i else 0

theorem applyDiag_basis {c : Nat → Int} {k : Nat} (hk : k < 256) :
    applyDiag c (basisPoly k) = diagTau c k := by
  funext i
  show (if i < 256 then c i * basisPoly k i else 0)
    = scalePoly (c k) (basisPoly k) i
  by_cases hi : i < 256
  · simp only [hi, ↓reduceIte, scalePoly, basisPoly]
    by_cases hik : i = k
    · subst hik
      simp
    · simp [hik]
  · simp only [hi, ↓reduceIte, scalePoly, basisPoly]
    have hik : i ≠ k := by omega
    simp [hik]

theorem applyDiag_add {c : Nat → Int} {p q : Poly} :
    applyDiag c (polyAdd p q) = polyAdd (applyDiag c p) (applyDiag c q) := by
  funext i
  by_cases hi : i < 256
  · simp [applyDiag, polyAdd, hi, Int.mul_add]
  · simp [applyDiag, polyAdd, hi]

theorem applyDiag_scale {c : Nat → Int} {d : Int} {p : Poly} :
    applyDiag c (scalePoly d p) = scalePoly d (applyDiag c p) := by
  funext i
  by_cases hi : i < 256
  · simp only [applyDiag, hi, ↓reduceIte, scalePoly]
    rw [← Int.mul_assoc, Int.mul_comm (c i) d, Int.mul_assoc]
  · simp [applyDiag, scalePoly, hi]

/-! ### Reflection lemmas (Bool checks ↔ Prop) -/

theorem polyEq_eq {a b : Poly} :
    polyEq a b = true ↔ ∀ i < 256, a i = b i := by
  unfold polyEq
  rw [List.all_eq_true]
  constructor
  · intro h i hi
    have := h i (List.mem_range.mpr hi)
    exact (beq_iff_eq ..).mp this
  · intro h i hi
    exact (beq_iff_eq ..).mpr (h i (List.mem_range.mp hi))

theorem endoCheck_eq {τ : Nat → Poly} :
    endoCheck τ = true ↔
      (∀ k < 256, ∀ i < 256, τ k i = polyPow (τ 1) k i) ∧
        ∀ i < 256, τ 0 i = onePoly i := by
  unfold endoCheck
  rw [Bool.and_eq_true, List.all_eq_true]
  constructor
  · intro ⟨h1, h2⟩
    constructor
    · intro k hk i hi
      exact polyEq_eq.mp (h1 k (List.mem_range.mpr hk)) i hi
    · intro i hi
      exact polyEq_eq.mp h2 i hi
  · intro ⟨h1, h2⟩
    constructor
    · intro k hk
      exact polyEq_eq.mpr (fun i hi => h1 k (List.mem_range.mp hk) i hi)
    · exact polyEq_eq.mpr (fun i hi => h2 i hi)

theorem gramCheck_eq {τ : Nat → Poly} :
    gramCheck τ = true ↔
      ∀ i < 256, ∀ j < 256,
        polyDot (τ i) (τ j) = if i = j then 1 else 0 := by
  unfold gramCheck
  rw [List.all_eq_true]
  constructor
  · intro h i hi j hj
    have hi' := h i (List.mem_range.mpr hi)
    rw [List.all_eq_true] at hi'
    have := hi' j (List.mem_range.mpr hj)
    exact (beq_iff_eq ..).mp this
  · intro h i hi
    rw [List.all_eq_true]
    intro j hj
    exact (beq_iff_eq ..).mpr (h i (List.mem_range.mp hi) j (List.mem_range.mp hj))

/-! ### Fixtures -/

/-- Positive fixture: the sign/conjugation automorphism τ(x) = -x.
    Diagonal coefficients c k = (-1)^k. -/
def tauPos : Nat → Poly := diagTau fun k => (-1 : Int) ^ k

/-- Negative fixture: the non-isometric scaling map τ(x) = 2x.
    Diagonal coefficients c k = 2^k. It is a Z-linear endomorphism
    (see tauNeg_linear_add / tauNeg_linear_scale) but it is NOT a
    ring endomorphism (see tauNeg_not_ring_endo: it fails descent at
    x^256 = -1). It is also NOT an isometry, so the Gram check must
    reject it (see tauNeg_invalid). -/
def tauNeg : Nat → Poly := diagTau fun k => (2 : Int) ^ k

theorem tauPos_ne_id : tauPos ≠ (fun k => basisPoly k) := by
  intro h
  have h1 := congrFun h 1
  have h2 := congrFun h1 1
  have h3 : tauPos 1 1 = -1 := by decide
  have h4 : basisPoly 1 1 = 1 := by decide
  rw [h3, h4] at h2
  exact absurd h2 (by decide)

theorem tauPos_endo : endoCheck tauPos = true := by
  rw [endoCheck_eq]
  have hendo : ∀ k < 256, diagTau (fun k => (-1 : Int) ^ k) k
      = polyPow (diagTau (fun k => (-1 : Int) ^ k) 1) k :=
    diagTau_endo (by decide) (by
      intro n
      have h1 : (-1 : Int) ^ 1 = -1 := by decide
      rw [Int.pow_succ (-1) n, h1]
      exact Int.mul_comm _ _)
  constructor
  · intro k hk i hi
    exact congrFun (hendo k hk) i
  · intro i hi
    -- τ 0 = 1 • e_0 = e_0 = onePoly, pointwise
    simp [tauPos, diagTau, scalePoly, onePoly, Int.pow_zero]

theorem tauPos_gram : gramCheck tauPos = true := by
  rw [gramCheck_eq]
  apply diagTau_gram
  intro i _
  exact neg_one_pow_sq i

theorem tauPos_valid : hawkValid tauPos :=
  ⟨tauPos_ne_id, tauPos_endo, tauPos_gram⟩

theorem tauNeg_gram_false : gramCheck tauNeg ≠ true := by
  intro h
  rw [gramCheck_eq] at h
  have h11 := h 1 (by decide) 1 (by decide)
  have h11' : polyDot (scalePoly ((2 : Int) ^ 1) (basisPoly 1))
      (scalePoly ((2 : Int) ^ 1) (basisPoly 1))
      = if (1 : Nat) = 1 then (1 : Int) else 0 := h11
  rw [polyDot_scale_basis (by decide) (by decide)] at h11'
  simp at h11'

theorem tauNeg_invalid : ¬ hawkValid tauNeg := by
  intro hv
  exact tauNeg_gram_false hv.2.2

/-- tauNeg_endo is a CHECKER statement (endoCheck tauNeg = true):
    the monomial-preservation check passes. It does NOT claim tauNeg
    is a ring endomorphism — that classification was the ADR-020
    error and is corrected by the two theorems below. -/
theorem tauNeg_endo : endoCheck tauNeg = true := by
  rw [endoCheck_eq]
  have hendo : ∀ k < 256, diagTau (fun k => (2 : Int) ^ k) k
      = polyPow (diagTau (fun k => (2 : Int) ^ k) 1) k :=
    diagTau_endo (by decide) (by
      intro n
      have h1 : (2 : Int) ^ 1 = 2 := by decide
      rw [Int.pow_succ (2 : Int) n, h1]
      exact Int.mul_comm _ _)
  constructor
  · intro k hk i hi
    exact congrFun (hendo k hk) i
  · intro i hi
    simp [tauNeg, diagTau, scalePoly, onePoly, Int.pow_zero]

/-- ADR-020: multiplication by two IS a Z-linear endomorphism.
    Its linear extension preserves addition. -/
theorem tauNeg_linear_add : ∀ p q : Poly,
    applyDiag (fun k => (2 : Int) ^ k) (polyAdd p q)
      = polyAdd (applyDiag (fun k => (2 : Int) ^ k) p)
                (applyDiag (fun k => (2 : Int) ^ k) q) :=
  fun _ _ => applyDiag_add

/-- ADR-020: multiplication by two IS a Z-linear endomorphism.
    Its linear extension commutes with integer scaling. -/
theorem tauNeg_linear_scale : ∀ (d : Int) (p : Poly),
    applyDiag (fun k => (2 : Int) ^ k) (scalePoly d p)
      = scalePoly d (applyDiag (fun k => (2 : Int) ^ k) p) :=
  fun _ _ => applyDiag_scale

/-- ADR-020: multiplication by two is NOT a ring endomorphism.
    It fails descent at x^256 = -1: the linear extension sends
    x * x^255 = -1 to -1, but the product of the images is -2^256. -/
theorem tauNeg_not_ring_endo :
    applyDiag (fun k => (2 : Int) ^ k) (polyMul (basisPoly 1) (basisPoly 255))
      ≠ polyMul (applyDiag (fun k => (2 : Int) ^ k) (basisPoly 1))
                (applyDiag (fun k => (2 : Int) ^ k) (basisPoly 255)) := by
  intro h
  have hwrap : polyMul (basisPoly 1) (basisPoly 255) = scalePoly (-1) onePoly := by
    have hb := polyMul_basis (by decide : (1 : Nat) < 256) (by decide : (255 : Nat) < 256)
    rw [show (1 + 255 : Nat) = 256 from rfl] at hb
    simp only [show ¬ (256 < 256) from by decide, ↓reduceIte,
      show (256 - 256 : Nat) = 0 from rfl] at hb
    exact hb
  have hL : applyDiag (fun k => (2 : Int) ^ k)
      (polyMul (basisPoly 1) (basisPoly 255)) 0 = -1 := by
    rw [hwrap]
    simp [applyDiag, scalePoly, onePoly, basisPoly]
  have hR : polyMul (applyDiag (fun k => (2 : Int) ^ k) (basisPoly 1))
      (applyDiag (fun k => (2 : Int) ^ k) (basisPoly 255)) 0 = -(2 : Int) ^ 256 := by
    rw [applyDiag_basis (by decide : (1 : Nat) < 256),
        applyDiag_basis (by decide : (255 : Nat) < 256),
        show diagTau (fun k => (2 : Int) ^ k) 1 = scalePoly 2 (basisPoly 1) from rfl,
        show diagTau (fun k => (2 : Int) ^ k) 255
          = scalePoly ((2 : Int) ^ 255) (basisPoly 255) from rfl,
        polyMul_scale, hwrap]
    have hpow : (2 : Int) * 2 ^ 255 = 2 ^ 256 := by
      rw [show (256 : Nat) = 255 + 1 from rfl]
      exact (Int.mul_comm _ _).trans (Int.pow_succ (2 : Int) 255).symm
    simp only [scalePoly, onePoly, basisPoly, ↓reduceIte]
    rw [hpow, Int.mul_one, Int.mul_neg, Int.mul_one]
  have h0 := congrFun h 0
  rw [hL, hR] at h0
  -- -1 ≠ -(2^256): reduce mod 2 instead of deciding the huge power.
  have hne : (-1 : Int) ≠ -(2 : Int) ^ 256 := by
    intro hcon
    have h1 : (2 : Int) ^ 256 = 1 := by
      have h2 := congrArg Neg.neg hcon
      simp only [Int.neg_neg] at h2
      exact h2.symm
    have h3 : (2 : Int) ^ 256 % 2 = 0 := by
      have hpow : (2 : Int) ^ 256 = 2 ^ 255 * 2 := by
        rw [show (256 : Nat) = 255 + 1 from rfl]
        exact Int.pow_succ (2 : Int) 255
      rw [hpow]
      apply Int.emod_eq_zero_of_dvd
      exact ⟨2 ^ 255, Int.mul_comm _ _⟩
    rw [h1] at h3
    exact absurd h3 (by decide)
  exact absurd h0 hne

#print axioms tauPos_valid
#print axioms tauNeg_invalid
#print axioms tauNeg_endo
#print axioms tauNeg_linear_add
#print axioms tauNeg_linear_scale
#print axioms tauNeg_not_ring_endo
#print axioms polyMul_basis
