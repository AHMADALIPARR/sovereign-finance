// Port of finance/rpgle/LEDREVSRV.rpgle
// SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
// Licensing: see LICENSES/LicenseRef-Sovereign-Leviathan-SL-AGPL3-001.txt; preserve existing contributor notices.
using System;
using System.Collections.Generic;

namespace DevflowFinanceTwin.Finance.Rpgle
{
    public sealed class LedgerKey
    {
        public string Company { get; set; } = "";
        public string LedgerDate { get; set; } = "";
        public decimal LedgerSeq { get; set; }
        public string Key => Company + "|" + LedgerDate + "|" + LedgerSeq;
    }

    public sealed class LedgerRec
    {
        public string Company { get; set; } = "";
        public string LedgerDate { get; set; } = "";
        public decimal LedgerSeq { get; set; }
        public string TxnId { get; set; } = "";
        public string TxnType { get; set; } = "";
        public string DrCrFlag { get; set; } = "";
        public decimal Amount { get; set; }
        public string Currency { get; set; } = "";
        public string Status { get; set; } = "N"; // 'N' Normal, 'R' Reversed, 'X' Cancelled
        public decimal ParentSeq { get; set; }
        public DateTime BookTs { get; set; }
        public DateTime PostTs { get; set; }
        public string Channel { get; set; } = "";
        public string RailCode { get; set; } = "";
        public string UserId { get; set; } = "";
        public string ReversalCode { get; set; } = "";
        public DateTime ReversalTs { get; set; }
        public LedgerRec Clone()
        {
            return (LedgerRec)MemberwiseClone();
        }
    }

    public sealed class AuditRec
    {
        public string Company { get; set; }
        public string LedgerDate { get; set; }
        public decimal LedgerSeq { get; set; }
        public decimal AuditSeq { get; set; }
        public string EventCode { get; set; }
        public DateTime EventTs { get; set; }
        public string TxnId { get; set; }
        public string UserId { get; set; }
        public string ReasonCode { get; set; }
        public string Detail { get; set; }
    }

    public sealed class ReverseReq
    {
        public string Company { get; set; } = "";
        public string LedgerDate { get; set; } = "";
        public decimal LedgerSeq { get; set; }
        public string UserId { get; set; } = "";
        public string ReasonCode { get; set; } = "";
        public string Channel { get; set; } = "";
    }

    public sealed class ReverseRsp
    {
        public bool Success { get; set; }
        public string ErrorCode { get; set; } = "";
        public string ErrorMsg { get; set; } = "";
        public decimal NewLedgerSeq { get; set; }
    }

    public sealed class LedrevSrv
    {
        readonly Dictionary<string, LedgerRec> _ledger = new();
        readonly List<AuditRec> _audit = new();
        decimal _nextSeq = 1;
        decimal _nextAudit = 1;

        public void PutLedger(LedgerRec rec)
        {
            if (rec.LedgerSeq == 0) rec.LedgerSeq = _nextSeq++;
            else if (rec.LedgerSeq >= _nextSeq) _nextSeq = rec.LedgerSeq + 1;
            _ledger[Key(rec.Company, rec.LedgerDate, rec.LedgerSeq)] = rec;
        }

        public IReadOnlyCollection<LedgerRec> LedgerEntries => _ledger.Values;
        public IReadOnlyList<AuditRec> AuditEntries => _audit;

        static string Key(string c, string d, decimal s) => c + "|" + d + "|" + s;

        public ReverseRsp ReverseEntry(ReverseReq pReq)
        {
            var pRsp = new ReverseRsp();
            InitResponse(pReq, pRsp);
            if (!LoadOriginalEntry(pReq, out var origRec))
            {
                pRsp.ErrorCode = "NOTFOUND";
                pRsp.ErrorMsg = "Original ledger entry not found.";
                WriteAuditEvent(pReq.Company, pReq.LedgerDate, pReq.LedgerSeq, "REV_FAIL", pReq.UserId, pReq.ReasonCode, "Reversal failed: NOTFOUND");
                return pRsp;
            }
            if (!ValidateReversalEligibility(origRec, pRsp))
            {
                WriteAuditEvent(pReq.Company, pReq.LedgerDate, pReq.LedgerSeq, "REV_FAIL", pReq.UserId, pReq.ReasonCode, "Reversal failed: " + (pRsp.ErrorCode ?? "").Trim());
                return pRsp;
            }
            var revRec = BuildReversalEntry(pReq, origRec);
            if (!PersistReversal(revRec, out var newSeq))
            {
                pRsp.ErrorCode = "DBERR";
                pRsp.ErrorMsg = "Database error persisting reversal.";
                WriteAuditEvent(pReq.Company, pReq.LedgerDate, pReq.LedgerSeq, "REV_FAIL", pReq.UserId, pReq.ReasonCode, "Reversal failed: DBERR");
                return pRsp;
            }
            if (!MarkOriginalAsReversed(origRec, pReq.ReasonCode))
            {
                WriteAuditEvent(pReq.Company, pReq.LedgerDate, pReq.LedgerSeq, "REV_FAIL", pReq.UserId, pReq.ReasonCode, "Original not marked reversed after reversal.");
            }
            pRsp.Success = true;
            pRsp.ErrorCode = "OK";
            pRsp.ErrorMsg = "Reversal completed.";
            pRsp.NewLedgerSeq = newSeq;
            WriteAuditEvent(pReq.Company, pReq.LedgerDate, pReq.LedgerSeq, "REV_POST", pReq.UserId, pReq.ReasonCode, "Reversal posted; new seq=" + newSeq.ToString("000000000"));
            return pRsp;
        }

        public static void InitResponse(ReverseReq req, ReverseRsp rsp)
        {
            rsp.Success = false;
            rsp.ErrorCode = "OK";
            rsp.ErrorMsg = "";
            rsp.NewLedgerSeq = 0;
        }

        bool LoadOriginalEntry(ReverseReq req, out LedgerRec rec)
        {
            return _ledger.TryGetValue(Key(req.Company, req.LedgerDate, req.LedgerSeq), out rec);
        }

        public static bool ValidateReversalEligibility(LedgerRec origRec, ReverseRsp rsp)
        {
            if (origRec.Status == "R")
            {
                rsp.ErrorCode = "ALREADYREV";
                rsp.ErrorMsg = "Entry already reversed.";
                return false;
            }
            if (origRec.Status == "X")
            {
                rsp.ErrorCode = "BADSTATE";
                rsp.ErrorMsg = "Entry cancelled; reversal not allowed.";
                return false;
            }
            if (origRec.Amount == 0)
            {
                rsp.ErrorCode = "VALERR";
                rsp.ErrorMsg = "Zero-amount entry cannot be reversed.";
                return false;
            }
            return true;
        }

        public static LedgerRec BuildReversalEntry(ReverseReq req, LedgerRec origRec)
        {
            var revRec = origRec.Clone();
            revRec.LedgerSeq = 0;
            revRec.ParentSeq = origRec.LedgerSeq;
            revRec.Status = "N";
            revRec.ReversalCode = req.ReasonCode;
            revRec.ReversalTs = DateTime.Now;
            if (origRec.DrCrFlag == "D") revRec.DrCrFlag = "C";
            else if (origRec.DrCrFlag == "C") revRec.DrCrFlag = "D";
            else revRec.DrCrFlag = origRec.DrCrFlag;
            revRec.Channel = req.Channel;
            revRec.UserId = req.UserId;
            return revRec;
        }

        bool PersistReversal(LedgerRec revRec, out decimal newSeq)
        {
            try
            {
                if (revRec.LedgerSeq == 0) revRec.LedgerSeq = _nextSeq++;
                revRec.BookTs = DateTime.Now;
                revRec.PostTs = DateTime.Now;
                _ledger[Key(revRec.Company, revRec.LedgerDate, revRec.LedgerSeq)] = revRec;
                newSeq = revRec.LedgerSeq;
                return true;
            }
            catch
            {
                newSeq = 0;
                return false;
            }
        }

        bool MarkOriginalAsReversed(LedgerRec origRec, string reason)
        {
            if (!_ledger.TryGetValue(Key(origRec.Company, origRec.LedgerDate, origRec.LedgerSeq), out var rec))
                return false;
            rec.Status = "R";
            rec.ReversalCode = reason;
            rec.ReversalTs = DateTime.Now;
            return true;
        }

        bool WriteAuditEvent(string company, string ledgerDate, decimal ledgerSeq, string eventCode, string userId, string reasonCode, string detail)
        {
            try
            {
                _audit.Add(new AuditRec
                {
                    Company = company,
                    LedgerDate = ledgerDate,
                    LedgerSeq = ledgerSeq,
                    AuditSeq = _nextAudit++,
                    EventCode = eventCode,
                    EventTs = DateTime.Now,
                    TxnId = "",
                    UserId = userId,
                    ReasonCode = reasonCode,
                    Detail = detail
                });
                return true;
            }
            catch { return false; }
        }
    }
}
