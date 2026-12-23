      *> TRANSACTION header layout (derived from POSTING lines
      *> sharing TXN-ID). Embed under an OCCURS entry.
      *> TXN-STATUS: ACTIVE, REVERSED, INCOMPLETE-REJECTED.
           10 TXN-ID             PIC X(32).
           10 TXN-DATE           PIC X(10).
           10 TXN-AUTH-ID        PIC X(32).
           10 TXN-MEMO           PIC X(64).
           10 TXN-STATUS         PIC X(20).
