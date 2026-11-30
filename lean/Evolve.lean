-- Evolve.lean — State-transition iteration and invariant preservation.
-- SPDX-License-Identifier: AGPL-3.0-only
-- Copyright (C) 2026 AHMADALIPARR
--
-- Supplied by Ahmad (2026-11-30) as the state-transition machinery for the
-- proof-debt work. `evolve` iterates a step function; `L500` proves that an
-- invariant preserved by one step is preserved by any number of steps.

def evolve {S : Type} (step : S → S) : Nat → S → S
  | 0, s => s
  | n + 1, s => evolve step n (step s)

theorem L500 {S : Type} (step : S → S) (Inv : S → Prop)
    (preserve : ∀ s, Inv s → Inv (step s)) :
    ∀ n s, Inv s → Inv (evolve step n s) := by
  intro n
  induction n with
  | zero =>
    intro s hs
    exact hs
  | succ n ih =>
    intro s hs
    exact ih (step s) (preserve s hs)

#print axioms L500
