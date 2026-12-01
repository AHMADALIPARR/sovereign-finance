// Port of crates/quantabeta-core/src/backtest.rs
// SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
// Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust.
// Layer 4: Deterministic Backtest Engine. Integer ticks. Lamport logical clock.
package quantabeta.core

import quantabeta.{Rational, RustFmt}

/** Logical clock - Lamport ordering, no wall-time dependency. */
final class LogicalClock(var tick: Long = 0L) {
  def advance(): Unit = tick += 1
}

final case class BacktestResult(
  pnl: String,
  sharpeLow: String,
  sharpeHigh: String,
  maxDrawdown: String,
  totalTrades: Long,
  auditHash: String
)

/** Tick-level market event - integer price, integer volume. */
final case class Tick(price: BigInt, volume: BigInt, clock: Long)

final class DeterministicBacktest(val feeBps: Long) {
  val clock = new LogicalClock()

  /** PnL = Sum(pos_t * (price_{t+1} - price_t)) - fees. Signals are +1 / -1 / 0 (i8). */
  def run(ticks: Seq[Tick], signals: Seq[Byte]): BacktestResult = {
    require(ticks.length == signals.length, "ticks and signals must align")
    var pnl = BigInt(0)
    val returns = scala.collection.mutable.ArrayBuffer.empty[Rational]
    var peak = BigInt(0)
    var maxDd = BigInt(0)
    var trades = 0L
    for (i <- 0 until math.max(0, ticks.length - 1)) {
      clock.advance()
      val pos = signals(i).toLong
      if (pos != 0) {
        val priceDiff = ticks(i + 1).price - ticks(i).price
        val gross = BigInt(pos) * priceDiff
        val fee = BigInt(feeBps) * ticks(i).price / BigInt(10000) // BigInt / truncates toward zero
        val net = gross - fee
        pnl += net
        if (pnl > peak) peak = pnl
        val dd = peak - pnl
        if (dd > maxDd) maxDd = dd
        returns += Rational(net)
        trades += 1
      }
    }
    val (sl, sh) = sharpeInterval(returns.toSeq)
    val audit = RustFmt.sha256Hex(s"$pnl|$sl|$sh")
    BacktestResult(pnl.toString, sl.toString, sh.toString, maxDd.toString, trades, audit)
  }

  private def sharpeInterval(returns: Seq[Rational]): (Rational, Rational) = {
    if (returns.isEmpty) return (Rational.zero, Rational.zero)
    val n = Rational(returns.length)
    val mean = Rational.sum(returns) / n
    val variance = returns.map { r => val d = r - mean; d * d }.foldLeft(Rational.zero)(_ + _) / n
    val eps = Rational(1, 1000)
    if (variance <= Rational.zero) return (Rational.zero, Rational.zero)
    val stddevApprox = variance // simplified, as in the source
    (mean / (stddevApprox + eps), mean / (stddevApprox - eps))
  }
}
