// Port of wasm/ledger_replay.wat (sha256 4eb08ef266f8f59f648b199c13923d1b708942415f39b80b599b835ed1e18f72)
// verify_ledger_replay: seed 0x534F5652, XOR of each i32 op_type at 32-byte stride.
// SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
namespace DevflowFinanceTwin.Wasm
{
    public static class LedgerReplay
    {
        public const long Seed = 0x534F5652;

        public static int VerifyLedgerReplay(byte[] memory, int eventsPtr, int eventCount, long expectedChecksum)
        {
            int i = 0;
            int currentPtr = eventsPtr;
            long computed = Seed;
            while (i < eventCount)
            {
                int opType = System.BitConverter.ToInt32(memory, currentPtr);
                computed ^= (uint)opType;
                currentPtr += 32;
                i += 1;
            }
            return computed == expectedChecksum ? 1 : 0;
        }
    }
}
