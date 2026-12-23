      *> =====================================================================
      *> dual_proof_ledger.cpy - Float-free dual ledger + proof commitments
      *> =====================================================================

      *> Witness fields are inlined under DJ-WITNESS in DUAL-JOURNAL-RECORD
      *> (GnuCOBOL 3.1.2 does not accept PROOF-WITNESS-RECORD as a TYPE name).
      *> The standalone 01 PROOF-WITNESS-RECORD group is removed so the
      *> PW-* names are defined exactly once, under DJ-WITNESS.

       01  FLOATFREE-ENTRY-LEG.
           05  FE-ACCOUNT-HEX        PIC X(42).          *> 0x... or ledger acct
           05  FE-SIDE               PIC X(01).          *> 'D' debit, 'C' credit
           05  FE-ATOMS              PIC 9(18) COMP-5.   *> exact integer minor units
           05  FE-STATE-TAG          PIC X(09).          *> LOCKED | FINAL | SLASHED

       01  DUAL-JOURNAL-RECORD.
           05  DJ-TX-ID              PIC X(24).
           05  DJ-FINALIZED-FLAG     PIC X(01).          *> 'Y' = proof-verified
           05  DJ-LEG-COUNT          PIC 9(02) COMP-5.
           05  DJ-LEGS OCCURS 16 TIMES.
               10  DJ-LEG-DOMAIN     PIC X(12).
               10  DJ-LEG-REF        PIC X(42).      *> contract addr / acct
               10  DJ-LEG-SIDE       PIC X(01).
               10  DJ-LEG-ATOMS      PIC 9(18) COMP-5.
               10  DJ-LEG-STATE      PIC X(09).
           05  DJ-WITNESS.
               10  PW-LEDGER-DOMAIN      PIC X(12).
               10  PW-TX-ID              PIC X(24).
               10  PW-BLOCK-HEIGHT       PIC 9(12) COMP-5.
               10  PW-POW-NONCE          PIC X(16).
               10  PW-POW-TARGET-BITS    PIC 9(03) COMP-5.
               10  PW-PREV-PROOF-HASH    PIC X(64).
               10  PW-ENTRY-PROOF-HASH   PIC X(64).
               10  PW-PROVER-ID          PIC X(24).

       01  DUAL-CONTROL.
           05  DC-IDX                PIC 9(02) COMP-5.
           05  DC-SETTLE-DEBIT       PIC 9(18) COMP-5.
           05  DC-SETTLE-CREDIT      PIC 9(18) COMP-5.
           05  DC-POW-DEBIT          PIC 9(18) COMP-5.
           05  DC-POW-CREDIT         PIC 9(18) COMP-5.
           05  DC-STATUS             PIC 9(02).
               88  PROOF-VALID       VALUE 00.
               88  PROOF-MISSING     VALUE 30.
               88  CHAIN-BROKEN      VALUE 31.
               88  SETTLE-IMBALANCED VALUE 40.
               88  POW-IMBALANCED    VALUE 41.
               88  UNFINALIZED-FLOAT VALUE 42.
