// Port of finance/pli/treasury_ledger.pli
// SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
// Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust.
// DEED-089: Sovereign Treasury Engine — PL/I Treasury Ledger Entry
using System;
using System.Globalization;
using System.Text;

namespace DevflowFinanceTwin.Finance.Pli
{
    public sealed class TreasuryProgram
    {
        public SerialBuffer Serial { get; } = new SerialBuffer();
        public TreasuryLedgerEntry Entry { get; } = new TreasuryLedgerEntry();

        public static string HashBlock(string inBuf)
        {
            int acc = 0;
            foreach (var ch in inBuf ?? "")
            {
                acc = acc + (byte)ch;
                acc = (int)(((long)acc * 31 + 17) % 2147483647);
            }
            string Hex(long v)
            {
                // PL/I HEX of a FIXED BINARY value; pad later with SUBSTR(...,1,64)
                return ((uint)v).ToString("X8");
            }
            var outHash = Hex(acc) + Hex((long)acc * 3) + Hex((long)acc * 7) + Hex((long)acc * 11)
                        + Hex((long)acc * 13) + Hex((long)acc * 17) + Hex((long)acc * 19) + Hex((long)acc * 23);
            outHash = (outHash + new string('0', 64));
            return outHash.Substring(0, 64);
        }

        public SerialBuffer Run()
        {
            var e = Entry;
            e.TxId = "a1b2c3d4-e5f6-7890-abcd-ef1234567890";
            e.TxTimestamp = 20260904152800123m;
            e.TxSequence = 100042;
            e.SourceAccount = "TREASURY-MAIN-01";
            e.DestAccount = "SETTLEMENT-ACC-09";
            e.TransferAmount = 1250000.50m;
            e.CurrencyCode = "USD";
            e.ComplianceFlag = 0b10000000;

            Serial.SerPrevHash = new string('0', 64);
            var payload = new char[TreasuryRecordConstants.PayloadSize];
            Array.Fill(payload, '\0');
            void Put(int oneBased, int len, string s)
            {
                s = (s ?? "").PadRight(len);
                for (int i = 0; i < len && oneBased - 1 + i < payload.Length; i++)
                    payload[oneBased - 1 + i] = s[i];
            }
            Put(1, 36, e.TxId);
            Put(37, 15, e.TxTimestamp.ToString(CultureInfo.InvariantCulture).PadLeft(15));
            var seqBytes = BitConverter.GetBytes(e.TxSequence);
            for (int i = 0; i < 4; i++) payload[51 + i] = (char)seqBytes[i];
            Put(56, 16, e.SourceAccount);
            Put(72, 16, e.DestAccount);
            var amtBits = decimal.GetBits(e.TransferAmount);
            for (int i = 0; i < 4 && 87 + i < payload.Length; i++)
            {
                var b = BitConverter.GetBytes(amtBits[i]);
                // placeholder for UNSPEC(TRANSFER_AMOUNT) length 8 — first 8 of decimal bits
            }
            var amtUnspec = new byte[8];
            Buffer.BlockCopy(BitConverter.GetBytes(amtBits[0]), 0, amtUnspec, 0, 4);
            Buffer.BlockCopy(BitConverter.GetBytes(amtBits[1]), 0, amtUnspec, 4, 4);
            for (int i = 0; i < 8; i++) payload[87 + i] = (char)amtUnspec[i];
            Put(96, 3, e.CurrencyCode);
            payload[98] = (char)e.ComplianceFlag;
            Serial.SerPayload = payload;
            Serial.SerRecordCount = 1;
            Serial.SerCurrentHash = HashBlock((Serial.SerPrevHash ?? "") + new string(payload));
            Serial.SerMagic = "WORM";
            return Serial;
        }

        public string[] FormatCommitLines()
        {
            Run();
            return new[]
            {
                "=== WORM BLOCK READY FOR IMMUTABLE COMMIT ===",
                "Magic : " + Serial.SerMagic,
                "Previous Hash : " + Serial.SerPrevHash,
                "Current Hash : " + Serial.SerCurrentHash,
                "Record Count : " + Serial.SerRecordCount,
                "TX_ID : " + Entry.TxId,
                "Amount : " + Entry.TransferAmount,
                "Currency : " + Entry.CurrencyCode,
                "Sequence : " + Entry.TxSequence,
                "================================================"
            };
        }
    }
}
