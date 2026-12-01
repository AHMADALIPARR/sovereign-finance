// Port of wasm/runtime.wat
// SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
// Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust.
// SOVEREIGN DEED: DEVFLOW_FINANCE_WASM_RUNTIME-082
// "The Twin Executes In Sandbox. Determinism Is Law."
namespace DevflowFinanceTwin.Wasm
{
    public sealed class RuntimeWat
    {
        public const int Threshold = 9500;
        public const int MaxScore = 10000;
        public const int MaxLeverageBps = 100000;
        public const int FeeBps = 3;
        public const int QuantumParamsOffset = 0x0000;
        public const int ShrewdSignalsOffset = 0x1000;
        public const int OrderBookOffset = 0x2000;
        public const int PortfolioOffset = 0x3000;
        public const int FillBufferOffset = 0x4000;
        public const int OracleCacheOffset = 0x5000;
        public const int BorrowchainLogOffset = 0x6000;
        public const int BifrostSessionOffset = 0x7000;
        public const int ScratchOffset = 0x8000;

        public WasmMemory Memory { get; }
        public int SafetyLock { get; set; } = 1;
        public int ShrewTick { get; set; }
        public long OperatorRiskBudget { get; set; } = 100000000000000000;
        public long TwinPnl { get; set; }
        public int SyncTick { get; set; }

        public RuntimeWat(WasmMemory memory = null)
        {
            Memory = memory ?? new WasmMemory(64);
        }

        public void TickShrew() => ShrewTick = ShrewTick + 1;

        public static ulong FixedMul(ulong a, ulong b) => a * b / 1000000UL;

        public static long BpsMul(long value, int bps) => value * bps / 10000;

        public int ValidateQuantumOutput(int scorePtr)
        {
            if (SafetyLock == 0) return 0;
            int score = Memory.LoadI32(scorePtr);
            if (score >= Threshold && score <= MaxScore) return 1;
            return 0;
        }

        public int ValidateQuantumBatch(int scoresPtr, int count)
        {
            int validated = 0;
            for (int i = 0; i < count; i++)
            {
                int score = Memory.LoadI32(scoresPtr + i * 4);
                if (score >= Threshold && score <= MaxScore) validated++;
            }
            return validated;
        }

        public int MixQuantumEntropy(int entropyPtr, int len)
        {
            int accumulator = 0x534F5652;
            for (int i = 0; i < len; i++)
            {
                int b = Memory.LoadU8(entropyPtr + i);
                accumulator ^= b;
                accumulator = (accumulator << 7) | (int)((uint)accumulator >> 25);
            }
            accumulator ^= ShrewTick;
            return accumulator;
        }

        public int MalbolgeEntropyStep(int statePtr)
        {
            int state = Memory.LoadI32(statePtr);
            int newState = (state << 1) ^ (int)((uint)state >> 31);
            Memory.StoreI32(statePtr, newState);
            return newState & 0xFFFF;
        }

        public int ShrewdGenerateOrders(int signalsPtr, int portfolioPtr)
        {
            int signalCount = Memory.LoadI32(signalsPtr);
            int offset = signalsPtr + 4;
            int orderCount = 0;
            for (int i = 0; i < signalCount; i++)
            {
                int nameLen = Memory.LoadI32(offset);
                offset += 4;
                offset += nameLen;
                offset += 4;
                orderCount += 1;
            }
            return orderCount;
        }

        public int TwinSimulateExecution(int ordersPtr, int orderCount, int portfolioPtr)
        {
            int fillCount = 0;
            int orderOffset = ordersPtr;
            int fillOffset = FillBufferOffset;
            for (int i = 0; i < orderCount; i++)
            {
                Memory.StoreI32(fillOffset + 0, Memory.LoadI32(orderOffset));
                fillCount += 1;
                fillOffset += 32;
                orderOffset += 36;
            }
            return fillCount;
        }

        public int CheckLeverage(int portfolioPtr) => 1;

        public int CheckRiskBudget() => TwinPnl <= OperatorRiskBudget ? 1 : 0;

        public long AmmSwap(int poolPtr, int tokenIn, long amountIn) => 0;

        public int BorrowchainCommitFill(int fillPtr)
        {
            int logLen = Memory.LoadI32(BorrowchainLogOffset);
            int writePtr = BorrowchainLogOffset + 4 + (logLen * 64);
            Memory.StoreI32(writePtr, Memory.LoadI32(fillPtr));
            Memory.StoreI64(writePtr + 4, Memory.LoadI64(fillPtr + 4));
            Memory.StoreI64(writePtr + 12, Memory.LoadI64(fillPtr + 12));
            Memory.StoreI64(writePtr + 20, Memory.LoadI64(fillPtr + 20));
            Memory.StoreI32(writePtr + 28, Memory.LoadI32(fillPtr + 28));
            Memory.StoreI32(writePtr + 32, ShrewTick);
            logLen += 1;
            Memory.StoreI32(BorrowchainLogOffset, logLen);
            return logLen;
        }

        public int BifrostHandshake(int localNode, int remoteNode)
        {
            ulong sessionKey = (uint)localNode ^ (((ulong)(uint)remoteNode) << 32);
            sessionKey ^= (uint)ShrewTick;
            Memory.StoreI32(BifrostSessionOffset, 1);
            Memory.StoreI32(BifrostSessionOffset + 4, localNode);
            Memory.StoreI32(BifrostSessionOffset + 8, remoteNode);
            Memory.StoreI64(BifrostSessionOffset + 12, (long)sessionKey);
            return 1;
        }

        public int BifrostSyncTwin()
        {
            if (Memory.LoadI32(BifrostSessionOffset) == 1)
            {
                SyncTick = ShrewTick;
                TwinPnl = 0;
                return 1;
            }
            return 0;
        }

        public int FirmwareFlashBios(int modulePtr, int sealPtr)
        {
            if (Memory.LoadI64(sealPtr) == 0) return 0;
            if (Memory.LoadI32(modulePtr + 20) != 3) return 0;
            if (Memory.LoadI64(modulePtr + 8) == Memory.LoadI64(ScratchOffset + 0))
            {
                BorrowchainCommitFill(modulePtr);
                return 1;
            }
            return 0;
        }

        public int EngineTick()
        {
            TickShrew();
            int pc = Memory.LoadI32(PortfolioOffset + 0);
            int phase = (int)((uint)pc % 19);
            switch (phase)
            {
                case 2:
                    ShrewdGenerateOrders(ShrewdSignalsOffset, PortfolioOffset);
                    break;
                case 8:
                    MixQuantumEntropy(ScratchOffset, 32);
                    break;
                case 11:
                    BifrostSyncTwin();
                    break;
            }
            Memory.StoreI32(PortfolioOffset + 0, pc + 1);
            return (int)((uint)(pc + 1) % 19);
        }

        public void Initialize()
        {
            Memory.StoreI64(PortfolioOffset, 100000000000000);
            Memory.StoreI64(PortfolioOffset + 8, 100000000000000);
            Memory.StoreI32(PortfolioOffset + 16, 0);
            Memory.StoreI32(PortfolioOffset + 0, 0);
            Memory.StoreI64(OracleCacheOffset, 1000000);
            Memory.StoreI32(ScratchOffset, 1);
            Memory.StoreI32(ScratchOffset + 4, 2);
            Memory.StoreI64(ScratchOffset + 8, 10000000000000);
            Memory.StoreI64(ScratchOffset + 16, 10000000000000);
            Memory.StoreI32(ScratchOffset + 24, 30);
            Memory.StoreI32(ScratchOffset + 32, unchecked((int)0xDEADBEEF));
        }
    }
}
