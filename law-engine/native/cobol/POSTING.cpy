      *> POSTING record layout. Embed under an OCCURS entry.
      *> POST-MINOR is the exact integer amount in minor units
      *> (e.g. cents) and is the amount balanced debit=credit.
      *> POST-NUM / POST-DEN preserve the exact rational amount
      *> verbatim; they are never converted through any inexact
      *> representation. Arbitrary rational arithmetic beyond
      *> 18-digit integers is delegated to the SF Haskell bridge
      *> through a request file (see CARTO-DSPY-LEDGER).
      *> POST-SIDE: D (debit) or C (credit). POST-MINOR > 0.
      *> POST-STATUS: ACTIVE or INCOMPLETE-REJECTED (recovery).
           10 POST-TXN-ID        PIC X(32).
           10 POST-DATE          PIC X(10).
           10 POST-ACCOUNT       PIC X(32).
           10 POST-SIDE          PIC X.
           10 POST-MINOR         PIC S9(18) COMP-3.
           10 POST-NUM           PIC S9(18) COMP-3.
           10 POST-DEN           PIC 9(18) COMP-3.
           10 POST-UNIT          PIC X(16).
           10 POST-AUTH-ID       PIC X(32).
           10 POST-MEMO          PIC X(64).
           10 POST-STATUS        PIC X(20).
