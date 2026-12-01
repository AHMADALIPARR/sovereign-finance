-- MythosSyntax.lean — Pure-Lean Mythos compiler syntax.
-- SPDX-License-Identifier: AGPL-3.0-only
-- Copyright (C) 2026 AHMADALIPARR
--
-- The Mythos compiler, in pure Lean only. No Python, no C, no Mathlib.
-- Core Lean 4.19.0 only, no imports. The rational type below is defined
-- here from first principles (num/den, den > 0, gcd = 1), matching the
-- C `Rat` struct in mythos-c/mythos.h — not inherited from any library.
--
-- BNF grammar (mirrors mythos-c/grammar.ebnf, the workman's calculator):
--   program   = expr ;
--   expr      = term , { ( '+' | '-' ) , term } ;
--   term      = factor , { ( '*' | '/' ) , factor } ;
--   factor    = power ;
--   power     = atom , [ '^' , power ] ;
--   atom      = number | '(' , expr , ')' | '-' , atom ;
--   number    = integer , [ '/' , integer ] ;
--   integer   = digit , { digit } ;
--   digit     = '0' | '1' | '2' | '3' | '4' | '5' | '6' | '7' | '8' | '9' ;
--
-- Notes (from grammar.ebnf).
-- - '^' is right-associative: 2^3^2 = 2^(3^2) = 512.
-- - A '/' after an integer is part of a rational literal only when an
--   integer follows it (no space); otherwise it is the division operator.
--   So "3/4" is the literal 3/4, while "3 / 4" is 3 divided by 4.
--   Both evaluate to the same value.
-- - Unary '-' binds as part of atom: "-2^2" parses as (-2)^2 = 4.
-- - The parser emits Mythos binary form (see mythos-c/mythos.h): a
--   post-order (RPN) stream of tagged nodes. Tags: 0x01 CONST (int64 num,
--   int64 den, big-endian), 0x02 ADD, 0x03 SUB, 0x04 MUL, 0x05 DIV,
--   0x06 NEG, 0x07 POW (integer exponent; the exponent is the top of
--   stack). Rationals are exact. No floats anywhere.
-- - Division by zero, a non-integer exponent, and 0 to a negative power
--   are errors (the evaluator returns none), matching mythos-c.

namespace Mythos

/-- Exact rational: num/den with den > 0 and gcd(|num|, den) = 1.
    The invariant is maintained by construction through `mkNorm`; the
    raw constructor is only used for values already known normalized. -/
structure Rat where
  num : Int
  den : Nat
  deriving DecidableEq, Repr

/-- Normalizing constructor: reduces num/den by their gcd, forces
    den > 0, and maps 0 to 0/1. A zero denominator is defensive and
    yields 0/1 (callers prevent it). -/
def Rat.mkNorm (num : Int) (den : Nat) : Rat :=
  if den == 0 then ⟨0, 1⟩
  else
    let g := Nat.gcd num.natAbs den
    ⟨num / (g : Int), den / g⟩

/-- Zero. -/
def Rat.zero : Rat := ⟨0, 1⟩

/-- One. -/
def Rat.one : Rat := ⟨1, 1⟩

/-- Addition, via the common denominator. -/
def Rat.add (a b : Rat) : Rat :=
  Rat.mkNorm (a.num * (b.den : Int) + b.num * (a.den : Int)) (a.den * b.den)

/-- Subtraction, via the common denominator. -/
def Rat.sub (a b : Rat) : Rat :=
  Rat.mkNorm (a.num * (b.den : Int) - b.num * (a.den : Int)) (a.den * b.den)

/-- Multiplication. -/
def Rat.mul (a b : Rat) : Rat :=
  Rat.mkNorm (a.num * b.num) (a.den * b.den)

/-- Negation (already normalized). -/
def Rat.neg (a : Rat) : Rat :=
  ⟨-a.num, a.den⟩

/-- Division. Returns none on division by zero; otherwise normalizes
    with the sign carried on the numerator so den stays positive. -/
def Rat.div (a b : Rat) : Option Rat :=
  if b.num == 0 then none
  else
    let n : Int := a.num * (b.den : Int)
    let d : Int := (a.den : Int) * b.num
    if d > 0 then some (Rat.mkNorm n d.toNat)
    else some (Rat.mkNorm (-n) (-d).toNat)

/-- Non-negative integer power. -/
def Rat.powNat (a : Rat) (n : Nat) : Rat :=
  Rat.mkNorm (a.num ^ n) (a.den ^ n)

/-- Integer power. Returns none for 0 to a negative power. -/
def Rat.pow (a : Rat) (e : Int) : Option Rat :=
  if e < 0 then
    if a.num == 0 then none
    else Rat.div Rat.one (Rat.powNat a e.natAbs)
  else some (Rat.powNat a e.toNat)

/-- Display: "num" when den = 1, else "num/den". -/
def Rat.toString (r : Rat) : String :=
  if r.den == 1 then s!"{r.num}" else s!"{r.num}/{r.den}"

instance : ToString Rat where
  toString := Rat.toString

instance : Add Rat where
  add := Rat.add

instance : Sub Rat where
  sub := Rat.sub

instance : Mul Rat where
  mul := Rat.mul

instance : Neg Rat where
  neg := Rat.neg

/-- Total division for literals and tests: division by zero yields 0.
    The evaluator never uses this; it uses `Rat.div` (Option). -/
instance : Div Rat where
  div a b := (Rat.div a b).getD Rat.zero

instance : OfNat Rat n where
  ofNat := Rat.mkNorm (n : Int) 1

/-- A lexical token. -/
inductive Token where
  | num : Rat → Token
  | plus : Token
  | minus : Token
  | star : Token
  | slash : Token
  | caret : Token
  | lparen : Token
  | rparen : Token
  deriving DecidableEq, Repr

/-- Digit value of a digit character. -/
def digitVal (c : Char) : Nat :=
  c.toNat - '0'.toNat

/-- Read a run of decimal digits, returning the value and the rest. -/
def readNat : List Char → Nat → (Nat × List Char)
  | [], acc => (acc, [])
  | c :: cs, acc =>
    if c.isDigit then readNat cs (acc * 10 + digitVal c)
    else (acc, c :: cs)

/-- Tokenize a character list. Fuel decreases on every recursive call.
    Fails (none) on an invalid character, a zero denominator in a
    rational literal, or fuel exhaustion. -/
def tokenize : Nat → List Char → Option (List Token)
  | 0, _ => none
  | _+1, [] => some []
  | f+1, c :: cs =>
    if c == ' ' || c == '\t' || c == '\n' then tokenize f cs
    else if c.isDigit then
      let (n, rest) := readNat (c :: cs) 0
      match rest with
      | '/' :: d :: rest' =>
        if d.isDigit then
          let (m, rest'') := readNat (d :: rest') 0
          if m == 0 then none
          else do
            let toks ← tokenize f rest''
            some (Token.num (Rat.mkNorm (n : Int) m) :: toks)
        else do
          let toks ← tokenize f rest
          some (Token.num (Rat.mkNorm (n : Int) 1) :: toks)
      | _ => do
        let toks ← tokenize f rest
        some (Token.num (Rat.mkNorm (n : Int) 1) :: toks)
    else
      match c with
      | '+' => do let toks ← tokenize f cs; some (Token.plus :: toks)
      | '-' => do let toks ← tokenize f cs; some (Token.minus :: toks)
      | '*' => do let toks ← tokenize f cs; some (Token.star :: toks)
      | '/' => do let toks ← tokenize f cs; some (Token.slash :: toks)
      | '^' => do let toks ← tokenize f cs; some (Token.caret :: toks)
      | '(' => do let toks ← tokenize f cs; some (Token.lparen :: toks)
      | ')' => do let toks ← tokenize f cs; some (Token.rparen :: toks)
      | _ => none

/-- The Mythos expression AST. `pow` takes base and exponent as
    expressions, matching the grammar (power = atom ['^' power]); the
    evaluator requires the exponent to be an integer. -/
inductive Expr where
  | lit : Rat → Expr
  | neg : Expr → Expr
  | add : Expr → Expr → Expr
  | sub : Expr → Expr → Expr
  | mul : Expr → Expr → Expr
  | div : Expr → Expr → Expr
  | pow : Expr → Expr → Expr
  deriving DecidableEq, Repr

mutual
  /-- Parse an expression: term { ('+' | '-') term }. Fuel decreases on
      every recursive call, so this terminates. -/
  def parseExpr : Nat → List Token → Option (Expr × List Token)
    | 0, _ => none
    | f+1, toks => do
      let (lhs, rest) ← parseTerm f toks
      parseExprLoop f lhs rest

  def parseExprLoop : Nat → Expr → List Token → Option (Expr × List Token)
    | 0, _, _ => none
    | f+1, acc, Token.plus :: rest => do
      let (rhs, rest') ← parseTerm f rest
      parseExprLoop f (Expr.add acc rhs) rest'
    | f+1, acc, Token.minus :: rest => do
      let (rhs, rest') ← parseTerm f rest
      parseExprLoop f (Expr.sub acc rhs) rest'
    | _, acc, rest => some (acc, rest)

  /-- Parse a term: factor { ('*' | '/') factor }. -/
  def parseTerm : Nat → List Token → Option (Expr × List Token)
    | 0, _ => none
    | f+1, toks => do
      let (lhs, rest) ← parsePower f toks
      parseTermLoop f lhs rest

  def parseTermLoop : Nat → Expr → List Token → Option (Expr × List Token)
    | 0, _, _ => none
    | f+1, acc, Token.star :: rest => do
      let (rhs, rest') ← parsePower f rest
      parseTermLoop f (Expr.mul acc rhs) rest'
    | f+1, acc, Token.slash :: rest => do
      let (rhs, rest') ← parsePower f rest
      parseTermLoop f (Expr.div acc rhs) rest'
    | _, acc, rest => some (acc, rest)

  /-- Parse a power: atom ['^' power]. Right-associative. -/
  def parsePower : Nat → List Token → Option (Expr × List Token)
    | 0, _ => none
    | f+1, toks => do
      let (base, rest) ← parseAtom f toks
      match rest with
      | Token.caret :: rest' => do
        let (e, rest'') ← parsePower f rest'
        some (Expr.pow base e, rest'')
      | _ => some (base, rest)

  /-- Parse an atom: number | '(' expr ')' | '-' atom. -/
  def parseAtom : Nat → List Token → Option (Expr × List Token)
    | 0, _ => none
    | _+1, Token.num r :: rest => some (Expr.lit r, rest)
    | f+1, Token.minus :: rest => do
      let (e, rest') ← parseAtom f rest
      some (Expr.neg e, rest')
    | f+1, Token.lparen :: rest => do
      let (e, rest') ← parseExpr f rest
      match rest' with
      | Token.rparen :: rest'' => some (e, rest'')
      | _ => none
    | _, _ => none
end

/-- Parse a whole program (one expression). Fails on trailing tokens. -/
def parse (s : String) : Option Expr := do
  let toks ← tokenize (s.toList.length + 10) s.toList
  let (e, rest) ← parseExpr (toks.length * 4 + 10) toks
  match rest with
  | [] => some e
  | _ => none

/-- Evaluate an expression to an exact rational. Returns none on
    division by zero, a non-integer exponent, or 0 to a negative power
    (matching mythos-c). -/
def eval : Expr → Option Rat
  | Expr.lit r => some r
  | Expr.neg e => do
    let v ← eval e
    some (-v)
  | Expr.add a b => do
    let va ← eval a
    let vb ← eval b
    some (va + vb)
  | Expr.sub a b => do
    let va ← eval a
    let vb ← eval b
    some (va - vb)
  | Expr.mul a b => do
    let va ← eval a
    let vb ← eval b
    some (va * vb)
  | Expr.div a b => do
    let va ← eval a
    let vb ← eval b
    Rat.div va vb
  | Expr.pow a b => do
    let va ← eval a
    let vb ← eval b
    if vb.den == 1 then Rat.pow va vb.num else none

/-- Evaluate a program string directly. -/
def evalStr (s : String) : Option Rat :=
  (parse s).bind eval

/-- Encode an Int as 8 big-endian bytes (two's complement), matching the
    mythos-c int64 big-endian contract. -/
def int64BE (n : Int) : List UInt8 :=
  let v : Nat := (n % (2 ^ 64 : Int)).toNat
  [7, 6, 5, 4, 3, 2, 1, 0].map (fun i => UInt8.ofNat (v / 256 ^ i))

/-- Emit an expression as a Mythos binary buffer (post-order / RPN):
    children first, then the operator tag. Tag bytes match mythos.h. -/
def emit : Expr → List UInt8
  | Expr.lit r => 0x01 :: (int64BE r.num ++ int64BE (r.den : Int))
  | Expr.neg e => emit e ++ [0x06]
  | Expr.add a b => emit a ++ emit b ++ [0x02]
  | Expr.sub a b => emit a ++ emit b ++ [0x03]
  | Expr.mul a b => emit a ++ emit b ++ [0x04]
  | Expr.div a b => emit a ++ emit b ++ [0x05]
  | Expr.pow a b => emit a ++ emit b ++ [0x07]

/-- Fully parenthesized pretty-printer. -/
def pretty : Expr → String
  | Expr.lit r => s!"{r}"
  | Expr.neg e => s!"(-{pretty e})"
  | Expr.add a b => s!"({pretty a} + {pretty b})"
  | Expr.sub a b => s!"({pretty a} - {pretty b})"
  | Expr.mul a b => s!"({pretty a} * {pretty b})"
  | Expr.div a b => s!"({pretty a} / {pretty b})"
  | Expr.pow a b => s!"({pretty a} ^ {pretty b})"

/-- A literal evaluates to itself. -/
theorem eval_lit (r : Rat) : eval (Expr.lit r) = some r :=
  rfl

/-- Addition evaluates componentwise when both sides evaluate. -/
theorem eval_add {a b : Expr} {va vb : Rat}
    (ha : eval a = some va) (hb : eval b = some vb) :
    eval (Expr.add a b) = some (va + vb) := by
  simp [eval, ha, hb]

/-- Subtraction evaluates componentwise when both sides evaluate. -/
theorem eval_sub {a b : Expr} {va vb : Rat}
    (ha : eval a = some va) (hb : eval b = some vb) :
    eval (Expr.sub a b) = some (va - vb) := by
  simp [eval, ha, hb]

/-- Multiplication evaluates componentwise when both sides evaluate. -/
theorem eval_mul {a b : Expr} {va vb : Rat}
    (ha : eval a = some va) (hb : eval b = some vb) :
    eval (Expr.mul a b) = some (va * vb) := by
  simp [eval, ha, hb]

/-- Division evaluates to `Rat.div` when both sides evaluate. -/
theorem eval_div {a b : Expr} {va vb : Rat}
    (ha : eval a = some va) (hb : eval b = some vb) :
    eval (Expr.div a b) = Rat.div va vb := by
  simp [eval, ha, hb]

/-- Dividing by the rational 0 is an error (it computes to none). -/
theorem Rat.div_zero (a : Rat) : Rat.div a 0 = none :=
  rfl

/-- Division by zero is an error. -/
theorem eval_div_zero {a b : Expr} {va : Rat}
    (ha : eval a = some va) (hb : eval b = some 0) :
    eval (Expr.div a b) = none := by
  rw [eval_div ha hb]
  exact Rat.div_zero va

/-- Precedence: * binds tighter than +. -/
example : evalStr "2+3*4" = some 14 := by decide

/-- Parentheses override precedence. -/
example : evalStr "(2+3)*4" = some 20 := by decide

/-- '^' is right-associative: 2^3^2 = 2^(3^2) = 512. -/
example : evalStr "2^3^2" = some 512 := by decide

/-- A rational literal: "3/4" is the literal 3/4. -/
example : evalStr "3/4" = some (Rat.mkNorm 3 4) := by decide

/-- "3 / 4" (spaces) is 3 divided by 4, same value. -/
example : evalStr "3 / 4" = some (Rat.mkNorm 3 4) := by decide

/-- Unary minus is part of atom: "-2^2" = (-2)^2 = 4. -/
example : evalStr "-2^2" = some 4 := by decide

/-- Division by zero is an error. -/
example : evalStr "1/0" = none := by decide

/-- The emitter tags a literal CONST (0x01) first. -/
example : (emit (Expr.lit 3)).head? = some 0x01 := by decide

/-- The emitter tags an addition ADD (0x02) last (post-order). -/
example : (emit (Expr.add (Expr.lit 2) (Expr.lit 3))).getLast? = some 0x02 := by decide

end Mythos
