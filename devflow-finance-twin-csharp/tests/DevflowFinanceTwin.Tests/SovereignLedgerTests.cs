// Port of sovereign/ledger/ledger_test.go and example_test.go
// SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
// Licensing: see LICENSES/LicenseRef-Sovereign-Leviathan-SL-AGPL3-001.txt; preserve existing contributor notices.
using System;
using System.Collections.Generic;
using System.Threading.Tasks;
using DevflowFinanceTwin.Sovereign.Ledger;
using Xunit;

namespace DevflowFinanceTwin.Tests
{
    public class SovereignLedgerTests
    {
        static EventBuilder NewEventBuilder(string id) => EventBuilder.NewEventBuilder(id);
        static LedgerEngine NewLedger(string id) => LedgerEngine.NewLedger(id);

        [Fact]
        public void TestNewLedger()
        {
            var ledger = NewLedger("test-session");
            Assert.Equal("test-session", ledger.GetSessionID());
            Assert.Equal(0, ledger.GetEventCount());
            Assert.False(ledger.IsVerified());
        }

        [Fact]
        public void TestAppendEvent()
        {
            var ledger = NewLedger("test-session");
            var ev = NewEventBuilder("event-1").WithSpeaker("Alice").WithEventType("transaction")
                .WithRawContent("transfer 100 units").WithNormalizedContent("transfer 100 units")
                .WithEvaluationVersion("1.0").WithConstraintVersion("1.0").Build();
            Assert.Null(ledger.AppendEvent(ev));
            Assert.Equal(1, ledger.GetEventCount());
            Assert.False(string.IsNullOrEmpty(ledger.GetRootHash()));
        }

        [Fact]
        public void TestHashChaining()
        {
            var ledger = NewLedger("test-session");
            ledger.AppendEvent(NewEventBuilder("event-1").WithSpeaker("Alice").WithEventType("transaction").WithRawContent("content1").Build());
            ledger.AppendEvent(NewEventBuilder("event-2").WithSpeaker("Bob").WithEventType("transaction").WithRawContent("content2").Build());
            var (retrieved, _) = ledger.GetEvent(2);
            Assert.False(string.IsNullOrEmpty(retrieved.PreviousEventHash));
            Assert.Equal(2UL, retrieved.SequenceNumber);
        }

        [Fact]
        public void TestVerify()
        {
            var ledger = NewLedger("test-session");
            for (int i = 0; i < 5; i++)
                ledger.AppendEvent(NewEventBuilder($"event-{i}").WithSpeaker("Alice").WithEventType("transaction").WithRawContent($"content-{i}").Build());
            Assert.Null(ledger.Verify());
            Assert.True(ledger.IsVerified());
        }

        [Fact]
        public void TestExport()
        {
            var ledger = NewLedger("test-session");
            ledger.AppendEvent(NewEventBuilder("event-1").WithSpeaker("Alice").WithEventType("transaction").WithRawContent("content").Build());
            ledger.Verify();
            var (data, err) = ledger.Export();
            Assert.Null(err);
            Assert.NotEmpty(data);
        }

        [Fact]
        public void TestReplay()
        {
            var ledger = NewLedger("test-session");
            for (int i = 0; i < 3; i++)
                ledger.AppendEvent(NewEventBuilder($"event-{i}").WithSpeaker("Alice").WithEventType("transaction").WithRawContent($"content-{i}").Build());
            ledger.Verify();
            var (replay, err) = ledger.Replay();
            Assert.Null(err);
            Assert.Equal(3, replay.Count);
        }

        [Fact]
        public void TestTamperDetection()
        {
            var ledger = NewLedger("test-session");
            ledger.AppendEvent(NewEventBuilder("event-1").WithSpeaker("Alice").WithEventType("transaction").WithRawContent("content").Build());
            ledger.Verify();
            Assert.False(ledger.TamperDetection());
        }

        [Fact]
        public void TestSeal()
        {
            var ledger = NewLedger("test-session");
            ledger.AppendEvent(NewEventBuilder("event-1").WithSpeaker("Alice").WithEventType("transaction").WithRawContent("content").Build());
            ledger.Verify();
            Assert.Null(ledger.Seal());
            Assert.True(ledger.IsSealed());
            var ev2 = NewEventBuilder("event-2").WithSpeaker("Bob").WithEventType("transaction").WithRawContent("content2").Build();
            Assert.NotNull(ledger.AppendEvent(ev2));
        }

        [Fact]
        public void TestQuery()
        {
            var ledger = NewLedger("test-session");
            for (int i = 0; i < 5; i++)
            {
                var speaker = i % 2 == 0 ? "Bob" : "Alice";
                ledger.AppendEvent(NewEventBuilder($"event-{i}").WithSpeaker(speaker).WithEventType("transaction").WithRawContent($"content-{i}").Build());
            }
            var (alice, _) = ledger.EventsBySpeaker("Alice");
            Assert.Equal(2, alice.Count);
            var (bob, _) = ledger.EventsBySpeaker("Bob");
            Assert.Equal(3, bob.Count);
        }

        [Fact]
        public void TestEventBuilder()
        {
            var ev = NewEventBuilder("event-1").WithSpeaker("Alice").WithEventType("transaction")
                .WithRawContent("transfer 100").WithNormalizedContent("transfer 100")
                .WithEvaluationVersion("1.0").WithConstraintVersion("1.0")
                .WithMetadata("amount", 100).WithMetadata("currency", "USD").Build();
            Assert.Equal("event-1", ev.EventID);
            Assert.Equal("Alice", ev.Speaker);
            Assert.Equal("transaction", ev.EventType);
            Assert.Equal(2, ev.Metadata.Count);
        }

        [Fact]
        public void TestMerkleTree()
        {
            var hashes = new[] { "hash1", "hash2", "hash3", "hash4" };
            var mt = EventMerkleTree.NewEventMerkleTree(hashes);
            Assert.False(string.IsNullOrEmpty(mt.Root()));
            var proof = mt.Proof(0);
            Assert.NotNull(proof);
            Assert.True(mt.VerifyProof(0, proof, hashes[0]));
        }

        [Fact]
        public void TestEventStats()
        {
            var ledger = NewLedger("test-session");
            for (int i = 0; i < 10; i++)
                ledger.AppendEvent(NewEventBuilder($"event-{i}").WithSpeaker("Alice").WithEventType("transaction").WithRawContent($"content-{i}").Build());
            var stats = ledger.GetStats();
            Assert.Equal(10, stats.TotalEvents);
            Assert.Equal(10, stats.EventsByType["transaction"]);
            Assert.Equal(10, stats.EventsBySpeaker["Alice"]);
        }

        [Fact]
        public void TestGetRange()
        {
            var ledger = NewLedger("test-session");
            for (int i = 0; i < 10; i++)
                ledger.AppendEvent(NewEventBuilder($"event-{i}").WithSpeaker("Alice").WithEventType("transaction").WithRawContent($"content-{i}").Build());
            var (results, err) = ledger.GetRange(1, 5);
            Assert.Null(err);
            Assert.Equal(5, results.Count);
        }

        [Fact]
        public void TestLedgerSnapshot()
        {
            var ledger = NewLedger("test-session");
            ledger.AppendEvent(NewEventBuilder("event-1").WithSpeaker("Alice").WithEventType("transaction").WithRawContent("content").Build());
            ledger.Verify();
            var snapshot = ledger.CreateSnapshot();
            Assert.Equal("test-session", snapshot.SessionID);
            Assert.Equal(1, snapshot.EventCount);
            Assert.True(snapshot.Verified);
        }

        [Fact]
        public void TestConcurrentAppend()
        {
            var ledger = NewLedger("test-session");
            Parallel.For(0, 5, id =>
            {
                var ev = NewEventBuilder($"event-{id}").WithSpeaker("Alice").WithEventType("transaction").WithRawContent($"content-{id}").Build();
                ledger.AppendEvent(ev);
            });
            Assert.Equal(5, ledger.GetEventCount());
        }

        [Fact]
        public void TestEventByID()
        {
            var ledger = NewLedger("test-session");
            ledger.AppendEvent(NewEventBuilder("unique-event-id").WithSpeaker("Alice").WithEventType("transaction").WithRawContent("content").Build());
            var (retrieved, err) = ledger.GetEventByID("unique-event-id");
            Assert.Null(err);
            Assert.Equal("unique-event-id", retrieved.EventID);
        }

        [Fact]
        public void TestExportCanonical()
        {
            var ledger = NewLedger("test-session");
            ledger.AppendEvent(NewEventBuilder("event-1").WithSpeaker("Alice").WithEventType("transaction").WithRawContent("content").Build());
            var (data, err) = ledger.ExportCanonical();
            Assert.Null(err);
            Assert.NotEmpty(data);
        }

        [Fact]
        public void TestEventContentHash()
        {
            var hash1 = EventHash.ComputeContentHash("test content");
            var hash2 = EventHash.ComputeContentHash("test content");
            Assert.Equal(hash1, hash2);
            Assert.NotEqual(hash1, EventHash.ComputeContentHash("different content"));
        }

        [Fact]
        public void TestEventsByType()
        {
            var ledger = NewLedger("test-session");
            for (int i = 0; i < 3; i++)
                ledger.AppendEvent(NewEventBuilder($"event-{i}").WithSpeaker("Alice").WithEventType("transaction").WithRawContent($"content-{i}").Build());
            for (int i = 3; i < 5; i++)
                ledger.AppendEvent(NewEventBuilder($"event-{i}").WithSpeaker("Bob").WithEventType("audit").WithRawContent($"content-{i}").Build());
            var (txns, _) = ledger.EventsByType("transaction");
            Assert.Equal(3, txns.Count);
            var (audits, _) = ledger.EventsByType("audit");
            Assert.Equal(2, audits.Count);
        }

        [Fact]
        public void TestCompleteWorkflow()
        {
            var config = new LedgerConfig { SessionID = "workflow-test", MaxEvents = 10000, CompressionLevel = 6 };
            var ledger = LedgerEngine.NewLedgerWithConfig(config);
            for (int i = 0; i < 100; i++)
            {
                var speaker = i % 3 == 0 ? "Bob" : i % 3 == 1 ? "Charlie" : "Alice";
                var ev = NewEventBuilder($"evt-{i:0000}").WithSpeaker(speaker).WithEventType("transaction")
                    .WithRawContent($"Transaction {i}").WithNormalizedContent($"Transaction {i}")
                    .WithEvaluationVersion("1.0").WithConstraintVersion("1.0").Build();
                Assert.Null(ledger.AppendEvent(ev));
            }
            Assert.Equal(100, ledger.GetEventCount());
            Assert.Null(ledger.Verify());
            Assert.Equal(100, ledger.GetStats().TotalEvents);
            var (exportData, err) = ledger.Export();
            Assert.Null(err);
            Assert.NotEmpty(exportData);
            Assert.Null(ledger.Seal());
            Assert.True(ledger.IsSealed());
            Assert.False(ledger.TamperDetection());
        }

        [Fact]
        public void ExampleLedger()
        {
            var ledger = NewLedger("example-session");
            ledger.AppendEvent(NewEventBuilder("txn-001").WithSpeaker("Alice").WithEventType("transaction")
                .WithRawContent("Transfer 100 USD from Alice to Bob").WithNormalizedContent("Transfer 100 USD from Alice to Bob")
                .WithEvaluationVersion("1.0").WithConstraintVersion("1.0")
                .WithMetadata("amount", 100).WithMetadata("currency", "USD").WithMetadata("recipient", "Bob").Build());
            ledger.AppendEvent(NewEventBuilder("txn-002").WithSpeaker("Bob").WithEventType("transaction")
                .WithRawContent("Transfer 50 USD from Bob to Charlie").WithNormalizedContent("Transfer 50 USD from Bob to Charlie")
                .WithEvaluationVersion("1.0").WithConstraintVersion("1.0")
                .WithMetadata("amount", 50).WithMetadata("currency", "USD").WithMetadata("recipient", "Charlie").Build());
            ledger.AppendEvent(NewEventBuilder("audit-001").WithSpeaker("Auditor").WithEventType("audit")
                .WithRawContent("Ledger audit check passed").WithNormalizedContent("Ledger audit check passed")
                .WithEvaluationVersion("1.0").WithConstraintVersion("1.0")
                .WithMetadata("audit_level", "high").Build());
            Assert.Equal(3, ledger.GetEventCount());
            Assert.Null(ledger.Verify());
            var (txns, _) = ledger.EventsByType("transaction");
            Assert.Equal(2, txns.Count);
            var (aliceEvents, _) = ledger.EventsBySpeaker("Alice");
            Assert.Equal(1, aliceEvents.Count);
            var (first, _) = ledger.GetEvent(1);
            Assert.Equal("txn-001", first.EventID);
            var (replay, _) = ledger.Replay();
            Assert.Equal(3, replay.Count);
            Assert.Null(ledger.Seal());
            Assert.False(ledger.TamperDetection());
        }

        [Fact]
        public void ExampleMerkleTree()
        {
            var hashes = new[] { "hash1", "hash2", "hash3", "hash4" };
            var tree = EventMerkleTree.NewEventMerkleTree(hashes);
            Assert.True(tree.Root().Length >= 16);
            var proof = tree.Proof(0);
            Assert.True(tree.VerifyProof(0, proof, hashes[0]));
        }

        [Fact]
        public void ExampleSerialization()
        {
            var ledger = NewLedger("serialization-test");
            ledger.AppendEvent(NewEventBuilder("evt-001").WithSpeaker("Alice").WithEventType("transaction").WithRawContent("Test event").Build());
            ledger.Verify();
            var (jsonData, err) = ledger.SerializeWithOptions(new SerializationOptions
            {
                Format = SerializationFormat.FormatJSON,
                IncludeMetadata = true,
                IncludeStats = true
            });
            Assert.Null(err);
            Assert.NotEmpty(jsonData);
            var (canonical, err2) = ledger.ExportCanonical();
            Assert.Null(err2);
            Assert.NotEmpty(canonical);
        }

        [Fact]
        public void ExampleEventQuery()
        {
            var ledger = NewLedger("query-test");
            for (int i = 0; i < 5; i++)
            {
                var speaker = i % 2 == 0 ? "Bob" : "Alice";
                ledger.AppendEvent(NewEventBuilder($"evt-{i}").WithSpeaker(speaker).WithEventType("transaction").WithRawContent($"Event {i}").Build());
            }
            var (alice, _) = ledger.EventsBySpeaker("Alice");
            var (bob, _) = ledger.EventsBySpeaker("Bob");
            Assert.Equal(2, alice.Count);
            Assert.Equal(3, bob.Count);
            var (rangeEvents, _) = ledger.GetRange(1, 3);
            Assert.Equal(3, rangeEvents.Count);
        }
    }
}
