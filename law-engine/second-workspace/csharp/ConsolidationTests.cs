// SPDX-License-Identifier: AGPL-3.0-only
using System;
using System.Collections.Generic;
using SnapKitty.Polyglot.Consolidation;

internal static class ConsolidationTests
{
    private static int _fail;
    private static void Eq<T>(string name, T got, T want)
    {
        bool ok = EqualityComparer<T>.Default.Equals(got, want);
        Console.WriteLine((ok ? "PASS " : "FAIL ") + name + " got=" + got + " want=" + want);
        if (!ok) _fail++;
    }
    private static int Main()
    {
        // FX actual + fail-closed on missing rate (was false COMPLETED)
        var lines = new[] { new GlLine("E1", "1000", "EUR", 10000),
                            new GlLine("E1", "2000", "USD", 500) };
        var fx = CurrencyTranslation.Translate(lines, "USD",
            new Dictionary<string, Rational> { ["EUR"] = Rational.Of(108, 100) });
        Eq("fx.status", fx.Status, ConsolidationStatus.Completed);
        Eq("fx.eur->usd cents", fx.Translated[0].BalanceCents, 10800L);
        Eq("fx.missing-rate fails closed",
           CurrencyTranslation.Translate(lines, "USD", new Dictionary<string, Rational>()).Status,
           ConsolidationStatus.Failed);

        // Covenant actual from GL (was actual=0.0 manufactured FAIL)
        var cov = new Covenant("Debt/EBITDA", new[] { "DEBT" }, new[] { "EBITDA" },
                               Rational.Of(3, 1), ActualMustBeAtMost: true);
        var gl = new Dictionary<string, long> { ["DEBT"] = 250, ["EBITDA"] = 100 };
        var cr = CovenantEngine.Check(cov, gl);
        Eq("covenant.actual", cr.Actual?.ToString(), "5/2");
        Eq("covenant.passed", cr.Passed, true);
        Eq("covenant.missing GL indeterminate",
           CovenantEngine.Check(cov, new Dictionary<string, long>()).Status,
           ConsolidationStatus.Indeterminate);

        // LTV = loan/appraised (was inverted): 90/100 must FAIL, 60/100 PASS
        Eq("ltv.90pct", CollateralEngine.Check(90, 100).Status, "FAIL");
        Eq("ltv.60pct", CollateralEngine.Check(60, 100).Status, "PASS");
        Eq("ltv.ratio", CollateralEngine.Check(75, 100).LtvRatio?.ToString(), "3/4");
        Eq("ltv.zero appraised", CollateralEngine.Check(1, 0).Status, "INDETERMINATE");

        // Elimination conservation + To credited + exact pct rounding
        var bal = new Dictionary<string, long> { ["IC-REC"] = 10001 };
        var el = EliminationEngine.Eliminate(bal,
            new ConsolidationRule("IC-REC", "IC-PAY", Rational.Of(50, 1)));
        Eq("elim.status", el.Status, ConsolidationStatus.Completed);
        Eq("elim.net zero (conservation)", el.NetCents(), 0L);
        Eq("elim.to credited/debited", el.Entries[0].AccountCode, "IC-PAY");
        Eq("elim.half-even 5000.5->5000", el.Entries[0].DebitCents, 5000L);
        Eq("elim.missing account indeterminate",
           EliminationEngine.Eliminate(bal, new ConsolidationRule("NOPE", "IC-PAY", Rational.Of(100, 1))).Status,
           ConsolidationStatus.Indeterminate);
        Eq("elim.pct>100 fails",
           EliminationEngine.Eliminate(bal, new ConsolidationRule("IC-REC", "IC-PAY", Rational.Of(101, 1))).Status,
           ConsolidationStatus.Failed);

        // Variance: negative = over budget; budget<=0 undefined, not 0
        var eng = new BudgetVarianceEngine(Rational.Of(5, 1));
        var v = eng.Evaluate("6000", 10000, 12000);
        Eq("variance.cents", v.VarianceCents, -2000L);
        Eq("variance.pct", v.VariancePct?.ToString(), "-20");
        Eq("variance.warning", eng.IsWarning(v), true);
        Eq("variance.budget0 undefined", eng.Evaluate("6000", 0, 5).VariancePct.HasValue, false);

        // Interest exact: 100000c * 500bps * 365d = 5000c exactly
        Eq("interest.exact year", InterestEngine.Calculate(100000, 500, 365).InterestCents, 5000L);
        // 1c * 10000bps * 182d = 182/365 c = 0.498.. -> 0 half-even, exact retained
        var i2 = InterestEngine.Calculate(1, 10000, 182);
        Eq("interest.exact rational", i2.ExactInterestCents.ToString(), "182/365");
        Eq("interest.rounded", i2.InterestCents, 0L);

        Console.WriteLine(_fail == 0 ? "ALL PASS" : _fail + " FAILURES");
        return _fail == 0 ? 0 : 1;
    }
}
