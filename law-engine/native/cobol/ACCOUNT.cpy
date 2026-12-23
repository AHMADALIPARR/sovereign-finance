      *> ACCOUNT record layout. Embed under an OCCURS entry:
      *>   05 ACCT-ENTRY OCCURS n.  COPY "ACCOUNT".
      *> ACCT-UNIT is the single unit this account may post in;
      *> a posting in any other unit is rejected (cross-unit).
      *> ACCT-TYPE: ASSET LIABILITY EQUITY REVENUE EXPENSE
      *>            PROOF ARTIFACT TENSOR LICENSE (extensible text)
           10 ACCT-ID            PIC X(32).
           10 ACCT-NAME          PIC X(64).
           10 ACCT-UNIT          PIC X(16).
           10 ACCT-TYPE          PIC X(16).
