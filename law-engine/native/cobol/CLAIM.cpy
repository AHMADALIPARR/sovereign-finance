      *> CLAIM record layout. Embed under an OCCURS entry.
      *> CLAIM-MINOR is exact integer minor units in CLAIM-UNIT;
      *> the unit must match the named account's unit.
           10 CLAIM-ID           PIC X(32).
           10 CLAIM-ACCOUNT      PIC X(32).
           10 CLAIM-UNIT         PIC X(16).
           10 CLAIM-MINOR        PIC S9(18) COMP-3.
           10 CLAIM-STATUS       PIC X(16).
           10 CLAIM-DESC         PIC X(96).
