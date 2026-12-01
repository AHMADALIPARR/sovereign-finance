// Port of tests/test_stack.py (integration + edge cases)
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
    public class TestIntegration : TempWorm
    {
        readonly FinanceTwinEngine twin;
        public TestIntegration() : base("ledger.worm") { twin = new FinanceTwinEngine(Storage); }

        [Fact]
        public void test_full_lifecycle()
        {
            twin.ExecuteCommand("CREATE_ACCOUNT", "admin", D("account_id", "ACC_001", "initial_balance", "10000.0000"));
            twin.ExecuteCommand("CREATE_ACCOUNT", "admin", D("account_id", "ACC_002", "initial_balance", "5000.0000"));
            twin.ExecuteCommand("POST_TRANSACTION", "admin", D("transaction_id", "TX_001", "from_account", "ACC_001", "to_account", "ACC_002", "amount", "2500.0000"));
            twin.ExecuteCommand("POST_TRANSACTION", "admin", D("transaction_id", "TX_002", "from_account", "ACC_002", "to_account", "ACC_001", "amount", "1000.0000"));
            Assert.Equal(8500.0000m, twin.Accounts["ACC_001"]);
            Assert.Equal(6500.0000m, twin.Accounts["ACC_002"]);
            Assert.Equal(4, twin.EventCount);
            var (valid, _) = twin.VerifyLedgerConsistency();
            Assert.True(valid);
            var rebuilt = new FinanceTwinEngine(Storage);
            Assert.Equal(8500.0000m, rebuilt.Accounts["ACC_001"]);
            Assert.Equal(6500.0000m, rebuilt.Accounts["ACC_002"]);
            Assert.Equal(4, rebuilt.EventCount);
        }

        [Fact]
        public void test_adversarial_tampering_detection()
        {
            twin.ExecuteCommand("CREATE_ACCOUNT", "admin", D("account_id", "ACC_001", "initial_balance", "5000.0000"));
            twin.ExecuteCommand("CREATE_ACCOUNT", "admin", D("account_id", "ACC_002", "initial_balance", "1000.0000"));
            twin.ExecuteCommand("POST_TRANSACTION", "admin", D("transaction_id", "TX_201", "from_account", "ACC_001", "to_account", "ACC_002", "amount", "100.0000"));
            var (v1, _) = twin.VerifyLedgerConsistency();
            Assert.True(v1);
            var lines = File.ReadAllLines(StoragePath);
            // Mutate first record payload like the pytest: initial_balance -> 99999.0000
            lines[0] = lines[0].Replace("5000.0000", "99999.0000");
            File.WriteAllLines(StoragePath, lines);
            var (valid, err) = twin.VerifyLedgerConsistency();
            Assert.False(valid);
            Assert.Contains("Hash mismatch", err);
        }

        [Fact]
        public void test_quantum_isolation()
        {
            twin.ExecuteCommand("CREATE_ACCOUNT", "admin", D("account_id", "ACC_001", "initial_balance", "1000"));
            var quantum = new QuantumAbstractionLayer("simulator");
            var result = quantum.RunOptimizationCircuit(new Dictionary<string, double> { ["stocks"] = 0.6, ["bonds"] = 0.4 });
            Assert.False(result.ContainsKey("accounts"));
            Assert.Equal("VALIDATED_PENDING_DETERMINISTIC_APPROVAL", result["status"]);
            Assert.Equal(1000.0000m, twin.Accounts["ACC_001"]);
        }
    }

    public class TestEdgeCasesWorm : TempWorm
    {
        public TestEdgeCasesWorm() : base("edge.worm") {}

        [Fact]
        public void test_concurrent_appends()
        {
            for (int i = 0; i < 100; i++) Storage.Append(D("i", i, "data", $"record_{i}"));
            var (valid, _) = Storage.VerifyIntegrity();
            Assert.True(valid);
            Assert.Equal(100, Storage.RecordCount());
        }

        [Fact]
        public void test_large_payload()
        {
            var rec = Storage.Append(D("big", new string('x', 100000)));
            Assert.Contains("record_hash", rec);
            Assert.Equal(1, Storage.RecordCount());
        }

        [Fact]
        public void test_unicode_payload()
        {
            var payload = D("name", "Ahmad Ali Parr", "arabic", "\u00d8\u00a7\u00d9\u201e\u0020", "emoji", "\u00f0\u0178\u201d\u0090");
            Storage.Append(payload);
            var records = Storage.ReadAll();
            var p = (Dictionary<string, object>)records[0]["payload"];
            Assert.Equal("Ahmad Ali Parr", p["name"]);
            Assert.Equal("\u00d8\u00a7\u00d9\u201e\u0020", p["arabic"]);
            Assert.Equal("\u00f0\u0178\u201d\u0090", p["emoji"]);
        }

        [Fact]
        public void test_deeply_nested_payload()
        {
            var nested = D("level", D("level", D("level", D("level", D("deep", "value")))));
            Storage.Append(nested);
            var records = Storage.ReadAll();
            object cur = records[0]["payload"];
            foreach (var k in new[] { "level", "level", "level", "level" })
                cur = ((Dictionary<string, object>)cur)[k];
            Assert.Equal("value", ((Dictionary<string, object>)cur)["deep"]);
        }

        [Fact]
        public void test_empty_string_values()
        {
            var rec = Storage.Append(D("key", "", "other", ""));
            Assert.Contains("record_hash", rec);
        }

        [Fact]
        public void test_null_values_in_payload()
        {
            Storage.Append(D("key", null, "other", 0));
            var p = (Dictionary<string, object>)Storage.ReadAll()[0]["payload"];
            Assert.Null(p["key"]);
            Assert.Equal(0L, Convert.ToInt64(p["other"]));
        }

        [Fact]
        public void test_special_float_values()
        {
            Assert.Throws<ArgumentException>(() => Money.QuantizeMoney(double.NaN));
            Assert.Throws<ArgumentException>(() => Money.QuantizeMoney(double.PositiveInfinity));
        }

        [Fact]
        public void test_storage_created_with_mode_600()
        {
            Assert.True(File.Exists(StoragePath));
            if (!OperatingSystem.IsWindows())
            {
                var mode = File.GetUnixFileMode(StoragePath);
                Assert.False(mode.HasFlag(UnixFileMode.OtherRead));
            }
        }

        [Fact]
        public void test_read_nonexistent_file()
        {
            File.Delete(StoragePath);
            Assert.Empty(Storage.ReadAll());
        }

        [Fact]
        public void test_get_hash_after_many_records()
        {
            string last = new string('0', 64);
            for (int i = 0; i < 50; i++)
                last = (string)Storage.Append(D("i", i))["record_hash"];
            Assert.Equal(last, Storage.GetLastHash());
        }
    }

    public class TestEdgeCasesTwin : TempWorm
    {
        readonly FinanceTwinEngine twin;
        public TestEdgeCasesTwin() : base("edge.worm") { twin = new FinanceTwinEngine(Storage); }

        [Fact]
        public void test_many_accounts()
        {
            for (int i = 0; i < 100; i++)
                twin.ExecuteCommand("CREATE_ACCOUNT", "admin", D("account_id", $"ACC_{i:000}", "initial_balance", (i * 100).ToString()));
            Assert.Equal(100, twin.Accounts.Count);
            Assert.Equal(100, twin.EventCount);
        }

        [Fact]
        public void test_many_transactions()
        {
            twin.ExecuteCommand("CREATE_ACCOUNT", "admin", D("account_id", "A", "initial_balance", "100000"));
            twin.ExecuteCommand("CREATE_ACCOUNT", "admin", D("account_id", "B", "initial_balance", "0"));
            for (int i = 0; i < 50; i++)
                twin.ExecuteCommand("POST_TRANSACTION", "admin", D("transaction_id", $"TX_{i:000}", "from_account", "A", "to_account", "B", "amount", "100"));
            Assert.Equal(95000.0000m, twin.Accounts["A"]);
            Assert.Equal(5000.0000m, twin.Accounts["B"]);
        }

        [Fact]
        public void test_exact_balance_transaction()
        {
            twin.ExecuteCommand("CREATE_ACCOUNT", "admin", D("account_id", "A", "initial_balance", "100"));
            twin.ExecuteCommand("CREATE_ACCOUNT", "admin", D("account_id", "B", "initial_balance", "0"));
            twin.ExecuteCommand("POST_TRANSACTION", "admin", D("transaction_id", "TX_001", "from_account", "A", "to_account", "B", "amount", "100"));
            Assert.Equal(0.0000m, twin.Accounts["A"]);
            Assert.Equal(100.0000m, twin.Accounts["B"]);
        }

        [Fact]
        public void test_one_cent_transaction()
        {
            twin.ExecuteCommand("CREATE_ACCOUNT", "admin", D("account_id", "A", "initial_balance", "10"));
            twin.ExecuteCommand("CREATE_ACCOUNT", "admin", D("account_id", "B", "initial_balance", "0"));
            twin.ExecuteCommand("POST_TRANSACTION", "admin", D("transaction_id", "TX_001", "from_account", "A", "to_account", "B", "amount", "0.0001"));
            Assert.Equal(9.9999m, twin.Accounts["A"]);
            Assert.Equal(0.0001m, twin.Accounts["B"]);
        }

        [Fact]
        public void test_large_amount_transaction()
        {
            twin.ExecuteCommand("CREATE_ACCOUNT", "admin", D("account_id", "A", "initial_balance", "99999999999999.9999"));
            twin.ExecuteCommand("CREATE_ACCOUNT", "admin", D("account_id", "B", "initial_balance", "0"));
            twin.ExecuteCommand("POST_TRANSACTION", "admin", D("transaction_id", "TX_001", "from_account", "A", "to_account", "B", "amount", "99999999999999.9999"));
            Assert.Equal(0.0000m, twin.Accounts["A"]);
        }

        [Fact]
        public void test_over_limit_amount_rejected()
        {
            twin.ExecuteCommand("CREATE_ACCOUNT", "admin", D("account_id", "A", "initial_balance", "99999999999999999.9999"));
            twin.ExecuteCommand("CREATE_ACCOUNT", "admin", D("account_id", "B", "initial_balance", "0"));
            Assert.Throws<ArgumentException>(() =>
                twin.ExecuteCommand("POST_TRANSACTION", "admin", D("transaction_id", "TX_001", "from_account", "A", "to_account", "B", "amount", "99999999999999999.9999")));
        }

        [Fact]
        public void test_fractional_cents_rounded()
        {
            twin.ExecuteCommand("CREATE_ACCOUNT", "admin", D("account_id", "A", "initial_balance", "100"));
            twin.ExecuteCommand("CREATE_ACCOUNT", "admin", D("account_id", "B", "initial_balance", "0"));
            twin.ExecuteCommand("POST_TRANSACTION", "admin", D("transaction_id", "TX_001", "from_account", "A", "to_account", "B", "amount", "33.33333"));
            Assert.Equal(33.3333m, twin.Accounts["B"]);
        }

        [Fact]
        public void test_multiple_reversals_accumulate()
        {
            twin.ExecuteCommand("CREATE_ACCOUNT", "admin", D("account_id", "A", "initial_balance", "1000"));
            twin.ExecuteCommand("CREATE_ACCOUNT", "admin", D("account_id", "B", "initial_balance", "1000"));
            twin.ExecuteCommand("POST_TRANSACTION", "admin", D("transaction_id", "TX_001", "from_account", "A", "to_account", "B", "amount", "100"));
            twin.ExecuteCommand("POST_TRANSACTION", "admin", D("transaction_id", "TX_002", "from_account", "A", "to_account", "B", "amount", "200"));
            twin.ExecuteCommand("REVERSE_TRANSACTION", "admin", D("transaction_id", "TX_001"));
            twin.ExecuteCommand("REVERSE_TRANSACTION", "admin", D("transaction_id", "TX_002"));
            Assert.Equal(1000.0000m, twin.Accounts["A"]);
            Assert.Equal(1000.0000m, twin.Accounts["B"]);
        }

        [Fact]
        public void test_state_hash_deterministic()
        {
            twin.ExecuteCommand("CREATE_ACCOUNT", "admin", D("account_id", "A", "initial_balance", "500"));
            var hash1 = twin.ComputeStateHash();
            var twin2 = new FinanceTwinEngine(Storage);
            Assert.Equal(hash1, twin2.ComputeStateHash());
        }

        [Fact]
        public void test_state_hash_changes_on_mutation()
        {
            twin.ExecuteCommand("CREATE_ACCOUNT", "admin", D("account_id", "A", "initial_balance", "500"));
            var hash1 = twin.ComputeStateHash();
            twin.ExecuteCommand("CREATE_ACCOUNT", "admin", D("account_id", "B", "initial_balance", "300"));
            Assert.NotEqual(hash1, twin.ComputeStateHash());
        }

        [Fact]
        public void test_verify_after_many_operations()
        {
            twin.ExecuteCommand("CREATE_ACCOUNT", "admin", D("account_id", "A", "initial_balance", "1000000"));
            twin.ExecuteCommand("CREATE_ACCOUNT", "admin", D("account_id", "B", "initial_balance", "0"));
            for (int i = 0; i < 100; i++)
            {
                twin.ExecuteCommand("POST_TRANSACTION", "admin", D("transaction_id", $"TX_A_{i}", "from_account", "A", "to_account", "B", "amount", "1"));
                twin.ExecuteCommand("POST_TRANSACTION", "admin", D("transaction_id", $"TX_B_{i}", "from_account", "B", "to_account", "A", "amount", "0.5"));
            }
            var (valid, _) = twin.VerifyLedgerConsistency();
            Assert.True(valid);
        }

        [Fact]
        public void test_get_account_balance()
        {
            twin.ExecuteCommand("CREATE_ACCOUNT", "admin", D("account_id", "A", "initial_balance", "42"));
            Assert.Equal(42.0000m, twin.GetAccountBalance("A"));
            Assert.Null(twin.GetAccountBalance("GHOST"));
        }

        [Fact]
        public void test_get_transaction()
        {
            twin.ExecuteCommand("CREATE_ACCOUNT", "admin", D("account_id", "A", "initial_balance", "100"));
            twin.ExecuteCommand("CREATE_ACCOUNT", "admin", D("account_id", "B", "initial_balance", "0"));
            twin.ExecuteCommand("POST_TRANSACTION", "admin", D("transaction_id", "TX_001", "from_account", "A", "to_account", "B", "amount", "50"));
            var tx = twin.GetTransaction("TX_001");
            Assert.NotNull(tx);
            Assert.Equal("POSTED", tx["status"]);
            Assert.Null(twin.GetTransaction("GHOST"));
        }
    }

    public class TestEdgeCasesAudit
    {
        static Dictionary<string, object> D(params object[] kv)
        {
            var d = new Dictionary<string, object>();
            for (int i = 0; i < kv.Length; i += 2) d[(string)kv[i]] = kv[i + 1];
            return d;
        }

        [Fact]
        public void test_seal_with_all_none_values()
        {
            var seal = CryptographicAuditLayer.GenerateSeal("evt_001", new string('0', 64), "2026-01-01T00:00:00Z", "admin", "OP", new string('0', 64), "abc", D("key", null));
            Assert.True(CryptographicAuditLayer.VerifySeal(seal));
        }

        [Fact]
        public void test_seal_with_nested_metadata()
        {
            var metadata = D("a", D("b", D("c", new List<object> { 1, 2, 3 })));
            var seal = CryptographicAuditLayer.GenerateSeal("evt_001", new string('0', 64), "t", "a", "OP", new string('0', 64), "h", metadata);
            Assert.True(CryptographicAuditLayer.VerifySeal(seal));
        }

        [Fact]
        public void test_chain_verify_single_seal()
        {
            var seal = CryptographicAuditLayer.GenerateSeal("evt_1", new string('0', 64), "t", "a", "OP", new string('0', 64), "h", D());
            var (valid, _) = CryptographicAuditLayer.ChainVerify(new() { seal });
            Assert.True(valid);
        }

        [Fact]
        public void test_chain_verify_empty_list()
        {
            var (valid, _) = CryptographicAuditLayer.ChainVerify(new());
            Assert.True(valid);
        }

        [Fact]
        public void test_seal_digest_is_64_hex_chars()
        {
            var seal = CryptographicAuditLayer.GenerateSeal("evt_1", new string('0', 64), "t", "a", "OP", new string('0', 64), "h", D());
            var digest = (string)seal["cryptographic_digest"];
            Assert.Equal(64, digest.Length);
            Assert.True(digest.All(c => "0123456789abcdef".Contains(c)));
        }
    }

    public class TestEdgeCasesQuantum
    {
        [Fact]
        public void test_zero_weight_portfolio()
        {
            var q = new QuantumAbstractionLayer("simulator");
            var result = q.RunOptimizationCircuit(new Dictionary<string, double> { ["a"] = 0.0, ["b"] = 0.0 });
            Assert.Equal("QAOA_PORTFOLIO_OPTIMIZER", result["circuit_type"]);
        }

        [Fact]
        public void test_full_weight_portfolio()
        {
            var q = new QuantumAbstractionLayer("simulator");
            var result = q.RunOptimizationCircuit(new Dictionary<string, double> { ["all_in"] = 1.0 });
            Assert.Contains("suggested_allocations", result);
        }

        [Fact]
        public void test_many_assets()
        {
            var q = new QuantumAbstractionLayer("simulator");
            var weights = new Dictionary<string, double>();
            for (int i = 0; i < 50; i++) weights[$"asset_{i}"] = 0.02;
            var result = q.RunOptimizationCircuit(weights);
            Assert.Equal(50, ((IDictionary)result["suggested_allocations"]).Count);
        }

        [Fact]
        public void test_entropy_length()
        {
            var q = new QuantumAbstractionLayer("simulator");
            Assert.Equal(64, q.GetQuantumEntropy().Length);
        }

        [Fact]
        public void test_deterministic_mode_reproducible()
        {
            var q1 = new QuantumAbstractionLayer("simulator", "fixed_seed_42");
            var q2 = new QuantumAbstractionLayer("simulator", "fixed_seed_42");
            Assert.Equal(q1.GetQuantumEntropy("test"), q2.GetQuantumEntropy("test"));
        }

        [Fact]
        public void test_random_bytes_unique()
        {
            var q = new QuantumAbstractionLayer("simulator");
            Assert.NotEqual(q.GenerateRandomBytes(32), q.GenerateRandomBytes(32));
        }

        [Fact]
        public void test_hash_input_deterministic()
        {
            var q = new QuantumAbstractionLayer("simulator");
            Assert.Equal(q.HashInput("data"), q.HashInput("data"));
        }

        [Fact]
        public void test_hash_input_different_inputs()
        {
            var q = new QuantumAbstractionLayer("simulator");
            Assert.NotEqual(q.HashInput("data1"), q.HashInput("data2"));
        }
    }

    public class TestEdgeCasesIntegration : TempWorm
    {
        readonly FinanceTwinEngine twin;
        public TestEdgeCasesIntegration() : base("edge.worm") { twin = new FinanceTwinEngine(Storage); }

        [Fact]
        public void test_rapid_create_and_verify()
        {
            for (int i = 0; i < 50; i++)
                twin.ExecuteCommand("CREATE_ACCOUNT", "admin", D("account_id", $"ACC_{i}", "initial_balance", i.ToString()));
            var (valid, _) = twin.VerifyLedgerConsistency();
            Assert.True(valid);
        }

        [Fact]
        public void test_roundtrip_serialization()
        {
            twin.ExecuteCommand("CREATE_ACCOUNT", "admin", D("account_id", "ACC_001", "initial_balance", "12345.6789"));
            var twin2 = new FinanceTwinEngine(Storage);
            Assert.Equal(12345.6789m, twin2.Accounts["ACC_001"]);
        }

        [Fact]
        public void test_interleaved_operations()
        {
            twin.ExecuteCommand("CREATE_ACCOUNT", "admin", D("account_id", "A", "initial_balance", "10000"));
            twin.ExecuteCommand("CREATE_ACCOUNT", "admin", D("account_id", "B", "initial_balance", "5000"));
            twin.ExecuteCommand("CREATE_ACCOUNT", "admin", D("account_id", "C", "initial_balance", "1000"));
            twin.ExecuteCommand("POST_TRANSACTION", "admin", D("transaction_id", "TX_001", "from_account", "A", "to_account", "B", "amount", "500"));
            twin.ExecuteCommand("CREATE_INVOICE", "admin", D("invoice_id", "INV_001", "amount", "200"));
            twin.ExecuteCommand("POST_TRANSACTION", "admin", D("transaction_id", "TX_002", "from_account", "B", "to_account", "C", "amount", "100"));
            twin.ExecuteCommand("REVERSE_TRANSACTION", "admin", D("transaction_id", "TX_002"));
            twin.ExecuteCommand("CREATE_OBLIGATION", "admin", D("obligation_id", "OBL_001", "amount", "500"));
            var (valid, _) = twin.VerifyLedgerConsistency();
            Assert.True(valid);
            Assert.Equal(8, twin.EventCount);
        }

        [Fact]
        public void test_clone_and_diverge()
        {
            twin.ExecuteCommand("CREATE_ACCOUNT", "admin", D("account_id", "A", "initial_balance", "1000"));
            var twin2 = new FinanceTwinEngine(Storage);
            twin.ExecuteCommand("CREATE_ACCOUNT", "admin", D("account_id", "B", "initial_balance", "500"));
            Assert.False(twin2.Accounts.ContainsKey("B"));
            twin2.RebuildState();
            Assert.True(twin2.Accounts.ContainsKey("B"));
        }

        [Fact]
        public void test_verify_detects_injected_record()
        {
            twin.ExecuteCommand("CREATE_ACCOUNT", "admin", D("account_id", "A", "initial_balance", "100"));
            File.AppendAllText(StoragePath, "{\"prev_hash\":\"DEADBEEF\",\"payload\":{\"operation\":\"INJECTED\"},\"record_hash\":\"fake_hash\"}\n");
            var (valid, err) = twin.VerifyLedgerConsistency();
            Assert.False(valid);
            Assert.Contains("Chain break", err);
        }
    }
}
