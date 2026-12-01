// Port of finance/cobol/ACHRTRN.cbl
// SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
// Licensing: see LICENSES/LicenseRef-Sovereign-Leviathan-SL-AGPL3-001.txt; preserve existing contributor notices.
using System;
using System.Collections.Generic;
using System.Text;

namespace DevflowFinanceTwin.Finance.Cobol
{
    public sealed class AchItemRec
    {
        public string Company { get; set; } = "";
        public string BatchId { get; set; } = "";
        public string EntryId { get; set; } = "";
        public string RailCode { get; set; } = "";
        public string OrigTraceNo { get; set; } = "";
        public string OrigDfi { get; set; } = "";
        public string OrigAccount { get; set; } = "";
        public decimal OrigAmount { get; set; }
        public string OrigDrCrFlag { get; set; } = "";
        public string Currency { get; set; } = "";
        public string State { get; set; } = "";
        public string SettlementDate { get; set; } = "";
        public string OrigEffDate { get; set; } = "";
        public string OrigEntryDesc { get; set; } = "";
        public string OrigSecCode { get; set; } = "";
        public string OrigEntryClass { get; set; } = "";
        public string OrigAddenda { get; set; } = "";
        public string ReturnReason { get; set; } = "";
        public string ReturnTs { get; set; } = "";
        public string ReturnUser { get; set; } = "";
        public string ReturnChannel { get; set; } = "";
        public decimal ReturnLedgerSeq { get; set; }
        public string LastUpdTs { get; set; } = "";
        public string Key => Company + "|" + BatchId + "|" + EntryId;
    }

    public sealed class AchRetLogRec
    {
        public string Company { get; set; }
        public string BatchId { get; set; }
        public string EntryId { get; set; }
        public decimal LogSeq { get; set; }
        public string EventCode { get; set; }
        public string EventTs { get; set; }
        public string UserId { get; set; }
        public string Channel { get; set; }
        public string ReasonCode { get; set; }
        public string Detail { get; set; }
    }

    public sealed class AchReturnRequest
    {
        public string Company { get; set; } = "";
        public string BatchId { get; set; } = "";
        public string EntryId { get; set; } = "";
        public string UserId { get; set; } = "";
        public string Channel { get; set; } = "";
        public string ReasonCode { get; set; } = "";
    }

    public sealed class AchReturnResponse
    {
        public string Success { get; set; } = "N";
        public string ErrorCode { get; set; } = "";
        public string ErrorMsg { get; set; } = "";
        public decimal LedgerSeq { get; set; }
    }

    public sealed class Achrtrn
    {
        public const string ProgramName = "ACHRTRN";
        public string RunMode { get; set; } = "B";
        public string Timestamp { get; set; } = "20260908T192700.000Z+0000";
        readonly Dictionary<string, AchItemRec> _items = new();
        readonly List<AchRetLogRec> _log = new();
        readonly string[] _reasonCodes = new string[20];
        readonly string[] _reasonDescs = new string[20];
        bool _reasonsInited;
        decimal _logSeq;
        public IReadOnlyCollection<AchItemRec> Items => _items.Values;
        public IReadOnlyList<AchRetLogRec> Log => _log;

        public void PutItem(AchItemRec rec) => _items[rec.Key] = rec;

        public AchReturnResponse Process(AchReturnRequest req)
        {
            Init();
            var rsp = new AchReturnResponse { Success = "N", ErrorCode = "", ErrorMsg = "", LedgerSeq = 0 };
            ProcessReturn(req, rsp);
            return rsp;
        }

        void Init()
        {
            if (!_reasonsInited)
            {
                InitReasonTable();
                _reasonsInited = true;
            }
        }

        void ProcessReturn(AchReturnRequest wr, AchReturnResponse wrs)
        {
            if (!LoadAchItem(wr, out var item, wrs))
            {
                LogReturnFail(wr, wrs);
                return;
            }
            ValidateReturnEligibility(item, wr, wrs);
            if (!string.IsNullOrWhiteSpace(wrs.ErrorCode))
            {
                LogReturnFail(wr, wrs);
                return;
            }
            ApplyStateTransition(item, wr, wrs);
            if (!string.IsNullOrWhiteSpace(wrs.ErrorCode))
            {
                LogReturnFail(wr, wrs);
                return;
            }
            PersistAchItem(item, wrs);
            if (!string.IsNullOrWhiteSpace(wrs.ErrorCode))
            {
                LogReturnFail(wr, wrs);
                return;
            }
            LogReturnSuccess(item, wr, wrs);
        }

        bool LoadAchItem(AchReturnRequest wr, out AchItemRec item, AchReturnResponse wrs)
        {
            var key = wr.Company + "|" + wr.BatchId + "|" + wr.EntryId;
            if (!_items.TryGetValue(key, out item))
            {
                wrs.ErrorCode = "NOTFOUND";
                wrs.ErrorMsg = "ACH item not found";
                return false;
            }
            return true;
        }

        void ValidateReturnEligibility(AchItemRec item, AchReturnRequest wr, AchReturnResponse wrs)
        {
            if (!string.IsNullOrWhiteSpace(wrs.ErrorCode)) return;
            if (item.State != "SETTLED" && item.State != "POSTED")
            {
                wrs.ErrorCode = "BADSTATE";
                // STRING INTO overwrites the preceding MOVE in the COBOL source.
                wrs.ErrorMsg = item.State ?? "";
                return;
            }
            if (item.State == "RETURNED")
            {
                wrs.ErrorCode = "ALREADYRT";
                wrs.ErrorMsg = "Item already returned";
                return;
            }
            if (!CheckReasonCode(wr.ReasonCode))
            {
                wrs.ErrorCode = "BADREASN";
                wrs.ErrorMsg = "Invalid return reason code";
            }
        }

        void ApplyStateTransition(AchItemRec item, AchReturnRequest wr, AchReturnResponse wrs)
        {
            if (!string.IsNullOrWhiteSpace(wrs.ErrorCode)) return;
            item.State = "RETURNED";
            item.ReturnReason = wr.ReasonCode;
            item.ReturnUser = wr.UserId;
            item.ReturnChannel = wr.Channel;
            item.ReturnTs = Timestamp;
            item.LastUpdTs = Timestamp;
            item.ReturnLedgerSeq = 0;
        }

        void PersistAchItem(AchItemRec item, AchReturnResponse wrs)
        {
            _items[item.Key] = item;
        }

        void LogReturnFail(AchReturnRequest wr, AchReturnResponse wrs)
        {
            _logSeq += 1;
            _log.Add(new AchRetLogRec
            {
                Company = wr.Company, BatchId = wr.BatchId, EntryId = wr.EntryId,
                LogSeq = _logSeq, EventCode = "RET_FAIL", EventTs = Timestamp,
                UserId = wr.UserId, Channel = wr.Channel, ReasonCode = wr.ReasonCode,
                Detail = "Return failed: " + wrs.ErrorCode + " - " + wrs.ErrorMsg
            });
        }

        void LogReturnSuccess(AchItemRec item, AchReturnRequest wr, AchReturnResponse wrs)
        {
            wrs.Success = "Y";
            wrs.ErrorCode = "OK";
            wrs.ErrorMsg = "Return accepted";
            _logSeq += 1;
            _log.Add(new AchRetLogRec
            {
                Company = wr.Company, BatchId = wr.BatchId, EntryId = wr.EntryId,
                LogSeq = _logSeq, EventCode = "RET_REQ", EventTs = Timestamp,
                UserId = wr.UserId, Channel = wr.Channel, ReasonCode = wr.ReasonCode,
                Detail = "Return requested; state=" + item.State + " reason=" + wr.ReasonCode
            });
        }

        bool CheckReasonCode(string code)
        {
            for (int i = 0; i < 20; i++)
                if (_reasonCodes[i] == code) return true;
            return false;
        }

        void InitReasonTable()
        {
            _reasonCodes[0] = "R01"; _reasonDescs[0] = "Insufficient funds";
            _reasonCodes[1] = "R03"; _reasonDescs[1] = "No account/Unable to locate";
            _reasonCodes[2] = "R04"; _reasonDescs[2] = "Invalid account number";
            _reasonCodes[3] = "R07"; _reasonDescs[3] = "Authorization revoked";
            _reasonCodes[4] = "R08"; _reasonDescs[4] = "Payment stopped";
            _reasonCodes[5] = "R10"; _reasonDescs[5] = "Customer advises not authorized";
            _reasonCodes[6] = "R29"; _reasonDescs[6] = "Corporate customer advises not authorized";
        }
    }
}
