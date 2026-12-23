      *> =====================================================================
      *> reorg_slash_ledger.cpy - Append-only PoW reorg reversal & slashing
      *>                          with deterministic dust-remainder routing
      *> =====================================================================

       01  REORG-EVENT-RECORD.
           05  RV-EVENT-ID             PIC X(24).
           05  RV-TARGET-TX-ID         PIC X(24).
           05  RV-ACTION-TYPE          PIC X(12).    *> REORG-REV | REORG-SLASH
           05  RV-OLD-BLOCK-HEIGHT     PIC 9(12) COMP-5.
           05  RV-NEW-BLOCK-HEIGHT     PIC 9(12) COMP-5.
           05  RV-REORG-DEPTH          PIC 9(04) COMP-5.
           05  RV-MAX-SAFE-DEPTH       PIC 9(04) COMP-5.
           05  RV-ORIGINAL-ATOMS       PIC 9(18) COMP-5.
           05  RV-SLASH-BPS            PIC 9(04) COMP-5. *> 0..10000
           05  RV-SLASH-ATOMS          PIC 9(18) COMP-5.
           05  RV-RESTORE-ATOMS        PIC 9(18) COMP-5.
           05  RV-DUST-ATOMS           PIC 9(18) COMP-5. *> whole-atom split dust
           05  RV-DUST-CARRY-IN        PIC 9(04) COMP-5. *> 0..9999 sub-atom bps
           05  RV-DUST-CARRY-OUT       PIC 9(04) COMP-5. *> 0..9999 sub-atom bps
           05  RV-SLASH-VAULT-REF      PIC X(42).
           05  RV-DUST-RESERVE-REF     PIC X(42).
           05  RV-REORG-PROOF-HASH     PIC X(64).
           05  RV-PREV-CHAIN-HASH      PIC X(64).

       01  REORG-CONTROL.
           05  RC-CONSERVED-SUM        PIC 9(18) COMP-5.
           05  RC-STATUS               PIC 9(02).
               88  REORG-OK            VALUE 00.
               88  REORG-MISSING-REF   VALUE 50.
               88  REORG-DEPTH-EXCEED  VALUE 51.
               88  REORG-BAD-BPS       VALUE 52.
               88  REORG-NO-PROOF      VALUE 53.
               88  REORG-BAD-CHAIN     VALUE 54.
               88  REORG-OVER-SLASH    VALUE 55.
               88  REORG-DRIFT-ERR     VALUE 56.
