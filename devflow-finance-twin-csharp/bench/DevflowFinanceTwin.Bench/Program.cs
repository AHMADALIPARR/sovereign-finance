// Benchmarks for the ported finance twin and the integration pipeline (BenchmarkDotNet).
// SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
// Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust.
//
// Run all:   dotnet run -c Release --project bench/DevflowFinanceTwin.Bench -- --filter '*'
// CI smoke:  dotnet run -c Release --project bench/DevflowFinanceTwin.Bench -- --filter '*' --job Dry
// Times are per operation (OperationsPerInvoke). FinanceTwinEngine allows 1000
// commands per 60 s per instance (RateLimiter), so the twin and pipeline
// benchmarks build a fresh instance in IterationSetup and post 200 per iteration.
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using BenchmarkDotNet.Attributes;
using BenchmarkDotNet.Configs;
using BenchmarkDotNet.Jobs;
using BenchmarkDotNet.Running;
using DevflowFinanceTwin;
using DevflowFinanceTwin.Integration;
using DevflowFinanceTwin.Sovereign.Ledger;
using DevflowFinanceTwin.Wasm;
using SovereignEvent = DevflowFinanceTwin.Sovereign.Ledger.Event;

public static class Program
{
    public static void Main(string[] args)
    {
        IConfig config = DefaultConfig.Instance;
        if (!args.Contains("--job") && !args.Contains("-j"))
            config = config.AddJob(Job.Default.WithLaunchCount(1).WithWarmupCount(3).WithIterationCount(10));
        BenchmarkSwitcher.FromAssembly(typeof(Program).Assembly).Run(args, config);
    }
}

static class BenchDirs
{
    public static string Fresh(string name)
    {
        var d = Path.Combine(Path.GetTempPath(), "dft-bench", name + "-" + Guid.NewGuid().ToString("N"));
        Directory.CreateDirectory(d);
        return d;
    }
}

[MemoryDiagnoser]
public class PostingBenchmarks
{
    public const int Ops = 200;
    FinanceTwinEngine _twin = null!;
    SystemPipeline _pipe = null!;
    int _round;

    [IterationSetup(Target = nameof(TwinPostTransaction))]
    public void SetupTwin()
    {
        _twin = new FinanceTwinEngine(new WormStorageEngine(Path.Combine(BenchDirs.Fresh("twin"), "ledger.worm")));
        _twin.ExecuteCommand("CREATE_ACCOUNT", "bench", new Dictionary<string, object> { ["account_id"] = "A", ["initial_balance"] = "1000000.0000" });
        _twin.ExecuteCommand("CREATE_ACCOUNT", "bench", new Dictionary<string, object> { ["account_id"] = "B", ["initial_balance"] = "0.0000" });
        _round++;
    }

    [Benchmark(OperationsPerInvoke = Ops), InvocationCount(1)]
    public void TwinPostTransaction()
    {
        for (int i = 0; i < Ops; i++)
            _twin.ExecuteCommand("POST_TRANSACTION", "bench", new Dictionary<string, object>
            {
                ["transaction_id"] = $"T{_round}-{i}",
                ["from_account"] = (i & 1) == 0 ? "A" : "B",
                ["to_account"] = (i & 1) == 0 ? "B" : "A",
                ["amount"] = "1.2345"
            });
    }

    [IterationSetup(Target = nameof(PipelineTransfer))]
    public void SetupPipeline()
    {
        _pipe = new SystemPipeline(BenchDirs.Fresh("pipe"));
        _pipe.CreateAccount("A", 1000000m);
        _pipe.CreateAccount("B", 0m);
        _round++;
    }

    [Benchmark(OperationsPerInvoke = Ops), InvocationCount(1)]
    public void PipelineTransfer()
    {
        for (int i = 0; i < Ops; i++)
        {
            bool even = (i & 1) == 0;
            _pipe.Transfer($"T{_round}-{i}", even ? "A" : "B", even ? "B" : "A", 1.2345m);
        }
    }
}

[MemoryDiagnoser]
public class WormBenchmarks
{
    public const int AppendOps = 200;
    public const int ChainLength = 1000;
    WormStorageEngine _append = null!;
    WormStorageEngine _chain = null!;
    List<Dictionary<string, object>> _seals = null!;
    int _round;

    [GlobalSetup]
    public void Setup()
    {
        _chain = new WormStorageEngine(Path.Combine(BenchDirs.Fresh("chain"), "ledger.worm"));
        // Build the 1000-record chain through the engine's own Append.
        for (int i = 0; i < ChainLength; i++)
            _chain.Append(new Dictionary<string, object> { ["operation"] = "BENCH", ["i"] = i.ToString() });
        _seals = new List<Dictionary<string, object>>(ChainLength);
        var prev = new string('0', 64);
        for (int i = 0; i < ChainLength; i++)
        {
            var seal = CryptographicAuditLayer.GenerateSeal($"evt_{i}", prev, "2026-11-30T00:00:00Z", "bench",
                "POST_TRANSACTION", prev, new string('a', 64), new Dictionary<string, object> { ["i"] = i.ToString() });
            _seals.Add(seal);
            prev = (string)seal["cryptographic_digest"];
        }
    }

    [IterationSetup(Target = nameof(WormAppend))]
    public void SetupAppend()
    {
        _append = new WormStorageEngine(Path.Combine(BenchDirs.Fresh("append"), "ledger.worm"));
        _round++;
    }

    [Benchmark(OperationsPerInvoke = AppendOps), InvocationCount(1)]
    public void WormAppend()
    {
        for (int i = 0; i < AppendOps; i++)
            _append.Append(new Dictionary<string, object> { ["operation"] = "BENCH", ["i"] = $"{_round}-{i}" });
    }

    [Benchmark(OperationsPerInvoke = ChainLength)]
    public bool WormVerifyIntegrity() => _chain.VerifyIntegrity().ok;

    [Benchmark(OperationsPerInvoke = ChainLength)]
    public bool AuditSealChainVerify() => CryptographicAuditLayer.ChainVerify(_seals).ok;
}

[MemoryDiagnoser]
public class SovereignLedgerBenchmarks
{
    public const int Events = 1000;
    LedgerEngine _ledger = null!;

    [GlobalSetup]
    public void Setup()
    {
        _ledger = LedgerEngine.NewLedgerWithConfig(new LedgerConfig { SessionID = "bench", MaxEvents = 1_000_000 });
        for (int i = 0; i < Events; i++)
            _ledger.AppendEvent(new SovereignEvent { EventID = $"e{i}", Speaker = "bench", EventType = "POST_TRANSACTION", RawContent = $"T{i}:A->B:1.2345" });
    }

    [Benchmark(OperationsPerInvoke = Events)]
    public bool SovereignHashChainVerify() => _ledger.Verify() == null;
}

public class ArithmeticBenchmarks
{
    public const int Ops = 1024;
    readonly NandAlu _alu = new();
    long[] _a = null!, _b = null!;

    [GlobalSetup]
    public void Setup()
    {
        var rng = new Random(1);
        _a = new long[Ops];
        _b = new long[Ops];
        for (int i = 0; i < Ops; i++) { _a[i] = rng.NextInt64(0, 1L << 50); _b[i] = rng.NextInt64(0, 1L << 50); }
    }

    [Benchmark(Baseline = true, OperationsPerInvoke = Ops)]
    public long NativeAdd()
    {
        long s = 0;
        for (int i = 0; i < Ops; i++) s ^= _a[i] + _b[i];
        return s;
    }

    [Benchmark(OperationsPerInvoke = Ops)]
    public long NandDagAdd()
    {
        long s = 0;
        for (int i = 0; i < Ops; i++) s ^= _alu.Add(_a[i], _b[i]);
        return s;
    }

    [Benchmark(OperationsPerInvoke = Ops)]
    public long NandDagSub()
    {
        long s = 0;
        for (int i = 0; i < Ops; i++) s ^= _alu.Sub(_a[i], _b[i]);
        return s;
    }

    [Benchmark(OperationsPerInvoke = Ops)]
    public long NandVmAdd()
    {
        long s = 0;
        for (int i = 0; i < Ops; i++) s ^= _alu.AddVm(_a[i], _b[i]);
        return s;
    }
}

public class WasmPortBenchmarks
{
    public const int ReplayEvents = 10_000;
    public const int Accounts = 64;
    public const int Posts = 1024;
    byte[] _replayMem = null!;
    long _expected;
    AccountRegistry _registry = null!;
    long[] _ids = null!;

    [GlobalSetup]
    public void Setup()
    {
        _replayMem = new byte[ReplayEvents * 32];
        _expected = LedgerReplay.Seed;
        for (int i = 0; i < ReplayEvents; i++)
        {
            int op = 1 + (i % 3);
            BitConverter.TryWriteBytes(_replayMem.AsSpan(i * 32, 4), op);
            _expected ^= (uint)op;
        }
        _registry = new AccountRegistry();
        _ids = new long[Accounts];
        for (int i = 0; i < Accounts; i++)
        {
            _ids[i] = SystemPipeline.IdHash("ACC" + i);
            _registry.CreateAccount(_ids[i], 1_000_000_000_000L);
        }
    }

    [Benchmark(OperationsPerInvoke = ReplayEvents)]
    public int LedgerReplayVerify() => LedgerReplay.VerifyLedgerReplay(_replayMem, 0, ReplayEvents, _expected);

    [Benchmark(OperationsPerInvoke = Posts)]
    public int AccountRegistryPost()
    {
        int ok = 0;
        for (int i = 0; i < Posts; i++)
            ok += _registry.PostTransaction(_ids[i % Accounts], _ids[(i * 7 + 1) % Accounts], 12345);
        return ok;
    }
}
