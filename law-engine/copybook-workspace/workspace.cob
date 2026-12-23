      *> SPDX-License-Identifier: AGPL-3.0-only
      *> Persistent COBOL record workspace. Canonical COPYBOOK
      *> layouts imported unchanged; state in line-sequential file
      *> named by WS_FILE. Records are not authorization/proof.
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CARTO-WORKSPACE.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT WS-FILE ASSIGN TO WS-PATH
               ORGANIZATION IS LINE SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD WS-FILE.
       01 WS-REC.
           05 WS-TYPE          PIC X(8).
           05 WS-PAYLOAD       PIC X(220).
       WORKING-STORAGE SECTION.
       01 WS-PATH              PIC X(256).
       01 CMD-LINE             PIC X(256).
       01 CMD                  PIC X(16).
       01 ARG1                 PIC X(64).
       01 ARG2                 PIC X(64).
       01 EOF-FLAG             PIC 9 VALUE 0.
       01 CURSOR-N             PIC 9(4) COMP-3 VALUE 0.
       01 N-CRED               PIC 9(4) COMP-3 VALUE 0.
       01 IDX                  PIC 9(4) COMP-3.
       01 DUP-FLAG             PIC 9 VALUE 0.
       01 MINOR-IN             PIC X(64).
       01 MINOR-LEN            PIC 9(4) COMP-3.
       01 TOTAL-CREDIT         PIC S9(18) COMP-3 VALUE 0.
       01 SETTLED-TOTAL        PIC S9(18) COMP-3 VALUE 0.
       01 OUTSTANDING-TOTAL    PIC S9(18) COMP-3 VALUE 0.
      *> All nine canonical copybooks, embedded under OCCURS.
       01 ACCT-TABLE.
           05 ACCT-ENTRY OCCURS 16.
           COPY "ACCOUNT".
       01 AUTH-TABLE.
           05 AUTH-ENTRY OCCURS 16.
           COPY "AUTHORIZATION".
       01 CLAIM-TABLE.
           05 CLAIM-ENTRY OCCURS 16.
           COPY "CLAIM".
       01 FIND-TABLE.
           05 FIND-ENTRY OCCURS 16.
           COPY "EXAMINATION-FINDING".
       01 CRED-TABLE.
           05 CRED-ENTRY OCCURS 64.
           COPY "EXECUTION-CREDIT".
       01 NOTICE-TABLE.
           05 NOTICE-ENTRY OCCURS 16.
           COPY "NOTICE".
       01 POST-TABLE.
           05 POST-ENTRY OCCURS 64.
           COPY "POSTING".
       01 RCPT-TABLE.
           05 RCPT-ENTRY OCCURS 64.
           COPY "RECEIPT-RECORD".
       01 TXN-TABLE.
           05 TXN-ENTRY OCCURS 64.
           COPY "TRANSACTION".
       PROCEDURE DIVISION.
       MAIN.
           ACCEPT WS-PATH FROM ENVIRONMENT "WS_FILE"
           IF WS-PATH = SPACES
               DISPLAY "REJECT WS_FILE_unset"
               STOP RUN RETURNING 1
           END-IF
           ACCEPT CMD-LINE FROM COMMAND-LINE
           UNSTRING CMD-LINE DELIMITED BY SPACE
               INTO CMD ARG1 ARG2
           EVALUATE FUNCTION TRIM(CMD)
               WHEN "INIT"   PERFORM DO-INIT
               WHEN "STEP"   PERFORM DO-STEP
               WHEN "CREDIT" PERFORM DO-CREDIT
               WHEN "STATUS" PERFORM DO-STATUS
               WHEN OTHER
                   DISPLAY "REJECT unknown_command=" FUNCTION TRIM(CMD)
                   STOP RUN RETURNING 1
           END-EVALUATE
           STOP RUN RETURNING 0.
       LOAD-STATE.
           MOVE 0 TO EOF-FLAG CURSOR-N N-CRED TOTAL-CREDIT
               SETTLED-TOTAL OUTSTANDING-TOTAL
           OPEN INPUT WS-FILE
           PERFORM UNTIL EOF-FLAG = 1
               READ WS-FILE
                   AT END MOVE 1 TO EOF-FLAG
                   NOT AT END PERFORM PARSE-REC
               END-READ
           END-PERFORM
           CLOSE WS-FILE.
       PARSE-REC.
           EVALUATE FUNCTION TRIM(WS-TYPE)
               WHEN "CURSOR"
                   COMPUTE CURSOR-N = FUNCTION NUMVAL(WS-PAYLOAD)
               WHEN "CREDIT"
                   ADD 1 TO N-CRED
                   UNSTRING WS-PAYLOAD DELIMITED BY "|"
                       INTO CRED-ID(N-CRED) CRED-TXN-ID(N-CRED)
                            CRED-ACCOUNT(N-CRED) CRED-UNIT(N-CRED)
                            MINOR-IN CRED-STATUS(N-CRED)
                   COMPUTE CRED-MINOR(N-CRED) =
                       FUNCTION NUMVAL(MINOR-IN)
                   ADD CRED-MINOR(N-CRED) TO TOTAL-CREDIT
                   IF FUNCTION TRIM(CRED-STATUS(N-CRED))
                       = "SETTLED"
                       ADD CRED-MINOR(N-CRED) TO SETTLED-TOTAL
                   ELSE
                       ADD CRED-MINOR(N-CRED)
                           TO OUTSTANDING-TOTAL
                   END-IF
           END-EVALUATE.
       DO-INIT.
      *> Seed only from persisted historical facts (946/133).
           OPEN OUTPUT WS-FILE
           MOVE "CURSOR" TO WS-TYPE
           MOVE "0" TO WS-PAYLOAD
           WRITE WS-REC
           PERFORM WRITE-CRED-SEED
           CLOSE WS-FILE
           DISPLAY "INIT cursor=0 credits=3 total=946 residual=133".
       WRITE-CRED-SEED.
           MOVE "CREDIT" TO WS-TYPE
           MOVE "VO889|HIST|PROOF|VO|889|SETTLED" TO WS-PAYLOAD
           WRITE WS-REC
           MOVE "LEAN41|HIST|PROOF|LEAN|41|SETTLED" TO WS-PAYLOAD
           WRITE WS-REC
           MOVE "REPAIRED16|HIST|PROOF|LEAN|16|SETTLED"
               TO WS-PAYLOAD
           WRITE WS-REC
           MOVE "RESIDUAL133|HIST|PROOF|OPEN|133|OUTSTANDING"
               TO WS-PAYLOAD
           WRITE WS-REC.
       DO-STEP.
           PERFORM LOAD-STATE
           IF CURSOR-N >= 5
               DISPLAY "REJECT cursor_exhausted=" CURSOR-N
               STOP RUN RETURNING 1
           END-IF
           ADD 1 TO CURSOR-N
           OPEN EXTEND WS-FILE
           MOVE "CURSOR" TO WS-TYPE
           MOVE CURSOR-N TO WS-PAYLOAD
           WRITE WS-REC
           CLOSE WS-FILE
           DISPLAY "STEP cursor=" CURSOR-N.
       DO-CREDIT.
           PERFORM LOAD-STATE
           MOVE ARG2 TO MINOR-IN
           COMPUTE MINOR-LEN =
               FUNCTION LENGTH(FUNCTION TRIM(MINOR-IN))
           IF MINOR-LEN > 18
               DISPLAY "REJECT overflow minor_digits=" MINOR-LEN
               STOP RUN RETURNING 1
           END-IF
           MOVE 0 TO DUP-FLAG
           PERFORM VARYING IDX FROM 1 BY 1 UNTIL IDX > N-CRED
               IF FUNCTION TRIM(CRED-ID(IDX)) =
                  FUNCTION TRIM(ARG1)
                   MOVE 1 TO DUP-FLAG
               END-IF
           END-PERFORM
           IF DUP-FLAG = 1
               DISPLAY "REJECT duplicate_credit=" FUNCTION TRIM(ARG1)
               STOP RUN RETURNING 1
           END-IF
           OPEN EXTEND WS-FILE
           MOVE "CREDIT" TO WS-TYPE
           STRING FUNCTION TRIM(ARG1) "|NEW|PROOF|VO|"
               FUNCTION TRIM(ARG2) "|SETTLED"
               DELIMITED BY SIZE INTO WS-PAYLOAD
           WRITE WS-REC
           CLOSE WS-FILE
           DISPLAY "CREDIT id=" FUNCTION TRIM(ARG1)
               " minor=" FUNCTION TRIM(ARG2).
       DO-STATUS.
           PERFORM LOAD-STATE
           DISPLAY "STATUS cursor=" CURSOR-N
               " credit_records=" N-CRED
               " settled_total=" SETTLED-TOTAL
               " outstanding_total=" OUTSTANDING-TOTAL
               " total_incl_residual=" TOTAL-CREDIT.
