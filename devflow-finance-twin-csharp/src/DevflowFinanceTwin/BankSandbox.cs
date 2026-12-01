// Port of products/bank_sandbox.py (sha256 2be8d2ccee4e46c7442bfd9bcf78fa4dafdbb5d9e50a0c248cd0ec15710f1436)
// SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
using System;
using System.Collections.Generic;
using System.IO;
using System.Text.Json;

namespace DevflowFinanceTwin
{
    public static class BankSandbox
    {
        public static int Run(bool probeRejection)
        {
            var folder = Directory.CreateTempSubdirectory("devflow-bank-");
            try
            {
                var storage = new WormStorageEngine(Path.Combine(folder.FullName, "sandbox.worm"));
                var bank = new FinanceTwinEngine(storage);
                foreach (var (account, balance) in new[] { ("treasury", "1000.0000"), ("customer", "0.0000") })
                    bank.ExecuteCommand("CREATE_ACCOUNT", "sandbox", new Dictionary<string, object> {
                        ["account_id"] = account, ["initial_balance"] = balance
                    });
                if (probeRejection)
                {
                    int before = storage.RecordCount();
                    try
                    {
                        bank.ExecuteCommand("CREATE_ACCOUNT", "sandbox", new Dictionary<string, object> {
                            ["account_id"] = "treasury", ["initial_balance"] = "0"
                        });
                    }
                    catch (ArgumentException exc)
                    {
                        int after = storage.RecordCount();
                        bool replayFailed = false;
                        try { new FinanceTwinEngine(storage); }
                        catch (ArgumentException) { replayFailed = true; }
                        Console.WriteLine(JsonSerializer.Serialize(new Dictionary<string, object> {
                            ["rejected"] = exc.Message,
                            ["records_before"] = before,
                            ["records_after"] = after,
                            ["replay_failed"] = replayFailed,
                            ["release_blocker"] = after != before
                        }, new JsonSerializerOptions { WriteIndented = true }));
                        return 0;
                    }
                    throw new InvalidOperationException("Duplicate account was not rejected");
                }
                bank.ExecuteCommand("POST_TRANSACTION", "sandbox", new Dictionary<string, object> {
                    ["transaction_id"] = "sandbox-transfer",
                    ["from_account"] = "treasury",
                    ["to_account"] = "customer",
                    ["amount"] = "125.5000"
                });
                var (valid, error) = bank.VerifyLedgerConsistency();
                var restored = new FinanceTwinEngine(storage);
                if (!valid) throw new InvalidOperationException(error);
                var accounts = restored.ListAccounts();
                if (accounts["treasury"] != "874.5000" || accounts["customer"] != "125.5000")
                    throw new InvalidOperationException("account mismatch");
                if (restored.ComputeStateHash() != bank.ComputeStateHash())
                    throw new InvalidOperationException("state hash mismatch");
                Console.WriteLine(JsonSerializer.Serialize(new Dictionary<string, object> {
                    ["product"] = "Build Your Own Bank",
                    ["mode"] = "local sandbox",
                    ["accounts"] = restored.ListAccounts(),
                    ["events"] = restored.EventCount,
                    ["history_verified"] = valid,
                    ["state_hash"] = restored.ComputeStateHash()
                }, new JsonSerializerOptions { WriteIndented = true }));
                return 0;
            }
            finally
            {
                try { Directory.Delete(folder.FullName, true); } catch { }
            }
        }
    }
}
