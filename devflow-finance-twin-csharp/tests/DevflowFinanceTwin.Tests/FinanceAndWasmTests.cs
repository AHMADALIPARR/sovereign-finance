// Tests for newly ported finance COBOL/RPGLE/WAT behavior described in the source files.
// SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
using System;
using System.Text;
using DevflowFinanceTwin.Finance.Cobol;
using DevflowFinanceTwin.Finance.Rpgle;
using DevflowFinanceTwin.Finance.Scala;
using DevflowFinanceTwin.Wasm;
using Xunit;

namespace DevflowFinanceTwin.Tests
{
    public class FinanceAndWasmTests
    {
        [Fact]
        public void Ledgwycb_missing_company_is_badreq()
        {
            var req = new byte[128];
            Encoding.ASCII.GetBytes("   ").CopyTo(req, 0);
            var rsp = Ledgwycb.Process(req);
            Assert.Equal((byte)'N', rsp[0]);
            Assert.Equal("BADREQ  ", Encoding.ASCII.GetString(rsp, 1, 8));
        }

        [Fact]
        public void Ledgwycb_present_company_simulates_success()
        {
            var req = new byte[128];
            Encoding.ASCII.GetBytes("ABC").CopyTo(req, 0);
            var rsp = Ledgwycb.Process(req);
            Assert.Equal((byte)'Y', rsp[0]);
            Assert.Equal("000001234", Encoding.ASCII.GetString(rsp, 89, 9));
        }

        [Fact]
        public void LedrevSrv_reverses_and_rejects_second_time()
        {
            var srv = new LedrevSrv();
            srv.PutLedger(new LedgerRec
            {
                Company = "ABC", LedgerDate = "20260101", LedgerSeq = 1,
                DrCrFlag = "D", Amount = 100.00m, Status = "N", Currency = "USD"
            });
            var rsp = srv.ReverseEntry(new ReverseReq
            {
                Company = "ABC", LedgerDate = "20260101", LedgerSeq = 1,
                UserId = "USER1", ReasonCode = "CORR", Channel = "ACH"
            });
            Assert.True(rsp.Success);
            Assert.Equal("OK", rsp.ErrorCode.Trim());
            var rsp2 = srv.ReverseEntry(new ReverseReq
            {
                Company = "ABC", LedgerDate = "20260101", LedgerSeq = 1,
                UserId = "USER1", ReasonCode = "CORR", Channel = "ACH"
            });
            Assert.False(rsp2.Success);
            Assert.Equal("ALREADYREV", rsp2.ErrorCode.Trim());
        }

        [Fact]
        public void WormFrame_serializes_magic_and_clears_log()
        {
            var wf = new WormFrameWat();
            wf.Memory.StoreI32(WormFrameWat.BorrowchainLogOffset, 2);
            var hashPtr = 0x9000;
            for (int i = 0; i < 32; i++) wf.Memory.StoreU8(hashPtr + i, (byte)i);
            int size = wf.SerializeWormFrame(hashPtr);
            Assert.Equal(40 + 2 * 64, size);
            Assert.Equal(0x4D524F57, wf.Memory.LoadI32(WormFrameWat.ScratchOffset));
            Assert.Equal(2, wf.Memory.LoadI32(WormFrameWat.ScratchOffset + 4));
            wf.ClearBorrowchainLog();
            Assert.Equal(0, wf.Memory.LoadI32(WormFrameWat.BorrowchainLogOffset));
        }

        [Fact]
        public void RuntimeWat_validate_and_engine_tick()
        {
            var rt = new RuntimeWat();
            rt.Initialize();
            rt.Memory.StoreI32(0, 9600);
            Assert.Equal(1, rt.ValidateQuantumOutput(0));
            rt.Memory.StoreI32(0, 100);
            Assert.Equal(0, rt.ValidateQuantumOutput(0));
            rt.SafetyLock = 0;
            rt.Memory.StoreI32(0, 9600);
            Assert.Equal(0, rt.ValidateQuantumOutput(0));
            rt.SafetyLock = 1;
            int r = rt.EngineTick();
            Assert.Equal(1, r);
            Assert.Equal(1, rt.ShrewTick);
        }

        [Fact]
        public void Scala_pipeline_writes_worm_block()
        {
            var dir = Directory.CreateTempSubdirectory("scala-worm-").FullName;
            var store = new WormStore(Path.Combine(dir, "treasury-worm.bin"));
            var sample = new TreasuryEntry
            {
                TxId = "f47ac10b-58cc-4372-a567-0e02b2c3d479",
                TxTimestamp = 1,
                TxSequence = 500001,
                SourceAccount = "SOVEREIGN-TRES01",
                DestAccount = "SETTLE-POOL-0007",
                TransferAmount = 9876543.21m,
                CurrencyCode = "USD",
                ComplianceFlag = 0xc0
            };
            var (block, hash) = TreasuryPipeline.Process(sample, new string('0', 64), store);
            Assert.Equal("WORM", block.Magic);
            Assert.Equal(64, hash.Length);
            Assert.Equal(1, block.RecordCount);
        }

        [Fact]
        public void JsonExtractField_placeholder_and_errors()
        {
            var ok = JsonExtractField.Extract("{\"status\":\"POSTED\"}", 20, "status");
            Assert.Equal("OK", ok.Status.Trim());
            Assert.Equal("status", ok.Out.Trim()); // as written in the RPGLE placeholder
            var missing = JsonExtractField.Extract("{\"status\":\"POSTED\"}", 20, "amount");
            Assert.Equal("NOTFOUND", missing.Status.Trim());
            var bad = JsonExtractField.Extract("NOT JSON", 8, "status");
            Assert.Equal("PARSEERR", bad.Status.Trim());
        }
    }
}
