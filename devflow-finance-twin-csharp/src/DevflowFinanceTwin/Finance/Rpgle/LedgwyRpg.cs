// Port of finance/rpgle/LEDGWYRPG.rpgle
// SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
// Licensing: see LICENSES/LicenseRef-Sovereign-Leviathan-SL-AGPL3-001.txt; preserve existing contributor notices.
using System;
using System.Text;

namespace DevflowFinanceTwin.Finance.Rpgle
{
    public static class LedgwyRpg
    {
        public static byte[] Process(byte[] pReqBlock, LedrevSrv service)
        {
            if (pReqBlock == null) pReqBlock = new byte[128];
            if (pReqBlock.Length < 128)
            {
                var p = new byte[128];
                Array.Copy(pReqBlock, p, pReqBlock.Length);
                pReqBlock = p;
            }
            string F(int off, int len) => Encoding.ASCII.GetString(pReqBlock, off, len);
            var req = new ReverseReq
            {
                Company = F(0, 3),
                LedgerDate = F(3, 8),
                UserId = F(20, 10),
                ReasonCode = F(30, 4),
                Channel = F(34, 8)
            };
            var seqChr = F(11, 9);
            decimal nSeq = 0;
            if (AllDigits(seqChr))
                decimal.TryParse(seqChr, out nSeq);
            req.LedgerSeq = nSeq;
            var rsp = service.ReverseEntry(req);
            var block = new byte[128];
            void Put(int off, int len, string s)
            {
                var b = Encoding.ASCII.GetBytes((s ?? "").PadRight(len).Substring(0, len));
                Array.Copy(b, 0, block, off, len);
            }
            Put(0, 1, rsp.Success ? "Y" : "N");
            Put(1, 8, rsp.ErrorCode);
            var msg = rsp.ErrorMsg ?? "";
            if (msg.Length > 80) msg = msg.Substring(0, 80);
            Put(9, 80, msg);
            Put(89, 9, rsp.NewLedgerSeq.ToString("000000000"));
            return block;
        }

        static bool AllDigits(string s)
        {
            foreach (var c in s)
                if (c < '0' || c > '9') return false;
            return s.Length > 0;
        }
    }
}
