// Port of wasm/account_registry.wat (sha256 0b0f262b6f43377cfad8be8a8ba89c227a77a52cc8be51d442397b043a5e6406)
// Semantics taken from the WAT: i64 id hash, i64 balance, 16-byte records,
// base 1024, linear search, reject non-positive amounts, no credit overflow check,
// get_balance returns 0 for a missing id.
// SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
using System;

namespace DevflowFinanceTwin.Wasm
{
    public sealed class AccountRegistry
    {
        public const int MemoryPages = 2;
        public const int AccountBaseAddr = 1024;
        public const int AccountEntrySize = 16;
        readonly byte[] _memory = new byte[2 * 65536];
        int _accountCount;

        public int AccountCount => _accountCount;
        public byte[] Memory => _memory;

        int FindAccountIndex(long idHash)
        {
            for (int i = 0; i < _accountCount; i++)
            {
                int addr = AccountBaseAddr + i * AccountEntrySize;
                if (BitConverter.ToInt64(_memory, addr) == idHash) return i;
            }
            return -1;
        }

        public int CreateAccount(long idHash, long initialBalance)
        {
            if (FindAccountIndex(idHash) != -1) return 0;
            int idx = _accountCount;
            int addr = AccountBaseAddr + idx * AccountEntrySize;
            BitConverter.TryWriteBytes(_memory.AsSpan(addr, 8), idHash);
            BitConverter.TryWriteBytes(_memory.AsSpan(addr + 8, 8), initialBalance);
            _accountCount = idx + 1;
            return 1;
        }

        public int PostTransaction(long fromId, long toId, long amount)
        {
            if (amount <= 0) return 0;
            int fromIdx = FindAccountIndex(fromId);
            int toIdx = FindAccountIndex(toId);
            if (fromIdx == -1 || toIdx == -1) return 0;
            int fromAddr = AccountBaseAddr + fromIdx * AccountEntrySize;
            int toAddr = AccountBaseAddr + toIdx * AccountEntrySize;
            long fromBal = BitConverter.ToInt64(_memory, fromAddr + 8);
            long toBal = BitConverter.ToInt64(_memory, toAddr + 8);
            if (fromBal < amount) return 0;
            BitConverter.TryWriteBytes(_memory.AsSpan(fromAddr + 8, 8), fromBal - amount);
            BitConverter.TryWriteBytes(_memory.AsSpan(toAddr + 8, 8), toBal + amount);
            return 1;
        }

        public long GetBalance(long idHash)
        {
            int idx = FindAccountIndex(idHash);
            if (idx == -1) return 0;
            int addr = AccountBaseAddr + idx * AccountEntrySize;
            return BitConverter.ToInt64(_memory, addr + 8);
        }
    }
}
