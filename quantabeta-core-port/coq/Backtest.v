(* Port of crates/quantabeta-core/src/backtest.rs
   Layer 4: Deterministic Backtest Engine. Integer ticks. Lamport logical clock. *)
(* SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
   Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust. *)

From Coq Require Import ZArith QArith List String.
From QuantaBeta Require Import QBStr Sha256.
Import ListNotations.
Open Scope Z_scope.

(* Logical clock - Lamport ordering, no wall-time dependency *)
Record LogicalClock := { tick : Z }.
Definition advance (c : LogicalClock) : LogicalClock := {| tick := tick c + 1 |}.

Record BacktestResult := {
  pnl : string; sharpe_low : string; sharpe_high : string;
  max_drawdown : string; total_trades : Z; audit_hash : string }.

(* Tick-level market event - integer price, integer volume *)
Record Tick := { price : Z; volume : Z; clock : Z }.

(* +1 long, -1 short, 0 flat *)
Definition Signal := Z.

Record DeterministicBacktest := { fee_bps : Z; bt_clock : LogicalClock }.
Definition new_backtest (fee : Z) : DeterministicBacktest := {| fee_bps := fee; bt_clock := {| tick := 0 |} |}.

(* None where the source divides by zero (variance = eps) *)
Definition sharpe_interval (returns : list Q) : option (Q * Q) :=
  match returns with
  | [] => Some (0%Q, 0%Q)
  | _ =>
    let n := inject_Z (Z.of_nat (List.length returns)) in
    let mean := (fold_left Qplus returns 0 / n)%Q in
    let variance := (fold_left Qplus (List.map (fun r => (r - mean) * (r - mean)) returns) 0 / n)%Q in
    let eps := (1 # 1000)%Q in
    if Qle_bool variance 0 then Some (0%Q, 0%Q)
    else
      let stddev_approx := variance in (* simplified, as in the source *)
      if Qeq_bool (stddev_approx - eps) 0 then None
      else Some (Qred (mean / (stddev_approx + eps)), Qred (mean / (stddev_approx - eps)))
  end.

Record Acc := { a_clock : LogicalClock; a_pnl : Z; a_rets : list Q; a_peak : Z; a_dd : Z; a_trades : Z }.

Definition step (fee : Z) (st : Acc) (x : Tick * Tick * Signal) : Acc :=
  let '(t0, t1, sg) := x in
  let c' := advance (a_clock st) in
  if Z.eqb sg 0 then {| a_clock := c'; a_pnl := a_pnl st; a_rets := a_rets st; a_peak := a_peak st; a_dd := a_dd st; a_trades := a_trades st |}
  else
    let gross := sg * (price t1 - price t0) in
    let fee_v := Z.quot (fee * price t0) 10000 in
    let net := gross - fee_v in
    let pnl' := a_pnl st + net in
    let peak' := if Z.ltb (a_peak st) pnl' then pnl' else a_peak st in
    let dd := peak' - pnl' in
    let dd' := if Z.ltb (a_dd st) dd then dd else a_dd st in
    {| a_clock := c'; a_pnl := pnl'; a_rets := a_rets st ++ [inject_Z net]; a_peak := peak'; a_dd := dd'; a_trades := a_trades st + 1 |}.

Fixpoint zip3 (a b : list Tick) (c : list Signal) : list (Tick * Tick * Signal) :=
  match a, b, c with
  | x :: xs, y :: ys, z :: zs => (x, y, z) :: zip3 xs ys zs
  | _, _, _ => []
  end.

(* PnL = Sum(pos_t * (price_{t+1} - price_t)) - fees; returns the advanced engine.
   None where the source panics. *)
Definition run (bt : DeterministicBacktest) (ticks : list Tick) (signals : list Signal)
  : option (DeterministicBacktest * BacktestResult) :=
  if negb (Nat.eqb (List.length ticks) (List.length signals)) then None
  else
    let st := fold_left (step (fee_bps bt)) (zip3 ticks (tl ticks) signals)
                {| a_clock := bt_clock bt; a_pnl := 0; a_rets := []; a_peak := 0; a_dd := 0; a_trades := 0 |} in
    match sharpe_interval (a_rets st) with
    | None => None
    | Some (sl, sh) =>
      let audit := sha256_hex (z_str (a_pnl st) ++ "|" ++ q_str sl ++ "|" ++ q_str sh) in
      Some ({| fee_bps := fee_bps bt; bt_clock := a_clock st |},
            {| pnl := z_str (a_pnl st); sharpe_low := q_str sl; sharpe_high := q_str sh;
               max_drawdown := z_str (a_dd st); total_trades := a_trades st; audit_hash := audit |})
    end.
