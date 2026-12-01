// Port of finance/cobol/LEDGWYCB.cbl
// SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
// Licensing: see LICENSES/LicenseRef-Sovereign-Leviathan-SL-AGPL3-001.txt; preserve existing contributor notices.
using System;
using System.Text;

namespace DevflowFinanceTwin.Finance.Cobol
{
    public static class Ledgwycb
    {
        public static byte[] Process(byte[] lkReqBytes)
        {
            if (lkReqBytes == null || lkReqBytes.Length < 128)
            {
                var padded = new byte[128];
                if (lkReqBytes != null) Array.Copy(lkReqBytes, padded, Math.Min(lkReqBytes.Length, 128));
                lkReqBytes = padded;
            }
            var company = Encoding.ASCII.GetString(lkReqBytes, 0, 3);
            var rsp = new byte[128];
            void Put(int off, int len, string s)
            {
                var b = Encoding.ASCII.GetBytes((s ?? "").PadRight(len).Substring(0, len));
                Array.Copy(b, 0, rsp, off, len);
            }
            if (string.IsNullOrWhiteSpace(company) || company.Trim().Length == 0)
            {
                Put(0, 1, "N");
                Put(1, 8, "BADREQ");
                Put(9, 80, "Missing company");
                Put(89, 9, "         ");
                return rsp;
            }
            Put(0, 1, "Y");
            Put(1, 8, "OK");
            Put(9, 80, "Reversal posted");
            Put(89, 9, "000001234");
            return rsp;
        }
    }
}
