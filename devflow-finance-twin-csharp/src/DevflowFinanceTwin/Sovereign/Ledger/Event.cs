// Port of sovereign/ledger/event.go
// SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
// Licensing: see LICENSES/LicenseRef-Sovereign-Leviathan-SL-AGPL3-001.txt; preserve existing contributor notices.
using System;
using System.Collections.Generic;
using System.Linq;
using System.Security.Cryptography;
using System.Text;
using System.Text.Json;
using System.Text.Json.Serialization;

namespace DevflowFinanceTwin.Sovereign.Ledger
{
    public sealed class Event
    {
        [JsonPropertyName("event_id")] public string EventID { get; set; } = "";
        [JsonPropertyName("sequence_number")] public ulong SequenceNumber { get; set; }
        [JsonPropertyName("timestamp")] public long Timestamp { get; set; }
        [JsonPropertyName("speaker")] public string Speaker { get; set; } = "";
        [JsonPropertyName("event_type")] public string EventType { get; set; } = "";
        [JsonPropertyName("raw_content")] public string RawContent { get; set; } = "";
        [JsonPropertyName("raw_content_hash")] public string RawContentHash { get; set; } = "";
        [JsonPropertyName("normalized_content")] public string NormalizedContent { get; set; } = "";
        [JsonPropertyName("normalized_content_hash")] public string NormalizedContentHash { get; set; } = "";
        [JsonPropertyName("previous_event_hash")] public string PreviousEventHash { get; set; } = "";
        [JsonPropertyName("current_event_hash")] public string CurrentEventHash { get; set; } = "";
        [JsonPropertyName("evaluation_version")] public string EvaluationVersion { get; set; } = "";
        [JsonPropertyName("constraint_version")] public string ConstraintVersion { get; set; } = "";
        [JsonPropertyName("metadata")] public Dictionary<string, object> Metadata { get; set; }

        public byte[] ToJSON() =>
            JsonSerializer.SerializeToUtf8Bytes(this, LedgerJson.Indented);

        public void FromJSON(byte[] data)
        {
            var ev = JsonSerializer.Deserialize<Event>(data, LedgerJson.Indented)
                     ?? throw new InvalidOperationException("event json is empty");
            EventID = ev.EventID;
            SequenceNumber = ev.SequenceNumber;
            Timestamp = ev.Timestamp;
            Speaker = ev.Speaker;
            EventType = ev.EventType;
            RawContent = ev.RawContent;
            RawContentHash = ev.RawContentHash;
            NormalizedContent = ev.NormalizedContent;
            NormalizedContentHash = ev.NormalizedContentHash;
            PreviousEventHash = ev.PreviousEventHash;
            CurrentEventHash = ev.CurrentEventHash;
            EvaluationVersion = ev.EvaluationVersion;
            ConstraintVersion = ev.ConstraintVersion;
            Metadata = ev.Metadata;
        }

        public EventCanonical Canonical() => new EventCanonical
        {
            EventID = EventID,
            SequenceNumber = SequenceNumber,
            RawContentHash = RawContentHash,
            NormalizedContentHash = NormalizedContentHash,
            EvaluationVersion = EvaluationVersion,
            ConstraintVersion = ConstraintVersion,
            PreviousEventHash = PreviousEventHash
        };

        public bool Matches(EventQuery q)
        {
            if (!string.IsNullOrEmpty(q.EventID) && EventID != q.EventID) return false;
            if (!string.IsNullOrEmpty(q.Speaker) && Speaker != q.Speaker) return false;
            if (!string.IsNullOrEmpty(q.EventType) && EventType != q.EventType) return false;
            if (q.TimeStart > 0 && Timestamp < q.TimeStart) return false;
            if (q.TimeEnd > 0 && Timestamp > q.TimeEnd) return false;
            if (q.SequenceStart > 0 && SequenceNumber < q.SequenceStart) return false;
            if (q.SequenceEnd > 0 && SequenceNumber > q.SequenceEnd) return false;
            return true;
        }

        public EventExport ToExport()
        {
            var metadataHash = "";
            if (Metadata != null && Metadata.Count > 0)
            {
                var data = JsonSerializer.Serialize(Metadata, LedgerJson.Compact);
                metadataHash = EventHash.ComputeContentHash(data);
            }
            return new EventExport
            {
                EventID = EventID,
                SequenceNumber = SequenceNumber,
                Timestamp = Timestamp,
                Speaker = Speaker,
                EventType = EventType,
                RawContentHash = RawContentHash,
                NormalizedContentHash = NormalizedContentHash,
                PreviousEventHash = PreviousEventHash,
                CurrentEventHash = CurrentEventHash,
                EvaluationVersion = EvaluationVersion,
                ConstraintVersion = ConstraintVersion,
                MetadataHash = metadataHash
            };
        }
    }

    public sealed class EventCanonical
    {
        [JsonPropertyName("event_id")] public string EventID { get; set; } = "";
        [JsonPropertyName("sequence_number")] public ulong SequenceNumber { get; set; }
        [JsonPropertyName("raw_content_hash")] public string RawContentHash { get; set; } = "";
        [JsonPropertyName("normalized_content_hash")] public string NormalizedContentHash { get; set; } = "";
        [JsonPropertyName("evaluation_version")] public string EvaluationVersion { get; set; } = "";
        [JsonPropertyName("constraint_version")] public string ConstraintVersion { get; set; } = "";
        [JsonPropertyName("previous_event_hash")] public string PreviousEventHash { get; set; } = "";
    }

    public sealed class EventQuery
    {
        public string EventID { get; set; } = "";
        public string Speaker { get; set; } = "";
        public string EventType { get; set; } = "";
        public long TimeStart { get; set; }
        public long TimeEnd { get; set; }
        public ulong SequenceStart { get; set; }
        public ulong SequenceEnd { get; set; }
    }

    public sealed class EventSnapshot
    {
        public Event Event { get; set; }
        public long CaptureTime { get; set; }

        public static EventSnapshot NewEventSnapshot(Event e)
        {
            var metaCopy = new Dictionary<string, object>();
            if (e.Metadata != null)
                foreach (var kv in e.Metadata) metaCopy[kv.Key] = kv.Value;
            e.Metadata = metaCopy;
            return new EventSnapshot
            {
                Event = e,
                CaptureTime = DateTimeOffset.UtcNow.ToUnixTimeMilliseconds()
            };
        }
    }

    public sealed class EventStats
    {
        [JsonPropertyName("TotalEvents")] public long TotalEvents { get; set; }
        [JsonPropertyName("EventsByType")] public Dictionary<string, long> EventsByType { get; set; } = new();
        [JsonPropertyName("EventsBySpeaker")] public Dictionary<string, long> EventsBySpeaker { get; set; } = new();
        [JsonPropertyName("FirstEventTime")] public long FirstEventTime { get; set; }
        [JsonPropertyName("LastEventTime")] public long LastEventTime { get; set; }
        [JsonPropertyName("AverageTimePerEvent")] public long AverageTimePerEvent { get; set; }
        [JsonPropertyName("ContentHashCollisions")] public long ContentHashCollisions { get; set; }
        [JsonPropertyName("SequenceGaps")] public long SequenceGaps { get; set; }
        [JsonPropertyName("VerificationSuccesses")] public long VerificationSuccesses { get; set; }
        [JsonPropertyName("VerificationFailures")] public long VerificationFailures { get; set; }

        public static EventStats NewEventStats() => new EventStats
        {
            EventsByType = new Dictionary<string, long>(),
            EventsBySpeaker = new Dictionary<string, long>()
        };
    }

    public sealed class EventBuilder
    {
        readonly Event _event;

        public EventBuilder(string eventID)
        {
            _event = new Event
            {
                EventID = eventID,
                Timestamp = DateTimeOffset.UtcNow.ToUnixTimeMilliseconds(),
                Metadata = new Dictionary<string, object>()
            };
        }

        public static EventBuilder NewEventBuilder(string eventID) => new EventBuilder(eventID);
        public EventBuilder WithSpeaker(string speaker) { _event.Speaker = speaker; return this; }
        public EventBuilder WithEventType(string eventType) { _event.EventType = eventType; return this; }
        public EventBuilder WithRawContent(string content)
        {
            _event.RawContent = content;
            _event.RawContentHash = EventHash.ComputeContentHash(content);
            return this;
        }
        public EventBuilder WithNormalizedContent(string content)
        {
            _event.NormalizedContent = content;
            _event.NormalizedContentHash = EventHash.ComputeContentHash(content);
            return this;
        }
        public EventBuilder WithEvaluationVersion(string version) { _event.EvaluationVersion = version; return this; }
        public EventBuilder WithConstraintVersion(string version) { _event.ConstraintVersion = version; return this; }
        public EventBuilder WithMetadata(string key, object value) { _event.Metadata[key] = value; return this; }
        public EventBuilder WithTimestamp(long ts) { _event.Timestamp = ts; return this; }
        public Event Build() => _event;
    }

    public static class EventHash
    {
        public static string ComputeContentHash(string content)
        {
            var hash = SHA256.HashData(Encoding.UTF8.GetBytes(content ?? ""));
            return Convert.ToHexString(hash).ToLowerInvariant();
        }

        // encoding/json.Marshal of EventCanonical — compact, field order as the struct.
        public static string ComputeEventHash(Event e)
        {
            var c = e.Canonical();
            var json = CanonicalJson(c);
            var hash = SHA256.HashData(Encoding.UTF8.GetBytes(json));
            return Convert.ToHexString(hash).ToLowerInvariant();
        }

        public static string CanonicalJson(EventCanonical c)
        {
            return "{\"event_id\":" + GoQuote(c.EventID)
                + ",\"sequence_number\":" + c.SequenceNumber
                + ",\"raw_content_hash\":" + GoQuote(c.RawContentHash)
                + ",\"normalized_content_hash\":" + GoQuote(c.NormalizedContentHash)
                + ",\"evaluation_version\":" + GoQuote(c.EvaluationVersion)
                + ",\"constraint_version\":" + GoQuote(c.ConstraintVersion)
                + ",\"previous_event_hash\":" + GoQuote(c.PreviousEventHash)
                + "}";
        }

        static string GoQuote(string s)
        {
            var sb = new StringBuilder();
            sb.Append('"');
            foreach (var ch in s ?? "")
            {
                switch (ch)
                {
                    case '"': sb.Append("\\\""); break;
                    case '\\': sb.Append("\\\\"); break;
                    case '\n': sb.Append("\\n"); break;
                    case '\r': sb.Append("\\r"); break;
                    case '\t': sb.Append("\\t"); break;
                    case '<': sb.Append("\\u003c"); break;
                    case '>': sb.Append("\\u003e"); break;
                    case '&': sb.Append("\\u0026"); break;
                    default:
                        if (ch < 0x20) sb.Append("\\u").Append(((int)ch).ToString("x4"));
                        else sb.Append(ch);
                        break;
                }
            }
            sb.Append('"');
            return sb.ToString();
        }
    }

    public sealed class EventMerkleTree
    {
        readonly List<string> _leaves;
        readonly List<List<string>> _tree = new();

        public EventMerkleTree(IReadOnlyList<string> eventHashes)
        {
            _leaves = new List<string>(eventHashes);
            BuildTree();
        }

        public static EventMerkleTree NewEventMerkleTree(IReadOnlyList<string> hashes) => new EventMerkleTree(hashes);

        void BuildTree()
        {
            if (_leaves.Count == 0) return;
            var currentLevel = new List<string>(_leaves);
            _tree.Add(currentLevel);
            while (currentLevel.Count > 1)
            {
                var nextLevel = new List<string>();
                for (int i = 0; i < currentLevel.Count; i += 2)
                {
                    var left = currentLevel[i];
                    var right = left;
                    if (i + 1 < currentLevel.Count) right = currentLevel[i + 1];
                    var combined = left + right;
                    var hash = SHA256.HashData(Encoding.UTF8.GetBytes(combined));
                    nextLevel.Add(Convert.ToHexString(hash).ToLowerInvariant());
                }
                _tree.Add(nextLevel);
                currentLevel = nextLevel;
            }
        }

        public string Root()
        {
            if (_tree.Count == 0) return "";
            var level = _tree[_tree.Count - 1];
            return level.Count > 0 ? level[0] : "";
        }

        public List<string> Proof(int index)
        {
            if (index < 0 || index >= _leaves.Count) return null;
            var proof = new List<string>();
            int pos = index;
            for (int level = 0; level < _tree.Count - 1; level++)
            {
                int sibling = pos ^ 1;
                if (sibling < _tree[level].Count)
                    proof.Add(_tree[level][sibling]);
                pos = pos / 2;
            }
            return proof;
        }

        public bool VerifyProof(int index, IReadOnlyList<string> proof, string leaf)
        {
            if (index < 0 || index >= _leaves.Count) return false;
            var current = leaf;
            int pos = index;
            for (int i = 0; i < proof.Count; i++)
            {
                string combined = pos % 2 == 0 ? current + proof[i] : proof[i] + current;
                var hash = SHA256.HashData(Encoding.UTF8.GetBytes(combined));
                current = Convert.ToHexString(hash).ToLowerInvariant();
                pos = pos / 2;
            }
            return current == Root();
        }
    }

    public sealed class EventAuditLog
    {
        public long Timestamp { get; set; }
        public string Operation { get; set; }
        public string EventID { get; set; }
        public Dictionary<string, object> Details { get; set; }
        public string Actor { get; set; }
    }

    public sealed class EventFilter
    {
        public Dictionary<string, object> Criteria { get; set; } = new();
        public static EventFilter NewEventFilter() => new EventFilter();
        public EventFilter AddCriteria(string key, object value) { Criteria[key] = value; return this; }
    }

    public sealed class EventComparator
    {
        readonly string _sortKey;
        readonly bool _desc;
        public EventComparator(string sortKey, bool desc) { _sortKey = sortKey; _desc = desc; }
        public static EventComparator NewEventComparator(string sortKey, bool desc) => new EventComparator(sortKey, desc);

        public void SortEvents(List<Event> events)
        {
            events.Sort((a, b) =>
            {
                int cmp = CompareEvents(a, b);
                return _desc ? -cmp : cmp;
            });
        }

        int CompareEvents(Event a, Event b)
        {
            switch (_sortKey)
            {
                case "sequence":
                    if (a.SequenceNumber < b.SequenceNumber) return -1;
                    if (a.SequenceNumber > b.SequenceNumber) return 1;
                    break;
                case "timestamp":
                    if (a.Timestamp < b.Timestamp) return -1;
                    if (a.Timestamp > b.Timestamp) return 1;
                    break;
                case "speaker":
                    return string.CompareOrdinal(a.Speaker, b.Speaker);
                case "type":
                    return string.CompareOrdinal(a.EventType, b.EventType);
            }
            return 0;
        }
    }

    public static class LedgerJson
    {
        public static readonly JsonSerializerOptions Compact = new()
        {
            DefaultIgnoreCondition = JsonIgnoreCondition.WhenWritingNull
        };
        public static readonly JsonSerializerOptions Indented = new()
        {
            WriteIndented = true,
            DefaultIgnoreCondition = JsonIgnoreCondition.WhenWritingNull
        };
    }
}
