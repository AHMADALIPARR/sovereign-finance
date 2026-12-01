// Port of finance/pli/treasury_records.pli
// SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
// Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust.
// DEED-089: Sovereign Treasury Engine — PL/I Treasury Record Declaration
namespace DevflowFinanceTwin.Finance.Pli
{
    public sealed class TreasuryLedgerEntry
    {
        public string TxId { get; set; } // CHARACTER(36)
        public decimal TxTimestamp { get; set; } // FIXED DECIMAL(15,0)
        public int TxSequence { get; set; } // FIXED BINARY(31,0)
        public string SourceAccount { get; set; }
        public string DestAccount { get; set; }
        public decimal TransferAmount { get; set; } // FIXED DECIMAL(12,2)
        public string CurrencyCode { get; set; }
        public byte ComplianceFlag { get; set; } // BIT(8)
    }

    public sealed class WormBlockHeader
    {
        public string WbMagic { get; set; }
        public string WbPrevHash { get; set; }
        public string WbCurrHash { get; set; }
        public int WbRecCount { get; set; }
        public byte[] WbPayload { get; set; } = new byte[TreasuryRecordConstants.PayloadSize];
    }

    public sealed class SerialBuffer
    {
        public string SerMagic { get; set; } = "WORM";
        public string SerPrevHash { get; set; }
        public string SerCurrentHash { get; set; }
        public int SerRecordCount { get; set; }
        public char[] SerPayload { get; set; } = new char[TreasuryRecordConstants.PayloadSize];
    }

    public sealed class MorphismEntry
    {
        public string MName { get; set; }
        public int MOffset { get; set; }
        public int MLength { get; set; }
        public short MType { get; set; }
    }

    public static class TreasuryRecordConstants
    {
        public const int EntrySize = 128;
        public const int BlockSize = 4220;
        public const int PayloadSize = 4096;
        public const int HashSize = 64;
    }
}
