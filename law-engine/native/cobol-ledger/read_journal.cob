      *> =====================================================================
      *> read_journal.cob - Correct binary journal consumer.
      *> Reads journal.dat (written by post_entry.cob, the supplied
      *> demonstration) as fixed 257-byte records. The FD record layout
      *> decodes the COMP-3 packed-decimal debit/credit fields IN PLACE
      *> (no alphanumeric MOVE, which corrupts packed decimal), validates
      *> file status on OPEN / READ / CLOSE, verifies DR == CR per
      *> record, and rejects duplicate TX-IDs.
      *> The supplied post_entry.cob source is preserved unmodified;
      *> this consumer is the validation layer before the journal is
      *> treated as production accounting. No floating-point conversion.
      *> =====================================================================
       IDENTIFICATION DIVISION.
       PROGRAM-ID. READ-JOURNAL.

       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT JOURNAL-FILE
               ASSIGN TO "journal.dat"
               ORGANIZATION IS SEQUENTIAL
               FILE STATUS IS WS-JRN-STATUS.

       DATA DIVISION.
       FILE SECTION.
       FD  JOURNAL-FILE.
       01  JRN-RECORD.
           05  JR-TX-ID              PIC X(16).
           05  FILLER                PIC X(01).
           05  JR-POST-DATE          PIC 9(08).
           05  FILLER                PIC X(01).
           05  JR-DR                 PIC S9(15)V99 COMP-3.
           05  FILLER                PIC X(01).
           05  JR-CR                 PIC S9(15)V99 COMP-3.
           05  FILLER                PIC X(212).

       WORKING-STORAGE SECTION.
       01  WS-JRN-STATUS             PIC X(02).
       01  WS-EOF                    PIC X(01) VALUE "N".
       01  WS-REC-COUNT              PIC 9(08) COMP-5 VALUE 0.
       01  WS-DUP-COUNT              PIC 9(08) COMP-5 VALUE 0.
       01  WS-BAD-COUNT              PIC 9(08) COMP-5 VALUE 0.
       01  WS-PREV-TX-ID             PIC X(16) VALUE SPACES.
       01  WS-DR-DISP                PIC +9(15).99.
       01  WS-CR-DISP                PIC +9(15).99.
       01  WS-IMBALANCE              PIC S9(15)V99 COMP-3.

       PROCEDURE DIVISION.
       MAIN-LOGIC.
           OPEN INPUT JOURNAL-FILE
           IF WS-JRN-STATUS NOT = "00"
               DISPLAY "OPEN-FAIL STATUS=" WS-JRN-STATUS
               MOVE 10 TO RETURN-CODE
               STOP RUN
           END-IF

           PERFORM UNTIL WS-EOF = "Y"
               READ JOURNAL-FILE
                   AT END MOVE "Y" TO WS-EOF
                   NOT AT END PERFORM PROCESS-RECORD
               END-READ
               IF WS-JRN-STATUS NOT = "00" AND WS-JRN-STATUS NOT = "10"
                   DISPLAY "READ-FAIL STATUS=" WS-JRN-STATUS
                   MOVE 11 TO RETURN-CODE
                   CLOSE JOURNAL-FILE
                   STOP RUN
               END-IF
           END-PERFORM

           CLOSE JOURNAL-FILE
           IF WS-JRN-STATUS NOT = "00"
               DISPLAY "CLOSE-FAIL STATUS=" WS-JRN-STATUS
               MOVE 12 TO RETURN-CODE
               STOP RUN
           END-IF

           DISPLAY "RECORDS=" WS-REC-COUNT
                   " DUPLICATES=" WS-DUP-COUNT
                   " IMBALANCED=" WS-BAD-COUNT
           IF WS-DUP-COUNT > 0 OR WS-BAD-COUNT > 0
               MOVE 20 TO RETURN-CODE
               DISPLAY "JOURNAL-REJECTED"
           ELSE
               MOVE 0 TO RETURN-CODE
               DISPLAY "JOURNAL-VERIFIED"
           END-IF
           STOP RUN.

       PROCESS-RECORD.
           ADD 1 TO WS-REC-COUNT
           MOVE JR-DR TO WS-DR-DISP
           MOVE JR-CR TO WS-CR-DISP
           COMPUTE WS-IMBALANCE = JR-DR - JR-CR
           IF JR-TX-ID = WS-PREV-TX-ID
               ADD 1 TO WS-DUP-COUNT
               DISPLAY "DUPLICATE TX=" JR-TX-ID
           END-IF
           MOVE JR-TX-ID TO WS-PREV-TX-ID
           IF WS-IMBALANCE NOT = 0
               ADD 1 TO WS-BAD-COUNT
               DISPLAY "IMBALANCED TX=" JR-TX-ID
                       " DR=" WS-DR-DISP " CR=" WS-CR-DISP
           ELSE
               DISPLAY "VERIFIED TX=" JR-TX-ID
                       " DATE=" JR-POST-DATE
                       " DR=" WS-DR-DISP " CR=" WS-CR-DISP
           END-IF.
