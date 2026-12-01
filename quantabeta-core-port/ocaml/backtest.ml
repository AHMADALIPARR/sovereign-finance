(* Port of crates/quantabeta-core/src/backtest.rs
   Layer 4: Deterministic Backtest Engine. Integer ticks. Lamport logical clock. *)
(* SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
   Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust. *)

module B = Bigint
module Q = Rational

(* Logical clock - Lamport ordering, no wall-time dependency *)
type logical_clock = { mutable tick : int }
let advance c = c.tick <- c.tick + 1

type backtest_result = {
  pnl : string;
  sharpe_low : string;
  sharpe_high : string;
  max_drawdown : string;
  total_trades : int;
  audit_hash : string;
}

(* Tick-level market event - integer price, integer volume *)
type tick = { price : B.t; volume : B.t; clock : int }

(* Compiled factor signal: +1 long, -1 short, 0 flat (i8) *)
type signal = int

type deterministic_backtest = { fee_bps : int; bt_clock : logical_clock }

let create fee_bps = { fee_bps; bt_clock = { tick = 0 } }

let sharpe_interval (returns : Q.t list) : Q.t * Q.t =
  match returns with
  | [] -> (Q.zero, Q.zero)
  | _ ->
    let n = Q.of_int (List.length returns) in
    let mean = Q.div (Q.sum returns) n in
    let variance = Q.div (Q.sum (List.map (fun r -> let d = Q.sub r mean in Q.mul d d) returns)) n in
    let eps = Q.of_ints 1 1000 in
    if Q.le variance Q.zero then (Q.zero, Q.zero)
    else begin
      let stddev_approx = variance in (* simplified, as in the source *)
      (Q.div mean (Q.add stddev_approx eps), Q.div mean (Q.sub stddev_approx eps))
    end

(* PnL = Sum(pos_t * (price_{t+1} - price_t)) - fees *)
let run (bt : deterministic_backtest) (ticks : tick array) (signals : signal array) : backtest_result =
  if Array.length ticks <> Array.length signals then failwith "ticks and signals must align";
  let pnl = ref B.zero and returns = ref [] and peak = ref B.zero
  and max_dd = ref B.zero and trades = ref 0 in
  for i = 0 to max 0 (Array.length ticks - 1) - 1 do
    advance bt.bt_clock;
    let pos = signals.(i) in
    if pos <> 0 then begin
      let price_diff = B.sub ticks.(i + 1).price ticks.(i).price in
      let gross = B.mul (B.of_int pos) price_diff in
      let fee = B.quot (B.mul (B.of_int bt.fee_bps) ticks.(i).price) (B.of_int 10000) in
      let net = B.sub gross fee in
      pnl := B.add !pnl net;
      if B.gt !pnl !peak then peak := !pnl;
      let dd = B.sub !peak !pnl in
      if B.gt dd !max_dd then max_dd := dd;
      returns := Q.of_bigint net :: !returns;
      incr trades
    end
  done;
  let (sl, sh) = sharpe_interval (List.rev !returns) in
  let audit = Sha256.hex (B.to_string !pnl ^ "|" ^ Q.to_string sl ^ "|" ^ Q.to_string sh) in
  { pnl = B.to_string !pnl; sharpe_low = Q.to_string sl; sharpe_high = Q.to_string sh;
    max_drawdown = B.to_string !max_dd; total_trades = !trades; audit_hash = audit }
