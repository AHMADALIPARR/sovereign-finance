-- SPDX-License-Identifier: AGPL-3.0-only
-- Copyright (C) 2026 AHMADALIPARR
-- QCMatrix: exact-complex matrix layer for the QC-DEBT proof-obligation compiler.
-- Field AlgC = Q(sqrt 2, sqrt (2 + sqrt 2), i), as a tower over DYADIC
-- rationals QCKernel.QRat (num : Int, k : Nat) = num / 2^k, normalized by halving:
--   Sqrt2      = QCKernel.QRat(sqrt 2)    (a + b*s, s^2 = 2)
--   Sqrt2Alpha = Sqrt2(alpha)    (u + v*a, a^2 = 2 + s)
--   AlgC       = Sqrt2Alpha(i)   (p + q*i, i^2 = -1)
-- QCKernel.QRat instead of Rat because kernel `decide` CANNOT evaluate Rat arithmetic
-- (measured on v4.34.0-rc1: 1/2+1/2=1 fails by decide; Rat.normalize uses
-- well-founded Nat.gcd, which kernel whnf cannot unfold). Dyadic
-- normalization is structural recursion on k (halving), hence kernel-
-- reducible; normalized values are canonical, so structural DecidableEq is
-- the correct rational equality. Gate unitaries are concrete matrices over
-- AlgC; gate identities are closed computations discharged by `decide`.
-- Rotation angles in the corpus are only pi/2 and pi/4 (measured); the
-- kernel's θ is QCKernel.QRat (dyadic, defined in QCKernel), and any other
-- angle maps to the zero matrix — the compiler must refuse such an angle
-- before emitting an obligation. Compile ONLY with Lean v4.34.0-rc1.
-- Circuit-level unitary (gate embedding, qubit renumbering, par
-- sequentialization) is NOT in this file; this file is the AlgC arithmetic,
-- the gate matrices, and matrix multiplication, validated by decide tests.

import QCKernel

namespace QCMatrix


/-- Elements a + b*sqrt 2 over QCKernel.QRat, s^2 = 2. -/
structure Sqrt2 where
  re : QCKernel.QRat
  im : QCKernel.QRat
deriving DecidableEq, Repr

namespace Sqrt2

instance : Zero Sqrt2 where
  zero := ⟨0, 0⟩
instance : One Sqrt2 where
  one := ⟨1, 0⟩
instance (n : Nat) : OfNat Sqrt2 n where
  ofNat := ⟨⟨(n : Int), 0⟩, 0⟩
instance : Add Sqrt2 where
  add a b := ⟨a.re + b.re, a.im + b.im⟩
instance : Neg Sqrt2 where
  neg a := ⟨-a.re, -a.im⟩
instance : Sub Sqrt2 where
  sub a b := ⟨a.re - b.re, a.im - b.im⟩
instance : Mul Sqrt2 where
  mul a b := ⟨a.re * b.re + 2 * a.im * b.im, a.re * b.im + a.im * b.re⟩

/-- sqrt 2. -/
def s : Sqrt2 := ⟨0, 1⟩

end Sqrt2

/-- Elements u + v*alpha over Sqrt2, alpha^2 = 2 + s. -/
structure Sqrt2Alpha where
  re : Sqrt2
  im : Sqrt2
deriving DecidableEq, Repr

namespace Sqrt2Alpha

instance : Zero Sqrt2Alpha where
  zero := ⟨0, 0⟩
instance : One Sqrt2Alpha where
  one := ⟨1, 0⟩
instance (n : Nat) : OfNat Sqrt2Alpha n where
  ofNat := ⟨⟨⟨(n : Int), 0⟩, 0⟩, 0⟩
instance : Add Sqrt2Alpha where
  add a b := ⟨a.re + b.re, a.im + b.im⟩
instance : Neg Sqrt2Alpha where
  neg a := ⟨-a.re, -a.im⟩
instance : Sub Sqrt2Alpha where
  sub a b := ⟨a.re - b.re, a.im - b.im⟩
instance : Mul Sqrt2Alpha where
  mul a b := ⟨a.re * b.re + (⟨2, 1⟩ : Sqrt2) * (a.im * b.im),
    a.re * b.im + a.im * b.re⟩

/-- alpha = sqrt (2 + sqrt 2). -/
def alpha : Sqrt2Alpha := ⟨0, 1⟩

end Sqrt2Alpha

/-- Elements p + q*i over Sqrt2Alpha, i^2 = -1. The exact-complex field. -/
structure AlgC where
  re : Sqrt2Alpha
  im : Sqrt2Alpha
deriving DecidableEq, Repr

namespace AlgC

instance : Zero AlgC where
  zero := ⟨0, 0⟩
instance : One AlgC where
  one := ⟨1, 0⟩
instance (n : Nat) : OfNat AlgC n where
  ofNat := ⟨⟨⟨⟨(n : Int), 0⟩, 0⟩, 0⟩, 0⟩
instance : Add AlgC where
  add a b := ⟨a.re + b.re, a.im + b.im⟩
instance : Neg AlgC where
  neg a := ⟨-a.re, -a.im⟩
instance : Sub AlgC where
  sub a b := ⟨a.re - b.re, a.im - b.im⟩
instance : Mul AlgC where
  mul a b := ⟨a.re * b.re - a.im * b.im, a.re * b.im + a.im * b.re⟩

/-- i. -/
def ii : AlgC := ⟨0, 1⟩

end AlgC

/-- Embed a dyadic rational as an AlgC (real part). -/
def qratToAlgC (r : QCKernel.QRat) : AlgC := ⟨⟨⟨r, 0⟩, 0⟩, 0⟩

/-- sqrt 2 as an AlgC. -/
def sC : AlgC := ⟨⟨Sqrt2.s, 0⟩, 0⟩

/-- alpha as an AlgC. -/
def aC : AlgC := ⟨Sqrt2Alpha.alpha, 0⟩

/-- 1 / sqrt 2 = sqrt 2 / 2. -/
def halfS : AlgC := sC * qratToAlgC QCKernel.QRat.half

/-- e^(i*pi/4) = (1 + i) / sqrt 2. -/
def ePi4 : AlgC := (1 + AlgC.ii) * halfS

/-- e^(-i*pi/4) = (1 - i) / sqrt 2. -/
def eNegPi4 : AlgC := (1 - AlgC.ii) * halfS

/-- cos(pi/8) = alpha / 2. -/
def cosPi8 : AlgC := aC * qratToAlgC QCKernel.QRat.half

/-- sin(pi/8) = (s*a - a) / 2. -/
def sinPi8 : AlgC := (sC * aC - aC) * qratToAlgC QCKernel.QRat.half

/-- e^(i*pi/8) = cos(pi/8) + i*sin(pi/8). -/
def ePi8 : AlgC := cosPi8 + AlgC.ii * sinPi8

/-- e^(-i*pi/8) = cos(pi/8) - i*sin(pi/8). -/
def eNegPi8 : AlgC := cosPi8 - AlgC.ii * sinPi8

/-- Matrices are lists of rows. -/
def dot (xs ys : List AlgC) : AlgC :=
  (List.zipWith (· * ·) xs ys).foldl (· + ·) 0

def ncols (B : List (List AlgC)) : Nat :=
  (B.head?.map List.length).getD 0

def col (B : List (List AlgC)) (j : Nat) : List AlgC :=
  B.map (fun row => row.getD j 0)

def matMul (A B : List (List AlgC)) : List (List AlgC) :=
  A.map (fun row => (List.range (ncols B)).map (fun j => dot row (col B j)))

def matId (n : Nat) : List (List AlgC) :=
  (List.range n).map (fun i => (List.range n).map (fun j => if i = j then 1 else 0))

def matX : List (List AlgC) := [[0, 1], [1, 0]]

def matY : List (List AlgC) := [[0, -AlgC.ii], [AlgC.ii, 0]]

def matZ : List (List AlgC) := [[1, 0], [0, -1]]

def matH : List (List AlgC) := [[halfS, halfS], [halfS, -halfS]]

def matS : List (List AlgC) := [[1, 0], [0, AlgC.ii]]

def matSdg : List (List AlgC) := [[1, 0], [0, -AlgC.ii]]

def matT : List (List AlgC) := [[1, 0], [0, ePi4]]

def matTdg : List (List AlgC) := [[1, 0], [0, eNegPi4]]

def matCNOT : List (List AlgC) :=
  [[1, 0, 0, 0], [0, 1, 0, 0], [0, 0, 0, 1], [0, 0, 1, 0]]

def matCH : List (List AlgC) :=
  [[1, 0, 0, 0], [0, 1, 0, 0], [0, 0, halfS, halfS], [0, 0, halfS, -halfS]]

/-- Named rotation matrices, so the compiler can state gate-correctness
propositions against them (gateMatrix's rotation branches return these). -/
def matRXHalf : List (List AlgC) :=
  [[halfS, -AlgC.ii * halfS], [-AlgC.ii * halfS, halfS]]

def matRXQuarter : List (List AlgC) :=
  [[cosPi8, -AlgC.ii * sinPi8], [-AlgC.ii * sinPi8, cosPi8]]

def matRYHalf : List (List AlgC) :=
  [[halfS, -halfS], [halfS, halfS]]

def matRYQuarter : List (List AlgC) :=
  [[cosPi8, -sinPi8], [sinPi8, cosPi8]]

def matRZHalf : List (List AlgC) :=
  [[eNegPi4, 0], [0, ePi4]]

def matRZQuarter : List (List AlgC) :=
  [[eNegPi8, 0], [0, ePi8]]

/-- Defining unitary of a gate. Angles other than 1/2 and 1/4 (multiples of
pi) map to the zero matrix; the compiler refuses those before emitting. -/
def gateMatrix : QCKernel.QGate → List (List AlgC)
  | QCKernel.QGate.X => matX
  | QCKernel.QGate.Y => matY
  | QCKernel.QGate.Z => matZ
  | QCKernel.QGate.H => matH
  | QCKernel.QGate.S => matS
  | QCKernel.QGate.T => matT
  | QCKernel.QGate.Sdg => matSdg
  | QCKernel.QGate.Tdg => matTdg
  | QCKernel.QGate.CNOT => matCNOT
  | QCKernel.QGate.CH => matCH
  | QCKernel.QGate.RX θ =>
    if θ = QCKernel.QRat.half then matRXHalf
    else if θ = QCKernel.QRat.quarter then matRXQuarter
    else [[0, 0], [0, 0]]
  | QCKernel.QGate.RY θ =>
    if θ = QCKernel.QRat.half then matRYHalf
    else if θ = QCKernel.QRat.quarter then matRYQuarter
    else [[0, 0], [0, 0]]
  | QCKernel.QGate.RZ θ =>
    if θ = QCKernel.QRat.half then matRZHalf
    else if θ = QCKernel.QRat.quarter then matRZQuarter
    else [[0, 0], [0, 0]]

-- Validation: closed gate identities by decide.

theorem h_sq : matMul matH matH = matId 2 := by decide

theorem x_sq : matMul matX matX = matId 2 := by decide

theorem s_sq : matMul matS matS = matZ := by decide

theorem t_sq : matMul matT matT = matS := by decide

theorem sdg_s : matMul matSdg matS = matId 2 := by decide

theorem tdg_t : matMul matTdg matT = matId 2 := by decide

theorem cnot_sq : matMul matCNOT matCNOT = matId 4 := by decide

theorem ch_sq : matMul matCH matCH = matId 4 := by decide

theorem ePi8_sq : ePi8 * ePi8 = ePi4 := by decide

theorem ePi8_mul_eNegPi8 : ePi8 * eNegPi8 = 1 := by decide

theorem rx_half_sq :
    matMul (gateMatrix (QCKernel.QGate.RX QCKernel.QRat.half)) (gateMatrix (QCKernel.QGate.RX QCKernel.QRat.half))
      = [[0, -AlgC.ii], [-AlgC.ii, 0]] := by decide

theorem rz_quarter_sq :
    matMul (gateMatrix (QCKernel.QGate.RZ QCKernel.QRat.quarter)) (gateMatrix (QCKernel.QGate.RZ QCKernel.QRat.quarter))
      = [[eNegPi4, 0], [0, ePi4]] := by decide

end QCMatrix
