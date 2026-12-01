// Port of sovereign/ledger/ledger.go
// SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
// Licensing: see LICENSES/LicenseRef-Sovereign-Leviathan-SL-AGPL3-001.txt; preserve existing contributor notices.
using System;
using System.Collections.Generic;
using System.Security.Cryptography;
using System.Text;
using System.Text.Json;
using System.Text.Json.Serialization;

namespace DevflowFinanceTwin.Sovereign.Ledger
{
    public sealed class LedgerEngine
    {
        string _sessionID;
        readonly List<Event> _events = new();
        string _lastHash = "";
        bool _verified;
        EventMerkleTree _merkleTree;
        EventStats _stats;
        readonly List<EventAuditLog> _auditLog = new();
        readonly object _mu = new();
        bool _sealed;
        long _sealTime;
        long _creationTime;
        long _lastModified;
        int _compressionLevel;
        int _maxEvents;

        public LedgerEngine(string sessionID)
        {
            long now = DateTimeOffset.UtcNow.ToUnixTimeMilliseconds();
            _sessionID = sessionID;
            _stats = EventStats.NewEventStats();
            _creationTime = now;
            _lastModified = now;
            _compressionLevel = 6;
            _maxEvents = 1000000;
        }

        public static LedgerEngine NewLedger(string sessionID) => new LedgerEngine(sessionID);

        public static LedgerEngine NewLedgerWithConfig(LedgerConfig config)
        {
            var ledger = NewLedger(config.SessionID);
            if (config.MaxEvents > 0) ledger._maxEvents = config.MaxEvents;
            if (config.CompressionLevel > 0) ledger._compressionLevel = config.CompressionLevel;
            return ledger;
        }

        public Exception AppendEvent(Event ev)
        {
            lock (_mu)
            {
                if (_verified) return new InvalidOperationException("cannot append to verified ledger");
                if (_sealed) return new InvalidOperationException("cannot append to sealed ledger");
                if (_events.Count >= _maxEvents)
                    return new InvalidOperationException($"ledger max events reached: {_maxEvents}");
                if (string.IsNullOrEmpty(ev.EventID))
                    return new InvalidOperationException("event ID cannot be empty");
                if (string.IsNullOrEmpty(ev.RawContentHash))
                    ev.RawContentHash = EventHash.ComputeContentHash(ev.RawContent ?? "");
                if (string.IsNullOrEmpty(ev.NormalizedContentHash) && !string.IsNullOrEmpty(ev.NormalizedContent))
                    ev.NormalizedContentHash = EventHash.ComputeContentHash(ev.NormalizedContent);
                ev.SequenceNumber = (ulong)(_events.Count + 1);
                ev.PreviousEventHash = _lastHash;
                ev.Timestamp = DateTimeOffset.UtcNow.ToUnixTimeMilliseconds();
                ev.CurrentEventHash = EventHash.ComputeEventHash(ev);
                _events.Add(ev);
                _lastHash = ev.CurrentEventHash;
                _lastModified = DateTimeOffset.UtcNow.ToUnixTimeMilliseconds();
                _stats.TotalEvents++;
                Incr(_stats.EventsByType, ev.EventType ?? "");
                Incr(_stats.EventsBySpeaker, ev.Speaker ?? "");
                AddAuditLog("APPEND", ev.EventID, new Dictionary<string, object> { ["sequence_number"] = ev.SequenceNumber }, "system");
                return null;
            }
        }

        public Exception Verify()
        {
            lock (_mu)
            {
                if (_events.Count == 0)
                {
                    _verified = true;
                    return null;
                }
                var prevHash = "";
                for (int i = 0; i < _events.Count; i++)
                {
                    var ev = _events[i];
                    if (ev.PreviousEventHash != prevHash)
                    {
                        _stats.VerificationFailures++;
                        return new InvalidOperationException($"ledger integrity broken at event {i} ({ev.EventID}): hash chain mismatch");
                    }
                    var currentHash = EventHash.ComputeEventHash(ev);
                    if (currentHash != ev.CurrentEventHash)
                    {
                        _stats.VerificationFailures++;
                        return new InvalidOperationException($"ledger integrity broken at event {i} ({ev.EventID}): current hash mismatch");
                    }
                    prevHash = ev.CurrentEventHash;
                }
                _verified = true;
                _stats.VerificationSuccesses++;
                AddAuditLog("VERIFY", "ledger", new Dictionary<string, object>
                {
                    ["events_verified"] = _events.Count,
                    ["root_hash"] = _lastHash
                }, "system");
                return null;
            }
        }

        public Exception Seal()
        {
            lock (_mu)
            {
                var err = VerifyLocked();
                if (err != null) return new InvalidOperationException("cannot seal unverified ledger: " + err.Message);
                _sealed = true;
                _sealTime = DateTimeOffset.UtcNow.ToUnixTimeMilliseconds();
                AddAuditLog("SEAL", "ledger", new Dictionary<string, object>
                {
                    ["event_count"] = _events.Count,
                    ["seal_time"] = _sealTime
                }, "system");
                return null;
            }
        }

        Exception VerifyLocked()
        {
            if (_events.Count == 0)
            {
                _verified = true;
                return null;
            }
            var prevHash = "";
            for (int i = 0; i < _events.Count; i++)
            {
                var ev = _events[i];
                if (ev.PreviousEventHash != prevHash)
                    return new InvalidOperationException($"hash chain mismatch at event {i}");
                var currentHash = EventHash.ComputeEventHash(ev);
                if (currentHash != ev.CurrentEventHash)
                    return new InvalidOperationException($"current hash mismatch at event {i}");
                prevHash = ev.CurrentEventHash;
            }
            _verified = true;
            return null;
        }

        public (Event ev, Exception err) GetEvent(ulong sequenceNumber)
        {
            lock (_mu)
            {
                if (sequenceNumber == 0 || sequenceNumber > (ulong)_events.Count)
                    return (null, new InvalidOperationException($"event not found: sequence {sequenceNumber}"));
                return (_events[(int)sequenceNumber - 1], null);
            }
        }

        public (Event ev, Exception err) GetEventByID(string eventID)
        {
            lock (_mu)
            {
                foreach (var ev in _events)
                    if (ev.EventID == eventID) return (ev, null);
                return (null, new InvalidOperationException($"event not found: id {eventID}"));
            }
        }

        public (List<Event> results, Exception err) Query(EventQuery query)
        {
            lock (_mu)
            {
                var results = new List<Event>();
                foreach (var ev in _events)
                    if (ev.Matches(query)) results.Add(ev);
                return (results, null);
            }
        }

        public (List<Event> replay, Exception err) Replay()
        {
            lock (_mu)
            {
                if (!_verified)
                    return (null, new InvalidOperationException("cannot replay unverified ledger"));
                var replay = new List<Event>(_events);
                AddAuditLog("REPLAY", "ledger", new Dictionary<string, object> { ["event_count"] = _events.Count }, "system");
                return (replay, null);
            }
        }

        public (byte[] data, Exception err) Export()
        {
            lock (_mu)
            {
                var export = new Dictionary<string, object>
                {
                    ["session_id"] = _sessionID,
                    ["creation_time"] = _creationTime,
                    ["last_modified"] = _lastModified,
                    ["sealed"] = _sealed,
                    ["seal_time"] = _sealTime,
                    ["verified"] = _verified,
                    ["event_count"] = _events.Count,
                    ["root_hash"] = _lastHash,
                    ["merkle_root"] = GetMerkleRoot(),
                    ["events"] = _events,
                    ["stats"] = _stats
                };
                var data = JsonSerializer.SerializeToUtf8Bytes(export, LedgerJson.Indented);
                AddAuditLog("EXPORT", "ledger", new Dictionary<string, object>
                {
                    ["export_size"] = data.Length,
                    ["event_count"] = _events.Count
                }, "system");
                return (data, null);
            }
        }

        public (byte[] data, Exception err) ExportCanonical()
        {
            lock (_mu)
            {
                var canonical = new List<EventCanonical>(_events.Count);
                foreach (var ev in _events) canonical.Add(ev.Canonical());
                var export = new Dictionary<string, object>
                {
                    ["session_id"] = _sessionID,
                    ["event_count"] = _events.Count,
                    ["events"] = canonical,
                    ["root_hash"] = _lastHash
                };
                return (JsonSerializer.SerializeToUtf8Bytes(export, LedgerJson.Indented), null);
            }
        }

        public bool TamperDetection()
        {
            lock (_mu) return VerifyLocked() != null;
        }

        public EventStats GetStats()
        {
            lock (_mu)
            {
                return new EventStats
                {
                    TotalEvents = _stats.TotalEvents,
                    EventsByType = new Dictionary<string, long>(_stats.EventsByType),
                    EventsBySpeaker = new Dictionary<string, long>(_stats.EventsBySpeaker),
                    FirstEventTime = _stats.FirstEventTime,
                    LastEventTime = _stats.LastEventTime,
                    AverageTimePerEvent = _stats.AverageTimePerEvent,
                    ContentHashCollisions = _stats.ContentHashCollisions,
                    SequenceGaps = _stats.SequenceGaps,
                    VerificationSuccesses = _stats.VerificationSuccesses,
                    VerificationFailures = _stats.VerificationFailures
                };
            }
        }

        public int GetEventCount() { lock (_mu) return _events.Count; }
        public string GetRootHash() { lock (_mu) return _lastHash; }
        public string GetSessionID() { lock (_mu) return _sessionID; }
        public bool IsSealed() { lock (_mu) return _sealed; }
        public bool IsVerified() { lock (_mu) return _verified; }

        public List<EventAuditLog> GetAuditLog()
        {
            lock (_mu) return new List<EventAuditLog>(_auditLog);
        }

        void AddAuditLog(string operation, string eventID, Dictionary<string, object> details, string actor)
        {
            _auditLog.Add(new EventAuditLog
            {
                Timestamp = DateTimeOffset.UtcNow.ToUnixTimeMilliseconds(),
                Operation = operation,
                EventID = eventID,
                Details = details,
                Actor = actor
            });
        }

        string GetMerkleRoot()
        {
            if (_events.Count == 0) return "";
            var hashes = new List<string>(_events.Count);
            foreach (var ev in _events) hashes.Add(ev.CurrentEventHash);
            return new EventMerkleTree(hashes).Root();
        }

        public (List<Event> results, Exception err) GetRange(ulong start, ulong end)
        {
            lock (_mu)
            {
                if (start == 0 || start > (ulong)_events.Count)
                    return (null, new InvalidOperationException($"invalid start: {start}"));
                if (end > (ulong)_events.Count) end = (ulong)_events.Count;
                if (start > end)
                    return (null, new InvalidOperationException($"start > end: {start} > {end}"));
                int s = (int)start - 1;
                int count = (int)(end - start + 1);
                return (_events.GetRange(s, count), null);
            }
        }

        public LedgerSnapshot CreateSnapshot()
        {
            lock (_mu)
            {
                return new LedgerSnapshot
                {
                    SessionID = _sessionID,
                    EventCount = _events.Count,
                    RootHash = _lastHash,
                    Verified = _verified,
                    Sealed = _sealed,
                    CreationTime = _creationTime,
                    SnapshotTime = DateTimeOffset.UtcNow.ToUnixTimeMilliseconds()
                };
            }
        }

        public string Hash()
        {
            lock (_mu)
            {
                var bytes = SHA256.HashData(Encoding.UTF8.GetBytes(_lastHash + _sessionID));
                return Convert.ToHexString(bytes).ToLowerInvariant();
            }
        }

        public (List<Event> results, Exception err) EventsByType(string eventType)
        {
            lock (_mu)
            {
                var results = new List<Event>();
                foreach (var ev in _events)
                    if (ev.EventType == eventType) results.Add(ev);
                return (results, null);
            }
        }

        public (List<Event> results, Exception err) EventsBySpeaker(string speaker)
        {
            lock (_mu)
            {
                var results = new List<Event>();
                foreach (var ev in _events)
                    if (ev.Speaker == speaker) results.Add(ev);
                return (results, null);
            }
        }

        public (byte[] data, Exception err) SerializeWithOptions(SerializationOptions opts)
        {
            lock (_mu)
            {
                var events = new List<EventExport>(_events.Count);
                foreach (var ev in _events) events.Add(ev.ToExport());
                var export = new Dictionary<string, object>
                {
                    ["session_id"] = _sessionID,
                    ["creation_time"] = _creationTime,
                    ["last_modified"] = _lastModified,
                    ["sealed"] = _sealed,
                    ["verified"] = _verified,
                    ["event_count"] = _events.Count,
                    ["root_hash"] = _lastHash,
                    ["export_time"] = opts.Timestamp,
                    ["export_format"] = opts.Format,
                    ["events"] = events
                };
                if (opts.IncludeStats) export["statistics"] = _stats;
                try
                {
                    var ser = SerializerFactory.CreateSerializer(opts.Format);
                    return (ser.Serialize(export), null);
                }
                catch (Exception e) { return (null, e); }
            }
        }

        static void Incr(Dictionary<string, long> d, string k)
        {
            d.TryGetValue(k, out var n);
            d[k] = n + 1;
        }
    }

    public sealed class LedgerConfig
    {
        public string SessionID { get; set; }
        public int MaxEvents { get; set; }
        public int CompressionLevel { get; set; }
        public bool AutoVerify { get; set; }
    }

    public sealed class LedgerSnapshot
    {
        [JsonPropertyName("SessionID")] public string SessionID { get; set; }
        [JsonPropertyName("EventCount")] public int EventCount { get; set; }
        [JsonPropertyName("RootHash")] public string RootHash { get; set; }
        [JsonPropertyName("Verified")] public bool Verified { get; set; }
        [JsonPropertyName("Sealed")] public bool Sealed { get; set; }
        [JsonPropertyName("CreationTime")] public long CreationTime { get; set; }
        [JsonPropertyName("SnapshotTime")] public long SnapshotTime { get; set; }
    }
}
