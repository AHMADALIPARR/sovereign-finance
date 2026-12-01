// Port of sovereign/ledger/io.go
// SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
// Licensing: see LICENSES/LicenseRef-Sovereign-Leviathan-SL-AGPL3-001.txt; preserve existing contributor notices.
using System;
using System.Collections.Generic;
using System.IO;
using System.Text;
using System.Text.Json;

namespace DevflowFinanceTwin.Sovereign.Ledger
{
    public sealed class FileWriter
    {
        readonly string _filepath;
        readonly string _format;
        public FileWriter(string filepath, string format) { _filepath = filepath; _format = format; }
        public static FileWriter NewFileWriter(string filepath, string format) => new FileWriter(filepath, format);
        public void Write(LedgerEngine ledger)
        {
            var data = LedgerCodec.SerializeLedger(ledger, _format);
            File.WriteAllBytes(_filepath, data);
        }
    }

    public sealed class FileReader
    {
        readonly string _filepath;
        readonly string _format;
        public FileReader(string filepath, string format) { _filepath = filepath; _format = format; }
        public static FileReader NewFileReader(string filepath, string format) => new FileReader(filepath, format);
        public LedgerEngine Read(string sessionID)
        {
            var data = File.ReadAllBytes(_filepath);
            return LedgerCodec.DeserializeLedger(data, _format, sessionID);
        }
    }

    public sealed class StreamWriter
    {
        readonly Stream _writer;
        readonly string _format;
        public int BufferSize { get; set; } = 4096;
        public StreamWriter(Stream writer, string format) { _writer = writer; _format = format; }
        public static StreamWriter NewStreamWriter(Stream writer, string format) => new StreamWriter(writer, format);
        public void WriteEvent(Event ev)
        {
            var serializer = new JsonSerializerImpl();
            var data = serializer.Serialize(ev);
            _writer.Write(data, 0, data.Length);
            _writer.WriteByte((byte)'\n');
        }
    }

    public sealed class StreamReader
    {
        readonly Stream _reader;
        readonly string _format;
        public StreamReader(Stream reader, string format) { _reader = reader; _format = format; }
        public static StreamReader NewStreamReader(Stream reader, string format) => new StreamReader(reader, format);
        public Event ReadEvent()
        {
            // Matches the Go source: a new scanner per call, first line from current position.
            var sr = new System.IO.StreamReader(_reader, Encoding.UTF8, detectEncodingFromByteOrderMarks: false, bufferSize: 1024, leaveOpen: true);
            var line = sr.ReadLine();
            if (line == null) throw new InvalidOperationException("no more events");
            return JsonSerializer.Deserialize<Event>(Encoding.UTF8.GetBytes(line), LedgerJson.Indented)
                   ?? throw new InvalidOperationException("deserialize event failed");
        }
    }

    public sealed class EventLogWriter : IDisposable
    {
        readonly string _filepath;
        readonly FileStream _file;
        readonly BufferedStream _writer;
        public EventLogWriter(string filepath)
        {
            _filepath = filepath;
            _file = new FileStream(filepath, FileMode.Append, FileAccess.Write, FileShare.Read);
            _writer = new BufferedStream(_file);
        }
        public static EventLogWriter NewEventLogWriter(string filepath) => new EventLogWriter(filepath);
        public void LogEvent(Event ev)
        {
            var data = new JsonSerializerImpl().Serialize(ev);
            _writer.Write(data, 0, data.Length);
            _writer.WriteByte((byte)'\n');
        }
        public void Flush() => _writer.Flush();
        public void Close() { Flush(); _file.Close(); }
        public void Dispose() => Close();
    }

    public sealed class CheckpointManager
    {
        readonly string _directory;
        public CheckpointManager(string directory) { _directory = directory; }
        public static CheckpointManager NewCheckpointManager(string directory) => new CheckpointManager(directory);
        public string CreateCheckpoint(LedgerEngine ledger)
        {
            var snapshot = ledger.CreateSnapshot();
            var filepath = $"{_directory}/checkpoint_{snapshot.SnapshotTime}.json";
            FileWriter.NewFileWriter(filepath, SerializationFormat.FormatJSON).Write(ledger);
            return filepath;
        }
    }

    public sealed class RecoveryManager
    {
        readonly string _directory;
        public RecoveryManager(string directory) { _directory = directory; }
        public static RecoveryManager NewRecoveryManager(string directory) => new RecoveryManager(directory);
        public LedgerEngine RecoverLatest(string sessionID)
        {
            var entries = Directory.GetFileSystemEntries(_directory);
            if (entries.Length == 0) throw new InvalidOperationException("no checkpoints found");
            Array.Sort(entries, StringComparer.Ordinal);
            var latest = entries[entries.Length - 1];
            return FileReader.NewFileReader(latest, SerializationFormat.FormatJSON).Read(sessionID);
        }
    }

    public sealed class DeltaWriter
    {
        readonly string _filepath;
        public string LastChecksum { get; set; }
        public DeltaWriter(string filepath) { _filepath = filepath; }
        public static DeltaWriter NewDeltaWriter(string filepath) => new DeltaWriter(filepath);
        public void WriteDelta(List<Event> events)
        {
            var data = new Dictionary<string, object>
            {
                ["event_count"] = events.Count,
                ["events"] = events
            };
            var jsonData = new JsonSerializerImpl().Serialize(data);
            File.WriteAllBytes(_filepath, jsonData);
        }
    }

    public sealed class SnapshotStore
    {
        readonly string _directory;
        readonly Dictionary<string, LedgerSnapshot> _snapshots = new();
        public SnapshotStore(string directory) { _directory = directory; }
        public static SnapshotStore NewSnapshotStore(string directory) => new SnapshotStore(directory);
        public void StoreSnapshot(string sessionID, LedgerSnapshot snapshot)
        {
            var data = SnapshotSerializer.NewSnapshotSerializer(SerializationFormat.FormatJSON).SerializeSnapshot(snapshot);
            Directory.CreateDirectory(_directory);
            File.WriteAllBytes($"{_directory}/{sessionID}.json", data);
            _snapshots[sessionID] = snapshot;
        }
        public LedgerSnapshot RetrieveSnapshot(string sessionID)
        {
            if (_snapshots.TryGetValue(sessionID, out var snap)) return snap;
            var data = File.ReadAllBytes($"{_directory}/{sessionID}.json");
            return SnapshotSerializer.NewSnapshotSerializer(SerializationFormat.FormatJSON).DeserializeSnapshot(data);
        }
    }

    public sealed class ReplicationWriter
    {
        readonly List<string> _destinations;
        public ReplicationWriter(IEnumerable<string> destinations) { _destinations = new List<string>(destinations); }
        public static ReplicationWriter NewReplicationWriter(IEnumerable<string> destinations) => new ReplicationWriter(destinations);
        public void Replicate(LedgerEngine ledger)
        {
            var (data, err) = ledger.Export();
            if (err != null) throw new InvalidOperationException("export failed: " + err.Message);
            foreach (var dest in _destinations)
                File.WriteAllBytes(dest, data);
        }
    }

    public sealed class VerificationWriter
    {
        readonly string _filepath;
        public VerificationWriter(string filepath) { _filepath = filepath; }
        public static VerificationWriter NewVerificationWriter(string filepath) => new VerificationWriter(filepath);
        public void WriteProof(int index, List<string> proof)
        {
            var data = new Dictionary<string, object> { ["index"] = index, ["proof"] = proof };
            File.WriteAllBytes(_filepath, new JsonSerializerImpl().Serialize(data));
        }
    }
}
