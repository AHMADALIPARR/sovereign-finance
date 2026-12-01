// Port of tests/test_stack.py from SNAPKITTYWEST/devflow-finance-twin
// SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
// Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust.
using System;
using System.Collections;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Text.Json;
using DevflowFinanceTwin;
using Xunit;

namespace DevflowFinanceTwin.Tests
{
    public abstract class TempWorm : IDisposable
    {
        protected readonly string Dir;
        protected readonly string StoragePath;
        protected readonly WormStorageEngine Storage;

        protected TempWorm(string fileName = "test.worm")
        {
            Dir = Directory.CreateTempSubdirectory("dft-").FullName;
            StoragePath = Path.Combine(Dir, fileName);
            Storage = new WormStorageEngine(StoragePath);
        }

        public void Dispose()
        {
            try { Directory.Delete(Dir, true); } catch { }
        }

        protected static Dictionary<string, object> D(params object[] kv)
        {
            var d = new Dictionary<string, object>();
            for (int i = 0; i < kv.Length; i += 2)
                d[(string)kv[i]] = kv[i + 1];
            return d;
        }

        protected static long AsLong(object o) => Convert.ToInt64(o);
    }

    public class TestWormStorage : TempWorm
    {
        [Fact] public void test_empty_storage_returns_zero_hash()
            => Assert.Equal(new string('0', 64), Storage.GetLastHash());

        [Fact] public void test_append_and_read()
        {
            var rec = Storage.Append(D("op", "test", "val", 42));
            Assert.Contains("record_hash", rec);
            Assert.Contains("prev_hash", rec);
            Assert.Equal("test", ((Dictionary<string, object>)rec["payload"])["op"]);
            Assert.Single(Storage.ReadAll());
        }

        [Fact] public void test_hash_chaining()
        {
            var r1 = Storage.Append(D("op", "first"));
            var r2 = Storage.Append(D("op", "second"));
            Assert.Equal(r1["record_hash"], r2["prev_hash"]);
        }

        [Fact] public void test_integrity_valid_chain()
        {
            Storage.Append(D("op", "a"));
            Storage.Append(D("op", "b"));
            var (valid, err) = Storage.VerifyIntegrity();
            Assert.True(valid);
            Assert.Null(err);
        }

        [Fact] public void test_tamper_detection()
        {
            Storage.Append(D("op", "legit"));
            Storage.Append(D("op", "also_legit"));
            var lines = File.ReadAllLines(StoragePath).ToList();
            var record = JsonSerializer.Deserialize<Dictionary<string, JsonElement>>(lines[0]);
            var payload = JsonSerializer.Deserialize<Dictionary<string, JsonElement>>(record["payload"].GetRawText());
            payload["op"] = JsonSerializer.Deserialize<JsonElement>("\"TAMPERED\"");
            record["payload"] = JsonSerializer.Deserialize<JsonElement>(JsonSerializer.Serialize(payload));
            lines[0] = JsonSerializer.Serialize(record);
            File.WriteAllLines(StoragePath, lines);
            var (valid, err) = Storage.VerifyIntegrity();
            Assert.False(valid);
            Assert.Contains("Hash mismatch", err);
        }

        [Fact] public void test_empty_payload_rejected()
            => Assert.Throws<WormRecordError>(() => Storage.Append(new Dictionary<string, object>()));

        [Fact] public void test_non_dict_payload_rejected()
            => Assert.Throws<WormRecordError>(() => Storage.Append("not a dict"));

        [Fact] public void test_record_count()
        {
            Assert.Equal(0, Storage.RecordCount());
            Storage.Append(D("op", "x"));
            Storage.Append(D("op", "y"));
            Assert.Equal(2, Storage.RecordCount());
        }

        [Fact] public void test_tail()
        {
            for (int i = 0; i < 20; i++) Storage.Append(D("i", i));
            var tail = Storage.Tail(5);
            Assert.Equal(5, tail.Count);
            Assert.Equal(15, AsLong(((Dictionary<string, object>)tail[0]["payload"])["i"]));
        }

        [Fact] public void test_corrupt_json_detected()
        {
            File.WriteAllText(StoragePath, "NOT VALID JSON\n");
            Assert.ThrowsAny<WormStorageError>(() => Storage.ReadAll());
        }
    }

    public class TestFinanceTwin : TempWorm
    {
        readonly FinanceTwinEngine twin;
        public TestFinanceTwin() { twin = new FinanceTwinEngine(Storage); }

        [Fact] public void test_create_account()
        {
            var res = twin.ExecuteCommand("CREATE_ACCOUNT", "admin", D("account_id", "ACC_001", "initial_balance", "1000.0000"));
            Assert.Equal(1000.0000m, twin.Accounts["ACC_001"]);
            Assert.Equal(1, twin.EventCount);
            Assert.Contains("decision_seal", res);
        }

        [Fact] public void test_create_duplicate_account_rejected()
        {
            twin.ExecuteCommand("CREATE_ACCOUNT", "admin", D("account_id", "ACC_001", "initial_balance", "0"));
            Assert.Throws<ArgumentException>(() =>
                twin.ExecuteCommand("CREATE_ACCOUNT", "admin", D("account_id", "ACC_001", "initial_balance", "0")));
        }

        [Fact] public void test_post_transaction()
        {
            twin.ExecuteCommand("CREATE_ACCOUNT", "admin", D("account_id", "A", "initial_balance", "1000"));
            twin.ExecuteCommand("CREATE_ACCOUNT", "admin", D("account_id", "B", "initial_balance", "500"));
            twin.ExecuteCommand("POST_TRANSACTION", "admin", D("transaction_id", "TX_001", "from_account", "A", "to_account", "B", "amount", "250.5000"));
            Assert.Equal(749.5000m, twin.Accounts["A"]);
            Assert.Equal(750.5000m, twin.Accounts["B"]);
        }

        [Fact] public void test_insufficient_funds_rejected()
        {
            twin.ExecuteCommand("CREATE_ACCOUNT", "admin", D("account_id", "A", "initial_balance", "100"));
            Assert.Throws<ArgumentException>(() =>
                twin.ExecuteCommand("POST_TRANSACTION", "admin", D("transaction_id", "TX_001", "from_account", "A", "to_account", "B", "amount", "200")));
        }

        [Fact] public void test_self_transaction_rejected()
        {
            twin.ExecuteCommand("CREATE_ACCOUNT", "admin", D("account_id", "A", "initial_balance", "100"));
            Assert.Throws<ArgumentException>(() =>
                twin.ExecuteCommand("POST_TRANSACTION", "admin", D("transaction_id", "TX_001", "from_account", "A", "to_account", "A", "amount", "50")));
        }

        [Fact] public void test_unknown_account_rejected()
        {
            Assert.Throws<ArgumentException>(() =>
                twin.ExecuteCommand("POST_TRANSACTION", "admin", D("transaction_id", "TX_001", "from_account", "GHOST", "to_account", "B", "amount", "10")));
        }

        [Fact] public void test_state_rebuild()
        {
            twin.ExecuteCommand("CREATE_ACCOUNT", "admin", D("account_id", "A", "initial_balance", "500"));
            twin.ExecuteCommand("CREATE_ACCOUNT", "admin", D("account_id", "B", "initial_balance", "200"));
            twin.ExecuteCommand("POST_TRANSACTION", "admin", D("transaction_id", "TX_001", "from_account", "A", "to_account", "B", "amount", "100"));
            var twin2 = new FinanceTwinEngine(Storage);
            Assert.Equal(400.0000m, twin2.Accounts["A"]);
            Assert.Equal(300.0000m, twin2.Accounts["B"]);
            Assert.Equal(twin.EventCount, twin2.EventCount);
        }

        [Fact] public void test_verify_consistency()
        {
            twin.ExecuteCommand("CREATE_ACCOUNT", "admin", D("account_id", "X", "initial_balance", "1000"));
            var (valid, err) = twin.VerifyLedgerConsistency();
            Assert.True(valid);
            Assert.Null(err);
        }

        [Fact] public void test_invalid_operation_rejected()
            => Assert.Throws<ArgumentException>(() => twin.ExecuteCommand("HACK_DATABASE", "admin", D()));

        [Fact] public void test_empty_actor_rejected()
            => Assert.Throws<ArgumentException>(() => twin.ExecuteCommand("CREATE_ACCOUNT", "", D("account_id", "A")));

        [Fact] public void test_negative_balance_rejected()
            => Assert.Throws<ArgumentException>(() => twin.ExecuteCommand("CREATE_ACCOUNT", "admin", D("account_id", "A", "initial_balance", "-100")));

        [Fact] public void test_decision_seal_generated()
        {
            twin.ExecuteCommand("CREATE_ACCOUNT", "admin", D("account_id", "A", "initial_balance", "100"));
            Assert.NotNull(twin.LatestDecisionSeal);
            Assert.Contains("cryptographic_digest", twin.LatestDecisionSeal);
            Assert.Equal(CryptographicAuditLayer.SealVersion, twin.LatestDecisionSeal["seal_version"]);
        }

        [Fact] public void test_list_accounts()
        {
            twin.ExecuteCommand("CREATE_ACCOUNT", "admin", D("account_id", "A", "initial_balance", "100"));
            twin.ExecuteCommand("CREATE_ACCOUNT", "admin", D("account_id", "B", "initial_balance", "200"));
            var accounts = twin.ListAccounts();
            Assert.Equal(2, accounts.Count);
            Assert.Contains("A", accounts);
            Assert.Contains("B", accounts);
        }

        [Fact] public void test_reverse_transaction()
        {
            twin.ExecuteCommand("CREATE_ACCOUNT", "admin", D("account_id", "A", "initial_balance", "1000"));
            twin.ExecuteCommand("CREATE_ACCOUNT", "admin", D("account_id", "B", "initial_balance", "500"));
            twin.ExecuteCommand("POST_TRANSACTION", "admin", D("transaction_id", "TX_001", "from_account", "A", "to_account", "B", "amount", "100"));
            var a = twin.Accounts["A"];
            var b = twin.Accounts["B"];
            twin.ExecuteCommand("REVERSE_TRANSACTION", "admin", D("transaction_id", "TX_001"));
            Assert.Equal("REVERSED", twin.Transactions["TX_001"]["status"]);
            Assert.Equal(a + 100m, twin.Accounts["A"]);
            Assert.Equal(b - 100m, twin.Accounts["B"]);
        }

        [Fact] public void test_double_reverse_rejected()
        {
            twin.ExecuteCommand("CREATE_ACCOUNT", "admin", D("account_id", "A", "initial_balance", "1000"));
            twin.ExecuteCommand("CREATE_ACCOUNT", "admin", D("account_id", "B", "initial_balance", "500"));
            twin.ExecuteCommand("POST_TRANSACTION", "admin", D("transaction_id", "TX_001", "from_account", "A", "to_account", "B", "amount", "100"));
            twin.ExecuteCommand("REVERSE_TRANSACTION", "admin", D("transaction_id", "TX_001"));
            Assert.Throws<ArgumentException>(() =>
                twin.ExecuteCommand("REVERSE_TRANSACTION", "admin", D("transaction_id", "TX_001")));
        }
    }

    public class TestAuditLayer
    {
        static Dictionary<string, object> Seal(string id, string parent, string ts, string actor, string op, string prev, string resulting, Dictionary<string, object> meta)
            => CryptographicAuditLayer.GenerateSeal(id, parent, ts, actor, op, prev, resulting, meta);

        [Fact] public void test_generate_and_verify_seal()
        {
            var seal = Seal("evt_001", new string('0', 64), "2026-01-01T00:00:00Z", "admin", "CREATE_ACCOUNT", new string('0', 64), "abc123", D("account_id", "ACC_001"));
            Assert.True(CryptographicAuditLayer.VerifySeal(seal));
            Assert.Equal(CryptographicAuditLayer.SealVersion, seal["seal_version"]);
        }

        [Fact] public void test_tampered_seal_detected()
        {
            var seal = Seal("evt_002", new string('0', 64), "2026-01-01T00:00:00Z", "admin", "CREATE_ACCOUNT", new string('0', 64), "abc", D());
            seal["actor"] = "TAMPERED";
            Assert.False(CryptographicAuditLayer.VerifySeal(seal));
        }

        [Fact] public void test_chain_verify()
        {
            var s1 = Seal("evt_1", new string('0', 64), "t1", "a", "OP1", new string('0', 64), "h1", D());
            var s2 = Seal("evt_2", (string)s1["cryptographic_digest"], "t2", "a", "OP2", "h1", "h2", D());
            var (valid, _) = CryptographicAuditLayer.ChainVerify(new() { s1, s2 });
            Assert.True(valid);
        }

        [Fact] public void test_chain_verify_break()
        {
            var s1 = Seal("evt_1", new string('0', 64), "t1", "a", "OP1", new string('0', 64), "h1", D());
            var s2 = Seal("evt_2", "WRONG_HASH", "t2", "a", "OP2", "h1", "h2", D());
            var (valid, err) = CryptographicAuditLayer.ChainVerify(new() { s1, s2 });
            Assert.False(valid);
            Assert.Contains("chain break", err.ToLowerInvariant());
        }

        [Fact] public void test_verify_empty_seal()
        {
            Assert.False(CryptographicAuditLayer.VerifySeal(new Dictionary<string, object>()));
            Assert.False(CryptographicAuditLayer.VerifySeal(null));
        }

        static Dictionary<string, object> D(params object[] kv)
        {
            var d = new Dictionary<string, object>();
            for (int i = 0; i < kv.Length; i += 2) d[(string)kv[i]] = kv[i + 1];
            return d;
        }
    }

    public class TestQuantumLayer
    {
        readonly QuantumAbstractionLayer q = new("simulator");

        [Fact] public void test_entropy_is_deterministic_with_seed()
        {
            var qDet = new QuantumAbstractionLayer("simulator", "test_seed");
            Assert.Equal(qDet.GetQuantumEntropy("mod"), qDet.GetQuantumEntropy("mod"));
        }

        [Fact] public void test_entropy_changes_per_seed()
        {
            var q1 = new QuantumAbstractionLayer("simulator", "seed_a");
            var q2 = new QuantumAbstractionLayer("simulator", "seed_b");
            Assert.NotEqual(q1.GetQuantumEntropy(), q2.GetQuantumEntropy());
        }

        [Fact] public void test_optimization_circuit()
        {
            var result = q.RunOptimizationCircuit(new Dictionary<string, double> { ["stocks"] = 0.6, ["bonds"] = 0.4 });
            Assert.Equal("QAOA_PORTFOLIO_OPTIMIZER", result["circuit_type"]);
            Assert.Contains("quantum_entropy_digest", result);
            Assert.Equal("VALIDATED_PENDING_DETERMINISTIC_APPROVAL", result["status"]);
        }

        [Fact] public void test_optimization_empty_weights_rejected()
            => Assert.Throws<ArgumentException>(() => q.RunOptimizationCircuit(new Dictionary<string, double>()));

        [Fact] public void test_optimization_invalid_weight_rejected()
        {
            Assert.Throws<ArgumentException>(() => q.RunOptimizationCircuit(new Dictionary<string, double> { ["stocks"] = -0.5 }));
            Assert.Throws<ArgumentException>(() => q.RunOptimizationCircuit(new Dictionary<string, double> { ["stocks"] = 1.5 }));
        }

        [Fact] public void test_generate_random_bytes()
            => Assert.Equal(32, q.GenerateRandomBytes(32).Length);

        [Fact] public void test_random_bytes_invalid_length()
        {
            Assert.Throws<ArgumentException>(() => q.GenerateRandomBytes(0));
            Assert.Throws<ArgumentException>(() => q.GenerateRandomBytes(2048));
        }

        [Fact] public void test_hash_input()
            => Assert.Equal(64, q.HashInput("hello world").Length);

        [Fact] public void test_hash_input_sha256()
            => Assert.Equal(64, q.HashInput("test", "sha256").Length);

        [Fact] public void test_hash_input_unsupported_algorithm()
            => Assert.Throws<ArgumentException>(() => q.HashInput("x", "md5"));
    }

    public class TestQuantizeMoney
    {
        [Fact] public void test_string_input()
            => Assert.Equal(100.1234m, Money.QuantizeMoney("100.12345"));
        [Fact] public void test_decimal_input()
            => Assert.Equal(50.0000m, Money.QuantizeMoney(50.00005m));
        [Fact] public void test_integer_input()
            => Assert.Equal(100.0000m, Money.QuantizeMoney(100));
        [Fact] public void test_negative_rejected()
            => Assert.Throws<ArgumentException>(() => Money.QuantizeMoney("-100"));
        [Fact] public void test_zero_allowed()
            => Assert.Equal(0.0000m, Money.QuantizeMoney("0"));
    }

    public class TestRateLimiter
    {
        [Fact] public void test_allows_within_limit()
        {
            var rl = new RateLimiter(60, 5);
            for (int i = 0; i < 5; i++) Assert.True(rl.Check());
        }

        [Fact] public void test_blocks_over_limit()
        {
            var rl = new RateLimiter(60, 3);
            for (int i = 0; i < 3; i++) rl.Check();
            Assert.False(rl.Check());
        }
    }
}
