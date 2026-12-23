      *> SPDX-License-Identifier: AGPL-3.0-only
       IDENTIFICATION DIVISION.
       PROGRAM-ID. JOURNAL-COMMIT.
      *> Reads validated postings (acct debit credit, integer cents)
      *> from stdin file POSTINGS, commits to JOURNAL only if balanced.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT POSTINGS ASSIGN TO "postings.txt"
               ORGANIZATION IS LINE SEQUENTIAL.
           SELECT OPTIONAL JOURNAL ASSIGN TO "journal.txt"
               ORGANIZATION IS LINE SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD POSTINGS.
       01 POST-REC.
           05 P-ACCT        PIC X(32).
           05 P-DEBIT       PIC 9(15).
           05 P-CREDIT      PIC 9(15).
       FD JOURNAL.
       01 JOUR-REC          PIC X(80).
       WORKING-STORAGE SECTION.
       01 WS-EOF            PIC X VALUE 'N'.
       01 WS-TOT-D          PIC 9(18) VALUE 0.
       01 WS-TOT-C          PIC 9(18) VALUE 0.
       01 WS-COUNT          PIC 9(9) VALUE 0.
       PROCEDURE DIVISION.
       MAIN.
           OPEN INPUT POSTINGS
           PERFORM UNTIL WS-EOF = 'Y'
               READ POSTINGS
                   AT END MOVE 'Y' TO WS-EOF
                   NOT AT END
                       ADD P-DEBIT TO WS-TOT-D
                       ADD P-CREDIT TO WS-TOT-C
                       ADD 1 TO WS-COUNT
               END-READ
           END-PERFORM
           CLOSE POSTINGS
           IF WS-COUNT = 0 OR WS-TOT-D NOT = WS-TOT-C
               OR WS-TOT-D = 0
               DISPLAY "JOURNAL_REJECT unbalanced-or-empty"
               STOP RUN RETURNING 1
           END-IF
           OPEN EXTEND JOURNAL
           MOVE SPACES TO JOUR-REC
           STRING "COMMIT postings=" WS-COUNT
                  " debit=" WS-TOT-D " credit=" WS-TOT-C
                  DELIMITED BY SIZE INTO JOUR-REC
           WRITE JOUR-REC
           CLOSE JOURNAL
           DISPLAY "JOURNAL_COMMIT postings=" WS-COUNT
           STOP RUN RETURNING 0.
