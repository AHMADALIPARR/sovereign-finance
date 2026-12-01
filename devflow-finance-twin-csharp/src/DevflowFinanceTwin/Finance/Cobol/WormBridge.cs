// Port of finance/cobol/worm_bridge.cob (PROGRAM-ID. TRSY-WORM-BRIDGE)
// SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
// Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust.
// DEED-089: Sovereign Treasury Engine — COBOL WORM Bridge
using System;
using System.Collections.Generic;
using System.IO;
using System.Text;

namespace DevflowFinanceTwin.Finance.Cobol
{
    public sealed class WormBridge
    {
        public string InputFile { get; set; } = "TREASURY.DAT";
        public string OutputFile { get; set; } = "WORM.ESDS";
        public string TxId { get; set; } = new string(' ', 36);
        public int RecordCount { get; private set; }

        public int Run()
        {
            int rc = 0;
            using var input = File.OpenRead(InputFile);
            using var output = File.Open(OutputFile, FileMode.Create, FileAccess.Write);
            var buf = new byte[36];
            while (true)
            {
                int n = input.Read(buf, 0, 36);
                if (n <= 0) break;
                TxId = Encoding.ASCII.GetString(buf, 0, n).PadRight(36);
                var header = new byte[4 + 64 + 64 + 4];
                Encoding.ASCII.GetBytes("WORM").CopyTo(header, 0);
                // MOVE WS-SER-PAYLOAD TO WS-WORM-BLOCK-HEADER as written:
                // first 36 of payload (tx id) overwrites the start of the header buffer.
                Encoding.ASCII.GetBytes(TxId.Substring(0, Math.Min(36, TxId.Length))).CopyTo(header, 0);
                output.Write(header, 0, header.Length);
                RecordCount += 1;
            }
            return rc;
        }
    }
}
