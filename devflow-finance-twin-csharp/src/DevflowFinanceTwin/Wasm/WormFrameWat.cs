// Port of wasm/worm_frame.wat
// SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
// Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust.
// SOVEREIGN DEED: DEVFLOW_FINANCE_WORM_FRAME-087
namespace DevflowFinanceTwin.Wasm
{
    public sealed class WormFrameWat
    {
        public const int BorrowchainLogOffset = 0x6000;
        public const int ScratchOffset = 0x8000;
        public const int EntrySize = 64;
        public const ulong SovereignSeed = 0x534F56524549474E; // "SOVEREIGN"

        public WasmMemory Memory { get; }

        public WormFrameWat(WasmMemory memory = null)
        {
            Memory = memory ?? new WasmMemory(64);
        }

        // serialize_worm_frame: [Magic:4][Log Len:4][Prev Hash:32][Entries: Len*64]
        public int SerializeWormFrame(int prevHashPtr)
        {
            int logLen = Memory.LoadI32(BorrowchainLogOffset);
            int writePtr = ScratchOffset;
            Memory.StoreI32(writePtr, 0x4D524F57); // "WORM" little-endian
            writePtr += 4;
            Memory.StoreI32(writePtr, logLen);
            writePtr += 4;
            for (int i = 0; i < 32; i++)
                Memory.StoreU8(writePtr + i, Memory.LoadU8(prevHashPtr + i));
            writePtr += 32;
            int readPtr = BorrowchainLogOffset + 4;
            int totalSize = logLen * EntrySize;
            for (int i = 0; i < totalSize; i++)
                Memory.StoreU8(writePtr + i, Memory.LoadU8(readPtr + i));
            return 40 + totalSize;
        }

        public ulong ComputeFastMerkleRoot()
        {
            int logLen = Memory.LoadI32(BorrowchainLogOffset);
            ulong root = SovereignSeed;
            for (int i = 0; i < logLen; i++)
            {
                int entryPtr = BorrowchainLogOffset + 4 + (i * EntrySize) + 36;
                ulong entryHash = Memory.LoadU64(entryPtr);
                root = RotateLeft(root, 13) ^ entryHash;
            }
            return root;
        }

        public void ClearBorrowchainLog()
        {
            Memory.StoreI32(BorrowchainLogOffset, 0);
        }

        static ulong RotateLeft(ulong v, int n) => (v << n) | (v >> (64 - n));
    }
}
