// Port of sovereign/ledger/serialization.go
// SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
// Licensing: see LICENSES/LicenseRef-Sovereign-Leviathan-SL-AGPL3-001.txt; preserve existing contributor notices.
using System;
using System.Collections.Generic;
using System.Text;
using System.Text.Json;
using System.Text.Json.Serialization;

namespace DevflowFinanceTwin.Sovereign.Ledger
{
    public interface ISerializer
    {
        byte[] Serialize(object v);
        void Deserialize(byte[] data, object target);
        T Deserialize<T>(byte[] data);
        string Format();
    }

    public sealed class JsonSerializerImpl : ISerializer
    {
        public byte[] Serialize(object v) => JsonSerializer.SerializeToUtf8Bytes(v, LedgerJson.Indented);
        public void Deserialize(byte[] data, object target)
        {
            // Go json.Unmarshal into the pointed-to value. For maps, replace contents.
            if (target is Dictionary<string, object> map)
            {
                var parsed = JsonSerializer.Deserialize<Dictionary<string, JsonElement>>(data)
                             ?? new Dictionary<string, JsonElement>();
                map.Clear();
                foreach (var kv in parsed) map[kv.Key] = FromElement(kv.Value);
                return;
            }
            throw new NotSupportedException("Deserialize target type not supported: " + target.GetType());
        }
        public T Deserialize<T>(byte[] data) => JsonSerializer.Deserialize<T>(data, LedgerJson.Indented);
        public string Format() => "json";

        public static object FromElement(JsonElement el)
        {
            switch (el.ValueKind)
            {
                case JsonValueKind.Object:
                    var d = new Dictionary<string, object>();
                    foreach (var p in el.EnumerateObject()) d[p.Name] = FromElement(p.Value);
                    return d;
                case JsonValueKind.Array:
                    var a = new List<object>();
                    foreach (var i in el.EnumerateArray()) a.Add(FromElement(i));
                    return a;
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

    // Gob is Go-specific. This port uses indented JSON bytes with Format()=="gob"
    // so C# round-trips work; it is not wire-compatible with encoding/gob.
    public sealed class GobSerializer : ISerializer
    {
        readonly JsonSerializerImpl _inner = new();
        public byte[] Serialize(object v) => _inner.Serialize(v);
        public void Deserialize(byte[] data, object target) => _inner.Deserialize(data, target);
        public T Deserialize<T>(byte[] data) => _inner.Deserialize<T>(data);
        public string Format() => "gob";
    }

    public static class SerializationFormat
    {
        public const string FormatJSON = "json";
        public const string FormatGob = "gob";
    }

    public static class SerializerFactory
    {
        public static ISerializer CreateSerializer(string format)
        {
            switch (format)
            {
                case SerializationFormat.FormatJSON: return new JsonSerializerImpl();
                case SerializationFormat.FormatGob: return new GobSerializer();
                default: throw new InvalidOperationException("unknown format: " + format);
            }
        }
    }

    public sealed class EventExport
    {
        [JsonPropertyName("event_id")] public string EventID { get; set; }
        [JsonPropertyName("sequence_number")] public ulong SequenceNumber { get; set; }
        [JsonPropertyName("timestamp")] public long Timestamp { get; set; }
        [JsonPropertyName("speaker")] public string Speaker { get; set; }
        [JsonPropertyName("event_type")] public string EventType { get; set; }
        [JsonPropertyName("raw_content_hash")] public string RawContentHash { get; set; }
        [JsonPropertyName("normalized_content_hash")] public string NormalizedContentHash { get; set; }
        [JsonPropertyName("previous_event_hash")] public string PreviousEventHash { get; set; }
        [JsonPropertyName("current_event_hash")] public string CurrentEventHash { get; set; }
        [JsonPropertyName("evaluation_version")] public string EvaluationVersion { get; set; }
        [JsonPropertyName("constraint_version")] public string ConstraintVersion { get; set; }
        [JsonPropertyName("metadata_hash")] public string MetadataHash { get; set; }
    }

    public sealed class LedgerExport
    {
        [JsonPropertyName("session_id")] public string SessionID { get; set; }
        [JsonPropertyName("creation_time")] public long CreationTime { get; set; }
        [JsonPropertyName("last_modified")] public long LastModified { get; set; }
        [JsonPropertyName("sealed")] public bool Sealed { get; set; }
        [JsonPropertyName("seal_time")] public long SealTime { get; set; }
        [JsonPropertyName("verified")] public bool Verified { get; set; }
        [JsonPropertyName("event_count")] public int EventCount { get; set; }
        [JsonPropertyName("root_hash")] public string RootHash { get; set; }
        [JsonPropertyName("merkle_root")] public string MerkleRoot { get; set; }
        [JsonPropertyName("events")] public List<EventExport> Events { get; set; }
        [JsonPropertyName("statistics")] public EventStats Statistics { get; set; }
        [JsonPropertyName("export_time")] public long ExportTime { get; set; }
        [JsonPropertyName("export_format")] public string ExportFormat { get; set; }
    }

    public static class LedgerCodec
    {
        public static byte[] SerializeLedger(LedgerEngine ledger, string format)
        {
            var (data, err) = ledger.Export();
            if (err != null) throw new InvalidOperationException("export failed: " + err.Message);
            var exportMap = new Dictionary<string, object>();
            new JsonSerializerImpl().Deserialize(data, exportMap);
            return SerializerFactory.CreateSerializer(format).Serialize(exportMap);
        }

        public static LedgerEngine DeserializeLedger(byte[] data, string format, string sessionID)
        {
            var serializer = SerializerFactory.CreateSerializer(format);
            var exportMap = new Dictionary<string, object>();
            serializer.Deserialize(data, exportMap);
            var ledger = LedgerEngine.NewLedger(sessionID);
            if (exportMap.TryGetValue("events", out var eventsRaw) && eventsRaw is List<object> eventsArray)
            {
                foreach (var eventRaw in eventsArray)
                {
                    var eventJSON = JsonSerializer.SerializeToUtf8Bytes(eventRaw, LedgerJson.Compact);
                    var ev = JsonSerializer.Deserialize<Event>(eventJSON, LedgerJson.Compact);
                    if (ev == null) throw new InvalidOperationException("event deserialize failed");
                    var err = ledger.AppendEvent(ev);
                    if (err != null) throw err;
                }
            }
            return ledger;
        }
    }

    public sealed class SnapshotSerializer
    {
        readonly string _format;
        public SnapshotSerializer(string format) { _format = format; }
        public static SnapshotSerializer NewSnapshotSerializer(string format) => new SnapshotSerializer(format);
        public byte[] SerializeSnapshot(LedgerSnapshot snapshot) =>
            SerializerFactory.CreateSerializer(_format).Serialize(snapshot);
        public LedgerSnapshot DeserializeSnapshot(byte[] data) =>
            SerializerFactory.CreateSerializer(_format).Deserialize<LedgerSnapshot>(data);
    }

    public sealed class SerializationOptions
    {
        public bool IncludeMetadata { get; set; }
        public bool IncludeContent { get; set; }
        public bool IncludeStats { get; set; }
        public string Format { get; set; }
        public long Timestamp { get; set; }
    }

    public sealed class BatchSerializer
    {
        readonly Dictionary<string, LedgerEngine> _ledgers = new();
        public static BatchSerializer NewBatchSerializer() => new BatchSerializer();
        public void AddLedger(string sessionID, LedgerEngine ledger) => _ledgers[sessionID] = ledger;
        public byte[] SerializeBatch(string format)
        {
            var batch = new Dictionary<string, object>
            {
                ["timestamp"] = DateTimeOffset.UtcNow.ToUnixTimeMilliseconds(),
                ["ledger_count"] = _ledgers.Count
            };
            var ledgerData = new Dictionary<string, object>();
            foreach (var kv in _ledgers)
            {
                var (data, err) = kv.Value.Export();
                if (err != null) throw new InvalidOperationException($"export failed for {kv.Key}: {err.Message}");
                var ledgerMap = new Dictionary<string, object>();
                new JsonSerializerImpl().Deserialize(data, ledgerMap);
                ledgerData[kv.Key] = ledgerMap;
            }
            batch["ledgers"] = ledgerData;
            return SerializerFactory.CreateSerializer(format).Serialize(batch);
        }
    }

    public sealed class ArchiveSerializer
    {
        readonly int _compressionLevel;
        public ArchiveSerializer(int level) { _compressionLevel = level; }
        public static ArchiveSerializer NewArchiveSerializer(int level) => new ArchiveSerializer(level);
        public Dictionary<string, object> Archive(LedgerEngine ledger)
        {
            var (data, err) = ledger.Export();
            if (err != null) throw new InvalidOperationException("export failed: " + err.Message);
            return new Dictionary<string, object>
            {
                ["timestamp"] = DateTimeOffset.UtcNow.ToUnixTimeMilliseconds(),
                ["session_id"] = ledger.GetSessionID(),
                ["event_count"] = ledger.GetEventCount(),
                ["root_hash"] = ledger.GetRootHash(),
                ["verified"] = ledger.IsVerified(),
                ["sealed"] = ledger.IsSealed(),
                ["data"] = data,
                ["compression_level"] = _compressionLevel,
                ["archive_version"] = "1.0"
            };
        }
    }
}
