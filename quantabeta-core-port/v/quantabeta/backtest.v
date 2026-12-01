// Port of crates/quantabeta-core/src/backtest.rs
// SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
// Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust.
// Layer 4: Deterministic Backtest Engine. Integer ticks. Lamport logical clock.
module quantabeta

import crypto.sha256
import math.big

// Logical clock - Lamport ordering, no wall-time dependency
pub struct LogicalClock {
pub mut:
	tick u64
}

pub fn (mut c LogicalClock) advance() {
	c.tick++
}

pub struct BacktestResult {
pub:
	pnl          string
	sharpe_low   string
	sharpe_high  string
	max_drawdown string
	total_trades u64
	audit_hash   string
}

// Tick-level market event - integer price, integer volume
pub struct Tick {
pub:
	price  big.Integer
	volume big.Integer
	clock  u64
}

pub struct DeterministicBacktest {
pub:
	fee_bps u64
pub mut:
	clock LogicalClock
}

pub fn new_backtest(fee_bps u64) DeterministicBacktest {
	return DeterministicBacktest{
		fee_bps: fee_bps
	}
}

// PnL = Sum(pos_t * (price_{t+1} - price_t)) - fees. Signals are i8.
pub fn (mut bt DeterministicBacktest) run(ticks []Tick, signals []i8) BacktestResult {
	if ticks.len != signals.len {
		panic('ticks and signals must align')
	}
	mut pnl := bi(0)
	mut returns := []Rational{}
	mut peak := bi(0)
	mut max_dd := bi(0)
	mut trades := u64(0)
	upper := if ticks.len > 0 { ticks.len - 1 } else { 0 }
	for i in 0 .. upper {
		bt.clock.advance()
		pos := i64(signals[i])
		if pos == 0 {
			continue
		}
		price_diff := ticks[i + 1].price - ticks[i].price
		gross := bi(pos) * price_diff
		fee := bi(i64(bt.fee_bps)) * ticks[i].price / bi(10000)
		net := gross - fee
		pnl = pnl + net
		if peak < pnl {
			peak = pnl
		}
		dd := peak - pnl
		if max_dd < dd {
			max_dd = dd
		}
		returns << rat_int(net)
		trades++
	}
	sl, sh := sharpe_interval(returns)
	audit := sha256.sum('${pnl.str()}|${sl.str()}|${sh.str()}'.bytes()).hex()
	return BacktestResult{
		pnl:          pnl.str()
		sharpe_low:   sl.str()
		sharpe_high:  sh.str()
		max_drawdown: max_dd.str()
		total_trades: trades
		audit_hash:   audit
	}
}

fn sharpe_interval(returns []Rational) (Rational, Rational) {
	if returns.len == 0 {
		return rzero(), rzero()
	}
	n := rat_int(bi(returns.len))
	mean := rsum(returns) / n
	mut var_sum := rzero()
	for r in returns {
		d := r - mean
		var_sum = var_sum + d * d
	}
	variance := var_sum / n
	eps := ri(1, 1000)
	if !(rzero() < variance) {
		return rzero(), rzero()
	}
	stddev_approx := variance // simplified, as in the source
	return mean / (stddev_approx + eps), mean / (stddev_approx - eps)
}
