// Integration tests: SystemPipeline end to end, NandAlu, and the sovereign-finance
// invariants (lean/Transfer.lean, coq/LedgerConservation.v, coq/DoubleEntry.v,
// coq/Settlement.v, k/holographic.k) checked on the C# pipeline.
// SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
// Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust.
using System;
using System.IO;
using System.Linq;
using DevflowFinanceTwin;
using DevflowFinanceTwin.Integration;

public class SystemPipelineTests : IDisposable
{
    readonly string _dir = Path.Combine(Path.GetTempPath(), "sp-" + Guid.NewGuid().ToString("N"));

    public void Dispose()
    {
        try { Directory.Delete(_dir, true); } catch { }
    }

    SystemPipeline New() => new SystemPipeline(Path.Combine(_dir, Guid.NewGuid().ToString("N")));

    [Fact]
    public void EndToEnd_AllComponentsAgree_AndVerify()
    {
        var p = New();
        p.CreateAccount("TREASURY", 1000m);
        p.CreateAccount("CUSTOMER", 0m);
        p.CreateAccount("VENDOR", 0m);
        p.Transfer("TX-1", "TREASURY", "CUSTOMER", 250.5m);
        p.Transfer("TX-2", "CUSTOMER", "VENDOR", 125m);
        p.Transfer("TX-3", "TREASURY", "VENDOR", 10.0001m);
        p.Reverse("TX-3");

        Assert.Equal(749.5m, p.Twin.GetAccountBalance("TREASURY"));
        Assert.Equal(125.5m, p.Twin.GetAccountBalance("CUSTOMER"));
        Assert.Equal(125m, p.Twin.GetAccountBalance("VENDOR"));
        Assert.Equal(7_495_000L, p.Registry.GetBalance(SystemPipeline.IdHash("TREASURY")));

        var r = p.Verify();
        Assert.True(r.Ok, r.ToString());
        Assert.Equal(7, r.WormRecords);
        Assert.Equal(7, r.Seals);
        Assert.Equal(7, r.SovereignEvents);
        Assert.Equal(4, r.ScalaBlocks);
        Assert.Equal(4, r.PliBlocks);
        Assert.Null(p.SealSovereign());
        Assert.True(p.Sovereign.IsSealed());

        // COBOL LedgerPost: D/C legs plus the two reversal legs from LedrevSrv.
        Assert.True(p.CobolLedger.TryGet(SystemPipeline.Company, p.LedgerDate, 1m, out var d1));
        Assert.Equal("D", d1.DrCr);
        Assert.Equal(250.5m, d1.Amount);
        Assert.True(p.CobolLedger.TryGet(SystemPipeline.Company, p.LedgerDate, 7m, out var rev1));
        Assert.Equal("C", rev1.DrCr);
        Assert.True(p.CobolLedger.TryGet(SystemPipeline.Company, p.LedgerDate, 8m, out var rev2));
        Assert.Equal("D", rev2.DrCr);
        // RPGLE: originals of TX-3 marked reversed.
        Assert.Equal(2, p.RpgLedger.LedgerEntries.Count(e => e.TxnId == "TX-3" && e.Status == "R"));
    }

    [Fact]
    public void RejectedCommand_LeavesEveryComponentUnchanged()
    {
        var p = New();
        p.CreateAccount("A", 10m);
        p.CreateAccount("B", 0m);
        Assert.Throws<ArgumentException>(() => p.Transfer("TX-X", "A", "B", 10.0001m));
        Assert.Throws<ArgumentException>(() => p.Transfer("TX-Y", "A", "A", 1m));
        Assert.Equal(10m, p.Twin.GetAccountBalance("A"));
        Assert.Equal(100_000L, p.Registry.GetBalance(SystemPipeline.IdHash("A")));
        var r = p.Verify();
        Assert.True(r.Ok, r.ToString());
        Assert.Equal(2, r.WormRecords);
        Assert.Equal(0, r.ScalaBlocks);
    }

    [Fact]
    public void TamperedWorm_FailsVerification()
    {
        var dir = Path.Combine(_dir, "tamper");
        var p = new SystemPipeline(dir);
        p.CreateAccount("A", 10m);
        p.CreateAccount("B", 0m);
        p.Transfer("TX-1", "A", "B", 3m);
        var path = Path.Combine(dir, "ledger.worm");
        var text = File.ReadAllText(path);
        File.WriteAllText(path, text.Replace("\"3.0000\"", "\"4.0000\""));
        var r = p.Verify();
        Assert.False(r.Ok);
        Assert.Contains(r.Failures, f => f.StartsWith("WORM"));
    }

    // coq/Settlement.v qsettle_batch_example: (3, 5), settle [1; 2] -> (0, 8).
    [Fact]
    public void CoqSettlementExample_3_5_settle_1_2_gives_0_8()
    {
        var p = New();
        p.CreateAccount("S1", 3m);
        p.CreateAccount("S2", 5m);
        p.Transfer("T1", "S1", "S2", 1m);
        p.Transfer("T2", "S1", "S2", 2m);
        Assert.Equal(0m, p.Twin.GetAccountBalance("S1"));
        Assert.Equal(8m, p.Twin.GetAccountBalance("S2"));
        Assert.True(p.Verify().Ok);
    }

    // coq/Settlement.v qsettle_batch_not_always_zero: the total is conserved, not zeroed.
    [Fact]
    public void CoqSettlementNegative_TotalIsConservedNotZero()
    {
        var p = New();
        p.CreateAccount("S1", 5m);
        p.CreateAccount("S2", 0m);
        var r = p.Verify();
        Assert.Equal(5m, r.TotalBalance);
        Assert.NotEqual(0m, r.TotalBalance);
    }

    // lean/Transfer.lean transfer_conservation, transfer_no_overdraft;
    // coq/Settlement.v settle_batch_conservation over random batches.
    [Theory]
    [InlineData(1)]
    [InlineData(2)]
    [InlineData(3)]
    public void RandomBatches_ConserveTotal_AndNeverOverdraw(int seed)
    {
        var rng = new Random(seed);
        var p = New();
        string[] ids = { "A", "B", "C", "D", "E" };
        foreach (var id in ids) p.CreateAccount(id, rng.Next(0, 100_000) / 100m);
        var opened = p.TotalOpened;
        int posted = 0, rejected = 0;
        for (int i = 0; i < 150; i++)
        {
            var from = ids[rng.Next(ids.Length)];
            var to = ids[rng.Next(ids.Length)];
            if (from == to) continue;
            var a = p.Twin.GetAccountBalance(from)!.Value;
            var x = rng.Next(1, 200_000) / 10000m;
            if (x <= a)
            {
                p.Transfer($"T{i}", from, to, x);
                posted++;
                Assert.True(p.Twin.GetAccountBalance(from) >= 0m);
            }
            else
            {
                Assert.Throws<ArgumentException>(() => p.Transfer($"T{i}", from, to, x));
                rejected++;
            }
            Assert.Equal(opened, p.Twin.Accounts.Values.Sum());
        }
        Assert.True(posted > 0);
        var r = p.Verify();
        Assert.True(r.Ok, r.ToString());
        Assert.Equal(opened, r.TotalBalance);
    }

    // coq/DoubleEntry.v balanced_transfer, ledger_conservation; k/holographic.k holo:
    // every sub-ledger of balanced transactions sums to zero.
    [Fact]
    public void Journal_EveryTransactionBalanced_AndAnySubLedgerSumsToZero()
    {
        var p = New();
        p.CreateAccount("A", 500m);
        p.CreateAccount("B", 250m);
        p.CreateAccount("C", 0m);
        p.Transfer("T1", "A", "B", 12.3456m);
        p.Transfer("T2", "B", "C", 100m);
        p.Transfer("T3", "C", "A", 0.0001m);
        p.Reverse("T1");
        var j = p.Journal;
        Assert.All(j, tx => Assert.Equal(0m, tx.Sum(e => e.Amount)));
        Assert.Equal(0m, j.SelectMany(t => t).Sum(e => e.Amount));
        var rng = new Random(7);
        for (int k = 0; k < 64; k++)
        {
            var subset = j.Where(_ => rng.Next(2) == 1).ToList();
            Assert.Equal(0m, subset.SelectMany(t => t).Sum(e => e.Amount));
        }
    }

    [Fact]
    public void NandAlu_DagAndVm_MatchNativeArithmetic()
    {
        var alu = new NandAlu();
        var rng = new Random(42);
        long[] edge = { 0, 1, -1, long.MaxValue, long.MinValue, 10000, 99999999999999L, 7_495_000 };
        foreach (var a in edge)
            foreach (var b in edge)
            {
                Assert.Equal(unchecked(a + b), alu.Add(a, b));
                Assert.Equal(unchecked(a - b), alu.Sub(a, b));
            }
        for (int i = 0; i < 500; i++)
        {
            long a = rng.NextInt64(), b = rng.NextInt64();
            if (rng.Next(2) == 0) a = -a;
            Assert.Equal(unchecked(a + b), alu.Add(a, b));
            Assert.Equal(unchecked(a - b), alu.Sub(a, b));
        }
        for (int i = 0; i < 50; i++)
        {
            long a = rng.NextInt64(), b = rng.NextInt64();
            Assert.Equal(unchecked(a + b), alu.AddVm(a, b));
        }
        Assert.Equal(15L * 64 * 50, alu.VmSteps);
    }

    [Fact]
    public void Minor_Units_RoundTrip()
    {
        Assert.Equal(10_001L, SystemPipeline.ToMinor(1.0001m));
        Assert.Equal(1.0001m, SystemPipeline.FromMinor(10_001L));
    }
}
