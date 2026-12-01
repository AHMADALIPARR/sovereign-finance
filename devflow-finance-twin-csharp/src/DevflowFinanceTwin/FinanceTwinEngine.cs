// Port of src/twin.py (sha256 09074c5c66d30b77d569508d812f18b80c2423e8d049b8a0b441f73dd03a8a07)
// All eight VALID_OPERATIONS are ported as written, including CREATE_INVOICE,
// RECORD_PAYMENT, CREATE_OBLIGATION, APPROVE_TRANSACTION, REJECT_TRANSACTION.
// quantize_money uses 4 decimal places and MidpointRounding.ToEven, matching
// Decimal.quantize(Decimal("0.0001"), rounding=ROUND_HALF_EVEN).
// SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
using System;
using System.Collections.Generic;
using System.Globalization;
using System.Linq;
using System.Threading;

namespace DevflowFinanceTwin
{
    public static class Money
    {
        public static readonly decimal MaxBalance = decimal.Parse("99999999999999999.9999", CultureInfo.InvariantCulture);
        public static readonly decimal MaxTransactionAmount = decimal.Parse("99999999999999.9999", CultureInfo.InvariantCulture);

        public static decimal QuantizeMoney(object amount)
        {
            decimal d;
            try
            {
                if (amount is double dbl)
                {
                    if (double.IsNaN(dbl) || double.IsInfinity(dbl))
                        throw new ArgumentException($"Invalid monetary amount: {amount}");
                    d = Convert.ToDecimal(dbl, CultureInfo.InvariantCulture);
                }
                else if (amount is float flt)
                {
                    if (float.IsNaN(flt) || float.IsInfinity(flt))
                        throw new ArgumentException($"Invalid monetary amount: {amount}");
                    d = Convert.ToDecimal(flt, CultureInfo.InvariantCulture);
                }
                else if (amount is decimal dec) d = dec;
                else d = decimal.Parse(Convert.ToString(amount, CultureInfo.InvariantCulture) ?? "", CultureInfo.InvariantCulture);
            }
            catch (Exception e) when (e is FormatException || e is OverflowException || e is ArgumentException)
            {
                throw new ArgumentException($"Invalid monetary amount: {amount} — {e}");
            }
            if (d < 0)
                throw new ArgumentException($"Negative amounts not permitted: {d}");
            if (d > MaxBalance)
                throw new ArgumentException($"Amount exceeds maximum balance: {d} > {MaxBalance}");
            return decimal.Round(d, 4, MidpointRounding.ToEven);
        }

        public static string Format(decimal d) => d.ToString("0.0000", CultureInfo.InvariantCulture);
    }

    public sealed class RateLimiter
    {
        public const int WindowSeconds = 60;
        public const int MaxOps = 1000;
        readonly int _window;
        readonly int _maxOps;
        readonly List<double> _timestamps = new();

        public RateLimiter(int window = WindowSeconds, int maxOps = MaxOps)
        {
            _window = window;
            _maxOps = maxOps;
        }

        public bool Check()
        {
            double now = Environment.TickCount64 / 1000.0;
            double cutoff = now - _window;
            _timestamps.RemoveAll(t => t <= cutoff);
            if (_timestamps.Count >= _maxOps) return false;
            _timestamps.Add(now);
            return true;
        }
    }

    public sealed class FinanceTwinEngine
    {
        public static readonly HashSet<string> ValidOperations = new()
        {
            "CREATE_ACCOUNT", "POST_TRANSACTION", "CREATE_INVOICE",
            "RECORD_PAYMENT", "CREATE_OBLIGATION", "APPROVE_TRANSACTION",
            "REJECT_TRANSACTION", "REVERSE_TRANSACTION"
        };

        public WormStorageEngine Storage { get; }
        public Dictionary<string, decimal> Accounts { get; private set; } = new();
        public Dictionary<string, Dictionary<string, object>> Transactions { get; private set; } = new();
        public Dictionary<string, Dictionary<string, object>> Invoices { get; private set; } = new();
        public Dictionary<string, Dictionary<string, object>> Liabilities { get; private set; } = new();
        public Dictionary<string, Dictionary<string, object>> Assets { get; private set; } = new();
        public Dictionary<string, bool> Approvals { get; private set; } = new();
        public int EventCount { get; private set; }
        public Dictionary<string, object> LatestDecisionSeal { get; private set; }
        readonly RateLimiter _rateLimiter = new();
        readonly object _commandLock = new();

        public FinanceTwinEngine(WormStorageEngine storageEngine)
        {
            Storage = storageEngine;
            RebuildState();
        }

        public string ComputeStateHash()
        {
            var state = new Dictionary<string, object>
            {
                ["accounts"] = Accounts.OrderBy(kv => kv.Key, StringComparer.Ordinal)
                    .ToDictionary(kv => kv.Key, kv => (object)Money.Format(kv.Value)),
                ["transactions"] = Transactions.Keys.OrderBy(k => k, StringComparer.Ordinal).ToList(),
                ["invoices"] = Invoices.Keys.OrderBy(k => k, StringComparer.Ordinal).ToList(),
                ["liabilities"] = Liabilities.Keys.OrderBy(k => k, StringComparer.Ordinal).ToList(),
                ["assets"] = Assets.Keys.OrderBy(k => k, StringComparer.Ordinal).ToList(),
                ["event_count"] = EventCount
            };
            return WormStorageEngine.Sha256Hex(PyJson.Dumps(state));
        }

        public void RebuildState()
        {
            Accounts = new();
            Transactions = new();
            Invoices = new();
            Liabilities = new();
            Assets = new();
            Approvals = new();
            EventCount = 0;
            LatestDecisionSeal = null;
            foreach (var record in Storage.ReadAll())
            {
                var payload = record.TryGetValue("payload", out var p) && p is Dictionary<string, object> d
                    ? d : new Dictionary<string, object>();
                ApplyEventToMemory(payload, record.GetValueOrDefault("record_hash", (string)null));
                EventCount += 1;
            }
        }

        static Dictionary<string, object> AsDict(object o)
        {
            if (o is Dictionary<string, object> d) return d;
            return new Dictionary<string, object>();
        }

        static string S(Dictionary<string, object> d, string k)
        {
            if (d is null || !d.TryGetValue(k, out var v) || v is null) return null;
            return Convert.ToString(v, CultureInfo.InvariantCulture);
        }

        void ApplyEventToMemory(Dictionary<string, object> ev, string recordHash)
        {
            var op = S(ev, "operation");
            var data = ev.TryGetValue("data", out var dataObj) ? AsDict(dataObj) : new Dictionary<string, object>();

            if (op == "CREATE_ACCOUNT")
            {
                var accId = S(data, "account_id");
                if (string.IsNullOrEmpty(accId))
                    throw new ArgumentException("CREATE_ACCOUNT requires a valid account_id string.");
                if (Accounts.ContainsKey(accId))
                    throw new ArgumentException($"Account {accId} already exists.");
                var balance = Money.QuantizeMoney(data.TryGetValue("initial_balance", out var ib) ? ib : "0.0000");
                Accounts[accId] = balance;
            }
            else if (op == "POST_TRANSACTION")
            {
                var txId = S(data, "transaction_id");
                var fromAcc = S(data, "from_account");
                var toAcc = S(data, "to_account");
                var amountStr = S(data, "amount");
                if (string.IsNullOrEmpty(txId) || string.IsNullOrEmpty(fromAcc) || string.IsNullOrEmpty(toAcc) || string.IsNullOrEmpty(amountStr))
                    throw new ArgumentException("POST_TRANSACTION requires transaction_id, from_account, to_account, and amount.");
                if (Transactions.ContainsKey(txId))
                    throw new ArgumentException($"Transaction {txId} already exists.");
                var amount = Money.QuantizeMoney(amountStr);
                if (!Accounts.ContainsKey(fromAcc))
                    throw new ArgumentException($"Source account {fromAcc} does not exist.");
                if (!Accounts.ContainsKey(toAcc))
                    throw new ArgumentException($"Destination account {toAcc} does not exist.");
                if (fromAcc == toAcc)
                    throw new ArgumentException("Self-transactions are not permitted.");
                if (Accounts[fromAcc] < amount)
                    throw new ArgumentException($"Insufficient funds in {fromAcc}: {Accounts[fromAcc]} < {amount}");
                if (amount > Money.MaxTransactionAmount)
                    throw new ArgumentException($"Transaction amount exceeds limit: {amount}");
                if (Accounts[toAcc] + amount > Money.MaxBalance)
                    throw new ArgumentException("Destination balance exceeds maximum.");
                Accounts[fromAcc] -= amount;
                Accounts[toAcc] += amount;
                var tx = new Dictionary<string, object>(data) { ["status"] = "POSTED" };
                Transactions[txId] = tx;
            }
            else if (op == "CREATE_INVOICE")
            {
                var invId = S(data, "invoice_id");
                if (string.IsNullOrEmpty(invId))
                    throw new ArgumentException("CREATE_INVOICE requires an invoice_id.");
                Invoices[invId] = new Dictionary<string, object>(data) { ["status"] = "ISSUED" };
            }
            else if (op == "RECORD_PAYMENT")
            {
                var invId = S(data, "invoice_id");
                if (string.IsNullOrEmpty(invId))
                    throw new ArgumentException("RECORD_PAYMENT requires an invoice_id.");
                if (Invoices.ContainsKey(invId))
                    Invoices[invId]["status"] = "PAID";
            }
            else if (op == "CREATE_OBLIGATION")
            {
                var oblId = S(data, "obligation_id");
                if (string.IsNullOrEmpty(oblId))
                    throw new ArgumentException("CREATE_OBLIGATION requires an obligation_id.");
                Liabilities[oblId] = new Dictionary<string, object>(data) { ["status"] = "ACTIVE" };
            }
            else if (op == "APPROVE_TRANSACTION")
            {
                var txId = S(data, "transaction_id");
                if (string.IsNullOrEmpty(txId))
                    throw new ArgumentException("APPROVE_TRANSACTION requires a transaction_id.");
                Approvals[txId] = true;
            }
            else if (op == "REJECT_TRANSACTION")
            {
                var txId = S(data, "transaction_id");
                if (string.IsNullOrEmpty(txId))
                    throw new ArgumentException("REJECT_TRANSACTION requires a transaction_id.");
                Approvals[txId] = false;
            }
            else if (op == "REVERSE_TRANSACTION")
            {
                var txId = S(data, "transaction_id");
                if (string.IsNullOrEmpty(txId))
                    throw new ArgumentException("REVERSE_TRANSACTION requires a transaction_id.");
                if (!Transactions.ContainsKey(txId))
                    throw new ArgumentException($"Transaction {txId} not found.");
                if (Convert.ToString(Transactions[txId]["status"]) == "REVERSED")
                    throw new ArgumentException($"Transaction {txId} already reversed.");
                var original = Transactions[txId];
                var fromAcc = S(original, "to_account");
                var toAcc = S(original, "from_account");
                var amount = Money.QuantizeMoney(original["amount"]);
                decimal fromBal = Accounts.TryGetValue(fromAcc, out var fb) ? fb : 0m;
                if (fromBal < amount)
                    throw new ArgumentException("Insufficient funds to reverse transaction.");
                if (Accounts.ContainsKey(fromAcc)) Accounts[fromAcc] -= amount;
                if (Accounts.ContainsKey(toAcc)) Accounts[toAcc] += amount;
                Transactions[txId]["status"] = "REVERSED";
            }
            else
            {
                throw new ArgumentException($"Unknown operation: {op}");
            }

            var actor = S(ev, "actor") ?? "system";
            var prevHash = LatestDecisionSeal != null
                ? Convert.ToString(LatestDecisionSeal["cryptographic_digest"])
                : new string('0', 64);
            var currStateHash = ComputeStateHash();
            LatestDecisionSeal = CryptographicAuditLayer.GenerateSeal(
                eventId: S(ev, "event_id") ?? "evt_unknown",
                parentEventHash: prevHash,
                timestamp: S(ev, "timestamp") ?? "1970-01-01T00:00:00Z",
                actor: actor,
                operation: op,
                previousStateHash: prevHash,
                resultingStateHash: currStateHash,
                metadata: data);
        }

        public Dictionary<string, object> ExecuteCommand(string operation, string actor, Dictionary<string, object> data)
        {
            lock (_commandLock)
                return ExecuteCommandUnlocked(operation, actor, data);
        }

        Dictionary<string, object> ExecuteCommandUnlocked(string operation, string actor, Dictionary<string, object> data)
        {
            if (!_rateLimiter.Check())
                throw new ArgumentException($"Rate limit exceeded: max {RateLimiter.MaxOps} operations per {RateLimiter.WindowSeconds}s window.");
            if (!ValidOperations.Contains(operation))
            {
                var valid = string.Join(", ", ValidOperations.OrderBy(x => x, StringComparer.Ordinal).Select(x => $"'{x}'"));
                throw new ArgumentException($"Invalid operation: {operation}. Valid: [{valid}]");
            }
            if (string.IsNullOrEmpty(actor))
                throw new ArgumentException("Actor must be a non-empty string.");
            if (data is null)
                throw new ArgumentException("Data must be a dictionary.");

            var eventId = "evt_" + Guid.NewGuid().ToString("N").Substring(0, 12);
            var timestamp = DateTime.UtcNow.ToString("yyyy-MM-ddTHH:mm:ss.ffffff+00:00");

            var eventPayload = new Dictionary<string, object>
            {
                ["event_id"] = eventId,
                ["timestamp"] = timestamp,
                ["actor"] = actor,
                ["operation"] = operation,
                ["data"] = DeepCopy(data)
            };

            if (operation == "POST_TRANSACTION")
            {
                var fromAcc = S(data, "from_account");
                var amount = Money.QuantizeMoney(data.TryGetValue("amount", out var a) ? a : "0");
                if (!Accounts.ContainsKey(fromAcc))
                    throw new ArgumentException($"Account {fromAcc} does not exist.");
                if (Accounts[fromAcc] < amount)
                    throw new ArgumentException($"Insufficient balance in {fromAcc}.");
            }

            var snapAccounts = new Dictionary<string, decimal>(Accounts);
            var snapTx = DeepCopyMap(Transactions);
            var snapInv = DeepCopyMap(Invoices);
            var snapLiab = DeepCopyMap(Liabilities);
            var snapAssets = DeepCopyMap(Assets);
            var snapAppr = new Dictionary<string, bool>(Approvals);
            var snapSeal = LatestDecisionSeal is null ? null : DeepCopy(LatestDecisionSeal);
            var snapCount = EventCount;

            try
            {
                ApplyEventToMemory(eventPayload, "");
                EventCount += 1;
            }
            catch
            {
                Accounts = snapAccounts;
                Transactions = snapTx;
                Invoices = snapInv;
                Liabilities = snapLiab;
                Assets = snapAssets;
                Approvals = snapAppr;
                LatestDecisionSeal = snapSeal;
                EventCount = snapCount;
                throw;
            }

            Dictionary<string, object> wormRecord;
            try
            {
                wormRecord = Storage.Append(eventPayload);
            }
            catch
            {
                Accounts = snapAccounts;
                Transactions = snapTx;
                Invoices = snapInv;
                Liabilities = snapLiab;
                Assets = snapAssets;
                Approvals = snapAppr;
                LatestDecisionSeal = snapSeal;
                EventCount = snapCount;
                throw;
            }

            return new Dictionary<string, object>
            {
                ["event_id"] = eventId,
                ["worm_record_hash"] = wormRecord["record_hash"],
                ["decision_seal"] = LatestDecisionSeal,
                ["current_state_hash"] = ComputeStateHash()
            };
        }

        public (bool ok, string err) VerifyLedgerConsistency()
        {
            var (isValid, err) = Storage.VerifyIntegrity();
            if (!isValid) return (false, $"WORM Integrity Failure: {err}");
            var currentHash = ComputeStateHash();
            RebuildState();
            var rebuiltHash = ComputeStateHash();
            if (currentHash != rebuiltHash)
                return (false, "State inconsistency between active memory and historical replay.");
            return (true, null);
        }

        public decimal? GetAccountBalance(string accountId) =>
            Accounts.TryGetValue(accountId, out var v) ? v : null;

        public Dictionary<string, string> ListAccounts() =>
            Accounts.ToDictionary(kv => kv.Key, kv => Money.Format(kv.Value));

        public Dictionary<string, object> GetTransaction(string txId) =>
            Transactions.TryGetValue(txId, out var t) ? t : null;

        static Dictionary<string, object> DeepCopy(Dictionary<string, object> src)
        {
            var d = new Dictionary<string, object>();
            foreach (var kv in src)
                d[kv.Key] = kv.Value is Dictionary<string, object> inner ? DeepCopy(inner) : kv.Value;
            return d;
        }

        static Dictionary<string, Dictionary<string, object>> DeepCopyMap(Dictionary<string, Dictionary<string, object>> src)
        {
            var d = new Dictionary<string, Dictionary<string, object>>();
            foreach (var kv in src) d[kv.Key] = DeepCopy(kv.Value);
            return d;
        }
    }
}
