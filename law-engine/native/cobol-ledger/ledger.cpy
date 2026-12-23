      *> =====================================================================
      *> ledger.cpy - Shared double-entry ledger structures (COMP-3)
      *> =====================================================================

       01  LEDGER-JOURNAL-RECORD.
           05  JR-TX-ID              PIC X(16).
           05  JR-POST-DATE          PIC 9(08).          *> YYYYMMDD
           05  JR-PERIOD-LOCKED      PIC X(01).          *> 'Y' = closed/blocked
           05  JR-ENTRY-COUNT        PIC 9(02) COMP-3.
           05  JR-ENTRIES OCCURS 16 TIMES.
               10  JE-ACCOUNT-ID     PIC X(12).
               10  JE-SIDE         PIC X(01).          *> 'D' debit, 'C' credit
               10  JE-AMOUNT       PIC S9(15)V99 COMP-3.

       01  LEDGER-BALANCE-RECORD.
           05  BR-ACCOUNT-ID         PIC X(12).
           05  BR-DEBIT-TOTAL        PIC S9(15)V99 COMP-3.
           05  BR-CREDIT-TOTAL       PIC S9(15)V99 COMP-3.
           05  BR-NET-BALANCE        PIC S9(15)V99 COMP-3.
           05  BR-LAST-TX-ID         PIC X(16).

       01  LEDGER-CONTROL-FIELDS.
           05  LC-IDX                PIC 9(02) COMP-3.
           05  LC-DEBIT-SUM          PIC S9(15)V99 COMP-3.
           05  LC-CREDIT-SUM         PIC S9(15)V99 COMP-3.
           05  LC-IMBALANCE          PIC S9(15)V99 COMP-3.
           05  LC-STATUS-CODE        PIC 9(02).
               88  STATUS-OK         VALUE 00.
               88  STATUS-PERIOD-ERR VALUE 10.
               88  STATUS-COUNT-ERR  VALUE 11.
               88  STATUS-ZERO-AMT   VALUE 12.
               88  STATUS-SIDE-ERR   VALUE 13.
               88  STATUS-IMBALANCED VALUE 20.
