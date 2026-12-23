      *> RECEIPT-RECORD layout. Embed under an OCCURS entry.
      *> RCPT-REF is an external evidence reference (hash/path)
      *> recorded verbatim; this program does not verify it and
      *> does not treat the reference itself as verification.
           10 RCPT-ID            PIC X(32).
           10 RCPT-TXN-ID        PIC X(32).
           10 RCPT-REF           PIC X(64).
           10 RCPT-STATUS        PIC X(16).
           10 RCPT-DATE          PIC X(10).
