       IDENTIFICATION DIVISION.
       PROGRAM-ID. POST-ENTRY.

       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT JOURNAL-FILE
               ASSIGN TO "journal.dat"
               ORGANIZATION IS LINE SEQUENTIAL
               FILE STATUS IS WS-JRN-STATUS.

       DATA DIVISION.
       FILE SECTION.
       FD  JOURNAL-FILE.
       01  JRN-LINE                  PIC X(256).

       WORKING-STORAGE SECTION.
       01  WS-JRN-STATUS             PIC X(02).
       01  WS-TX-SEQ                 PIC 9(08) VALUE 0.

       COPY "ledger.cpy".

       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM SEED-DEMO-BATCH
           PERFORM VALIDATE-AND-POST

           IF STATUS-OK
               MOVE 0 TO RETURN-CODE
               DISPLAY "POSTED TX=" JR-TX-ID
                       " DR=" LC-DEBIT-SUM
                       " CR=" LC-CREDIT-SUM
           ELSE
               MOVE LC-STATUS-CODE TO RETURN-CODE
               DISPLAY "REJECTED TX=" JR-TX-ID
                       " CODE=" LC-STATUS-CODE
                       " DR=" LC-DEBIT-SUM
                       " CR=" LC-CREDIT-SUM
           END-IF

           STOP RUN.

       SEED-DEMO-BATCH.
           MOVE "TX-20261222-0001" TO JR-TX-ID
           MOVE 20261222           TO JR-POST-DATE
           MOVE "N"                TO JR-PERIOD-LOCKED
           MOVE 2                  TO JR-ENTRY-COUNT

           MOVE "1010-CASH"      TO JE-ACCOUNT-ID(1)
           MOVE "D"                TO JE-SIDE(1)
           MOVE 1250.75            TO JE-AMOUNT(1)

           MOVE "4010-REVENUE"   TO JE-ACCOUNT-ID(2)
           MOVE "C"                TO JE-SIDE(2)
           MOVE 1250.75            TO JE-AMOUNT(2).

       VALIDATE-AND-POST.
           MOVE 0 TO LC-DEBIT-SUM
           MOVE 0 TO LC-CREDIT-SUM
           MOVE 0 TO LC-STATUS-CODE

           IF JR-PERIOD-LOCKED = "Y"
               SET STATUS-PERIOD-ERR TO TRUE
               EXIT PARAGRAPH
           END-IF

           IF JR-ENTRY-COUNT < 2 OR JR-ENTRY-COUNT > 16
               SET STATUS-COUNT-ERR TO TRUE
               EXIT PARAGRAPH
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
               EXIT PARAGRAPH
           END-IF

           COMPUTE LC-IMBALANCE = LC-DEBIT-SUM - LC-CREDIT-SUM
           IF LC-IMBALANCE NOT = 0
               SET STATUS-IMBALANCED TO TRUE
               EXIT PARAGRAPH
           END-IF

           ADD 1 TO WS-TX-SEQ
           OPEN EXTEND JOURNAL-FILE
           IF WS-JRN-STATUS = "35"
               OPEN OUTPUT JOURNAL-FILE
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
           CLOSE JOURNAL-FILE.
