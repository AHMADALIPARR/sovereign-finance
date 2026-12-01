// Port of src/cli.py and products/bank_sandbox.py
// SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
// Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust.
using System;
using System.Collections.Generic;
using DevflowFinanceTwin;

const int ExitOk = 0;
const int ExitError = 1;
const int ExitUsage = 2;

Console.CancelKeyPress += (_, e) =>
{
    e.Cancel = true;
    Console.Error.WriteLine("\nInterrupted. Exiting gracefully.");
    Environment.Exit(ExitOk);
};

string storagePath = "ledger.worm";
var argsList = new List<string>(args);
for (int i = 0; i < argsList.Count; i++)
{
    if (argsList[i] == "--storage" && i + 1 < argsList.Count)
    {
        storagePath = argsList[i + 1];
        argsList.RemoveAt(i);
        argsList.RemoveAt(i);
        break;
    }
}

if (argsList.Count == 0)
{
    PrintHelp();
    return ExitUsage;
}

var command = argsList[0];
try
{
    if (command == "SANDBOX" || command == "sandbox")
    {
        bool probe = argsList.Contains("--probe-rejection");
        return BankSandbox.Run(probe);
    }

    if (command == "PIPELINE" || command == "pipeline")
    {
        var dir = Opt(argsList, "--dir", "pipeline-run");
        return RunPipeline(dir);
    }

    var storage = new WormStorageEngine(storagePath);
    var twin = new FinanceTwinEngine(storage);

    if (command == "CREATE_ACCOUNT")
    {
        var accountId = Req(argsList, "--account_id");
        var balance = Opt(argsList, "--balance", "0.0000");
        var actor = Opt(argsList, "--actor", "treasurer_admin");
        var res = twin.ExecuteCommand("CREATE_ACCOUNT", actor, new Dictionary<string, object>
        {
            ["account_id"] = accountId,
            ["initial_balance"] = balance
        });
        Console.WriteLine($"Account Created: {res["event_id"]}");
        Console.WriteLine($"  WORM Hash: {Head(res["worm_record_hash"])}...");
        Console.WriteLine($"  State Hash: {Head(res["current_state_hash"])}...");
        return ExitOk;
    }
    if (command == "POST_TRANSACTION")
    {
        var actor = Opt(argsList, "--actor", "system_operator");
        var res = twin.ExecuteCommand("POST_TRANSACTION", actor, new Dictionary<string, object>
        {
            ["transaction_id"] = Req(argsList, "--tx_id"),
            ["from_account"] = Req(argsList, "--from_account"),
            ["to_account"] = Req(argsList, "--to_account"),
            ["amount"] = Req(argsList, "--amount")
        });
        Console.WriteLine($"Transaction Posted: {res["event_id"]}");
        Console.WriteLine($"  WORM Hash: {Head(res["worm_record_hash"])}...");
        Console.WriteLine($"  State Hash: {Head(res["current_state_hash"])}...");
        return ExitOk;
    }
    if (command == "CREATE_INVOICE")
    {
        var actor = Opt(argsList, "--actor", "treasurer_admin");
        var res = twin.ExecuteCommand("CREATE_INVOICE", actor, new Dictionary<string, object>
        {
            ["invoice_id"] = Req(argsList, "--invoice_id"),
            ["amount"] = Req(argsList, "--amount")
        });
        Console.WriteLine($"Invoice Created: {res["event_id"]}");
        return ExitOk;
    }
    if (command == "VERIFY_HISTORY")
    {
        var (valid, err) = twin.VerifyLedgerConsistency();
        if (valid)
        {
            Console.WriteLine("VERIFICATION SUCCESSFUL: Ledger integrity and state replay verified.");
            return ExitOk;
        }
        Console.Error.WriteLine($"VERIFICATION FAILED: {err}");
        return ExitError;
    }
    if (command == "STATUS")
    {
        Console.WriteLine($"Event Count:   {twin.EventCount}");
        Console.WriteLine($"Accounts:      {twin.Accounts.Count}");
        Console.WriteLine($"Transactions:  {twin.Transactions.Count}");
        Console.WriteLine($"Invoices:      {twin.Invoices.Count}");
        Console.WriteLine($"Obligations:   {twin.Liabilities.Count}");
        if (twin.LatestDecisionSeal is not null)
            Console.WriteLine($"Latest Seal:   {Head(twin.LatestDecisionSeal["cryptographic_digest"])}...");
        else
            Console.WriteLine("Latest Seal:   None");
        return ExitOk;
    }

    PrintHelp();
    return ExitUsage;
}
catch (ArgumentException e)
{
    Console.Error.WriteLine($"ERROR: {e.Message}");
    return ExitError;
}
catch (Exception e)
{
    Console.Error.WriteLine($"FATAL: {e.Message}");
    return ExitError;
}

static void PrintHelp()
{
    Console.WriteLine("Devflow Finance Twin — Sovereign Deterministic Finance Engine");
    Console.WriteLine("Commands: CREATE_ACCOUNT, POST_TRANSACTION, CREATE_INVOICE, VERIFY_HISTORY, STATUS, SANDBOX, PIPELINE");
    Console.WriteLine("Options: --storage <path>  (default: ledger.worm)");
    Console.WriteLine("SANDBOX [--probe-rejection]");
    Console.WriteLine("PIPELINE [--dir <empty dir>]  (twin + WORM + audit + WAT + NAND + COBOL/RPGLE/Scala/PL/I + sovereign ledger)");
}

static string Req(List<string> a, string name)
{
    int i = a.IndexOf(name);
    if (i < 0 || i + 1 >= a.Count) throw new ArgumentException($"missing {name}");
    return a[i + 1];
}

static string Opt(List<string> a, string name, string def)
{
    int i = a.IndexOf(name);
    if (i < 0 || i + 1 >= a.Count) return def;
    return a[i + 1];
}

static string Head(object o)
{
    var s = Convert.ToString(o) ?? "";
    return s.Length <= 16 ? s : s.Substring(0, 16);
}

static int RunPipeline(string dir)
{
    var p = new DevflowFinanceTwin.Integration.SystemPipeline(dir);
    p.CreateAccount("TREASURY", 1000m);
    p.CreateAccount("CUSTOMER", 0m);
    p.CreateAccount("VENDOR", 0m);
    p.Transfer("TX-1", "TREASURY", "CUSTOMER", 250.5m);
    p.Transfer("TX-2", "CUSTOMER", "VENDOR", 125m);
    p.Transfer("TX-3", "TREASURY", "VENDOR", 10.0001m);
    p.Reverse("TX-3");
    foreach (var kv in p.Twin.ListAccounts())
        Console.WriteLine($"  {kv.Key,-10} {kv.Value}");
    var r = p.Verify();
    Console.WriteLine($"WORM records: {r.WormRecords}  seals: {r.Seals}  sovereign events: {r.SovereignEvents}");
    Console.WriteLine($"Scala blocks: {r.ScalaBlocks}  PL/I blocks: {r.PliBlocks}  journal transactions: {r.JournalTransactions}");
    Console.WriteLine($"Total balance: {Money.Format(r.TotalBalance)}  opened: {Money.Format(r.TotalOpened)}");
    var sealErr = p.SealSovereign();
    if (!r.Ok || sealErr != null)
    {
        Console.Error.WriteLine($"PIPELINE FAILED: {r} {sealErr?.Message}");
        return 1;
    }
    Console.WriteLine("PIPELINE VERIFIED: all chains, replay, seals and conservation invariants hold.");
    return 0;
}
