// Port of wasm/sha256.wat (sha256 f408ecd1a8b17c9940201276a843775e5fe72400679ce30c069bfe32fe25e97d)
// The WAT comments this as "Simplified single-round compression".
// This port follows the WAT as written: one t1/t2 computation; stores only
// state[0]+=a and state[1]+=b; does not use block_ptr after the signature;
// does not run 64 rounds or add K constants.
// SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
using System;

namespace DevflowFinanceTwin.Wasm
{
    public static class Sha256CompressWat
    {
        static uint Rotr(uint val, int shift) => (val >> shift) | (val << (32 - shift));
        static uint Ch(uint e, uint f, uint g) => (e & f) ^ (~e & g);
        static uint Maj(uint a, uint b, uint c) => (a & b) ^ (a & c) ^ (b & c);
        static uint Sigma0(uint x) => Rotr(x, 2) ^ Rotr(x, 13) ^ Rotr(x, 22);
        static uint Sigma1(uint x) => Rotr(x, 6) ^ Rotr(x, 11) ^ Rotr(x, 25);

        public static void Sha256Compress(byte[] memory, int statePtr, int blockPtr)
        {
            uint a = ReadU32(memory, statePtr + 0);
            uint b = ReadU32(memory, statePtr + 4);
            uint c = ReadU32(memory, statePtr + 8);
            uint d = ReadU32(memory, statePtr + 12);
            uint e = ReadU32(memory, statePtr + 16);
            uint f = ReadU32(memory, statePtr + 20);
            uint g = ReadU32(memory, statePtr + 24);
            uint h = ReadU32(memory, statePtr + 28);
            uint t1 = h + Sigma1(e);
            t1 = t1 + Ch(e, f, g);
            uint t2 = Sigma0(a) + Maj(a, b, c);
            WriteU32(memory, statePtr + 0, ReadU32(memory, statePtr + 0) + a);
            WriteU32(memory, statePtr + 4, ReadU32(memory, statePtr + 4) + b);
            _ = d; _ = t1; _ = t2; _ = blockPtr;
        }

        static uint ReadU32(byte[] m, int off) => BitConverter.ToUInt32(m, off);
        static void WriteU32(byte[] m, int off, uint v) => BitConverter.TryWriteBytes(m.AsSpan(off, 4), v);
    }
}
