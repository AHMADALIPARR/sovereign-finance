// SPDX-License-Identifier: AGPL-3.0-only
// Repaired reconstruction of SnapKitty.Polyglot.Consolidation.
// Canonical supplied text is preserved in main chat; this file is the
// separate exact-rational reconstruction. No double/float anywhere:
// money is integer cents (long, checked), every ratio/percentage/rate
// is an exact Rational (BigInteger num/den, normalized).
// Rounding rule, stated once and used everywhere a Rational becomes
// cents: round-half-to-even (banker's) on the exact rational value.
using System;
using System.Collections.Generic;
using System.Numerics;

namespace SnapKitty.Polyglot.Consolidation
{
    public readonly struct Rational : IComparable<Rational>
    {
        public BigInteger Num { get; }
        public BigInteger Den { get; } // invariant: Den > 0, gcd(|Num|,Den)=1

        public Rational(BigInteger num, BigInteger den)
        {
            if (den.IsZero) throw new DivideByZeroException("Rational denominator 0");
            if (den.Sign < 0) { num = -num; den = -den; }
            BigInteger g = BigInteger.GreatestCommonDivisor(BigInteger.Abs(num), den);
            if (g > BigInteger.One) { num /= g; den /= g; }
            Num = num; Den = den;
        }
        public static Rational Of(long num, long den) => new Rational(num, den);
        public static Rational FromLong(long v) => new Rational(v, BigInteger.One);
        public static readonly Rational Zero = new Rational(0, 1);
        public static Rational operator +(Rational a, Rational b) =>
            new Rational(a.Num * b.Den + b.Num * a.Den, a.Den * b.Den);
        public static Rational operator -(Rational a, Rational b) =>
            new Rational(a.Num * b.Den - b.Num * a.Den, a.Den * b.Den);
        public static Rational operator -(Rational a) =>
            new Rational(-a.Num, a.Den);
        public static Rational operator *(Rational a, Rational b) =>
            new Rational(a.Num * b.Num, a.Den * b.Den);
        public static Rational operator /(Rational a, Rational b)
        {
            if (b.Num.IsZero) throw new DivideByZeroException("Rational divide by 0");
            return new Rational(a.Num * b.Den, a.Den * b.Num);
        }
        public int CompareTo(Rational o) => (Num * o.Den).CompareTo(o.Num * Den);
        public static bool operator <(Rational a, Rational b) => a.CompareTo(b) < 0;
        public static bool operator >(Rational a, Rational b) => a.CompareTo(b) > 0;
        public static bool operator <=(Rational a, Rational b) => a.CompareTo(b) <= 0;
        public static bool operator >=(Rational a, Rational b) => a.CompareTo(b) >= 0;
        public override string ToString() => Den.IsOne ? Num.ToString() : Num + "/" + Den;

        // Exact value -> integer cents, round-half-to-even, checked range.
        public long ToCentsRounded()
        {
            BigInteger q = BigInteger.DivRem(Num, Den, out BigInteger r); // truncates toward 0
            int cmp = (BigInteger.Abs(r) * 2).CompareTo(Den);
            if (cmp > 0 || (cmp == 0 && !q.IsEven)) q += Num.Sign;
            return checked((long)q);
        }
    }

    public enum ConsolidationStatus { Completed, Failed, Indeterminate }

    public sealed record GlLine(string EntityId, string AccountCode, string Currency, long BalanceCents);
    public sealed record ConsolidationRule(
        string FromAccountCode, string ToAccountCode, Rational Percentage); // e.g. 100/1 = 100%
    public sealed record EliminationEntry(string AccountCode, long DebitCents, long CreditCents);
    public sealed record EliminationResult(
        ConsolidationStatus Status, IReadOnlyList<EliminationEntry> Entries, string Reason)
    {
        // Conservation: total debits == total credits, always, or Failed.
        public long NetCents()
        {
            long net = 0;
            foreach (var e in Entries) net = checked(net + e.DebitCents - e.CreditCents);
            return net;
        }
    }

    public static class EliminationEngine
    {
        // Repairs: Percentage is exact Rational (was double); amount is
        // exact then rounded half-even (was (long) truncation);
        // ToAccountCode IS credited (was never credited), so the entry
        // pair conserves: debit From == credit To, NetCents()==0.
        public static EliminationResult Eliminate(
            IReadOnlyDictionary<string, long> balancesByAccount, ConsolidationRule rule)
        {
            if (rule.Percentage < Rational.Zero || rule.Percentage > Rational.Of(100, 1))
                return new(ConsolidationStatus.Failed, Array.Empty<EliminationEntry>(),
                           "percentage outside [0,100]: " + rule.Percentage);
            if (!balancesByAccount.TryGetValue(rule.FromAccountCode, out long fromBal))
                return new(ConsolidationStatus.Indeterminate, Array.Empty<EliminationEntry>(),
                           "no GL balance for " + rule.FromAccountCode);
            long amount = (Rational.FromLong(fromBal) * rule.Percentage / Rational.Of(100, 1))
                          .ToCentsRounded();
            // Sign: positive balance eliminated by crediting From / debiting To
            // is represented as debit=amount on To, credit=amount on From;
            // negative amount flips sides so debits/credits stay >= 0.
            var entries = amount >= 0
                ? new[] { new EliminationEntry(rule.ToAccountCode, amount, 0),
                          new EliminationEntry(rule.FromAccountCode, 0, amount) }
                : new[] { new EliminationEntry(rule.FromAccountCode, -amount, 0),
                          new EliminationEntry(rule.ToAccountCode, 0, -amount) };
            var result = new EliminationResult(ConsolidationStatus.Completed, entries, "ok");
            if (result.NetCents() != 0)
                return new(ConsolidationStatus.Failed, Array.Empty<EliminationEntry>(),
                           "conservation violated");
            return result;
        }
    }

    public sealed record FxTranslationResult(
        ConsolidationStatus Status, IReadOnlyList<GlLine> Translated, string Reason);

    public static class CurrencyTranslation
    {
        // Repair: was an empty placeholder loop returning COMPLETED.
        // Actual translation: each line converted at the exact Rational
        // rate (reporting cents per 1 foreign cent) for its currency,
        // rounded half-even. A missing/non-positive rate FAILS CLOSED:
        // status Failed, no partial output, never false COMPLETED.
        public static FxTranslationResult Translate(
            IReadOnlyList<GlLine> lines, string reportingCurrency,
            IReadOnlyDictionary<string, Rational> rateToReporting)
        {
            var outLines = new List<GlLine>(lines.Count);
            foreach (var line in lines)
            {
                if (line.Currency == reportingCurrency) { outLines.Add(line); continue; }
                if (!rateToReporting.TryGetValue(line.Currency, out Rational rate))
                    return new(ConsolidationStatus.Failed, Array.Empty<GlLine>(),
                               "missing FX rate " + line.Currency + "->" + reportingCurrency);
                if (rate <= Rational.Zero)
                    return new(ConsolidationStatus.Failed, Array.Empty<GlLine>(),
                               "non-positive FX rate " + line.Currency + ": " + rate);
                long converted = (Rational.FromLong(line.BalanceCents) * rate).ToCentsRounded();
                outLines.Add(line with { Currency = reportingCurrency, BalanceCents = converted });
            }
            return new(ConsolidationStatus.Completed, outLines, "ok");
        }
    }

    public sealed record Covenant(
        string Name, IReadOnlyList<string> NumeratorAccounts,
        IReadOnlyList<string> DenominatorAccounts, Rational Threshold, bool ActualMustBeAtMost);
    public sealed record CovenantCheckResult(
        string Name, ConsolidationStatus Status, Rational? Actual, Rational Threshold, bool Passed);

    public static class CovenantEngine
    {
        // Repair: Actual is computed from the GL input (was hardcoded
        // 0.0 manufacturing a FAIL). Missing account or zero denominator
        // => Indeterminate, Passed=false, Actual=null. Never invented.
        public static CovenantCheckResult Check(
            Covenant covenant, IReadOnlyDictionary<string, long> glByAccount)
        {
            Rational? num = Sum(covenant.NumeratorAccounts, glByAccount);
            Rational? den = Sum(covenant.DenominatorAccounts, glByAccount);
            if (num is null || den is null || den.Value.Num.IsZero)
                return new(covenant.Name, ConsolidationStatus.Indeterminate, null,
                           covenant.Threshold, false);
            Rational actual = num.Value / den.Value;
            bool passed = covenant.ActualMustBeAtMost
                ? actual <= covenant.Threshold
                : actual >= covenant.Threshold;
            return new(covenant.Name, ConsolidationStatus.Completed, actual,
                       covenant.Threshold, passed);
        }
        private static Rational? Sum(IReadOnlyList<string> accounts,
                                     IReadOnlyDictionary<string, long> gl)
        {
            long total = 0;
            foreach (string a in accounts)
            {
                if (!gl.TryGetValue(a, out long v)) return null;
                total = checked(total + v);
            }
            return Rational.FromLong(total);
        }
    }

    public sealed record CollateralCheckResult(
        Rational? LtvRatio, string Status); // LTV = loan / appraised

    public static class CollateralEngine
    {
        // Repair: LTV was appraised/loanBalance (inverted), so the
        // 0.80/0.70 thresholds judged the reciprocal. Now loan/appraised.
        // appraised<=0 or loan<0 => Indeterminate, ratio null.
        public static CollateralCheckResult Check(long loanBalanceCents, long appraisedCents)
        {
            if (appraisedCents <= 0 || loanBalanceCents < 0)
                return new(null, "INDETERMINATE");
            Rational ltv = Rational.Of(loanBalanceCents, appraisedCents);
            string status = ltv <= Rational.Of(70, 100) ? "PASS"
                          : ltv <= Rational.Of(80, 100) ? "WATCH" : "FAIL";
            return new(ltv, status);
        }
    }

    public sealed record BudgetVariance(
        string AccountCode, long BudgetCents, long ActualCents,
        long VarianceCents, Rational? VariancePct);
    // Sign convention (schema): negative = over budget.
    // VarianceCents = Budget - Actual; VariancePct = (Budget-Actual)/Budget.

    public sealed class BudgetVarianceEngine
    {
        private readonly Rational _warnPct; // e.g. 5/1 means 5%
        public BudgetVarianceEngine(Rational warnPct) => _warnPct = warnPct;

        // Repair: budget<=0 => VariancePct null (undefined), was masked
        // as 0.0. Sign fixed to schema convention above.
        public BudgetVariance Evaluate(string account, long budgetCents, long actualCents)
        {
            long variance = checked(budgetCents - actualCents);
            Rational? pct = budgetCents > 0
                ? Rational.FromLong(variance) * Rational.Of(100, 1) / Rational.FromLong(budgetCents)
                : null;
            return new(account, budgetCents, actualCents, variance, pct);
        }
        public bool IsWarning(BudgetVariance v) =>
            v.VariancePct is Rational p && p < -_warnPct; // over budget beyond warn %
    }

    public sealed record InterestCalculation(
        long PrincipalCents, long RateBps, long Days, long InterestCents, Rational ExactInterestCents);

    public static class InterestEngine
    {
        // Repair: was principal * (rateBps/10000.0) * (days/365.0) in
        // double, truncated toward zero. Now exact Rational
        // principal*rateBps*days/(10000*365), rounded half-even to cents.
        public static InterestCalculation Calculate(long principalCents, long rateBps, long days)
        {
            if (days < 0) throw new ArgumentOutOfRangeException(nameof(days));
            Rational exact = Rational.FromLong(principalCents)
                           * Rational.Of(rateBps, 10000)
                           * Rational.Of(days, 365);
            return new(principalCents, rateBps, days, exact.ToCentsRounded(), exact);
        }
    }
}
