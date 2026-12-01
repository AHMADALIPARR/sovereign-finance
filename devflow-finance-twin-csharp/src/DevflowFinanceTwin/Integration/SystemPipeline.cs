// Integration: one pipeline over the ported components.
// SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
// Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust.
//
// Every command goes through FinanceTwinEngine (decimal money, WORM append,
// decision seal) and is mirrored into:
//   - Wasm.AccountRegistry (i64 minor units, 1 unit = 0.0001),
//   - NandAlu (new balances computed on the NAND DAG and checked against both),
//   - Finance.Cobol.LedgerPost (one D and one C record per transfer),
//   - Finance.Rpgle.LedrevSrv (ledger records; reversals flip D/C there),
//   - Finance.Scala.TreasuryPipeline (SHA-256 WormBlock chain per transfer),
//   - Finance.Pli.TreasuryProgram.HashBlock (PL/I block hash chain per transfer),
//   - Sovereign.Ledger.LedgerEngine (one hash-chained Event per command),
//   - a double-entry journal (account, amount) mirroring sovereign-finance
//     k/ledger.k and haskell/Ledger.hs: every transaction sums to zero.
// Verify() checks all chains, Wasm.LedgerReplay over the WORM operations,
// the CryptographicAuditLayer seal chain, and the conservation invariants
// stated in sovereign-finance lean/Transfer.lean and coq/*.v.
using System;
using System.Collections.Generic;
using System.Globalization;
using System.IO;
using System.Linq;
using System.Security.Cryptography;
using System.Text;
using DevflowFinanceTwin.Finance.Cobol;
using DevflowFinanceTwin.Finance.Pli;
using DevflowFinanceTwin.Finance.Rpgle;
using DevflowFinanceTwin.Finance.Scala;
using DevflowFinanceTwin.Sovereign.Ledger;
using DevflowFinanceTwin.Wasm;
using SovereignEvent = DevflowFinanceTwin.Sovereign.Ledger.Event;

namespace DevflowFinanceTwin.Integration
{
    public sealed class PipelineError : Exception { public PipelineError(string m) : base(m) {} }

    public readonly record struct JournalEntry(string Account, decimal Amount);

    public sealed class VerificationReport
    {
        public readonly List<string> Failures = new();
        public bool Ok => Failures.Count == 0;
        public int WormRecords;
        public int Seals;
        public int SovereignEvents;
        public int ScalaBlocks;
        public int PliBlocks;
        public int JournalTransactions;
        public decimal TotalBalance;
        public decimal TotalOpened;
        public override string ToString() => Ok ? "OK" : string.Join("; ", Failures);
    }

    public sealed class SystemPipeline
    {
        public const string OpeningAccount = "__OPENING__";
        public const string Company = "DEVFLOW";
        public const decimal MinorPerUnit = 10000m;

        public const int OpCreateAccount = 1;
        public const int OpPostTransaction = 2;
        public const int OpReverseTransaction = 3;
        public const int OpOther = 4;

        public string Actor { get; }
        public string LedgerDate { get; }
        public WormStorageEngine Storage { get; }
        public FinanceTwinEngine Twin { get; }
        public AccountRegistry Registry { get; } = new();
        public NandAlu Alu { get; } = new();
        public LedgerPost CobolLedger { get; } = new();
        public LedrevSrv RpgLedger { get; } = new();
        public LedgerEngine Sovereign { get; }
        public IReadOnlyList<List<JournalEntry>> Journal => _journal;
        public IReadOnlyList<Dictionary<string, object>> Seals => _seals;
        public IReadOnlyList<WormBlock> ScalaBlocks => _scalaBlocks;
        public IReadOnlyList<(string prev, string input, string curr)> PliBlocks => _pliBlocks;
        public decimal TotalOpened { get; private set; }

        readonly List<List<JournalEntry>> _journal = new();
        readonly List<Dictionary<string, object>> _seals = new();
        readonly List<WormBlock> _scalaBlocks = new();
        readonly List<(string prev, string input, string curr)> _pliBlocks = new();
        readonly WormStore _scalaStore;
        string _scalaHead = new string('0', 64);
        string _pliHead = new string('0', 64);
        int _scalaSeq;
        decimal _cobolSeq;
        readonly Dictionary<string, (decimal debitSeq, decimal creditSeq)> _txLegs = new();

        public SystemPipeline(string directory, string actor = "treasurer_admin", string ledgerDate = "20261130")
        {
            Directory.CreateDirectory(directory);
            Actor = actor;
            LedgerDate = ledgerDate;
            Storage = new WormStorageEngine(Path.Combine(directory, "ledger.worm"));
            Twin = new FinanceTwinEngine(Storage);
            if (Twin.EventCount != 0)
                throw new PipelineError("SystemPipeline needs an empty WORM file.");
            _scalaStore = new WormStore(Path.Combine(directory, "treasury.worm"));
            Sovereign = LedgerEngine.NewLedgerWithConfig(new LedgerConfig
            {
                SessionID = "devflow-" + Path.GetFileName(Path.GetFullPath(directory)),
                MaxEvents = 1_000_000
            });
        }

        public static long IdHash(string accountId)
        {
            var h = SHA256.HashData(Encoding.UTF8.GetBytes(accountId));
            return BitConverter.ToInt64(h, 0);
        }

        public static long ToMinor(decimal amount)
        {
            var q = Money.QuantizeMoney(amount) * MinorPerUnit;
            if (q != decimal.Truncate(q)) throw new PipelineError($"Not a whole minor unit: {amount}");
            return checked((long)q);
        }

        public static decimal FromMinor(long minor) => minor / MinorPerUnit;

        public Dictionary<string, object> CreateAccount(string accountId, decimal initialBalance)
        {
            var initial = Money.QuantizeMoney(initialBalance);
            var res = Twin.ExecuteCommand("CREATE_ACCOUNT", Actor, new Dictionary<string, object>
            {
                ["account_id"] = accountId,
                ["initial_balance"] = Money.Format(initial)
            });
            if (Registry.CreateAccount(IdHash(accountId), ToMinor(initial)) != 1)
                throw new PipelineError($"AccountRegistry rejected {accountId}.");
            _journal.Add(new List<JournalEntry> { new(accountId, initial), new(OpeningAccount, -initial) });
            TotalOpened += initial;
            AfterCommand(res, "CREATE_ACCOUNT", accountId + "=" + Money.Format(initial));
            CheckBalance(accountId);
            return res;
        }

        public Dictionary<string, object> Transfer(string transactionId, string from, string to, decimal amount)
        {
            var amt = Money.QuantizeMoney(amount);
            var amtMinor = ToMinor(amt);
            long fromMinor = Registry.GetBalance(IdHash(from));
            long toMinor = Registry.GetBalance(IdHash(to));

            var res = Twin.ExecuteCommand("POST_TRANSACTION", Actor, new Dictionary<string, object>
            {
                ["transaction_id"] = transactionId,
                ["from_account"] = from,
                ["to_account"] = to,
                ["amount"] = Money.Format(amt)
            });

            long nandFrom = Alu.Sub(fromMinor, amtMinor);
            long nandTo = Alu.Add(toMinor, amtMinor);
            if (Registry.PostTransaction(IdHash(from), IdHash(to), amtMinor) != 1)
                throw new PipelineError($"AccountRegistry rejected {transactionId} after the twin accepted it.");
            CheckNand(from, nandFrom);
            CheckNand(to, nandTo);

            var debitSeq = ++_cobolSeq;
            var creditSeq = ++_cobolSeq;
            CobolLedger.PostEntry(Company, LedgerDate, debitSeq, amt, "D");
            CobolLedger.PostEntry(Company, LedgerDate, creditSeq, amt, "C");
            RpgLedger.PutLedger(Rec(debitSeq, transactionId, from, "D", amt));
            RpgLedger.PutLedger(Rec(creditSeq, transactionId, to, "C", amt));
            _txLegs[transactionId] = (debitSeq, creditSeq);

            _journal.Add(new List<JournalEntry> { new(from, -amt), new(to, amt) });
            ChainTreasury(transactionId, from, to, amt);
            AfterCommand(res, "POST_TRANSACTION", $"{transactionId}:{from}->{to}:{Money.Format(amt)}");
            CheckBalance(from);
            CheckBalance(to);
            return res;
        }

        public Dictionary<string, object> Reverse(string transactionId, string reasonCode = "R01")
        {
            var tx = Twin.GetTransaction(transactionId)
                     ?? throw new PipelineError($"Transaction {transactionId} not found.");
            var from = Convert.ToString(tx["from_account"], CultureInfo.InvariantCulture);
            var to = Convert.ToString(tx["to_account"], CultureInfo.InvariantCulture);
            var amt = Money.QuantizeMoney(tx["amount"]);
            var amtMinor = ToMinor(amt);
            long toMinor = Registry.GetBalance(IdHash(to));
            long fromMinor = Registry.GetBalance(IdHash(from));

            var res = Twin.ExecuteCommand("REVERSE_TRANSACTION", Actor, new Dictionary<string, object>
            {
                ["transaction_id"] = transactionId
            });

            long nandTo = Alu.Sub(toMinor, amtMinor);
            long nandFrom = Alu.Add(fromMinor, amtMinor);
            if (Registry.PostTransaction(IdHash(to), IdHash(from), amtMinor) != 1)
                throw new PipelineError($"AccountRegistry rejected reversal of {transactionId}.");
            CheckNand(to, nandTo);
            CheckNand(from, nandFrom);

            var (debitSeq, creditSeq) = _txLegs[transactionId];
            foreach (var seq in new[] { debitSeq, creditSeq })
            {
                var rsp = RpgLedger.ReverseEntry(new ReverseReq
                {
                    Company = Company, LedgerDate = LedgerDate, LedgerSeq = seq,
                    UserId = Actor, ReasonCode = reasonCode, Channel = "PIPELINE"
                });
                if (!rsp.Success) throw new PipelineError($"LedrevSrv: {rsp.ErrorCode} {rsp.ErrorMsg}");
                var rev = RpgLedger.LedgerEntries.First(r => r.LedgerSeq == rsp.NewLedgerSeq);
                var cobolSeq = ++_cobolSeq;
                CobolLedger.PostEntry(Company, LedgerDate, cobolSeq, rev.Amount, rev.DrCrFlag);
            }

            _journal.Add(new List<JournalEntry> { new(to, -amt), new(from, amt) });
            ChainTreasury(transactionId + ":REV", to, from, amt);
            AfterCommand(res, "REVERSE_TRANSACTION", transactionId);
            CheckBalance(from);
            CheckBalance(to);
            return res;
        }

        LedgerRec Rec(decimal seq, string txId, string account, string drcr, decimal amt) => new()
        {
            Company = Company, LedgerDate = LedgerDate, LedgerSeq = seq, TxnId = txId,
            TxnType = "TRANSFER", DrCrFlag = drcr, Amount = amt, Currency = "USD",
            Channel = "PIPELINE", UserId = Actor, RailCode = account
        };

        void ChainTreasury(string txId, string from, string to, decimal amt)
        {
            var entry = new TreasuryEntry
            {
                TxId = txId, TxTimestamp = 0, TxSequence = ++_scalaSeq,
                SourceAccount = from, DestAccount = to, TransferAmount = amt,
                CurrencyCode = "USD", ComplianceFlag = 0
            };
            var (block, hash) = TreasuryPipeline.Process(entry, _scalaHead, _scalaStore);
            _scalaBlocks.Add(block);
            _scalaHead = hash;

            var input = string.Join("|", txId, from, to, Money.Format(amt), "USD");
            var curr = TreasuryProgram.HashBlock(_pliHead + input);
            _pliBlocks.Add((_pliHead, input, curr));
            _pliHead = curr;
        }

        void AfterCommand(Dictionary<string, object> res, string operation, string content)
        {
            if (res["decision_seal"] is Dictionary<string, object> seal) _seals.Add(seal);
            var err = Sovereign.AppendEvent(new SovereignEvent
            {
                EventID = Convert.ToString(res["event_id"], CultureInfo.InvariantCulture),
                Speaker = Actor,
                EventType = operation,
                RawContent = content,
                Metadata = new Dictionary<string, object>
                {
                    ["worm_record_hash"] = Convert.ToString(res["worm_record_hash"], CultureInfo.InvariantCulture)
                }
            });
            if (err != null) throw new PipelineError("Sovereign ledger: " + err.Message);
        }

        void CheckNand(string account, long nandValue)
        {
            long reg = Registry.GetBalance(IdHash(account));
            if (reg != nandValue)
                throw new PipelineError($"NAND result {nandValue} != AccountRegistry {reg} for {account}.");
        }

        void CheckBalance(string account)
        {
            var twin = Twin.GetAccountBalance(account) ?? throw new PipelineError($"No twin account {account}.");
            long reg = Registry.GetBalance(IdHash(account));
            if (ToMinor(twin) != reg)
                throw new PipelineError($"Twin {Money.Format(twin)} != AccountRegistry {reg} minor for {account}.");
            var journal = _journal.SelectMany(t => t).Where(e => e.Account == account).Sum(e => e.Amount);
            if (journal != twin)
                throw new PipelineError($"Journal {Money.Format(journal)} != twin {Money.Format(twin)} for {account}.");
        }

        public static int OpCode(string operation) => operation switch
        {
            "CREATE_ACCOUNT" => OpCreateAccount,
            "POST_TRANSACTION" => OpPostTransaction,
            "REVERSE_TRANSACTION" => OpReverseTransaction,
            _ => OpOther
        };

        public VerificationReport Verify()
        {
            var r = new VerificationReport();
            void Fail(string m) => r.Failures.Add(m);

            var (wormOk, wormErr) = Storage.VerifyIntegrity();
            if (!wormOk) Fail("WORM: " + wormErr);
            var records = Storage.ReadAll();
            r.WormRecords = records.Count;

            var (twinOk, twinErr) = Twin.VerifyLedgerConsistency();
            if (!twinOk) Fail("Twin: " + twinErr);

            r.Seals = _seals.Count;
            var (sealOk, sealErr) = CryptographicAuditLayer.ChainVerify(_seals.ToList());
            if (!sealOk) Fail("Audit: " + sealErr);
            if (_seals.Count != records.Count) Fail($"Audit: {_seals.Count} seals for {records.Count} WORM records");

            // Wasm.LedgerReplay over the operations read back from the WORM file.
            var mem = new byte[Math.Max(32, records.Count * 32)];
            long expected = LedgerReplay.Seed;
            for (int i = 0; i < records.Count; i++)
            {
                var payload = records[i]["payload"] as Dictionary<string, object>;
                var op = OpCode(Convert.ToString(payload?["operation"], CultureInfo.InvariantCulture));
                BitConverter.TryWriteBytes(mem.AsSpan(i * 32, 4), op);
                expected ^= (uint)op;
            }
            if (LedgerReplay.VerifyLedgerReplay(mem, 0, records.Count, expected) != 1) Fail("LedgerReplay: checksum mismatch");

            r.SovereignEvents = Sovereign.GetEventCount();
            if (r.SovereignEvents != records.Count) Fail($"Sovereign: {r.SovereignEvents} events for {records.Count} WORM records");
            var (events, qerr) = r.SovereignEvents == 0
                ? (new List<SovereignEvent>(), null)
                : Sovereign.GetRange(1, (ulong)r.SovereignEvents);
            if (qerr != null) Fail("Sovereign range: " + qerr.Message);
            else
            {
                for (int i = 0; i < events.Count && i < records.Count; i++)
                {
                    var hash = events[i].Metadata?["worm_record_hash"]?.ToString();
                    if (hash != Convert.ToString(records[i]["record_hash"], CultureInfo.InvariantCulture))
                        Fail($"Sovereign event {i} does not point at WORM record {i}");
                    if (i > 0 && events[i].PreviousEventHash != events[i - 1].CurrentEventHash)
                        Fail($"Sovereign chain break at {i}");
                    if (EventHash.ComputeEventHash(events[i]) != events[i].CurrentEventHash)
                        Fail($"Sovereign event hash mismatch at {i}");
                }
            }

            r.ScalaBlocks = _scalaBlocks.Count;
            var head = new string('0', 64);
            foreach (var b in _scalaBlocks)
            {
                if (b.PrevHash != head || Crypto.ChainHash(b.PrevHash, b.Payload) != b.CurrHash)
                    Fail("Scala WormBlock chain break");
                head = b.CurrHash;
            }
            r.PliBlocks = _pliBlocks.Count;
            var pliHead = new string('0', 64);
            foreach (var (prev, input, curr) in _pliBlocks)
            {
                if (prev != pliHead || TreasuryProgram.HashBlock(prev + input) != curr) Fail("PL/I block chain break");
                pliHead = curr;
            }

            // Invariants from sovereign-finance lean/Transfer.lean, coq/LedgerConservation.v,
            // coq/DoubleEntry.v, coq/Settlement.v.
            r.JournalTransactions = _journal.Count;
            foreach (var tx in _journal)
                if (tx.Sum(e => e.Amount) != 0m) Fail("Double entry: unbalanced transaction");
            if (_journal.SelectMany(t => t).Sum(e => e.Amount) != 0m) Fail("Double entry: ledger total != 0");
            r.TotalBalance = Twin.Accounts.Values.Sum();
            r.TotalOpened = TotalOpened;
            if (r.TotalBalance != TotalOpened) Fail($"Conservation: total {r.TotalBalance} != opened {TotalOpened}");
            foreach (var kv in Twin.Accounts)
            {
                if (kv.Value < 0m) Fail($"No-overdraft: {kv.Key} = {kv.Value}");
                if (ToMinor(kv.Value) != Registry.GetBalance(IdHash(kv.Key))) Fail($"Registry mismatch for {kv.Key}");
            }
            return r;
        }

        public Exception SealSovereign() => Sovereign.Seal();
    }
}
