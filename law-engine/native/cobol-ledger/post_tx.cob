      *> =====================================================================
      *> post_tx.cob - Parameterized double-entry post with TX-ID pre-check.
      *> Prevents duplicate transaction IDs BEFORE posting (no append on
      *> duplicate). Uses the original supplied ledger.cpy COPYBOOK
      *> structures unmodified (JE-ACCOUNT-ID, JE-SIDE, JE-AMOUNT).
      *> Writes the record in the exact format the supplied post_entry.cob
      *> writes, so read_journal.cob decodes it (TX-ID | DATE | DR | CR).
      *> Usage: ./post_tx TX-20261222-0001 1250.75 1250.75
      *> Exit 0 = posted; 21 = DUPLICATE TX-ID (not posted);
      *> other = validation status from ledger.cpy 88-levels.
      *> The supplied post_entry.cob is preserved unmodified; this program
      *> adds the idempotency pre-check the governance note requires.
      *> =====================================================================
       IDENTIFICATION DIVISION.
       PROGRAM-ID. POST-TX.

       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT JOURNAL-FILE
               ASSIGN TO "journal.dat"
               ORGANIZATION IS LINE SEQUENTIAL
               FILE STATUS IS WS-JRN-STATUS.
           SELECT CHECK-FILE
               ASSIGN TO "journal.dat"
               ORGANIZATION IS LINE SEQUENTIAL
               FILE STATUS IS WS-CHK-STATUS.

       DATA DIVISION.
       FILE SECTION.
       FD  JOURNAL-FILE.
       01  JRN-LINE                PIC X(256).
       FD  CHECK-FILE.
       01  CHK-LINE                PIC X(256).

       WORKING-STORAGE SECTION.
       01  WS-JRN-STATUS           PIC X(02).
       01  WS-CHK-STATUS           PIC X(02).
       01  WS-CMDLINE              PIC X(80).
       01  WS-RAW-TX               PIC X(32).
       01  WS-TX-ID                PIC X(16).
       01  WS-DR-TXT               PIC X(20).
       01  WS-CR-TXT               PIC X(20).
       01  WS-DOT-POS              PIC 9(04) COMP-5.
       01  WS-DEC-DIGITS           PIC 9(04) COMP-5.
       01  WS-INT-PART             PIC X(20).
       01  WS-FRAC-PART            PIC X(20).
       01  WS-EOF                  PIC X(01) VALUE "N".
       01  WS-FOUND                PIC X(01) VALUE "N".
       01  WS-CHK-TX-ID            PIC X(16).

       COPY "ledger.cpy".

       PROCEDURE DIVISION.
       MAIN-LOGIC.
           ACCEPT WS-CMDLINE FROM COMMAND-LINE
           UNSTRING WS-CMDLINE DELIMITED BY SPACE
               INTO WS-RAW-TX WS-DR-TXT WS-CR-TXT
           END-UNSTRING
           IF WS-RAW-TX = SPACES
               DISPLAY "USAGE: post_tx TX-ID DR CR"
               MOVE 22 TO RETURN-CODE
               STOP RUN
           END-IF
      * --- Validate TX-ID: exactly 16 chars. UNSTRING into a
      * --- 32-char field first so a long TX-ID is NOT silently
      * --- truncated before the length check. Compare the
      * --- TRIMMED LENGTH (a TRIM comparison pads the short
      * --- side with spaces and always matches, so it cannot
      * --- detect a short TX-ID). ---
           IF FUNCTION LENGTH(FUNCTION TRIM(WS-RAW-TX)) NOT = 16
               DISPLAY "REJECTED TX-ID NOT 16 CHARS TX="
                   WS-RAW-TX
               MOVE 22 TO RETURN-CODE
               STOP RUN
           END-IF
           MOVE WS-RAW-TX TO WS-TX-ID
      * --- Validate amounts: must be valid decimal numbers, > 0, and
      * --- fit in the S9(15)V99 COMP-3 field (no overflow, no
      * --- unauthorized precision loss). TEST-NUMVAL returns 0 for a
      * --- valid number; NUMVAL then converts it safely. ---
           IF WS-DR-TXT = SPACES OR WS-CR-TXT = SPACES
               DISPLAY "REJECTED AMOUNT BLANK"
               MOVE 22 TO RETURN-CODE
               STOP RUN
           END-IF
           IF FUNCTION TEST-NUMVAL(WS-DR-TXT) NOT = 0
               OR FUNCTION TEST-NUMVAL(WS-CR-TXT) NOT = 0
               DISPLAY "REJECTED AMOUNT NOT NUMERIC DR="
                   WS-DR-TXT " CR=" WS-CR-TXT
               MOVE 22 TO RETURN-CODE
               STOP RUN
           END-IF
           IF FUNCTION NUMVAL(WS-DR-TXT) <= 0
               OR FUNCTION NUMVAL(WS-CR-TXT) <= 0
               DISPLAY "REJECTED AMOUNT NOT POSITIVE"
               MOVE 22 TO RETURN-CODE
               STOP RUN
           END-IF
           IF FUNCTION NUMVAL(WS-DR-TXT)
               > 999999999999999.99
               OR FUNCTION NUMVAL(WS-CR-TXT)
               > 999999999999999.99
               DISPLAY "REJECTED AMOUNT OVERFLOW"
               MOVE 22 TO RETURN-CODE
               STOP RUN
           END-IF
      * --- Reject excess decimal precision: more than 2 digits
      * --- after the decimal point is unauthorized precision
      * --- loss (NUMVAL would silently truncate 100.001 to
      * --- 100.00). Count digits after the "." in each amount. ---
           PERFORM CHECK-PRECISION-DR
           PERFORM CHECK-PRECISION-CR.
      * --- Pre-check: scan journal.dat for this TX-ID before posting. ---
      * --- Extract the TX-ID up to the "|" separator (the record is
      * --- TX-ID "|" DATE "|" DR "|" CR); compare space-padded 16-byte
      * --- fields so a short TX-ID still matches its posted form. ---
           OPEN INPUT CHECK-FILE
           IF WS-CHK-STATUS NOT = "00" AND WS-CHK-STATUS NOT = "35"
               DISPLAY "REJECTED CHECK OPEN FS=" WS-CHK-STATUS
               MOVE 25 TO RETURN-CODE
               STOP RUN
           END-IF
           IF WS-CHK-STATUS = "00"
               PERFORM UNTIL WS-EOF = "Y"
                   READ CHECK-FILE
                       AT END MOVE "Y" TO WS-EOF
                       NOT AT END
                           UNSTRING CHK-LINE DELIMITED BY "|"
                               INTO WS-CHK-TX-ID
                           END-UNSTRING
                           IF WS-CHK-TX-ID = WS-TX-ID
                               MOVE "Y" TO WS-FOUND
                           END-IF
                   END-READ
               END-PERFORM
               CLOSE CHECK-FILE
               IF WS-CHK-STATUS NOT = "00"
                   DISPLAY "REJECTED CHECK CLOSE FS=" WS-CHK-STATUS
                   MOVE 25 TO RETURN-CODE
                   STOP RUN
               END-IF
           END-IF
           IF WS-FOUND = "Y"
               DISPLAY "DUPLICATE TX=" WS-TX-ID " NOT-POSTED"
               MOVE 21 TO RETURN-CODE
               STOP RUN
           END-IF
      * --- Seed the batch (same accounts as the supplied demo). ---
           MOVE WS-TX-ID TO JR-TX-ID
           MOVE 20261222 TO JR-POST-DATE
           MOVE "N" TO JR-PERIOD-LOCKED
           MOVE 2 TO JR-ENTRY-COUNT
           MOVE "1010-CASH" TO JE-ACCOUNT-ID(1)
           MOVE "D" TO JE-SIDE(1)
           MOVE FUNCTION NUMVAL(WS-DR-TXT) TO JE-AMOUNT(1)
           MOVE "4010-REVENUE" TO JE-ACCOUNT-ID(2)
           MOVE "C" TO JE-SIDE(2)
           MOVE FUNCTION NUMVAL(WS-CR-TXT) TO JE-AMOUNT(2)
      * --- Validate (same rules as the supplied demo). ---
           MOVE 0 TO LC-DEBIT-SUM
           MOVE 0 TO LC-CREDIT-SUM
           MOVE 0 TO LC-STATUS-CODE
           IF JR-PERIOD-LOCKED = "Y"
               SET STATUS-PERIOD-ERR TO TRUE
           END-IF
           IF JR-ENTRY-COUNT < 2 OR JR-ENTRY-COUNT > 16
               SET STATUS-COUNT-ERR TO TRUE
           END-IF
           PERFORM VARYING LC-IDX FROM 1 BY 1
               UNTIL LC-IDX > JR-ENTRY-COUNT OR NOT STATUS-OK
               IF JE-AMOUNT(LC-IDX) <= 0
                   SET STATUS-ZERO-AMT TO TRUE
               ELSE
                   EVALUATE JE-SIDE(LC-IDX)
                       WHEN "D"
                           ADD JE-AMOUNT(LC-IDX) TO LC-DEBIT-SUM
                       WHEN "C"
                           ADD JE-AMOUNT(LC-IDX) TO LC-CREDIT-SUM
                       WHEN OTHER
                           SET STATUS-SIDE-ERR TO TRUE
                   END-EVALUATE
               END-IF
           END-PERFORM
           IF NOT STATUS-OK
               MOVE LC-STATUS-CODE TO RETURN-CODE
               DISPLAY "REJECTED TX=" JR-TX-ID
                       " CODE=" LC-STATUS-CODE
               STOP RUN
           END-IF
           COMPUTE LC-IMBALANCE = LC-DEBIT-SUM - LC-CREDIT-SUM
           IF LC-IMBALANCE NOT = 0
               SET STATUS-IMBALANCED TO TRUE
               MOVE LC-STATUS-CODE TO RETURN-CODE
               DISPLAY "REJECTED TX=" JR-TX-ID
                       " CODE=" LC-STATUS-CODE
               STOP RUN
           END-IF
      * --- Post (exact format of the supplied demo). ---
           OPEN EXTEND JOURNAL-FILE
           IF WS-JRN-STATUS = "35"
               OPEN OUTPUT JOURNAL-FILE
           END-IF
           IF WS-JRN-STATUS NOT = "00"
               DISPLAY "REJECTED JOURNAL OPEN FS=" WS-JRN-STATUS
               MOVE 25 TO RETURN-CODE
               STOP RUN
           END-IF
           STRING JR-TX-ID DELIMITED BY SPACE
                  "|" DELIMITED BY SIZE
                  JR-POST-DATE DELIMITED BY SIZE
                  "|" DELIMITED BY SIZE
                  LC-DEBIT-SUM DELIMITED BY SIZE
                  "|" DELIMITED BY SIZE
                  LC-CREDIT-SUM DELIMITED BY SIZE
                  INTO JRN-LINE
           END-STRING
           WRITE JRN-LINE
           IF WS-JRN-STATUS NOT = "00"
               DISPLAY "REJECTED JOURNAL WRITE FS=" WS-JRN-STATUS
               MOVE 25 TO RETURN-CODE
               STOP RUN
           END-IF
           CLOSE JOURNAL-FILE
           IF WS-JRN-STATUS NOT = "00"
               DISPLAY "REJECTED JOURNAL CLOSE FS=" WS-JRN-STATUS
               MOVE 25 TO RETURN-CODE
               STOP RUN
           END-IF
           DISPLAY "POSTED TX=" JR-TX-ID
                   " DR=" LC-DEBIT-SUM
                   " CR=" LC-CREDIT-SUM
           MOVE 0 TO RETURN-CODE
           STOP RUN.

      * Count digits after the decimal point in an amount string.
      * More than 2 is excess precision (unauthorized truncation).
      * No "." means 0 decimal digits (an integer amount is fine).
      * Split the amount on "." and count the fractional digits.
      * No "." means 0 fractional digits (an integer is fine).
      * More than 2 fractional digits is excess precision.
       CHECK-PRECISION-DR.
           MOVE SPACES TO WS-INT-PART WS-FRAC-PART
           UNSTRING WS-DR-TXT DELIMITED BY "."
               INTO WS-INT-PART WS-FRAC-PART
           END-UNSTRING
           IF FUNCTION LENGTH(FUNCTION TRIM(WS-FRAC-PART))
               > 2
               DISPLAY "REJECTED EXCESS PRECISION DR=" WS-DR-TXT
               MOVE 22 TO RETURN-CODE
               STOP RUN
           END-IF.

       CHECK-PRECISION-CR.
           MOVE SPACES TO WS-INT-PART WS-FRAC-PART
           UNSTRING WS-CR-TXT DELIMITED BY "."
               INTO WS-INT-PART WS-FRAC-PART
           END-UNSTRING
           IF FUNCTION LENGTH(FUNCTION TRIM(WS-FRAC-PART))
               > 2
               DISPLAY "REJECTED EXCESS PRECISION CR=" WS-CR-TXT
               MOVE 22 TO RETURN-CODE
               STOP RUN
           END-IF.
