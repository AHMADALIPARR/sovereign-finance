// Port of src/worm.py (sha256 e4dc9595c2059a7f6a69c5ddeb886be03183d4f86b40f1d1e97b8227c87dd2b3)
// SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
using System;
using System.Collections.Generic;
using System.IO;
using System.Security.Cryptography;
using System.Text;
using System.Text.Json;
using System.Threading;

namespace DevflowFinanceTwin
{
    public class WormStorageError : Exception { public WormStorageError(string m) : base(m) {} }
    public class WormIntegrityError : WormStorageError { public WormIntegrityError(string m) : base(m) {} }
    public class WormSizeLimitError : WormStorageError { public WormSizeLimitError(string m) : base(m) {} }
    public class WormRecordError : WormStorageError { public WormRecordError(string m) : base(m) {} }

    public sealed class WormStorageEngine
    {
        public const long MaxWormFileSizeBytes = 500L * 1024 * 1024;
        public const long MaxRecordSizeBytes = 1L * 1024 * 1024;
        public const string HashAlgorithm = "sha256";
        public static readonly string ZeroHash = new string('0', 64);

        public string StoragePath { get; }
        readonly object _lock = new object();

        public WormStorageEngine(string storagePath = "ledger.worm")
        {
            StoragePath = storagePath;
            EnsureStorage();
        }

        void EnsureStorage()
        {
            try
            {
                if (!File.Exists(StoragePath))
                {
                    var parent = Path.GetDirectoryName(StoragePath);
                    if (!string.IsNullOrEmpty(parent))
                        Directory.CreateDirectory(parent);
                    using var fs = new FileStream(StoragePath, FileMode.CreateNew, FileAccess.Write, FileShare.None);
                    if (!OperatingSystem.IsWindows())
                        File.SetUnixFileMode(StoragePath, UnixFileMode.UserRead | UnixFileMode.UserWrite);
                }
            }
            catch (IOException e)
            {
                throw new WormStorageError($"Failed to initialize storage at {StoragePath}: {e.Message}");
            }
        }

        void CheckSizeLimit(int additionalBytes = 0)
        {
            try
            {
                long current = File.Exists(StoragePath) ? new FileInfo(StoragePath).Length : 0;
                if (current + additionalBytes > MaxWormFileSizeBytes)
                    throw new WormSizeLimitError(
                        $"WORM storage would exceed {MaxWormFileSizeBytes} byte limit. Current: {current}, Additional: {additionalBytes}");
            }
            catch (WormSizeLimitError) { throw; }
            catch (IOException e)
            {
                throw new WormStorageError($"Cannot check storage size: {e.Message}");
            }
        }

        public string GetLastHash()
        {
            if (!File.Exists(StoragePath)) return ZeroHash;
            try
            {
                string lastLine = "";
                foreach (var line in File.ReadLines(StoragePath, Encoding.UTF8))
                {
                    var stripped = line.Trim();
                    if (stripped.Length > 0) lastLine = stripped;
                }
                if (lastLine.Length == 0) return ZeroHash;
                using var doc = JsonDocument.Parse(lastLine);
                if (doc.RootElement.TryGetProperty("record_hash", out var h))
                    return h.GetString() ?? ZeroHash;
                return ZeroHash;
            }
            catch (JsonException)
            {
                throw new WormStorageError("Storage corruption: invalid JSON in WORM log.");
            }
            catch (IOException e)
            {
                throw new WormStorageError($"Failed to read storage: {e.Message}");
            }
        }

        public Dictionary<string, object> Append(object payload)
        {
            if (payload is Dictionary<string, object> d)
                return Append(d);
            throw new WormRecordError("Payload must be a dictionary.");
        }

        public Dictionary<string, object> Append(Dictionary<string, object> payload)
        {
            if (payload is null)
                throw new WormRecordError("Payload must be a dictionary.");
            if (payload.Count == 0)
                throw new WormRecordError("Payload must not be empty.");

            lock (_lock)
            {
                try
                {
                    var prevHash = GetLastHash();
                    var record = new Dictionary<string, object>
                    {
                        ["prev_hash"] = prevHash,
                        ["payload"] = payload
                    };
                    var canonical = PyJson.Dumps(record);
                    var recordHash = Sha256Hex(canonical);
                    var finalRecord = new Dictionary<string, object>
                    {
                        ["prev_hash"] = prevHash,
                        ["payload"] = payload,
                        ["record_hash"] = recordHash
                    };
                    var serialized = PyJson.Dumps(finalRecord) + "\n";
                    var recordBytes = Encoding.UTF8.GetByteCount(serialized);
                    if (recordBytes > MaxRecordSizeBytes)
                        throw new WormRecordError(
                            $"Record size ({recordBytes} bytes) exceeds limit ({MaxRecordSizeBytes} bytes).");
                    CheckSizeLimit(recordBytes);

                    var tmpPath = Path.ChangeExtension(StoragePath, ".worm.tmp");
                    try
                    {
                        byte[] existing = File.Exists(StoragePath) ? File.ReadAllBytes(StoragePath) : Array.Empty<byte>();
                        using (var f = new FileStream(tmpPath, FileMode.Create, FileAccess.Write, FileShare.None))
                        {
                            f.Write(existing, 0, existing.Length);
                            var add = Encoding.UTF8.GetBytes(serialized);
                            f.Write(add, 0, add.Length);
                            f.Flush();
                            f.Flush(true);
                        }
                        File.Move(tmpPath, StoragePath, overwrite: true);
                    }
                    catch (IOException e)
                    {
                        if (File.Exists(tmpPath)) File.Delete(tmpPath);
                        throw new WormStorageError($"Atomic append failed: {e.Message}");
                    }
                    return finalRecord;
                }
                catch (WormRecordError) { throw; }
                catch (WormSizeLimitError) { throw; }
                catch (WormStorageError) { throw; }
                catch (Exception e)
                {
                    throw new WormStorageError($"Append failed: {e.Message}");
                }
            }
        }

        public List<Dictionary<string, object>> ReadAll()
        {
            var records = new List<Dictionary<string, object>>();
            if (!File.Exists(StoragePath)) return records;
            try
            {
                int idx = 0;
                foreach (var line in File.ReadLines(StoragePath, Encoding.UTF8))
                {
                    idx++;
                    var stripped = line.Trim();
                    if (stripped.Length == 0) continue;
                    try
                    {
                        records.Add(ParseObject(stripped, idx));
                    }
                    catch (JsonException e)
                    {
                        throw new WormRecordError($"Corruption at line {idx}: {e.Message}");
                    }
                }
                return records;
            }
            catch (WormRecordError) { throw; }
            catch (IOException e)
            {
                throw new WormStorageError($"Failed to read storage: {e.Message}");
            }
        }

        public (bool ok, string err) VerifyIntegrity()
        {
            List<Dictionary<string, object>> records;
            try { records = ReadAll(); }
            catch (WormStorageError e) { return (false, $"Cannot read storage: {e.Message}"); }

            var expectedPrev = ZeroHash;
            for (int idx = 0; idx < records.Count; idx++)
            {
                var rec = records[idx];
                if (!rec.ContainsKey("prev_hash") || !rec.ContainsKey("payload") || !rec.ContainsKey("record_hash"))
                    return (false, $"Record {idx}: missing required fields (prev_hash, payload, record_hash).");
                var prev = Convert.ToString(rec["prev_hash"]);
                if (prev != expectedPrev)
                    return (false, $"Chain break at record {idx}: expected prev_hash {expectedPrev}, got {prev}");
                var check = new Dictionary<string, object>
                {
                    ["prev_hash"] = rec["prev_hash"],
                    ["payload"] = rec["payload"]
                };
                var canonical = PyJson.Dumps(check);
                var computed = Sha256Hex(canonical);
                var stored = Convert.ToString(rec["record_hash"]);
                if (computed != stored)
                    return (false, $"Hash mismatch at record {idx}: stored {stored}, computed {computed}");
                expectedPrev = computed;
            }
            return (true, null);
        }

        public int RecordCount()
        {
            if (!File.Exists(StoragePath)) return 0;
            int count = 0;
            foreach (var line in File.ReadLines(StoragePath, Encoding.UTF8))
                if (line.Trim().Length > 0) count++;
            return count;
        }

        public List<Dictionary<string, object>> Tail(int n = 10)
        {
            var all = ReadAll();
            if (all.Count <= n) return all;
            return all.GetRange(all.Count - n, n);
        }

        public static string Sha256Hex(string s)
        {
            var bytes = SHA256.HashData(Encoding.UTF8.GetBytes(s));
            var sb = new StringBuilder(64);
            foreach (var b in bytes) sb.Append(b.ToString("x2"));
            return sb.ToString();
        }

        static Dictionary<string, object> ParseObject(string json, int line)
        {
            using var doc = JsonDocument.Parse(json);
            if (doc.RootElement.ValueKind != JsonValueKind.Object)
                throw new WormRecordError($"Line {line}: expected JSON object, got {doc.RootElement.ValueKind}");
            return (Dictionary<string, object>)FromElement(doc.RootElement);
        }

        public static object FromElement(JsonElement el)
        {
            switch (el.ValueKind)
            {
                case JsonValueKind.Object:
                {
                    var d = new Dictionary<string, object>();
                    foreach (var p in el.EnumerateObject())
                        d[p.Name] = FromElement(p.Value);
                    return d;
                }
                case JsonValueKind.Array:
                {
                    var list = new List<object>();
                    foreach (var i in el.EnumerateArray()) list.Add(FromElement(i));
                    return list;
                }
                case JsonValueKind.String: return el.GetString();
                case JsonValueKind.Number:
                    if (el.TryGetInt64(out var l)) return l;
                    return el.GetDouble();
                case JsonValueKind.True: return true;
                case JsonValueKind.False: return false;
                default: return null;
            }
        }
    }
}
