// Port of logic/entropy.pl
// SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
// Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust.
// bifrost_call(rust_entropy, ...) is served by the TrueEntropy port at 256 bits.
// ledge_audit/2 is not defined in the source repository; no audit record is written.
package quantabeta.logic

import quantabeta.Rational
import quantabeta.entropy.TrueEntropy

object EntropyBridge {
  /** entropy(+Counts, -Entropy, -[Lo, Hi]); None when the guards fail. */
  def entropy(counts: Seq[BigInt]): Option[(Rational, (Rational, Rational))] =
    if (counts.exists(_ < 0) || counts.foldLeft(BigInt(0))(_ + _) <= 0) None
    else Some((TrueEntropy.shannonEntropyExact(counts, 256), TrueEntropy.shannonEntropyInterval(counts, 256)))

  /** entropy_symbolic(+Counts, -Terms): term(C, N) for every positive C. */
  def entropySymbolic(counts: Seq[BigInt]): Option[Vector[(BigInt, BigInt)]] = {
    val n = counts.foldLeft(BigInt(0))(_ + _)
    if (n > 0) Some(counts.filter(_ > 0).map(c => (c, n)).toVector) else None
  }

  def entropyCoherent(counts: Seq[BigInt], maxEntropy: Rational): Boolean =
    entropy(counts).exists(_._1 < maxEntropy)

  def partitionEntropy(n: Int): Option[(Rational, (Rational, Rational))] = entropy(partitionNumbers(n))

  /** partition_numbers/2 exactly as the clauses compute it: partition_term/3 reads
    * nth0(I - Penta, Acc) with Acc newest-first. */
  def partitionNumbers(n: Int): Vector[BigInt] = {
    var acc = List.empty[BigInt]
    for (i <- 0 to n) acc = partitionTerm(i, acc) :: acc
    acc.reverse.toVector
  }

  def partitionTerm(i: Int, ps: List[BigInt]): BigInt = {
    if (i == 0) return BigInt(1)
    def sign(k: Int): BigInt = if ((k + 1) % 2 == 0) 1 else -1
    def part(g: Int => Int): BigInt = (1 to i).flatMap { k =>
      val pg = g(k)
      if (pg <= i && i - pg >= 0 && i - pg < ps.length) Some(sign(k) * ps(i - pg)) else None
    }.foldLeft(BigInt(0))(_ + _)
    part(k => k * (3 * k - 1) / 2) + part(k => k * (3 * k + 1) / 2)
  }
}
