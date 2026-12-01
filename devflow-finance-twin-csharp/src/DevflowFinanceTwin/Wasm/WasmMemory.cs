// Shared little-endian linear memory for wasm/*.wat ports (64-page default).
// SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
// Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust.
using System;

namespace DevflowFinanceTwin.Wasm
{
    public sealed class WasmMemory
    {
        public const int PageSize = 65536;
        public byte[] Bytes { get; }

        public WasmMemory(int pages = 64)
        {
            Bytes = new byte[pages * PageSize];
        }

        public int LoadI32(int addr) => BitConverter.ToInt32(Bytes, addr);
        public uint LoadU32(int addr) => BitConverter.ToUInt32(Bytes, addr);
        public long LoadI64(int addr) => BitConverter.ToInt64(Bytes, addr);
        public ulong LoadU64(int addr) => BitConverter.ToUInt64(Bytes, addr);
        public byte LoadU8(int addr) => Bytes[addr];

        public void StoreI32(int addr, int v) => BitConverter.GetBytes(v).CopyTo(Bytes, addr);
        public void StoreI64(int addr, long v) => BitConverter.GetBytes(v).CopyTo(Bytes, addr);
        public void StoreU8(int addr, byte v) => Bytes[addr] = v;

        public void Copy(int dst, int src, int len)
        {
            Buffer.BlockCopy(Bytes, src, Bytes, dst, len);
        }
    }
}
