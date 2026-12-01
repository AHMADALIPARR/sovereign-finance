// Port of finance/scala/SovereignTreasuryPipeline.scala
// SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
// Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust.
// DEED-089: Sovereign Treasury Engine — Scala Pure Pipeline
using System;
using System.Collections.Generic;
using System.IO;
using System.Security.Cryptography;
using System.Text;

namespace DevflowFinanceTwin.Finance.Scala
{
    public sealed class TreasuryEntry
    {
        public string TxId { get; set; }
        public long TxTimestamp { get; set; }
        public int TxSequence { get; set; }
        public string SourceAccount { get; set; }
        public string DestAccount { get; set; }
        public decimal TransferAmount { get; set; }
        public string CurrencyCode { get; set; }
        public byte ComplianceFlag { get; set; }

        public TreasuryEntry Copy() => (TreasuryEntry)MemberwiseClone();
    }

    public sealed class WormBlock
    {
        public string Magic { get; set; }
        public string PrevHash { get; set; }
        public string CurrHash { get; set; }
        public int RecordCount { get; set; }
        public byte[] Payload { get; set; }

        public byte[] ToBytes()
        {
            var buf = new byte[4 + 64 + 64 + 4 + Payload.Length];
            var pos = 0;
            void Put(byte[] b) { Buffer.BlockCopy(b, 0, buf, pos, b.Length); pos += b.Length; }
            Put(Encoding.ASCII.GetBytes(Magic));
            Put(Encoding.ASCII.GetBytes(PrevHash));
            Put(Encoding.ASCII.GetBytes(CurrHash));
            var rc = BitConverter.GetBytes(RecordCount);
            if (BitConverter.IsLittleEndian) Array.Reverse(rc);
            Put(rc);
            Put(Payload);
            return buf;
        }
    }

    public static class Serializer
    {
        public const int EntrySize = 128;
        public const int PayloadSize = 4096;

        public static byte[] SerializeEntry(TreasuryEntry e)
        {
            var buf = new byte[EntrySize];
            int pos = 0;
            void PutFixed(string s, int len)
            {
                var bytes = Encoding.ASCII.GetBytes(s ?? "");
                var n = Math.Min(bytes.Length, len);
                Buffer.BlockCopy(bytes, 0, buf, pos, n);
                pos += len;
            }
            void PutBe(byte[] b)
            {
                if (BitConverter.IsLittleEndian) Array.Reverse(b);
                Buffer.BlockCopy(b, 0, buf, pos, b.Length);
                pos += b.Length;
            }
            PutFixed(e.TxId, 36);
            PutBe(BitConverter.GetBytes(e.TxTimestamp));
            PutBe(BitConverter.GetBytes(e.TxSequence));
            PutFixed(e.SourceAccount, 16);
            PutFixed(e.DestAccount, 16);
            long amountScaled = (long)decimal.Round(e.TransferAmount * 100m, 0, MidpointRounding.ToEven);
            PutBe(BitConverter.GetBytes(amountScaled));
            PutFixed(e.CurrencyCode, 3);
            buf[pos++] = e.ComplianceFlag;
            return buf;
        }

        public static byte[] BuildPayload(IReadOnlyList<TreasuryEntry> entries)
        {
            var buf = new byte[PayloadSize];
            int pos = 0;
            foreach (var e in entries)
            {
                var ser = SerializeEntry(e);
                if (PayloadSize - pos >= ser.Length)
                {
                    Buffer.BlockCopy(ser, 0, buf, pos, ser.Length);
                    pos += ser.Length;
                }
            }
            return buf;
        }
    }

    public static class Crypto
    {
        public static string Sha256Hex(byte[] data)
        {
            var hash = SHA256.HashData(data);
            return Convert.ToHexString(hash).ToLowerInvariant();
        }

        public static string ChainHash(string prevHash, byte[] payload)
        {
            var prevBytes = Encoding.ASCII.GetBytes(prevHash);
            var combined = new byte[prevBytes.Length + payload.Length];
            Buffer.BlockCopy(prevBytes, 0, combined, 0, prevBytes.Length);
            Buffer.BlockCopy(payload, 0, combined, prevBytes.Length, payload.Length);
            return Sha256Hex(combined);
        }
    }

    public sealed class WormStore
    {
        readonly string _path;
        public WormStore(string path)
        {
            _path = path;
            var dir = Path.GetDirectoryName(path);
            if (!string.IsNullOrEmpty(dir)) Directory.CreateDirectory(dir);
            if (!File.Exists(path)) File.Create(path).Dispose();
        }

        public void Append(WormBlock block)
        {
            var bytes = block.ToBytes();
            using var fs = new FileStream(_path, FileMode.Append, FileAccess.Write, FileShare.Read);
            fs.Write(bytes, 0, bytes.Length);
            fs.Flush(true);
        }

        // As written in the Scala source: lastHash always returns 64 zeros.
        public string LastHash => new string('0', 64);
    }

    public static class TreasuryPipeline
    {
        public static (WormBlock block, string hash) Process(TreasuryEntry entry, string prevHash, WormStore store)
        {
            var payload = Serializer.BuildPayload(new[] { entry });
            var currHash = Crypto.ChainHash(prevHash, payload);
            var block = new WormBlock
            {
                Magic = "WORM",
                PrevHash = prevHash,
                CurrHash = currHash,
                RecordCount = 1,
                Payload = payload
            };
            store.Append(block);
            return (block, currHash);
        }

        public static string ProcessBatch(IEnumerable<TreasuryEntry> entries, string initialHash, WormStore store)
        {
            var prev = initialHash;
            foreach (var entry in entries)
                prev = Process(entry, prev, store).hash;
            return prev;
        }
    }
}
