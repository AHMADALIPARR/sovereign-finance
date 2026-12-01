// Port of finance/scala/SovereignTreasuryZIO.scala
// SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
// Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust.
// DEED-089: Sovereign Treasury Engine — Scala + ZIO Effectful Pipeline
// ZIO effects are represented as Task/functions; control flow matches the source.
using System;
using System.Collections.Generic;
using System.IO;
using System.Threading.Tasks;

namespace DevflowFinanceTwin.Finance.ScalaZio
{
    public abstract class TreasuryError : Exception
    {
        protected TreasuryError(string msg, Exception cause = null) : base(msg, cause) {}
        public sealed class SerializationError : TreasuryError { public SerializationError(string msg) : base(msg) {} }
        public sealed class HashError : TreasuryError { public HashError(string msg) : base(msg) {} }
        public sealed class WormIOError : TreasuryError { public WormIOError(string msg, Exception cause = null) : base(msg, cause) {} }
        public sealed class PipelineError : TreasuryError { public PipelineError(string msg) : base(msg) {} }
    }

    public sealed class WormStore : IDisposable
    {
        readonly FileStream _channel;
        WormStore(FileStream channel) { _channel = channel; }

        public void Append(Scala.WormBlock block)
        {
            try
            {
                var bytes = block.ToBytes();
                _channel.Write(bytes, 0, bytes.Length);
                _channel.Flush(true);
            }
            catch (Exception e)
            {
                throw new TreasuryError.WormIOError("append failed", e);
            }
        }

        public static WormStore Live(string path)
        {
            try
            {
                var dir = Path.GetDirectoryName(path);
                if (!string.IsNullOrEmpty(dir) && !Directory.Exists(dir))
                    Directory.CreateDirectory(dir);
                if (!File.Exists(path)) File.Create(path).Dispose();
                var fs = new FileStream(path, FileMode.Append, FileAccess.Write, FileShare.Read);
                return new WormStore(fs);
            }
            catch (Exception e)
            {
                throw new TreasuryError.WormIOError("open failed", e);
            }
        }

        public void Dispose() => _channel.Dispose();
    }

    public static class Pipeline
    {
        public static Scala.WormBlock BuildBlock(Scala.TreasuryEntry entry, string prevHash)
        {
            try
            {
                var payload = Scala.Serializer.BuildPayload(new[] { entry });
                var currHash = Scala.Crypto.ChainHash(prevHash, payload);
                return new Scala.WormBlock
                {
                    Magic = "WORM",
                    PrevHash = prevHash,
                    CurrHash = currHash,
                    RecordCount = 1,
                    Payload = payload
                };
            }
            catch (Exception e)
            {
                throw new TreasuryError.SerializationError(e.Message);
            }
        }

        public static (Scala.WormBlock block, string hash) ProcessOne(Scala.TreasuryEntry entry, string prevHash, WormStore store)
        {
            var block = BuildBlock(entry, prevHash);
            store.Append(block);
            return (block, block.CurrHash);
        }

        public static string ProcessBatch(IEnumerable<Scala.TreasuryEntry> entries, string initialHash, WormStore store)
        {
            var prev = initialHash;
            foreach (var entry in entries)
                prev = ProcessOne(entry, prev, store).hash;
            return prev;
        }

        public static string ProcessStream(IEnumerable<Scala.TreasuryEntry> entries, string initialHash, WormStore store)
        {
            string last = null;
            var prev = initialHash;
            foreach (var entry in entries)
            {
                prev = ProcessOne(entry, prev, store).hash;
                last = prev;
            }
            if (last == null) throw new TreasuryError.PipelineError("empty stream");
            return last;
        }
    }

    public static class SovereignTreasuryZio
    {
        public static Scala.TreasuryEntry SampleEntry() => new Scala.TreasuryEntry
        {
            TxId = "f47ac10b-58cc-4372-a567-0e02b2c3d479",
            TxTimestamp = DateTimeOffset.UtcNow.ToUnixTimeMilliseconds(),
            TxSequence = 500001,
            SourceAccount = "SOVEREIGN-TRES01",
            DestAccount = "SETTLE-POOL-0007",
            TransferAmount = 9876543.21m,
            CurrencyCode = "USD",
            ComplianceFlag = 0xc0
        };

        public static List<Scala.TreasuryEntry> MakeBatch(Scala.TreasuryEntry bas, int n)
        {
            var list = new List<Scala.TreasuryEntry>();
            for (int i = 1; i <= n; i++)
            {
                var e = bas.Copy();
                e.TxSequence = bas.TxSequence + i;
                e.TransferAmount = bas.TransferAmount + (i * 1000);
                var head = bas.TxId.Length >= 24 ? bas.TxId.Substring(0, 24) : bas.TxId;
                e.TxId = head + (bas.TxSequence + i).ToString("000000000000");
                list.Add(e);
            }
            return list;
        }

        public static void Run(string path = "data/treasury-worm-zio.bin", TextWriter output = null)
        {
            output ??= Console.Out;
            try
            {
                using var store = WormStore.Live(path);
                output.WriteLine("=== Sovereign Treasury Engine – ZIO WORM Pipeline ===");
                var sample = SampleEntry();
                var (block, hash) = Pipeline.ProcessOne(sample, new string('0', 64), store);
                output.WriteLine($"Magic : {block.Magic}");
                output.WriteLine($"Prev Hash : {block.PrevHash.Substring(0, Math.Min(32, block.PrevHash.Length))}...");
                output.WriteLine($"Curr Hash : {hash.Substring(0, Math.Min(32, hash.Length))}...");
                output.WriteLine($"Record Count : {block.RecordCount}");
                output.WriteLine($"TX ID : {sample.TxId}");
                output.WriteLine($"Amount : {sample.TransferAmount} {sample.CurrencyCode}");
                output.WriteLine("Single WORM block committed.");
                var batch = MakeBatch(sample, 5);
                var finalHash = Pipeline.ProcessBatch(batch, hash, store);
                output.WriteLine($"\nBatch of {batch.Count} records sealed.");
                output.WriteLine($"Final chain hash: {finalHash.Substring(0, Math.Min(32, finalHash.Length))}...");
                var streamHash = Pipeline.ProcessStream(MakeBatch(sample, 3), finalHash, store);
                output.WriteLine($"Stream final hash: {streamHash.Substring(0, Math.Min(32, streamHash.Length))}...");
                output.WriteLine("=== Pipeline complete ===");
            }
            catch (TreasuryError err)
            {
                output.WriteLine($"Pipeline failed: {err.Message}");
            }
        }
    }
}
