// Port of finance/rpgle/eod-driver.rpgle
// SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
// Licensing: see LICENSES/LicenseRef-Sovereign-Leviathan-SL-AGPL3-001.txt; preserve existing contributor notices.
using System;
using System.Collections.Generic;

namespace DevflowFinanceTwin.Finance.Rpgle
{
    public sealed class EodRun
    {
        public decimal RunId { get; set; }
        public DateTime RunDate { get; set; }
        public DateTime StartedAt { get; set; }
        public DateTime? FinishedAt { get; set; }
        public string Status { get; set; }
    }

    // PostJournalById, LogError, ApplyRailSettlement, and ReconcileDay are called
    // from eod-driver.rpgle but are not defined in that file. They are hooks here,
    // not invented implementations.
    public sealed class EodDriver
    {
        public List<EodRun> EodRuns { get; } = new();
        public List<(decimal JournalId, string Status, DateTime EffectiveDate)> Journals { get; } = new();
        public List<(string Status, DateTime? ReleasedAt)> Holds { get; } = new();
        public List<(decimal NotifId, string Type, DateTime ReceivedAt)> RailNotifications { get; } = new();
        public Action<decimal> PostJournalById { get; set; }
        public Action<string, string, decimal, string> LogError { get; set; }
        public Action<decimal> ApplyRailSettlement { get; set; }
        public Action<DateTime, decimal> ReconcileDay { get; set; }
        public DateTime Today { get; set; } = DateTime.Today;
        public string SqlState { get; set; }
        public int SqlCode { get; set; }

        public decimal EodDrive()
        {
            var runDate = Today;
            var run = new EodRun { RunDate = runDate, StartedAt = DateTime.Now, Status = "RUNNING" };
            EodRuns.Add(run);
            run.RunId = EodRuns.Count;
            var runId = run.RunId;
            FinalizePendingJournals(runDate, runId);
            AgeHolds(runDate, runId);
            PostRailSettlements(runDate, runId);
            RunReconciliation(runDate, runId);
            run.FinishedAt = DateTime.Now;
            run.Status = "COMPLETED";
            return runId;
        }

        public void FinalizePendingJournals(DateTime pRunDate, decimal pRunId)
        {
            foreach (var j in Journals.ToArray())
            {
                if (j.Status == "PENDING" && j.EffectiveDate <= pRunDate)
                    PostJournalById?.Invoke(j.JournalId);
            }
        }

        public void AgeHolds(DateTime pRunDate, decimal pRunId)
        {
            try
            {
                for (int i = 0; i < Holds.Count; i++)
                {
                    var h = Holds[i];
                    if (h.Status == "ACTIVE" && h.ReleasedAt <= pRunDate)
                        Holds[i] = ("EXPIRED", DateTime.Now);
                }
            }
            catch
            {
                LogError?.Invoke("EOD", "AGE_HOLDS", pRunId, SqlState);
                return;
            }
        }

        public void PostRailSettlements(DateTime pRunDate, decimal pRunId)
        {
            foreach (var n in RailNotifications.ToArray())
            {
                if (n.Type == "SETTLEMENT" && n.ReceivedAt <= DateTime.Now)
                    ApplyRailSettlement?.Invoke(n.NotifId);
            }
        }

        public void RunReconciliation(DateTime pRunDate, decimal pRunId)
        {
            ReconcileDay?.Invoke(pRunDate, pRunId);
        }
    }
}
