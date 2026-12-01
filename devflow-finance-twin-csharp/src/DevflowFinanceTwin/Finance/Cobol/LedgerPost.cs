// Port of finance/cobol/LEDGER_POST.cbl
// SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
// Licensing: see LICENSES/LicenseRef-Sovereign-Leviathan-SL-AGPL3-001.txt; preserve existing contributor notices.
// PARAM-* fields are not declared in the COBOL source; the comment says they are
// "mapped via LINKAGE or wrapper" — they are method parameters here, not invented types.
using System;
using System.Collections.Generic;

namespace DevflowFinanceTwin.Finance.Cobol
{
    public sealed class LedgerRecord
    {
        public string Company { get; set; }
        public string Date { get; set; }
        public decimal Seq { get; set; }
        public decimal Amount { get; set; }
        public string DrCr { get; set; }
        public string Key => Company + Date + Seq.ToString("000000000");
    }

    public sealed class LedgerPost
    {
        readonly Dictionary<string, LedgerRecord> _file = new();

        public LedgerRecord PostEntry(string paramCompany, string paramDate, decimal paramSeq, decimal paramAmount, string paramDrCr)
        {
            var rec = new LedgerRecord
            {
                Company = paramCompany,
                Date = paramDate,
                Seq = paramSeq,
                Amount = paramAmount,
                DrCr = paramDrCr
            };
            var key = rec.Key;
            if (!_file.ContainsKey(key))
            {
                _file[key] = rec;
            }
            else
            {
                _file[key].Amount += paramAmount;
                rec = _file[key];
            }
            return rec;
        }

        public bool TryGet(string company, string date, decimal seq, out LedgerRecord rec) =>
            _file.TryGetValue(company + date + seq.ToString("000000000"), out rec);
    }
}
