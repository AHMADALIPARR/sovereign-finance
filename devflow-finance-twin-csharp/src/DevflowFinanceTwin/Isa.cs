// Port of wasm/isa.wat (sha256 d279c471d4b4a00f3aa29e3b8c2d3c24c0bf4ca91a928c39fb6641484160aa31)
// opcode 0x10: create account from id_hash + balance at pc; opcode 0x20: return 1; else 0.
// SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
using System;

namespace DevflowFinanceTwin.Wasm
{
    public sealed class BinaryIsa
    {
        public const int AccountBaseAddr = 1024;
        public const int AccountEntrySize = 16;
        readonly byte[] _memory = new byte[2 * 65536];
        int _accountCount;
        public int AccountCount => _accountCount;
        public byte[] Memory => _memory;

        public int ExecuteBinaryIsa(int instPtr, int instLen)
        {
            if (instLen <= 0) return 0;
            int pc = instPtr;
            int opcode = _memory[pc];
            pc += 1;
            if (opcode == 0x10)
            {
                long idHash = BitConverter.ToInt64(_memory, pc);
                long balance = BitConverter.ToInt64(_memory, pc + 8);
                int idx = _accountCount;
                int addr = AccountBaseAddr + idx * AccountEntrySize;
                BitConverter.TryWriteBytes(_memory.AsSpan(addr, 8), idHash);
                BitConverter.TryWriteBytes(_memory.AsSpan(addr + 8, 8), balance);
                _accountCount = idx + 1;
                return 1;
            }
            if (opcode == 0x20) return 1;
            return 0;
        }
    }
}
