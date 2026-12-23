      *> EXECUTION-CREDIT record layout (proof-portfolio credit
      *> earned by an executed transaction). OCCURS entry embed.
      *> CRED-MINOR is exact integer minor units in CRED-UNIT.
           10 CRED-ID            PIC X(32).
           10 CRED-TXN-ID        PIC X(32).
           10 CRED-ACCOUNT       PIC X(32).
           10 CRED-UNIT          PIC X(16).
           10 CRED-MINOR         PIC S9(18) COMP-3.
           10 CRED-STATUS        PIC X(16).
