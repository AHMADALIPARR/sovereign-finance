       >>SOURCE FORMAT FREE
*> =================================================================
*> CARTO DSPY LEDGER -- native COBOL double-entry ledger.
*>
*> Eight programs in this source file (nested COMMON programs
*> sharing GLOBAL tables owned by CARTO-DSPY-LEDGER):
*>   CARTO-DSPY-LEDGER      command dispatch, import, reversal
*>   CARTO-JOURNAL          persistent journal load/append/recovery
*>   CARTO-ACCOUNTS         chart, balances, expenditure, portfolio
*>   CARTO-CLAIMS           claim validation, docket claim rows
*>   CARTO-NOTICES          notice validation, docket notice rows
*>   CARTO-RECONCILIATION   balance check, trial balance, closing
*>   CARTO-STATEMENTS       statements + FIXED/TSV/CSV/XML/HTML emit
*>   CARTO-RECEIPT-REGISTER receipts, execution credits, findings
*>
*> Usage:
*>   carto-dspy-ledger <journal-file> import  <records.tsv>
*>   carto-dspy-ledger <journal-file> post    <records.tsv>
*>   carto-dspy-ledger <journal-file> reverse <txn> <new-txn> <auth>
*>   carto-dspy-ledger <journal-file> report  <view> [format]
*>   carto-dspy-ledger <journal-file> statement <account> [format]
*>   carto-dspy-ledger <journal-file> balance <account>
*>   carto-dspy-ledger <journal-file> trial   [format]
*>   carto-dspy-ledger <journal-file> recover
*> Views: chart journal ledger trial proof-portfolio expenditure
*>        artifact tensor licensing docket examination closing
*> Formats: FIXED TSV CSV XML HTML (default FIXED)
*>
*> Input records are tab-separated, one per line, imported from
*> the file named on the command line. No aggregate balance is
*> hardcoded anywhere: every reported number is computed from
*> records actually loaded from the journal file.
*>   AUTH    id authorizer scope status
*>   ACCT    id name unit type
*>   POST    txn date account D|C minor num den unit auth memo
*>   CLAIM   id account unit minor status description
*>   NOTICE  id claim recipient status date
*>   CREDIT  id txn account unit minor status
*>   FINDING id severity status description
*>   RECEIPT id txn reference status date
*>
*> Journal: line-sequential file, same tab-separated records with
*> a trailing END sentinel field. A truncated final record (no
*> sentinel / bad fields) is rejected and ignored on load, and a
*> transaction left unbalanced by an interrupted append is
*> excluded from balances as INCOMPLETE-REJECTED. Import is
*> all-or-nothing: the journal is appended only after every
*> imported record validates.
*>
*> Money/amounts: exact integer minor units (S9(18) COMP-3).
*> Numerator/denominator are preserved verbatim. Arbitrary
*> rational arithmetic is NOT faked here: postings with a
*> denominator other than 1 are written to
*> <journal-file>.rational-req.tsv for the SF Haskell bridge.
*> All accumulation uses ON SIZE ERROR and rejects on overflow.
*> Exit codes: 0 ok, 2 record rejected, 3 usage / I-O error.
*> =================================================================
IDENTIFICATION DIVISION.
PROGRAM-ID. CARTO-DSPY-LEDGER.

ENVIRONMENT DIVISION.
INPUT-OUTPUT SECTION.
FILE-CONTROL.
    SELECT OPTIONAL IMPORT-FILE ASSIGN TO WS-IMPORT-PATH
        ORGANIZATION IS LINE SEQUENTIAL
        FILE STATUS IS WS-IMPORT-STATUS.
    SELECT OPTIONAL BRIDGE-FILE ASSIGN TO WS-BRIDGE-PATH
        ORGANIZATION IS LINE SEQUENTIAL
        FILE STATUS IS WS-BRIDGE-STATUS.

DATA DIVISION.
FILE SECTION.
FD IMPORT-FILE.
01 IMPORT-REC                   PIC X(1024).
FD BRIDGE-FILE.
01 BRIDGE-REC                   PIC X(512).

WORKING-STORAGE SECTION.
*> ---- command / dispatch state (GLOBAL: shared with nested) ----
01 WS-JOURNAL-PATH              PIC X(256) GLOBAL.
01 WS-IMPORT-PATH               PIC X(256) GLOBAL.
01 WS-COMMAND                   PIC X(32)  GLOBAL.
01 WS-ARG1                      PIC X(256) GLOBAL.
01 WS-ARG2                      PIC X(256) GLOBAL.
01 WS-ARG3                      PIC X(256) GLOBAL.
01 WS-ARG4                      PIC X(256) GLOBAL.
01 WS-VIEW                      PIC X(32)  GLOBAL.
01 WS-FORMAT                    PIC X(16)  GLOBAL VALUE "FIXED".
01 WS-MODE                      PIC X(24)  GLOBAL.
01 WS-ERROR-CODE                PIC X(32)  GLOBAL VALUE SPACES.
01 WS-ERROR-DETAIL              PIC X(128) GLOBAL VALUE SPACES.
01 WS-EXIT-CODE                 PIC 9(4) COMP GLOBAL VALUE 0.
01 WS-JOURNAL-EXISTS            PIC X GLOBAL VALUE "N".
01 WS-PARTIAL-COUNT             PIC 9(9) COMP GLOBAL VALUE 0.
01 WS-INCOMPLETE-COUNT          PIC 9(9) COMP GLOBAL VALUE 0.
*> ---- journal line parse interface for CARTO-JOURNAL ----
01 WS-LINE                      PIC X(1024) GLOBAL.
01 WS-PARSE-SOURCE              PIC X(8) GLOBAL.
*> ---- integer parse / format interface ----
01 WS-PARSE-STR                 PIC X(128) GLOBAL.
01 WS-PARSE-VAL                 PIC S9(18) COMP-3 GLOBAL VALUE 0.
01 WS-PARSE-OK                  PIC X GLOBAL VALUE "N".
01 WS-FMT-VAL                   PIC S9(18) COMP-3 GLOBAL VALUE 0.
01 WS-FMT-STR                   PIC X(32) GLOBAL.
*> ---- counts as loaded from journal (append starts after) ----
01 SV-AUTH-COUNT                PIC 9(9) COMP GLOBAL VALUE 0.
01 SV-ACCT-COUNT                PIC 9(9) COMP GLOBAL VALUE 0.
01 SV-POST-COUNT                PIC 9(9) COMP GLOBAL VALUE 0.
01 SV-CLAIM-COUNT               PIC 9(9) COMP GLOBAL VALUE 0.
01 SV-NOTICE-COUNT              PIC 9(9) COMP GLOBAL VALUE 0.
01 SV-CRED-COUNT                PIC 9(9) COMP GLOBAL VALUE 0.
01 SV-FIND-COUNT                PIC 9(9) COMP GLOBAL VALUE 0.
01 SV-RCPT-COUNT                PIC 9(9) COMP GLOBAL VALUE 0.
*> ---- record tables ----
01 AUTH-TABLE GLOBAL.
   05 AUTH-COUNT                PIC 9(9) COMP VALUE 0.
   05 AUTH-ENTRY OCCURS 256.
      COPY "AUTHORIZATION".
01 ACCT-TABLE GLOBAL.
   05 ACCT-COUNT                PIC 9(9) COMP VALUE 0.
   05 ACCT-ENTRY OCCURS 256.
      COPY "ACCOUNT".
01 POST-TABLE GLOBAL.
   05 POST-COUNT                PIC 9(9) COMP VALUE 0.
   05 POST-ENTRY OCCURS 4096.
      COPY "POSTING".
01 CLAIM-TABLE GLOBAL.
   05 CLAIM-COUNT               PIC 9(9) COMP VALUE 0.
   05 CLAIM-ENTRY OCCURS 512.
      COPY "CLAIM".
01 NOTICE-TABLE GLOBAL.
   05 NOTICE-COUNT              PIC 9(9) COMP VALUE 0.
   05 NOTICE-ENTRY OCCURS 512.
      COPY "NOTICE".
01 CRED-TABLE GLOBAL.
   05 CRED-COUNT                PIC 9(9) COMP VALUE 0.
   05 CRED-ENTRY OCCURS 512.
      COPY "EXECUTION-CREDIT".
01 FIND-TABLE GLOBAL.
   05 FIND-COUNT                PIC 9(9) COMP VALUE 0.
   05 FIND-ENTRY OCCURS 512.
      COPY "EXAMINATION-FINDING".
01 RCPT-TABLE GLOBAL.
   05 RCPT-COUNT                PIC 9(9) COMP VALUE 0.
   05 RCPT-ENTRY OCCURS 512.
      COPY "RECEIPT-RECORD".
*> ---- derived transaction table ----
01 TXN-TABLE GLOBAL.
   05 TXN-COUNT                 PIC 9(9) COMP VALUE 0.
   05 TXN-ENTRY OCCURS 2048.
      COPY "TRANSACTION".
      10 TXN-D-TOT              PIC S9(18) COMP-3.
      10 TXN-C-TOT              PIC S9(18) COMP-3.
      10 TXN-UNIT-X             PIC X(16).
      10 TXN-POST-N             PIC 9(9) COMP.
*> ---- derived per-unit trial table ----
01 UNIT-TABLE GLOBAL.
   05 UNIT-COUNT                PIC 9(9) COMP VALUE 0.
   05 UNIT-ENTRY OCCURS 64.
      10 UNIT-NAME              PIC X(16).
      10 UNIT-D-TOT             PIC S9(18) COMP-3.
      10 UNIT-C-TOT             PIC S9(18) COMP-3.
*> ---- derived per-account balances (parallel to ACCT-ENTRY) ----
01 ACCT-BAL-TABLE GLOBAL.
   05 ACCT-BAL-ENTRY OCCURS 256.
      10 AB-D-TOT               PIC S9(18) COMP-3.
      10 AB-C-TOT               PIC S9(18) COMP-3.
      10 AB-BALANCE             PIC S9(18) COMP-3.
*> ---- report row table filled by view builders, emitted by
*>      CARTO-STATEMENTS in the requested format ----
01 RPT-TABLE GLOBAL.
   05 RPT-COL-COUNT             PIC 9(9) COMP VALUE 0.
   05 RPT-HEADER OCCURS 8       PIC X(32).
   05 RPT-ROW-COUNT             PIC 9(9) COMP VALUE 0.
   05 RPT-ROW OCCURS 4096.
      10 RPT-CELL OCCURS 8      PIC X(96).
*> ---- main-program locals ----
01 WS-CMDLINE                   PIC X(1024).
01 WS-IMPORT-STATUS             PIC XX.
01 WS-BRIDGE-STATUS             PIC XX.
01 WS-BRIDGE-PATH               PIC X(300).
01 WS-EOF-FLAG                  PIC X VALUE "N".
01 WS-I                         PIC 9(9) COMP.
01 WS-J                         PIC 9(9) COMP.
01 WS-K                         PIC 9(9) COMP.
01 WS-FOUND                     PIC X.
01 WS-AUTH-OK                   PIC X.
01 WS-RATIONAL-COUNT            PIC 9(9) COMP VALUE 0.
01 WS-OUT-LINE                  PIC X(512).
01 WS-NUM-STR                   PIC X(32).
01 WS-DEN-STR                   PIC X(32).
01 WS-RUN-BAL                   PIC S9(18) COMP-3.
01 SORT-IDX-TABLE.
   05 SORT-IDX OCCURS 4096      PIC 9(9) COMP.
01 WS-SORT-N                    PIC 9(9) COMP.
01 WS-SORT-TMP                  PIC 9(9) COMP.
01 WS-SWAP-FLAG                 PIC X.

PROCEDURE DIVISION.
MAIN-PARA.
    ACCEPT WS-CMDLINE FROM COMMAND-LINE
    UNSTRING WS-CMDLINE DELIMITED BY ALL SPACE
        INTO WS-JOURNAL-PATH WS-COMMAND WS-ARG1 WS-ARG2
             WS-ARG3 WS-ARG4
    END-UNSTRING
    INSPECT WS-COMMAND CONVERTING
        "abcdefghijklmnopqrstuvwxyz"
        TO "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
    IF WS-JOURNAL-PATH = SPACES OR WS-COMMAND = SPACES
        PERFORM SHOW-USAGE
        MOVE 3 TO WS-EXIT-CODE
        PERFORM FINISH
    END-IF
    MOVE "LOAD" TO WS-MODE
    CALL "CARTO-JOURNAL"
    IF WS-ERROR-CODE NOT = SPACES
        PERFORM SHOW-ERROR
        MOVE 3 TO WS-EXIT-CODE
        PERFORM FINISH
    END-IF
    IF WS-PARTIAL-COUNT > 0 AND WS-COMMAND NOT = "RECOVER"
        MOVE WS-PARTIAL-COUNT TO WS-FMT-VAL
        MOVE "FMT-INT" TO WS-MODE
        CALL "CARTO-STATEMENTS"
        DISPLAY "WARNING partial-records-rejected="
            FUNCTION TRIM(WS-FMT-STR) UPON SYSERR
    END-IF
    PERFORM SAVE-COUNTS
    EVALUATE WS-COMMAND
        WHEN "IMPORT"
            PERFORM DO-IMPORT
        WHEN "POST"
            PERFORM DO-IMPORT
        WHEN "REVERSE"
            PERFORM DO-REVERSE
        WHEN "REPORT"
            MOVE WS-ARG1 TO WS-VIEW
            IF WS-ARG2 NOT = SPACES
                MOVE WS-ARG2 TO WS-FORMAT
            END-IF
            PERFORM DO-REPORT
        WHEN "TRIAL"
            MOVE "TRIAL" TO WS-VIEW
            IF WS-ARG1 NOT = SPACES
                MOVE WS-ARG1 TO WS-FORMAT
            END-IF
            PERFORM DO-REPORT
        WHEN "STATEMENT"
            PERFORM DO-STATEMENT
        WHEN "BALANCE"
            PERFORM DO-BALANCE
        WHEN "RECOVER"
            PERFORM DO-RECOVER
        WHEN OTHER
            PERFORM SHOW-USAGE
            MOVE 3 TO WS-EXIT-CODE
    END-EVALUATE
    PERFORM FINISH
    STOP RUN.

FINISH.
    MOVE WS-EXIT-CODE TO RETURN-CODE
    STOP RUN.

SHOW-USAGE.
    DISPLAY "USAGE carto-dspy-ledger <journal> <command> [args]"
    DISPLAY "  import|post <records.tsv>"
    DISPLAY "  reverse <txn> <new-txn> <auth-id>"
    DISPLAY "  report <view> [FIXED|TSV|CSV|XML|HTML]"
    DISPLAY "  statement <account> [format]   balance <account>"
    DISPLAY "  trial [format]   recover"
    DISPLAY "VIEWS chart journal ledger trial proof-portfolio"
    DISPLAY "  expenditure artifact tensor licensing docket"
    DISPLAY "  examination closing".

SHOW-ERROR.
    DISPLAY "ERROR " FUNCTION TRIM(WS-ERROR-CODE) " "
        FUNCTION TRIM(WS-ERROR-DETAIL).

SHOW-REJECTED.
    DISPLAY "REJECTED " FUNCTION TRIM(WS-ERROR-CODE) " "
        FUNCTION TRIM(WS-ERROR-DETAIL)
    MOVE 2 TO WS-EXIT-CODE.

SAVE-COUNTS.
    MOVE AUTH-COUNT TO SV-AUTH-COUNT
    MOVE ACCT-COUNT TO SV-ACCT-COUNT
    MOVE POST-COUNT TO SV-POST-COUNT
    MOVE CLAIM-COUNT TO SV-CLAIM-COUNT
    MOVE NOTICE-COUNT TO SV-NOTICE-COUNT
    MOVE CRED-COUNT TO SV-CRED-COUNT
    MOVE FIND-COUNT TO SV-FIND-COUNT
    MOVE RCPT-COUNT TO SV-RCPT-COUNT.

REQUIRE-JOURNAL.
    IF WS-JOURNAL-EXISTS NOT = "Y"
        MOVE "JOURNAL-NOT-FOUND" TO WS-ERROR-CODE
        MOVE WS-JOURNAL-PATH TO WS-ERROR-DETAIL
        PERFORM SHOW-ERROR
        MOVE 3 TO WS-EXIT-CODE
        PERFORM FINISH
    END-IF.

*> ---------------- import / post ----------------
DO-IMPORT.
    IF WS-ARG1 = SPACES
        PERFORM SHOW-USAGE
        MOVE 3 TO WS-EXIT-CODE
        EXIT PARAGRAPH
    END-IF
    MOVE WS-ARG1 TO WS-IMPORT-PATH
    OPEN INPUT IMPORT-FILE
    IF WS-IMPORT-STATUS NOT = "00"
        MOVE "IMPORT-OPEN-FAILED" TO WS-ERROR-CODE
        MOVE WS-IMPORT-PATH TO WS-ERROR-DETAIL
        PERFORM SHOW-ERROR
        MOVE 3 TO WS-EXIT-CODE
        EXIT PARAGRAPH
    END-IF
    MOVE "N" TO WS-EOF-FLAG
    PERFORM UNTIL WS-EOF-FLAG = "Y"
        OR WS-ERROR-CODE NOT = SPACES
        READ IMPORT-FILE
            AT END MOVE "Y" TO WS-EOF-FLAG
            NOT AT END
                IF IMPORT-REC NOT = SPACES
                   AND IMPORT-REC(1:1) NOT = "#"
                    MOVE IMPORT-REC TO WS-LINE
                    MOVE "IMPORT" TO WS-PARSE-SOURCE
                    MOVE "PARSE-LINE" TO WS-MODE
                    CALL "CARTO-JOURNAL"
                END-IF
        END-READ
    END-PERFORM
    CLOSE IMPORT-FILE
    IF WS-ERROR-CODE = SPACES
        MOVE "VALIDATE-PENDING" TO WS-MODE
        CALL "CARTO-ACCOUNTS"
    END-IF
    IF WS-ERROR-CODE = SPACES
        MOVE "CHECK-PENDING" TO WS-MODE
        CALL "CARTO-RECONCILIATION"
    END-IF
    IF WS-ERROR-CODE = SPACES
        MOVE "VALIDATE-PENDING" TO WS-MODE
        CALL "CARTO-CLAIMS"
    END-IF
    IF WS-ERROR-CODE = SPACES
        MOVE "VALIDATE-PENDING" TO WS-MODE
        CALL "CARTO-NOTICES"
    END-IF
    IF WS-ERROR-CODE = SPACES
        MOVE "VALIDATE-PENDING" TO WS-MODE
        CALL "CARTO-RECEIPT-REGISTER"
    END-IF
    IF WS-ERROR-CODE NOT = SPACES
        PERFORM SHOW-REJECTED
        EXIT PARAGRAPH
    END-IF
    PERFORM WRITE-BRIDGE-REQUESTS
    IF WS-ERROR-CODE NOT = SPACES
        PERFORM SHOW-ERROR
        MOVE 3 TO WS-EXIT-CODE
        EXIT PARAGRAPH
    END-IF
    MOVE "APPEND" TO WS-MODE
    CALL "CARTO-JOURNAL"
    IF WS-ERROR-CODE NOT = SPACES
        PERFORM SHOW-ERROR
        MOVE 3 TO WS-EXIT-CODE
        EXIT PARAGRAPH
    END-IF
    DISPLAY "ACCEPTED"
    COMPUTE WS-FMT-VAL = AUTH-COUNT - SV-AUTH-COUNT END-COMPUTE
    PERFORM SHOW-COUNT-LINE-AUTH
    COMPUTE WS-FMT-VAL = ACCT-COUNT - SV-ACCT-COUNT END-COMPUTE
    PERFORM SHOW-COUNT-LINE-ACCT
    COMPUTE WS-FMT-VAL = POST-COUNT - SV-POST-COUNT END-COMPUTE
    PERFORM SHOW-COUNT-LINE-POST
    COMPUTE WS-FMT-VAL = CLAIM-COUNT - SV-CLAIM-COUNT END-COMPUTE
    PERFORM SHOW-COUNT-LINE-CLAIM
    COMPUTE WS-FMT-VAL = NOTICE-COUNT - SV-NOTICE-COUNT END-COMPUTE
    PERFORM SHOW-COUNT-LINE-NOTICE
    COMPUTE WS-FMT-VAL = CRED-COUNT - SV-CRED-COUNT END-COMPUTE
    PERFORM SHOW-COUNT-LINE-CRED
    COMPUTE WS-FMT-VAL = FIND-COUNT - SV-FIND-COUNT END-COMPUTE
    PERFORM SHOW-COUNT-LINE-FIND
    COMPUTE WS-FMT-VAL = RCPT-COUNT - SV-RCPT-COUNT END-COMPUTE
    PERFORM SHOW-COUNT-LINE-RCPT
    MOVE WS-RATIONAL-COUNT TO WS-FMT-VAL
    PERFORM SHOW-COUNT-LINE-RATIONAL.

SHOW-COUNT-LINE-AUTH.
    MOVE "FMT-INT" TO WS-MODE
    CALL "CARTO-STATEMENTS"
    DISPLAY "auth-added=" FUNCTION TRIM(WS-FMT-STR).
SHOW-COUNT-LINE-ACCT.
    MOVE "FMT-INT" TO WS-MODE
    CALL "CARTO-STATEMENTS"
    DISPLAY "acct-added=" FUNCTION TRIM(WS-FMT-STR).
SHOW-COUNT-LINE-POST.
    MOVE "FMT-INT" TO WS-MODE
    CALL "CARTO-STATEMENTS"
    DISPLAY "post-added=" FUNCTION TRIM(WS-FMT-STR).
SHOW-COUNT-LINE-CLAIM.
    MOVE "FMT-INT" TO WS-MODE
    CALL "CARTO-STATEMENTS"
    DISPLAY "claim-added=" FUNCTION TRIM(WS-FMT-STR).
SHOW-COUNT-LINE-NOTICE.
    MOVE "FMT-INT" TO WS-MODE
    CALL "CARTO-STATEMENTS"
    DISPLAY "notice-added=" FUNCTION TRIM(WS-FMT-STR).
SHOW-COUNT-LINE-CRED.
    MOVE "FMT-INT" TO WS-MODE
    CALL "CARTO-STATEMENTS"
    DISPLAY "credit-added=" FUNCTION TRIM(WS-FMT-STR).
SHOW-COUNT-LINE-FIND.
    MOVE "FMT-INT" TO WS-MODE
    CALL "CARTO-STATEMENTS"
    DISPLAY "finding-added=" FUNCTION TRIM(WS-FMT-STR).
SHOW-COUNT-LINE-RCPT.
    MOVE "FMT-INT" TO WS-MODE
    CALL "CARTO-STATEMENTS"
    DISPLAY "receipt-added=" FUNCTION TRIM(WS-FMT-STR).
SHOW-COUNT-LINE-RATIONAL.
    MOVE "FMT-INT" TO WS-MODE
    CALL "CARTO-STATEMENTS"
    DISPLAY "rational-delegated=" FUNCTION TRIM(WS-FMT-STR).

*> Postings whose denominator is not 1 keep their exact
*> numerator/denominator in the journal and are also written
*> to the SF Haskell bridge request file. This program does
*> not reduce, sum, or otherwise approximate those rationals.
WRITE-BRIDGE-REQUESTS.
    MOVE 0 TO WS-RATIONAL-COUNT
    PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > POST-COUNT
        IF WS-I > SV-POST-COUNT AND POST-DEN(WS-I) NOT = 1
            ADD 1 TO WS-RATIONAL-COUNT
        END-IF
    END-PERFORM
    IF WS-RATIONAL-COUNT = 0
        EXIT PARAGRAPH
    END-IF
    PERFORM VARYING WS-K FROM 256 BY -1 UNTIL WS-K = 0
        OR WS-JOURNAL-PATH(WS-K:1) NOT = SPACE
        CONTINUE
    END-PERFORM
    MOVE SPACES TO WS-BRIDGE-PATH
    STRING WS-JOURNAL-PATH(1:WS-K) ".rational-req.tsv"
        INTO WS-BRIDGE-PATH
    END-STRING
    OPEN EXTEND BRIDGE-FILE
    IF WS-BRIDGE-STATUS NOT = "00"
       AND WS-BRIDGE-STATUS NOT = "05"
        MOVE "BRIDGE-OPEN-FAILED" TO WS-ERROR-CODE
        MOVE WS-BRIDGE-PATH TO WS-ERROR-DETAIL
        EXIT PARAGRAPH
    END-IF
    PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > POST-COUNT
        IF WS-I > SV-POST-COUNT AND POST-DEN(WS-I) NOT = 1
            MOVE POST-NUM(WS-I) TO WS-FMT-VAL
            MOVE "FMT-INT" TO WS-MODE
            CALL "CARTO-STATEMENTS"
            MOVE WS-FMT-STR TO WS-NUM-STR
            MOVE POST-DEN(WS-I) TO WS-FMT-VAL
            MOVE "FMT-INT" TO WS-MODE
            CALL "CARTO-STATEMENTS"
            MOVE WS-FMT-STR TO WS-DEN-STR
            MOVE SPACES TO BRIDGE-REC
            STRING FUNCTION TRIM(POST-TXN-ID(WS-I)) X"09"
                FUNCTION TRIM(POST-ACCOUNT(WS-I)) X"09"
                FUNCTION TRIM(WS-NUM-STR) X"09"
                FUNCTION TRIM(WS-DEN-STR) X"09"
                FUNCTION TRIM(POST-UNIT(WS-I)) X"09"
                "DELEGATED-SF-HASKELL-BRIDGE" X"09" "END"
                INTO BRIDGE-REC
            END-STRING
            WRITE BRIDGE-REC
        END-IF
    END-PERFORM
    CLOSE BRIDGE-FILE.

*> ---------------- reversal ----------------
DO-REVERSE.
    PERFORM REQUIRE-JOURNAL
    IF WS-ARG1 = SPACES OR WS-ARG2 = SPACES OR WS-ARG3 = SPACES
        PERFORM SHOW-USAGE
        MOVE 3 TO WS-EXIT-CODE
        EXIT PARAGRAPH
    END-IF
    MOVE "N" TO WS-AUTH-OK
    PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > AUTH-COUNT
        IF AUTH-ID(WS-I) = WS-ARG3(1:32)
           AND AUTH-STATUS(WS-I) = "AUTHORIZED"
            MOVE "Y" TO WS-AUTH-OK
        END-IF
    END-PERFORM
    IF WS-AUTH-OK NOT = "Y"
        MOVE "UNAUTHORIZED" TO WS-ERROR-CODE
        MOVE WS-ARG3 TO WS-ERROR-DETAIL
        PERFORM SHOW-REJECTED
        EXIT PARAGRAPH
    END-IF
    MOVE "N" TO WS-FOUND
    PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > POST-COUNT
        IF POST-TXN-ID(WS-I) = WS-ARG2(1:32)
            MOVE "Y" TO WS-FOUND
        END-IF
    END-PERFORM
    IF WS-FOUND = "Y"
        MOVE "DUPLICATE-TXN" TO WS-ERROR-CODE
        MOVE WS-ARG2 TO WS-ERROR-DETAIL
        PERFORM SHOW-REJECTED
        EXIT PARAGRAPH
    END-IF
    MOVE SPACES TO WS-OUT-LINE
    STRING "REVERSAL-OF:" FUNCTION TRIM(WS-ARG1)
        INTO WS-OUT-LINE
    END-STRING
    MOVE "N" TO WS-FOUND
    PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > POST-COUNT
        IF POST-MEMO(WS-I) = WS-OUT-LINE(1:64)
            MOVE "Y" TO WS-FOUND
        END-IF
    END-PERFORM
    IF WS-FOUND = "Y"
        MOVE "ALREADY-REVERSED" TO WS-ERROR-CODE
        MOVE WS-ARG1 TO WS-ERROR-DETAIL
        PERFORM SHOW-REJECTED
        EXIT PARAGRAPH
    END-IF
*> First pass: original must exist and be balanced.
    MOVE 0 TO WS-J
    MOVE 0 TO WS-RUN-BAL
    PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > SV-POST-COUNT
        IF POST-TXN-ID(WS-I) = WS-ARG1(1:32)
            ADD 1 TO WS-J
            IF POST-SIDE(WS-I) = "D"
                ADD POST-MINOR(WS-I) TO WS-RUN-BAL
                    ON SIZE ERROR
                        MOVE "OVERFLOW" TO WS-ERROR-CODE
                        MOVE WS-ARG1 TO WS-ERROR-DETAIL
                END-ADD
            ELSE
                SUBTRACT POST-MINOR(WS-I) FROM WS-RUN-BAL
                    ON SIZE ERROR
                        MOVE "OVERFLOW" TO WS-ERROR-CODE
                        MOVE WS-ARG1 TO WS-ERROR-DETAIL
                END-SUBTRACT
            END-IF
        END-IF
    END-PERFORM
    IF WS-ERROR-CODE NOT = SPACES
        PERFORM SHOW-REJECTED
        EXIT PARAGRAPH
    END-IF
    IF WS-J = 0
        MOVE "TXN-NOT-FOUND" TO WS-ERROR-CODE
        MOVE WS-ARG1 TO WS-ERROR-DETAIL
        PERFORM SHOW-REJECTED
        EXIT PARAGRAPH
    END-IF
    IF WS-RUN-BAL NOT = 0
        MOVE "INCOMPLETE-TXN" TO WS-ERROR-CODE
        MOVE WS-ARG1 TO WS-ERROR-DETAIL
        PERFORM SHOW-REJECTED
        EXIT PARAGRAPH
    END-IF
    IF POST-COUNT + WS-J > 4096
        MOVE "TABLE-OVERFLOW" TO WS-ERROR-CODE
        MOVE "POSTING" TO WS-ERROR-DETAIL
        PERFORM SHOW-REJECTED
        EXIT PARAGRAPH
    END-IF
*> Second pass: append side-swapped copies.
    PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > SV-POST-COUNT
        IF POST-TXN-ID(WS-I) = WS-ARG1(1:32)
            ADD 1 TO POST-COUNT
            MOVE WS-ARG2 TO POST-TXN-ID(POST-COUNT)
            MOVE POST-DATE(WS-I) TO POST-DATE(POST-COUNT)
            MOVE POST-ACCOUNT(WS-I) TO POST-ACCOUNT(POST-COUNT)
            IF POST-SIDE(WS-I) = "D"
                MOVE "C" TO POST-SIDE(POST-COUNT)
            ELSE
                MOVE "D" TO POST-SIDE(POST-COUNT)
            END-IF
            MOVE POST-MINOR(WS-I) TO POST-MINOR(POST-COUNT)
            MOVE POST-NUM(WS-I) TO POST-NUM(POST-COUNT)
            MOVE POST-DEN(WS-I) TO POST-DEN(POST-COUNT)
            MOVE POST-UNIT(WS-I) TO POST-UNIT(POST-COUNT)
            MOVE WS-ARG3 TO POST-AUTH-ID(POST-COUNT)
            MOVE WS-OUT-LINE TO POST-MEMO(POST-COUNT)
            MOVE "ACTIVE" TO POST-STATUS(POST-COUNT)
        END-IF
    END-PERFORM
    PERFORM WRITE-BRIDGE-REQUESTS
    MOVE "APPEND" TO WS-MODE
    CALL "CARTO-JOURNAL"
    IF WS-ERROR-CODE NOT = SPACES
        PERFORM SHOW-ERROR
        MOVE 3 TO WS-EXIT-CODE
        EXIT PARAGRAPH
    END-IF
    DISPLAY "REVERSED " FUNCTION TRIM(WS-ARG1) " "
        FUNCTION TRIM(WS-ARG2)
    MOVE WS-J TO WS-FMT-VAL
    MOVE "FMT-INT" TO WS-MODE
    CALL "CARTO-STATEMENTS"
    DISPLAY "post-added=" FUNCTION TRIM(WS-FMT-STR).

*> ---------------- report / statement / balance / recover ----
NORMALIZE-FORMAT.
    INSPECT WS-FORMAT CONVERTING
        "abcdefghijklmnopqrstuvwxyz"
        TO "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
    IF WS-FORMAT NOT = "FIXED" AND WS-FORMAT NOT = "TSV"
       AND WS-FORMAT NOT = "CSV" AND WS-FORMAT NOT = "XML"
       AND WS-FORMAT NOT = "HTML"
        MOVE "BAD-FORMAT" TO WS-ERROR-CODE
        MOVE WS-FORMAT TO WS-ERROR-DETAIL
    END-IF.

BUILD-DERIVED.
    MOVE "BUILD-ALL" TO WS-MODE
    CALL "CARTO-RECONCILIATION"
    IF WS-ERROR-CODE = SPACES
        MOVE "COMPUTE-BALANCES" TO WS-MODE
        CALL "CARTO-ACCOUNTS"
    END-IF.

DO-REPORT.
    PERFORM REQUIRE-JOURNAL
    INSPECT WS-VIEW CONVERTING
        "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
        TO "abcdefghijklmnopqrstuvwxyz"
    PERFORM NORMALIZE-FORMAT
    IF WS-ERROR-CODE NOT = SPACES
        PERFORM SHOW-ERROR
        MOVE 3 TO WS-EXIT-CODE
        EXIT PARAGRAPH
    END-IF
    PERFORM BUILD-DERIVED
    IF WS-ERROR-CODE NOT = SPACES
        PERFORM SHOW-REJECTED
        EXIT PARAGRAPH
    END-IF
    MOVE 0 TO RPT-ROW-COUNT
    EVALUATE WS-VIEW
        WHEN "chart"
            MOVE "BUILD-CHART" TO WS-MODE
            CALL "CARTO-ACCOUNTS"
        WHEN "journal"
            PERFORM BUILD-JOURNAL-VIEW
        WHEN "ledger"
            PERFORM BUILD-LEDGER-VIEW
        WHEN "trial"
            MOVE "BUILD-TRIAL" TO WS-MODE
            CALL "CARTO-RECONCILIATION"
        WHEN "proof-portfolio"
            MOVE "BUILD-PROOF" TO WS-MODE
            CALL "CARTO-RECEIPT-REGISTER"
        WHEN "expenditure"
            MOVE "BUILD-EXPENDITURE" TO WS-MODE
            CALL "CARTO-ACCOUNTS"
        WHEN "artifact"
            MOVE "BUILD-ARTIFACT" TO WS-MODE
            CALL "CARTO-RECEIPT-REGISTER"
        WHEN "tensor"
            PERFORM BUILD-TENSOR-VIEW
        WHEN "licensing"
            PERFORM BUILD-LICENSING-VIEW
        WHEN "docket"
            MOVE "BUILD-DOCKET-CLAIMS" TO WS-MODE
            CALL "CARTO-CLAIMS"
            MOVE "BUILD-DOCKET-NOTICES" TO WS-MODE
            CALL "CARTO-NOTICES"
        WHEN "examination"
            MOVE "BUILD-EXAMINATION" TO WS-MODE
            CALL "CARTO-RECEIPT-REGISTER"
        WHEN "closing"
            MOVE "BUILD-CLOSING" TO WS-MODE
            CALL "CARTO-RECONCILIATION"
        WHEN OTHER
            MOVE "BAD-VIEW" TO WS-ERROR-CODE
            MOVE WS-VIEW TO WS-ERROR-DETAIL
            PERFORM SHOW-ERROR
            MOVE 3 TO WS-EXIT-CODE
            EXIT PARAGRAPH
    END-EVALUATE
    MOVE "EMIT" TO WS-MODE
    CALL "CARTO-STATEMENTS".

DO-STATEMENT.
    PERFORM REQUIRE-JOURNAL
    IF WS-ARG2 NOT = SPACES
        MOVE WS-ARG2 TO WS-FORMAT
    END-IF
    PERFORM NORMALIZE-FORMAT
    IF WS-ERROR-CODE NOT = SPACES
        PERFORM SHOW-ERROR
        MOVE 3 TO WS-EXIT-CODE
        EXIT PARAGRAPH
    END-IF
    MOVE "statement" TO WS-VIEW
    PERFORM BUILD-DERIVED
    IF WS-ERROR-CODE NOT = SPACES
        PERFORM SHOW-REJECTED
        EXIT PARAGRAPH
    END-IF
    MOVE "N" TO WS-FOUND
    PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > ACCT-COUNT
        IF ACCT-ID(WS-I) = WS-ARG1(1:32)
            MOVE "Y" TO WS-FOUND
        END-IF
    END-PERFORM
    IF WS-FOUND NOT = "Y"
        MOVE "ACCOUNT-NOT-FOUND" TO WS-ERROR-CODE
        MOVE WS-ARG1 TO WS-ERROR-DETAIL
        PERFORM SHOW-REJECTED
        EXIT PARAGRAPH
    END-IF
    MOVE 0 TO RPT-ROW-COUNT
    MOVE "BUILD-STATEMENT" TO WS-MODE
    CALL "CARTO-STATEMENTS"
    IF WS-ERROR-CODE NOT = SPACES
        PERFORM SHOW-REJECTED
        EXIT PARAGRAPH
    END-IF
    MOVE "EMIT" TO WS-MODE
    CALL "CARTO-STATEMENTS".

DO-BALANCE.
    PERFORM REQUIRE-JOURNAL
    PERFORM BUILD-DERIVED
    IF WS-ERROR-CODE NOT = SPACES
        PERFORM SHOW-REJECTED
        EXIT PARAGRAPH
    END-IF
    MOVE 0 TO WS-K
    PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > ACCT-COUNT
        IF ACCT-ID(WS-I) = WS-ARG1(1:32)
            MOVE WS-I TO WS-K
        END-IF
    END-PERFORM
    IF WS-K = 0
        MOVE "ACCOUNT-NOT-FOUND" TO WS-ERROR-CODE
        MOVE WS-ARG1 TO WS-ERROR-DETAIL
        PERFORM SHOW-REJECTED
        EXIT PARAGRAPH
    END-IF
    MOVE AB-D-TOT(WS-K) TO WS-FMT-VAL
    MOVE "FMT-INT" TO WS-MODE
    CALL "CARTO-STATEMENTS"
    MOVE WS-FMT-STR TO WS-NUM-STR
    MOVE AB-C-TOT(WS-K) TO WS-FMT-VAL
    MOVE "FMT-INT" TO WS-MODE
    CALL "CARTO-STATEMENTS"
    MOVE WS-FMT-STR TO WS-DEN-STR
    MOVE AB-BALANCE(WS-K) TO WS-FMT-VAL
    MOVE "FMT-INT" TO WS-MODE
    CALL "CARTO-STATEMENTS"
    DISPLAY "BALANCE " FUNCTION TRIM(ACCT-ID(WS-K)) " "
        FUNCTION TRIM(ACCT-UNIT(WS-K))
        " debit=" FUNCTION TRIM(WS-NUM-STR)
        " credit=" FUNCTION TRIM(WS-DEN-STR)
        " balance=" FUNCTION TRIM(WS-FMT-STR).

DO-RECOVER.
    PERFORM REQUIRE-JOURNAL
    PERFORM BUILD-DERIVED
    IF WS-ERROR-CODE NOT = SPACES
        PERFORM SHOW-REJECTED
        EXIT PARAGRAPH
    END-IF
    MOVE 0 TO WS-J
    PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > POST-COUNT
        IF POST-STATUS(WS-I) = "ACTIVE"
            ADD 1 TO WS-J
        END-IF
    END-PERFORM
    DISPLAY "RECOVERED"
    MOVE AUTH-COUNT TO WS-FMT-VAL
    MOVE "FMT-INT" TO WS-MODE
    CALL "CARTO-STATEMENTS"
    DISPLAY "auth=" FUNCTION TRIM(WS-FMT-STR)
    MOVE ACCT-COUNT TO WS-FMT-VAL
    MOVE "FMT-INT" TO WS-MODE
    CALL "CARTO-STATEMENTS"
    DISPLAY "acct=" FUNCTION TRIM(WS-FMT-STR)
    MOVE WS-J TO WS-FMT-VAL
    MOVE "FMT-INT" TO WS-MODE
    CALL "CARTO-STATEMENTS"
    DISPLAY "post-valid=" FUNCTION TRIM(WS-FMT-STR)
    MOVE WS-PARTIAL-COUNT TO WS-FMT-VAL
    MOVE "FMT-INT" TO WS-MODE
    CALL "CARTO-STATEMENTS"
    DISPLAY "partial-rejected=" FUNCTION TRIM(WS-FMT-STR)
    MOVE WS-INCOMPLETE-COUNT TO WS-FMT-VAL
    MOVE "FMT-INT" TO WS-MODE
    CALL "CARTO-STATEMENTS"
    DISPLAY "incomplete-txn-rejected=" FUNCTION TRIM(WS-FMT-STR)
    MOVE CLAIM-COUNT TO WS-FMT-VAL
    MOVE "FMT-INT" TO WS-MODE
    CALL "CARTO-STATEMENTS"
    DISPLAY "claim=" FUNCTION TRIM(WS-FMT-STR)
    MOVE NOTICE-COUNT TO WS-FMT-VAL
    MOVE "FMT-INT" TO WS-MODE
    CALL "CARTO-STATEMENTS"
    DISPLAY "notice=" FUNCTION TRIM(WS-FMT-STR)
    MOVE CRED-COUNT TO WS-FMT-VAL
    MOVE "FMT-INT" TO WS-MODE
    CALL "CARTO-STATEMENTS"
    DISPLAY "credit=" FUNCTION TRIM(WS-FMT-STR)
    MOVE FIND-COUNT TO WS-FMT-VAL
    MOVE "FMT-INT" TO WS-MODE
    CALL "CARTO-STATEMENTS"
    DISPLAY "finding=" FUNCTION TRIM(WS-FMT-STR)
    MOVE RCPT-COUNT TO WS-FMT-VAL
    MOVE "FMT-INT" TO WS-MODE
    CALL "CARTO-STATEMENTS"
    DISPLAY "receipt=" FUNCTION TRIM(WS-FMT-STR).

*> ---------------- main view builders ----------------
FMT-RATIONAL-CELL.
*> WS-I = posting index, WS-J = report row; rational into cell 6
    MOVE POST-NUM(WS-I) TO WS-FMT-VAL
    MOVE "FMT-INT" TO WS-MODE
    CALL "CARTO-STATEMENTS"
    MOVE WS-FMT-STR TO WS-NUM-STR
    MOVE POST-DEN(WS-I) TO WS-FMT-VAL
    MOVE "FMT-INT" TO WS-MODE
    CALL "CARTO-STATEMENTS"
    MOVE WS-FMT-STR TO WS-DEN-STR
    MOVE SPACES TO RPT-CELL(WS-J, 6)
    STRING FUNCTION TRIM(WS-NUM-STR) "/"
        FUNCTION TRIM(WS-DEN-STR)
        INTO RPT-CELL(WS-J, 6)
    END-STRING.

BUILD-JOURNAL-VIEW.
    MOVE 8 TO RPT-COL-COUNT
    MOVE "txn" TO RPT-HEADER(1)
    MOVE "date" TO RPT-HEADER(2)
    MOVE "account" TO RPT-HEADER(3)
    MOVE "side" TO RPT-HEADER(4)
    MOVE "minor" TO RPT-HEADER(5)
    MOVE "rational" TO RPT-HEADER(6)
    MOVE "unit" TO RPT-HEADER(7)
    MOVE "status" TO RPT-HEADER(8)
    PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > POST-COUNT
        ADD 1 TO RPT-ROW-COUNT
        MOVE RPT-ROW-COUNT TO WS-J
        MOVE POST-TXN-ID(WS-I) TO RPT-CELL(WS-J, 1)
        MOVE POST-DATE(WS-I) TO RPT-CELL(WS-J, 2)
        MOVE POST-ACCOUNT(WS-I) TO RPT-CELL(WS-J, 3)
        MOVE POST-SIDE(WS-I) TO RPT-CELL(WS-J, 4)
        MOVE POST-MINOR(WS-I) TO WS-FMT-VAL
        MOVE "FMT-INT" TO WS-MODE
        CALL "CARTO-STATEMENTS"
        MOVE WS-FMT-STR TO RPT-CELL(WS-J, 5)
        PERFORM FMT-RATIONAL-CELL
        MOVE POST-UNIT(WS-I) TO RPT-CELL(WS-J, 7)
        MOVE POST-STATUS(WS-I) TO RPT-CELL(WS-J, 8)
    END-PERFORM.

BUILD-LEDGER-VIEW.
    MOVE 8 TO RPT-COL-COUNT
    MOVE "account" TO RPT-HEADER(1)
    MOVE "txn" TO RPT-HEADER(2)
    MOVE "date" TO RPT-HEADER(3)
    MOVE "side" TO RPT-HEADER(4)
    MOVE "minor" TO RPT-HEADER(5)
    MOVE "rational" TO RPT-HEADER(6)
    MOVE "unit" TO RPT-HEADER(7)
    MOVE "auth" TO RPT-HEADER(8)
    MOVE POST-COUNT TO WS-SORT-N
    PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-SORT-N
        MOVE WS-I TO SORT-IDX(WS-I)
    END-PERFORM
*> Bubble sort posting indices by account, then txn.
    PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I >= WS-SORT-N
        MOVE "N" TO WS-SWAP-FLAG
        PERFORM VARYING WS-J FROM 1 BY 1
            UNTIL WS-J > WS-SORT-N - WS-I
            IF POST-ACCOUNT(SORT-IDX(WS-J))
               > POST-ACCOUNT(SORT-IDX(WS-J + 1))
               OR (POST-ACCOUNT(SORT-IDX(WS-J))
                   = POST-ACCOUNT(SORT-IDX(WS-J + 1))
                   AND POST-TXN-ID(SORT-IDX(WS-J))
                   > POST-TXN-ID(SORT-IDX(WS-J + 1)))
                MOVE SORT-IDX(WS-J) TO WS-SORT-TMP
                MOVE SORT-IDX(WS-J + 1) TO SORT-IDX(WS-J)
                MOVE WS-SORT-TMP TO SORT-IDX(WS-J + 1)
                MOVE "Y" TO WS-SWAP-FLAG
            END-IF
        END-PERFORM
        IF WS-SWAP-FLAG = "N"
            MOVE WS-SORT-N TO WS-I
        END-IF
    END-PERFORM
    PERFORM VARYING WS-K FROM 1 BY 1 UNTIL WS-K > WS-SORT-N
        MOVE SORT-IDX(WS-K) TO WS-I
        ADD 1 TO RPT-ROW-COUNT
        MOVE RPT-ROW-COUNT TO WS-J
        MOVE POST-ACCOUNT(WS-I) TO RPT-CELL(WS-J, 1)
        MOVE POST-TXN-ID(WS-I) TO RPT-CELL(WS-J, 2)
        MOVE POST-DATE(WS-I) TO RPT-CELL(WS-J, 3)
        MOVE POST-SIDE(WS-I) TO RPT-CELL(WS-J, 4)
        MOVE POST-MINOR(WS-I) TO WS-FMT-VAL
        MOVE "FMT-INT" TO WS-MODE
        CALL "CARTO-STATEMENTS"
        MOVE WS-FMT-STR TO RPT-CELL(WS-J, 5)
        PERFORM FMT-RATIONAL-CELL
        MOVE POST-UNIT(WS-I) TO RPT-CELL(WS-J, 7)
        MOVE POST-AUTH-ID(WS-I) TO RPT-CELL(WS-J, 8)
    END-PERFORM.

BUILD-TENSOR-VIEW.
    MOVE 6 TO RPT-COL-COUNT
    MOVE "kind" TO RPT-HEADER(1)
    MOVE "id" TO RPT-HEADER(2)
    MOVE "account" TO RPT-HEADER(3)
    MOVE "unit" TO RPT-HEADER(4)
    MOVE "amount" TO RPT-HEADER(5)
    MOVE "status" TO RPT-HEADER(6)
    PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > ACCT-COUNT
        IF ACCT-TYPE(WS-I) = "TENSOR"
           OR ACCT-UNIT(WS-I) = "TENSOR"
            ADD 1 TO RPT-ROW-COUNT
            MOVE RPT-ROW-COUNT TO WS-J
            MOVE "ACCOUNT" TO RPT-CELL(WS-J, 1)
            MOVE ACCT-ID(WS-I) TO RPT-CELL(WS-J, 2)
            MOVE ACCT-ID(WS-I) TO RPT-CELL(WS-J, 3)
            MOVE ACCT-UNIT(WS-I) TO RPT-CELL(WS-J, 4)
            MOVE AB-BALANCE(WS-I) TO WS-FMT-VAL
            MOVE "FMT-INT" TO WS-MODE
            CALL "CARTO-STATEMENTS"
            MOVE WS-FMT-STR TO RPT-CELL(WS-J, 5)
            MOVE ACCT-TYPE(WS-I) TO RPT-CELL(WS-J, 6)
        END-IF
    END-PERFORM
    PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > POST-COUNT
        IF POST-UNIT(WS-I) = "TENSOR"
            ADD 1 TO RPT-ROW-COUNT
            MOVE RPT-ROW-COUNT TO WS-J
            MOVE "POSTING" TO RPT-CELL(WS-J, 1)
            MOVE POST-TXN-ID(WS-I) TO RPT-CELL(WS-J, 2)
            MOVE POST-ACCOUNT(WS-I) TO RPT-CELL(WS-J, 3)
            MOVE POST-UNIT(WS-I) TO RPT-CELL(WS-J, 4)
            MOVE POST-MINOR(WS-I) TO WS-FMT-VAL
            MOVE "FMT-INT" TO WS-MODE
            CALL "CARTO-STATEMENTS"
            MOVE WS-FMT-STR TO RPT-CELL(WS-J, 5)
            MOVE POST-STATUS(WS-I) TO RPT-CELL(WS-J, 6)
        END-IF
    END-PERFORM.

BUILD-LICENSING-VIEW.
    MOVE 6 TO RPT-COL-COUNT
    MOVE "kind" TO RPT-HEADER(1)
    MOVE "id" TO RPT-HEADER(2)
    MOVE "name" TO RPT-HEADER(3)
    MOVE "unit" TO RPT-HEADER(4)
    MOVE "balance" TO RPT-HEADER(5)
    MOVE "type" TO RPT-HEADER(6)
    PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > ACCT-COUNT
        IF ACCT-TYPE(WS-I) = "LICENSE"
           OR ACCT-TYPE(WS-I) = "LICENSING"
            ADD 1 TO RPT-ROW-COUNT
            MOVE RPT-ROW-COUNT TO WS-J
            MOVE "ACCOUNT" TO RPT-CELL(WS-J, 1)
            MOVE ACCT-ID(WS-I) TO RPT-CELL(WS-J, 2)
            MOVE ACCT-NAME(WS-I) TO RPT-CELL(WS-J, 3)
            MOVE ACCT-UNIT(WS-I) TO RPT-CELL(WS-J, 4)
            MOVE AB-BALANCE(WS-I) TO WS-FMT-VAL
            MOVE "FMT-INT" TO WS-MODE
            CALL "CARTO-STATEMENTS"
            MOVE WS-FMT-STR TO RPT-CELL(WS-J, 5)
            MOVE ACCT-TYPE(WS-I) TO RPT-CELL(WS-J, 6)
        END-IF
    END-PERFORM.

*> =================================================================
*> CARTO-JOURNAL: persistent line-sequential journal.
*> Modes: LOAD, APPEND (records after the SV-*-COUNT marks),
*> PARSE-LINE (WS-LINE + WS-PARSE-SOURCE), PARSE-INT.
*> A journal record must end with the END sentinel field; a
*> truncated/interrupted final record fails that check, is
*> counted in WS-PARTIAL-COUNT, and is ignored.
*> =================================================================
IDENTIFICATION DIVISION.
PROGRAM-ID. CARTO-JOURNAL IS COMMON PROGRAM.

ENVIRONMENT DIVISION.
INPUT-OUTPUT SECTION.
FILE-CONTROL.
    SELECT OPTIONAL JOURNAL-FILE ASSIGN TO L-PATH
        ORGANIZATION IS LINE SEQUENTIAL
        FILE STATUS IS L-STATUS.

DATA DIVISION.
FILE SECTION.
FD JOURNAL-FILE.
01 JOURNAL-REC                  PIC X(1024).
WORKING-STORAGE SECTION.
01 L-PATH                       PIC X(256).
01 L-STATUS                     PIC XX.
01 L-EOF                        PIC X.
01 L-I                          PIC 9(9) COMP.
01 L-BAD                        PIC X.
01 L-F1                         PIC X(128).
01 L-F2                         PIC X(128).
01 L-F3                         PIC X(128).
01 L-F4                         PIC X(128).
01 L-F5                         PIC X(128).
01 L-F6                         PIC X(128).
01 L-F7                         PIC X(128).
01 L-F8                         PIC X(128).
01 L-F9                         PIC X(128).
01 L-F10                        PIC X(128).
01 L-F11                        PIC X(128).
01 L-F12                        PIC X(128).
01 L-F13                        PIC X(128).
01 L-PARSE-STR                  PIC X(128).
01 L-PARSE-VAL                  PIC S9(18) COMP-3.
01 L-PARSE-OK                   PIC X.
01 L-MINOR                      PIC S9(18) COMP-3.
01 L-NUM                        PIC S9(18) COMP-3.
01 L-DEN                        PIC S9(18) COMP-3.
01 L-OUT                        PIC X(1024).
01 L-NUM-STR                    PIC X(32).
01 L-DEN-STR                    PIC X(32).
01 L-MINOR-STR                  PIC X(32).
01 L-CH                         PIC X.
01 L-DIGIT                      PIC 9(9) COMP.
01 L-SIGN                       PIC X.
01 L-SEEN-DIGIT                 PIC X.
01 L-STARTED                    PIC X.

PROCEDURE DIVISION.
JOURNAL-MAIN.
    EVALUATE WS-MODE
        WHEN "LOAD"
            PERFORM J-LOAD
        WHEN "APPEND"
            PERFORM J-APPEND
        WHEN "PARSE-LINE"
            PERFORM J-PARSE-LINE
        WHEN "PARSE-INT"
            MOVE WS-PARSE-STR TO L-PARSE-STR
            PERFORM J-PARSE-INT
            MOVE L-PARSE-VAL TO WS-PARSE-VAL
            MOVE L-PARSE-OK TO WS-PARSE-OK
        WHEN OTHER
            MOVE "BAD-MODE" TO WS-ERROR-CODE
            MOVE WS-MODE TO WS-ERROR-DETAIL
    END-EVALUATE
    GOBACK.

J-LOAD.
    MOVE WS-JOURNAL-PATH TO L-PATH
    OPEN INPUT JOURNAL-FILE
    IF L-STATUS = "35" OR L-STATUS = "05"
        MOVE "N" TO WS-JOURNAL-EXISTS
        CLOSE JOURNAL-FILE
        EXIT PARAGRAPH
    END-IF
    IF L-STATUS NOT = "00"
        MOVE "JOURNAL-OPEN-FAILED" TO WS-ERROR-CODE
        MOVE WS-JOURNAL-PATH TO WS-ERROR-DETAIL
        EXIT PARAGRAPH
    END-IF
    MOVE "Y" TO WS-JOURNAL-EXISTS
    MOVE "N" TO L-EOF
    PERFORM UNTIL L-EOF = "Y"
        READ JOURNAL-FILE
            AT END MOVE "Y" TO L-EOF
            NOT AT END
                IF JOURNAL-REC NOT = SPACES
                    MOVE JOURNAL-REC TO WS-LINE
                    MOVE "JOURNAL" TO WS-PARSE-SOURCE
                    PERFORM J-PARSE-LINE
                END-IF
        END-READ
    END-PERFORM
    CLOSE JOURNAL-FILE.

J-BAD-RECORD.
    IF WS-PARSE-SOURCE = "JOURNAL"
        ADD 1 TO WS-PARTIAL-COUNT
    ELSE
        IF WS-ERROR-CODE = SPACES
            MOVE "BAD-RECORD" TO WS-ERROR-CODE
            STRING FUNCTION TRIM(L-F1) " "
                FUNCTION TRIM(L-F2)
                INTO WS-ERROR-DETAIL
            END-STRING
        END-IF
    END-IF.

J-PARSE-LINE.
    MOVE SPACES TO L-F1 L-F2 L-F3 L-F4 L-F5 L-F6 L-F7 L-F8
        L-F9 L-F10 L-F11 L-F12 L-F13
    UNSTRING WS-LINE DELIMITED BY X"09"
        INTO L-F1 L-F2 L-F3 L-F4 L-F5 L-F6 L-F7 L-F8 L-F9
             L-F10 L-F11 L-F12 L-F13
    END-UNSTRING
    MOVE "N" TO L-BAD
    EVALUATE FUNCTION TRIM(L-F1)
        WHEN "AUTH"
            PERFORM J-PARSE-AUTH
        WHEN "ACCT"
            PERFORM J-PARSE-ACCT
        WHEN "POST"
            PERFORM J-PARSE-POST
        WHEN "CLAIM"
            PERFORM J-PARSE-CLAIM
        WHEN "NOTICE"
            PERFORM J-PARSE-NOTICE
        WHEN "CREDIT"
            PERFORM J-PARSE-CREDIT
        WHEN "FINDING"
            PERFORM J-PARSE-FINDING
        WHEN "RECEIPT"
            PERFORM J-PARSE-RECEIPT
        WHEN OTHER
            MOVE "Y" TO L-BAD
    END-EVALUATE
    IF L-BAD = "Y"
        PERFORM J-BAD-RECORD
    END-IF.

*> Sentinel field must be END in the journal; in an import
*> file it may be END or absent. Anything after it is bad.
J-PARSE-AUTH.
    IF L-F2 = SPACES OR L-F5 = SPACES
        MOVE "Y" TO L-BAD
    END-IF
    IF WS-PARSE-SOURCE = "JOURNAL"
        IF L-F6 NOT = "END" OR L-F7 NOT = SPACES
            MOVE "Y" TO L-BAD
        END-IF
    ELSE
        IF (L-F6 NOT = SPACES AND L-F6 NOT = "END")
           OR L-F7 NOT = SPACES
            MOVE "Y" TO L-BAD
        END-IF
    END-IF
    IF L-BAD = "Y"
        EXIT PARAGRAPH
    END-IF
    IF AUTH-COUNT >= 256
        MOVE "TABLE-OVERFLOW" TO WS-ERROR-CODE
        MOVE "AUTHORIZATION" TO WS-ERROR-DETAIL
        EXIT PARAGRAPH
    END-IF
    ADD 1 TO AUTH-COUNT
    MOVE L-F2 TO AUTH-ID(AUTH-COUNT)
    IF L-F3 = SPACES
        MOVE "-" TO AUTH-AUTHORIZER(AUTH-COUNT)
    ELSE
        MOVE L-F3 TO AUTH-AUTHORIZER(AUTH-COUNT)
    END-IF
    IF L-F4 = SPACES
        MOVE "-" TO AUTH-SCOPE(AUTH-COUNT)
    ELSE
        MOVE L-F4 TO AUTH-SCOPE(AUTH-COUNT)
    END-IF
    MOVE L-F5 TO AUTH-STATUS(AUTH-COUNT).

J-PARSE-ACCT.
    IF L-F2 = SPACES OR L-F4 = SPACES OR L-F5 = SPACES
        MOVE "Y" TO L-BAD
    END-IF
    IF WS-PARSE-SOURCE = "JOURNAL"
        IF L-F6 NOT = "END" OR L-F7 NOT = SPACES
            MOVE "Y" TO L-BAD
        END-IF
    ELSE
        IF (L-F6 NOT = SPACES AND L-F6 NOT = "END")
           OR L-F7 NOT = SPACES
            MOVE "Y" TO L-BAD
        END-IF
    END-IF
    IF L-BAD = "Y"
        EXIT PARAGRAPH
    END-IF
    IF ACCT-COUNT >= 256
        MOVE "TABLE-OVERFLOW" TO WS-ERROR-CODE
        MOVE "ACCOUNT" TO WS-ERROR-DETAIL
        EXIT PARAGRAPH
    END-IF
    ADD 1 TO ACCT-COUNT
    MOVE L-F2 TO ACCT-ID(ACCT-COUNT)
    IF L-F3 = SPACES
        MOVE "-" TO ACCT-NAME(ACCT-COUNT)
    ELSE
        MOVE L-F3 TO ACCT-NAME(ACCT-COUNT)
    END-IF
    MOVE L-F4 TO ACCT-UNIT(ACCT-COUNT)
    MOVE L-F5 TO ACCT-TYPE(ACCT-COUNT).

J-PARSE-POST.
    IF L-F2 = SPACES OR L-F3 = SPACES OR L-F4 = SPACES
       OR L-F9 = SPACES OR L-F10 = SPACES
        MOVE "Y" TO L-BAD
    END-IF
    IF L-F5 NOT = "D" AND L-F5 NOT = "C"
        MOVE "Y" TO L-BAD
    END-IF
    IF WS-PARSE-SOURCE = "JOURNAL"
        IF L-F12 NOT = "END" OR L-F13 NOT = SPACES
            MOVE "Y" TO L-BAD
        END-IF
    ELSE
        IF (L-F12 NOT = SPACES AND L-F12 NOT = "END")
           OR L-F13 NOT = SPACES
            MOVE "Y" TO L-BAD
        END-IF
    END-IF
    MOVE L-F6 TO L-PARSE-STR
    PERFORM J-PARSE-INT
    MOVE L-PARSE-VAL TO L-MINOR
    IF L-PARSE-OK NOT = "Y" OR L-MINOR <= 0
        MOVE "Y" TO L-BAD
    END-IF
    MOVE L-F7 TO L-PARSE-STR
    PERFORM J-PARSE-INT
    MOVE L-PARSE-VAL TO L-NUM
    IF L-PARSE-OK NOT = "Y" OR L-NUM <= 0
        MOVE "Y" TO L-BAD
    END-IF
    MOVE L-F8 TO L-PARSE-STR
    PERFORM J-PARSE-INT
    MOVE L-PARSE-VAL TO L-DEN
    IF L-PARSE-OK NOT = "Y" OR L-DEN <= 0
        MOVE "Y" TO L-BAD
    END-IF
    IF L-BAD = "Y"
        EXIT PARAGRAPH
    END-IF
    IF POST-COUNT >= 4096
        MOVE "TABLE-OVERFLOW" TO WS-ERROR-CODE
        MOVE "POSTING" TO WS-ERROR-DETAIL
        EXIT PARAGRAPH
    END-IF
    ADD 1 TO POST-COUNT
    MOVE L-F2 TO POST-TXN-ID(POST-COUNT)
    MOVE L-F3 TO POST-DATE(POST-COUNT)
    MOVE L-F4 TO POST-ACCOUNT(POST-COUNT)
    MOVE L-F5 TO POST-SIDE(POST-COUNT)
    MOVE L-MINOR TO POST-MINOR(POST-COUNT)
    MOVE L-NUM TO POST-NUM(POST-COUNT)
    MOVE L-DEN TO POST-DEN(POST-COUNT)
    MOVE L-F9 TO POST-UNIT(POST-COUNT)
    MOVE L-F10 TO POST-AUTH-ID(POST-COUNT)
    IF L-F11 = SPACES
        MOVE "-" TO POST-MEMO(POST-COUNT)
    ELSE
        MOVE L-F11 TO POST-MEMO(POST-COUNT)
    END-IF
    MOVE "ACTIVE" TO POST-STATUS(POST-COUNT).

J-PARSE-CLAIM.
    IF L-F2 = SPACES OR L-F3 = SPACES OR L-F4 = SPACES
       OR L-F6 = SPACES
        MOVE "Y" TO L-BAD
    END-IF
    IF WS-PARSE-SOURCE = "JOURNAL"
        IF L-F8 NOT = "END" OR L-F9 NOT = SPACES
            MOVE "Y" TO L-BAD
        END-IF
    ELSE
        IF (L-F8 NOT = SPACES AND L-F8 NOT = "END")
           OR L-F9 NOT = SPACES
            MOVE "Y" TO L-BAD
        END-IF
    END-IF
    MOVE L-F5 TO L-PARSE-STR
    PERFORM J-PARSE-INT
    MOVE L-PARSE-VAL TO L-MINOR
    IF L-PARSE-OK NOT = "Y" OR L-MINOR < 0
        MOVE "Y" TO L-BAD
    END-IF
    IF L-BAD = "Y"
        EXIT PARAGRAPH
    END-IF
    IF CLAIM-COUNT >= 512
        MOVE "TABLE-OVERFLOW" TO WS-ERROR-CODE
        MOVE "CLAIM" TO WS-ERROR-DETAIL
        EXIT PARAGRAPH
    END-IF
    ADD 1 TO CLAIM-COUNT
    MOVE L-F2 TO CLAIM-ID(CLAIM-COUNT)
    MOVE L-F3 TO CLAIM-ACCOUNT(CLAIM-COUNT)
    MOVE L-F4 TO CLAIM-UNIT(CLAIM-COUNT)
    MOVE L-MINOR TO CLAIM-MINOR(CLAIM-COUNT)
    MOVE L-F6 TO CLAIM-STATUS(CLAIM-COUNT)
    IF L-F7 = SPACES
        MOVE "-" TO CLAIM-DESC(CLAIM-COUNT)
    ELSE
        MOVE L-F7 TO CLAIM-DESC(CLAIM-COUNT)
    END-IF.

J-PARSE-NOTICE.
    IF L-F2 = SPACES OR L-F3 = SPACES OR L-F5 = SPACES
       OR L-F6 = SPACES
        MOVE "Y" TO L-BAD
    END-IF
    IF WS-PARSE-SOURCE = "JOURNAL"
        IF L-F7 NOT = "END" OR L-F8 NOT = SPACES
            MOVE "Y" TO L-BAD
        END-IF
    ELSE
        IF (L-F7 NOT = SPACES AND L-F7 NOT = "END")
           OR L-F8 NOT = SPACES
            MOVE "Y" TO L-BAD
        END-IF
    END-IF
    IF L-BAD = "Y"
        EXIT PARAGRAPH
    END-IF
    IF NOTICE-COUNT >= 512
        MOVE "TABLE-OVERFLOW" TO WS-ERROR-CODE
        MOVE "NOTICE" TO WS-ERROR-DETAIL
        EXIT PARAGRAPH
    END-IF
    ADD 1 TO NOTICE-COUNT
    MOVE L-F2 TO NOTICE-ID(NOTICE-COUNT)
    MOVE L-F3 TO NOTICE-CLAIM-ID(NOTICE-COUNT)
    IF L-F4 = SPACES
        MOVE "-" TO NOTICE-RECIPIENT(NOTICE-COUNT)
    ELSE
        MOVE L-F4 TO NOTICE-RECIPIENT(NOTICE-COUNT)
    END-IF
    MOVE L-F5 TO NOTICE-STATUS(NOTICE-COUNT)
    MOVE L-F6 TO NOTICE-DATE(NOTICE-COUNT).

J-PARSE-CREDIT.
    IF L-F2 = SPACES OR L-F3 = SPACES OR L-F4 = SPACES
       OR L-F5 = SPACES OR L-F7 = SPACES
        MOVE "Y" TO L-BAD
    END-IF
    IF WS-PARSE-SOURCE = "JOURNAL"
        IF L-F8 NOT = "END" OR L-F9 NOT = SPACES
            MOVE "Y" TO L-BAD
        END-IF
    ELSE
        IF (L-F8 NOT = SPACES AND L-F8 NOT = "END")
           OR L-F9 NOT = SPACES
            MOVE "Y" TO L-BAD
        END-IF
    END-IF
    MOVE L-F6 TO L-PARSE-STR
    PERFORM J-PARSE-INT
    MOVE L-PARSE-VAL TO L-MINOR
    IF L-PARSE-OK NOT = "Y" OR L-MINOR < 0
        MOVE "Y" TO L-BAD
    END-IF
    IF L-BAD = "Y"
        EXIT PARAGRAPH
    END-IF
    IF CRED-COUNT >= 512
        MOVE "TABLE-OVERFLOW" TO WS-ERROR-CODE
        MOVE "EXECUTION-CREDIT" TO WS-ERROR-DETAIL
        EXIT PARAGRAPH
    END-IF
    ADD 1 TO CRED-COUNT
    MOVE L-F2 TO CRED-ID(CRED-COUNT)
    MOVE L-F3 TO CRED-TXN-ID(CRED-COUNT)
    MOVE L-F4 TO CRED-ACCOUNT(CRED-COUNT)
    MOVE L-F5 TO CRED-UNIT(CRED-COUNT)
    MOVE L-MINOR TO CRED-MINOR(CRED-COUNT)
    MOVE L-F7 TO CRED-STATUS(CRED-COUNT).

J-PARSE-FINDING.
    IF L-F2 = SPACES OR L-F3 = SPACES OR L-F4 = SPACES
        MOVE "Y" TO L-BAD
    END-IF
    IF WS-PARSE-SOURCE = "JOURNAL"
        IF L-F6 NOT = "END" OR L-F7 NOT = SPACES
            MOVE "Y" TO L-BAD
        END-IF
    ELSE
        IF (L-F6 NOT = SPACES AND L-F6 NOT = "END")
           OR L-F7 NOT = SPACES
            MOVE "Y" TO L-BAD
        END-IF
    END-IF
    IF L-BAD = "Y"
        EXIT PARAGRAPH
    END-IF
    IF FIND-COUNT >= 512
        MOVE "TABLE-OVERFLOW" TO WS-ERROR-CODE
        MOVE "EXAMINATION-FINDING" TO WS-ERROR-DETAIL
        EXIT PARAGRAPH
    END-IF
    ADD 1 TO FIND-COUNT
    MOVE L-F2 TO FIND-ID(FIND-COUNT)
    MOVE L-F3 TO FIND-SEVERITY(FIND-COUNT)
    MOVE L-F4 TO FIND-STATUS(FIND-COUNT)
    IF L-F5 = SPACES
        MOVE "-" TO FIND-DESC(FIND-COUNT)
    ELSE
        MOVE L-F5 TO FIND-DESC(FIND-COUNT)
    END-IF.

J-PARSE-RECEIPT.
    IF L-F2 = SPACES OR L-F3 = SPACES OR L-F5 = SPACES
       OR L-F6 = SPACES
        MOVE "Y" TO L-BAD
    END-IF
    IF WS-PARSE-SOURCE = "JOURNAL"
        IF L-F7 NOT = "END" OR L-F8 NOT = SPACES
            MOVE "Y" TO L-BAD
        END-IF
    ELSE
        IF (L-F7 NOT = SPACES AND L-F7 NOT = "END")
           OR L-F8 NOT = SPACES
            MOVE "Y" TO L-BAD
        END-IF
    END-IF
    IF L-BAD = "Y"
        EXIT PARAGRAPH
    END-IF
    IF RCPT-COUNT >= 512
        MOVE "TABLE-OVERFLOW" TO WS-ERROR-CODE
        MOVE "RECEIPT-RECORD" TO WS-ERROR-DETAIL
        EXIT PARAGRAPH
    END-IF
    ADD 1 TO RCPT-COUNT
    MOVE L-F2 TO RCPT-ID(RCPT-COUNT)
    MOVE L-F3 TO RCPT-TXN-ID(RCPT-COUNT)
    IF L-F4 = SPACES
        MOVE "-" TO RCPT-REF(RCPT-COUNT)
    ELSE
        MOVE L-F4 TO RCPT-REF(RCPT-COUNT)
    END-IF
    MOVE L-F5 TO RCPT-STATUS(RCPT-COUNT)
    MOVE L-F6 TO RCPT-DATE(RCPT-COUNT).

*> Exact signed-integer parse, digit by digit, no inexact
*> intermediate. Overflow of S9(18) sets L-PARSE-OK = "N".
J-PARSE-INT.
    MOVE 0 TO L-PARSE-VAL
    MOVE "Y" TO L-PARSE-OK
    MOVE "+" TO L-SIGN
    MOVE "N" TO L-SEEN-DIGIT
    MOVE "N" TO L-STARTED
    PERFORM VARYING L-I FROM 1 BY 1 UNTIL L-I > 128
        MOVE L-PARSE-STR(L-I:1) TO L-CH
        EVALUATE TRUE
            WHEN L-CH = SPACE
                IF L-STARTED = "Y" AND L-SEEN-DIGIT = "Y"
                    MOVE "T" TO L-STARTED
                END-IF
            WHEN L-CH = "-" OR L-CH = "+"
                IF L-STARTED NOT = "N"
                    MOVE "N" TO L-PARSE-OK
                ELSE
                    MOVE L-CH TO L-SIGN
                    MOVE "Y" TO L-STARTED
                END-IF
            WHEN L-CH >= "0" AND L-CH <= "9"
                IF L-STARTED = "T"
                    MOVE "N" TO L-PARSE-OK
                END-IF
                MOVE "Y" TO L-STARTED
                MOVE "Y" TO L-SEEN-DIGIT
                COMPUTE L-DIGIT = FUNCTION ORD(L-CH)
                    - FUNCTION ORD("0")
                END-COMPUTE
                COMPUTE L-PARSE-VAL = L-PARSE-VAL * 10 + L-DIGIT
                    ON SIZE ERROR MOVE "N" TO L-PARSE-OK
                END-COMPUTE
            WHEN OTHER
                MOVE "N" TO L-PARSE-OK
        END-EVALUATE
    END-PERFORM
    IF L-SEEN-DIGIT NOT = "Y"
        MOVE "N" TO L-PARSE-OK
    END-IF
    IF L-PARSE-OK = "Y" AND L-SIGN = "-"
        COMPUTE L-PARSE-VAL = 0 - L-PARSE-VAL
            ON SIZE ERROR MOVE "N" TO L-PARSE-OK
        END-COMPUTE
    END-IF.

J-APPEND.
    MOVE WS-JOURNAL-PATH TO L-PATH
    OPEN EXTEND JOURNAL-FILE
    IF L-STATUS NOT = "00" AND L-STATUS NOT = "05"
        MOVE "JOURNAL-OPEN-FAILED" TO WS-ERROR-CODE
        MOVE WS-JOURNAL-PATH TO WS-ERROR-DETAIL
        EXIT PARAGRAPH
    END-IF
    PERFORM VARYING L-I FROM 1 BY 1 UNTIL L-I > AUTH-COUNT
        IF L-I > SV-AUTH-COUNT
            MOVE SPACES TO L-OUT
            STRING "AUTH" X"09"
                FUNCTION TRIM(AUTH-ID(L-I)) X"09"
                FUNCTION TRIM(AUTH-AUTHORIZER(L-I)) X"09"
                FUNCTION TRIM(AUTH-SCOPE(L-I)) X"09"
                FUNCTION TRIM(AUTH-STATUS(L-I)) X"09" "END"
                INTO L-OUT
            END-STRING
            PERFORM J-WRITE-OUT
        END-IF
    END-PERFORM
    PERFORM VARYING L-I FROM 1 BY 1 UNTIL L-I > ACCT-COUNT
        IF L-I > SV-ACCT-COUNT
            MOVE SPACES TO L-OUT
            STRING "ACCT" X"09"
                FUNCTION TRIM(ACCT-ID(L-I)) X"09"
                FUNCTION TRIM(ACCT-NAME(L-I)) X"09"
                FUNCTION TRIM(ACCT-UNIT(L-I)) X"09"
                FUNCTION TRIM(ACCT-TYPE(L-I)) X"09" "END"
                INTO L-OUT
            END-STRING
            PERFORM J-WRITE-OUT
        END-IF
    END-PERFORM
    PERFORM VARYING L-I FROM 1 BY 1 UNTIL L-I > POST-COUNT
        IF L-I > SV-POST-COUNT
            MOVE POST-MINOR(L-I) TO WS-FMT-VAL
            MOVE "FMT-INT" TO WS-MODE
            CALL "CARTO-STATEMENTS"
            MOVE WS-FMT-STR TO L-MINOR-STR
            MOVE POST-NUM(L-I) TO WS-FMT-VAL
            MOVE "FMT-INT" TO WS-MODE
            CALL "CARTO-STATEMENTS"
            MOVE WS-FMT-STR TO L-NUM-STR
            MOVE POST-DEN(L-I) TO WS-FMT-VAL
            MOVE "FMT-INT" TO WS-MODE
            CALL "CARTO-STATEMENTS"
            MOVE WS-FMT-STR TO L-DEN-STR
            MOVE SPACES TO L-OUT
            STRING "POST" X"09"
                FUNCTION TRIM(POST-TXN-ID(L-I)) X"09"
                FUNCTION TRIM(POST-DATE(L-I)) X"09"
                FUNCTION TRIM(POST-ACCOUNT(L-I)) X"09"
                POST-SIDE(L-I) X"09"
                FUNCTION TRIM(L-MINOR-STR) X"09"
                FUNCTION TRIM(L-NUM-STR) X"09"
                FUNCTION TRIM(L-DEN-STR) X"09"
                FUNCTION TRIM(POST-UNIT(L-I)) X"09"
                FUNCTION TRIM(POST-AUTH-ID(L-I)) X"09"
                FUNCTION TRIM(POST-MEMO(L-I)) X"09" "END"
                INTO L-OUT
            END-STRING
            PERFORM J-WRITE-OUT
        END-IF
    END-PERFORM
    PERFORM VARYING L-I FROM 1 BY 1 UNTIL L-I > CLAIM-COUNT
        IF L-I > SV-CLAIM-COUNT
            MOVE CLAIM-MINOR(L-I) TO WS-FMT-VAL
            MOVE "FMT-INT" TO WS-MODE
            CALL "CARTO-STATEMENTS"
            MOVE WS-FMT-STR TO L-MINOR-STR
            MOVE SPACES TO L-OUT
            STRING "CLAIM" X"09"
                FUNCTION TRIM(CLAIM-ID(L-I)) X"09"
                FUNCTION TRIM(CLAIM-ACCOUNT(L-I)) X"09"
                FUNCTION TRIM(CLAIM-UNIT(L-I)) X"09"
                FUNCTION TRIM(L-MINOR-STR) X"09"
                FUNCTION TRIM(CLAIM-STATUS(L-I)) X"09"
                FUNCTION TRIM(CLAIM-DESC(L-I)) X"09" "END"
                INTO L-OUT
            END-STRING
            PERFORM J-WRITE-OUT
        END-IF
    END-PERFORM
    PERFORM VARYING L-I FROM 1 BY 1 UNTIL L-I > NOTICE-COUNT
        IF L-I > SV-NOTICE-COUNT
            MOVE SPACES TO L-OUT
            STRING "NOTICE" X"09"
                FUNCTION TRIM(NOTICE-ID(L-I)) X"09"
                FUNCTION TRIM(NOTICE-CLAIM-ID(L-I)) X"09"
                FUNCTION TRIM(NOTICE-RECIPIENT(L-I)) X"09"
                FUNCTION TRIM(NOTICE-STATUS(L-I)) X"09"
                FUNCTION TRIM(NOTICE-DATE(L-I)) X"09" "END"
                INTO L-OUT
            END-STRING
            PERFORM J-WRITE-OUT
        END-IF
    END-PERFORM
    PERFORM VARYING L-I FROM 1 BY 1 UNTIL L-I > CRED-COUNT
        IF L-I > SV-CRED-COUNT
            MOVE CRED-MINOR(L-I) TO WS-FMT-VAL
            MOVE "FMT-INT" TO WS-MODE
            CALL "CARTO-STATEMENTS"
            MOVE WS-FMT-STR TO L-MINOR-STR
            MOVE SPACES TO L-OUT
            STRING "CREDIT" X"09"
                FUNCTION TRIM(CRED-ID(L-I)) X"09"
                FUNCTION TRIM(CRED-TXN-ID(L-I)) X"09"
                FUNCTION TRIM(CRED-ACCOUNT(L-I)) X"09"
                FUNCTION TRIM(CRED-UNIT(L-I)) X"09"
                FUNCTION TRIM(L-MINOR-STR) X"09"
                FUNCTION TRIM(CRED-STATUS(L-I)) X"09" "END"
                INTO L-OUT
            END-STRING
            PERFORM J-WRITE-OUT
        END-IF
    END-PERFORM
    PERFORM VARYING L-I FROM 1 BY 1 UNTIL L-I > FIND-COUNT
        IF L-I > SV-FIND-COUNT
            MOVE SPACES TO L-OUT
            STRING "FINDING" X"09"
                FUNCTION TRIM(FIND-ID(L-I)) X"09"
                FUNCTION TRIM(FIND-SEVERITY(L-I)) X"09"
                FUNCTION TRIM(FIND-STATUS(L-I)) X"09"
                FUNCTION TRIM(FIND-DESC(L-I)) X"09" "END"
                INTO L-OUT
            END-STRING
            PERFORM J-WRITE-OUT
        END-IF
    END-PERFORM
    PERFORM VARYING L-I FROM 1 BY 1 UNTIL L-I > RCPT-COUNT
        IF L-I > SV-RCPT-COUNT
            MOVE SPACES TO L-OUT
            STRING "RECEIPT" X"09"
                FUNCTION TRIM(RCPT-ID(L-I)) X"09"
                FUNCTION TRIM(RCPT-TXN-ID(L-I)) X"09"
                FUNCTION TRIM(RCPT-REF(L-I)) X"09"
                FUNCTION TRIM(RCPT-STATUS(L-I)) X"09"
                FUNCTION TRIM(RCPT-DATE(L-I)) X"09" "END"
                INTO L-OUT
            END-STRING
            PERFORM J-WRITE-OUT
        END-IF
    END-PERFORM
    CLOSE JOURNAL-FILE.

J-WRITE-OUT.
    MOVE L-OUT TO JOURNAL-REC
    WRITE JOURNAL-REC
    IF L-STATUS NOT = "00"
        MOVE "JOURNAL-WRITE-FAILED" TO WS-ERROR-CODE
        MOVE WS-JOURNAL-PATH TO WS-ERROR-DETAIL
    END-IF.
END PROGRAM CARTO-JOURNAL.

*> =================================================================
*> CARTO-ACCOUNTS: account/authorization validation of pending
*> records, per-account balances from ACTIVE postings, chart
*> and expenditure views. Cross-unit postings (posting unit
*> other than the account's unit) and postings without an
*> AUTHORIZED authorization record are rejected here.
*> =================================================================
IDENTIFICATION DIVISION.
PROGRAM-ID. CARTO-ACCOUNTS IS COMMON PROGRAM.
DATA DIVISION.
WORKING-STORAGE SECTION.
01 L-I                          PIC 9(9) COMP.
01 L-J                          PIC 9(9) COMP.
01 L-K                          PIC 9(9) COMP.
01 L-ROW                        PIC 9(9) COMP.
01 L-FOUND                      PIC X.
PROCEDURE DIVISION.
ACCOUNTS-MAIN.
    EVALUATE WS-MODE
        WHEN "VALIDATE-PENDING"
            PERFORM A-VALIDATE
        WHEN "COMPUTE-BALANCES"
            PERFORM A-BALANCES
        WHEN "BUILD-CHART"
            PERFORM A-CHART
        WHEN "BUILD-EXPENDITURE"
            PERFORM A-EXPENDITURE
        WHEN OTHER
            MOVE "BAD-MODE" TO WS-ERROR-CODE
            MOVE WS-MODE TO WS-ERROR-DETAIL
    END-EVALUATE
    GOBACK.

A-VALIDATE.
    PERFORM VARYING L-I FROM 1 BY 1 UNTIL L-I > ACCT-COUNT
        OR WS-ERROR-CODE NOT = SPACES
        IF L-I > SV-ACCT-COUNT
            PERFORM VARYING L-J FROM 1 BY 1 UNTIL L-J >= L-I
                OR WS-ERROR-CODE NOT = SPACES
                IF ACCT-ID(L-J) = ACCT-ID(L-I)
                    MOVE "DUPLICATE-ACCOUNT" TO WS-ERROR-CODE
                    MOVE ACCT-ID(L-I) TO WS-ERROR-DETAIL
                END-IF
            END-PERFORM
        END-IF
    END-PERFORM
    PERFORM VARYING L-I FROM 1 BY 1 UNTIL L-I > AUTH-COUNT
        OR WS-ERROR-CODE NOT = SPACES
        IF L-I > SV-AUTH-COUNT
            PERFORM VARYING L-J FROM 1 BY 1 UNTIL L-J >= L-I
                OR WS-ERROR-CODE NOT = SPACES
                IF AUTH-ID(L-J) = AUTH-ID(L-I)
                    MOVE "DUPLICATE-AUTHORIZATION"
                        TO WS-ERROR-CODE
                    MOVE AUTH-ID(L-I) TO WS-ERROR-DETAIL
                END-IF
            END-PERFORM
        END-IF
    END-PERFORM
    PERFORM VARYING L-I FROM 1 BY 1 UNTIL L-I > POST-COUNT
        OR WS-ERROR-CODE NOT = SPACES
        IF L-I > SV-POST-COUNT
            PERFORM A-VALIDATE-POSTING
        END-IF
    END-PERFORM.

A-VALIDATE-POSTING.
*> Duplicate transaction: id already present in the journal.
    PERFORM VARYING L-J FROM 1 BY 1 UNTIL L-J > SV-POST-COUNT
        OR WS-ERROR-CODE NOT = SPACES
        IF POST-TXN-ID(L-J) = POST-TXN-ID(L-I)
            MOVE "DUPLICATE-TXN" TO WS-ERROR-CODE
            MOVE POST-TXN-ID(L-I) TO WS-ERROR-DETAIL
        END-IF
    END-PERFORM
    IF WS-ERROR-CODE NOT = SPACES
        EXIT PARAGRAPH
    END-IF
*> Account must exist and the posting unit must match it.
    MOVE 0 TO L-K
    PERFORM VARYING L-J FROM 1 BY 1 UNTIL L-J > ACCT-COUNT
        IF ACCT-ID(L-J) = POST-ACCOUNT(L-I)
            MOVE L-J TO L-K
        END-IF
    END-PERFORM
    IF L-K = 0
        MOVE "ACCOUNT-NOT-FOUND" TO WS-ERROR-CODE
        MOVE POST-ACCOUNT(L-I) TO WS-ERROR-DETAIL
        EXIT PARAGRAPH
    END-IF
    IF POST-UNIT(L-I) NOT = ACCT-UNIT(L-K)
        MOVE "UNIT-MISMATCH" TO WS-ERROR-CODE
        STRING FUNCTION TRIM(POST-TXN-ID(L-I)) " posting-unit="
            FUNCTION TRIM(POST-UNIT(L-I)) " account-unit="
            FUNCTION TRIM(ACCT-UNIT(L-K))
            INTO WS-ERROR-DETAIL
        END-STRING
        EXIT PARAGRAPH
    END-IF
*> Authorization record required, status AUTHORIZED.
    MOVE "N" TO L-FOUND
    PERFORM VARYING L-J FROM 1 BY 1 UNTIL L-J > AUTH-COUNT
        IF AUTH-ID(L-J) = POST-AUTH-ID(L-I)
           AND AUTH-STATUS(L-J) = "AUTHORIZED"
            MOVE "Y" TO L-FOUND
        END-IF
    END-PERFORM
    IF L-FOUND NOT = "Y"
        MOVE "UNAUTHORIZED" TO WS-ERROR-CODE
        STRING FUNCTION TRIM(POST-TXN-ID(L-I)) " auth="
            FUNCTION TRIM(POST-AUTH-ID(L-I))
            INTO WS-ERROR-DETAIL
        END-STRING
    END-IF.

A-BALANCES.
    PERFORM VARYING L-I FROM 1 BY 1 UNTIL L-I > 256
        MOVE 0 TO AB-D-TOT(L-I) AB-C-TOT(L-I) AB-BALANCE(L-I)
    END-PERFORM
    PERFORM VARYING L-I FROM 1 BY 1 UNTIL L-I > POST-COUNT
        OR WS-ERROR-CODE NOT = SPACES
        IF POST-STATUS(L-I) = "ACTIVE"
            MOVE 0 TO L-K
            PERFORM VARYING L-J FROM 1 BY 1 UNTIL L-J > ACCT-COUNT
                IF ACCT-ID(L-J) = POST-ACCOUNT(L-I)
                    MOVE L-J TO L-K
                END-IF
            END-PERFORM
            IF L-K = 0
                MOVE "ACCOUNT-NOT-FOUND" TO WS-ERROR-CODE
                MOVE POST-ACCOUNT(L-I) TO WS-ERROR-DETAIL
            ELSE
                IF POST-SIDE(L-I) = "D"
                    ADD POST-MINOR(L-I) TO AB-D-TOT(L-K)
                        ON SIZE ERROR
                            MOVE "OVERFLOW" TO WS-ERROR-CODE
                            MOVE POST-ACCOUNT(L-I)
                                TO WS-ERROR-DETAIL
                    END-ADD
                ELSE
                    ADD POST-MINOR(L-I) TO AB-C-TOT(L-K)
                        ON SIZE ERROR
                            MOVE "OVERFLOW" TO WS-ERROR-CODE
                            MOVE POST-ACCOUNT(L-I)
                                TO WS-ERROR-DETAIL
                    END-ADD
                END-IF
            END-IF
        END-IF
    END-PERFORM
    PERFORM VARYING L-I FROM 1 BY 1 UNTIL L-I > ACCT-COUNT
        OR WS-ERROR-CODE NOT = SPACES
        COMPUTE AB-BALANCE(L-I) = AB-D-TOT(L-I) - AB-C-TOT(L-I)
            ON SIZE ERROR
                MOVE "OVERFLOW" TO WS-ERROR-CODE
                MOVE ACCT-ID(L-I) TO WS-ERROR-DETAIL
        END-COMPUTE
    END-PERFORM.

A-CHART.
    MOVE 7 TO RPT-COL-COUNT
    MOVE "account" TO RPT-HEADER(1)
    MOVE "name" TO RPT-HEADER(2)
    MOVE "unit" TO RPT-HEADER(3)
    MOVE "type" TO RPT-HEADER(4)
    MOVE "debit" TO RPT-HEADER(5)
    MOVE "credit" TO RPT-HEADER(6)
    MOVE "balance" TO RPT-HEADER(7)
    PERFORM VARYING L-I FROM 1 BY 1 UNTIL L-I > ACCT-COUNT
        ADD 1 TO RPT-ROW-COUNT
        MOVE RPT-ROW-COUNT TO L-ROW
        MOVE ACCT-ID(L-I) TO RPT-CELL(L-ROW, 1)
        MOVE ACCT-NAME(L-I) TO RPT-CELL(L-ROW, 2)
        MOVE ACCT-UNIT(L-I) TO RPT-CELL(L-ROW, 3)
        MOVE ACCT-TYPE(L-I) TO RPT-CELL(L-ROW, 4)
        MOVE AB-D-TOT(L-I) TO WS-FMT-VAL
        MOVE "FMT-INT" TO WS-MODE
        CALL "CARTO-STATEMENTS"
        MOVE WS-FMT-STR TO RPT-CELL(L-ROW, 5)
        MOVE AB-C-TOT(L-I) TO WS-FMT-VAL
        MOVE "FMT-INT" TO WS-MODE
        CALL "CARTO-STATEMENTS"
        MOVE WS-FMT-STR TO RPT-CELL(L-ROW, 6)
        MOVE AB-BALANCE(L-I) TO WS-FMT-VAL
        MOVE "FMT-INT" TO WS-MODE
        CALL "CARTO-STATEMENTS"
        MOVE WS-FMT-STR TO RPT-CELL(L-ROW, 7)
    END-PERFORM.

A-EXPENDITURE.
    MOVE 6 TO RPT-COL-COUNT
    MOVE "account" TO RPT-HEADER(1)
    MOVE "name" TO RPT-HEADER(2)
    MOVE "unit" TO RPT-HEADER(3)
    MOVE "debit" TO RPT-HEADER(4)
    MOVE "credit" TO RPT-HEADER(5)
    MOVE "balance" TO RPT-HEADER(6)
    PERFORM VARYING L-I FROM 1 BY 1 UNTIL L-I > ACCT-COUNT
        IF ACCT-TYPE(L-I) = "EXPENSE"
            ADD 1 TO RPT-ROW-COUNT
            MOVE RPT-ROW-COUNT TO L-ROW
            MOVE ACCT-ID(L-I) TO RPT-CELL(L-ROW, 1)
            MOVE ACCT-NAME(L-I) TO RPT-CELL(L-ROW, 2)
            MOVE ACCT-UNIT(L-I) TO RPT-CELL(L-ROW, 3)
            MOVE AB-D-TOT(L-I) TO WS-FMT-VAL
            MOVE "FMT-INT" TO WS-MODE
            CALL "CARTO-STATEMENTS"
            MOVE WS-FMT-STR TO RPT-CELL(L-ROW, 4)
            MOVE AB-C-TOT(L-I) TO WS-FMT-VAL
            MOVE "FMT-INT" TO WS-MODE
            CALL "CARTO-STATEMENTS"
            MOVE WS-FMT-STR TO RPT-CELL(L-ROW, 5)
            MOVE AB-BALANCE(L-I) TO WS-FMT-VAL
            MOVE "FMT-INT" TO WS-MODE
            CALL "CARTO-STATEMENTS"
            MOVE WS-FMT-STR TO RPT-CELL(L-ROW, 6)
        END-IF
    END-PERFORM.
END PROGRAM CARTO-ACCOUNTS.

*> =================================================================
*> CARTO-CLAIMS: pending claim validation (duplicate id,
*> account exists, unit matches account) and docket rows.
*> =================================================================
IDENTIFICATION DIVISION.
PROGRAM-ID. CARTO-CLAIMS IS COMMON PROGRAM.
DATA DIVISION.
WORKING-STORAGE SECTION.
01 L-I                          PIC 9(9) COMP.
01 L-J                          PIC 9(9) COMP.
01 L-K                          PIC 9(9) COMP.
01 L-ROW                        PIC 9(9) COMP.
PROCEDURE DIVISION.
CLAIMS-MAIN.
    EVALUATE WS-MODE
        WHEN "VALIDATE-PENDING"
            PERFORM C-VALIDATE
        WHEN "BUILD-DOCKET-CLAIMS"
            PERFORM C-DOCKET
        WHEN OTHER
            MOVE "BAD-MODE" TO WS-ERROR-CODE
            MOVE WS-MODE TO WS-ERROR-DETAIL
    END-EVALUATE
    GOBACK.

C-VALIDATE.
    PERFORM VARYING L-I FROM 1 BY 1 UNTIL L-I > CLAIM-COUNT
        OR WS-ERROR-CODE NOT = SPACES
        IF L-I > SV-CLAIM-COUNT
            PERFORM VARYING L-J FROM 1 BY 1 UNTIL L-J >= L-I
                OR WS-ERROR-CODE NOT = SPACES
                IF CLAIM-ID(L-J) = CLAIM-ID(L-I)
                    MOVE "DUPLICATE-CLAIM" TO WS-ERROR-CODE
                    MOVE CLAIM-ID(L-I) TO WS-ERROR-DETAIL
                END-IF
            END-PERFORM
            IF WS-ERROR-CODE = SPACES
                MOVE 0 TO L-K
                PERFORM VARYING L-J FROM 1 BY 1
                    UNTIL L-J > ACCT-COUNT
                    IF ACCT-ID(L-J) = CLAIM-ACCOUNT(L-I)
                        MOVE L-J TO L-K
                    END-IF
                END-PERFORM
                IF L-K = 0
                    MOVE "ACCOUNT-NOT-FOUND" TO WS-ERROR-CODE
                    MOVE CLAIM-ACCOUNT(L-I) TO WS-ERROR-DETAIL
                ELSE
                    IF CLAIM-UNIT(L-I) NOT = ACCT-UNIT(L-K)
                        MOVE "UNIT-MISMATCH" TO WS-ERROR-CODE
                        MOVE CLAIM-ID(L-I) TO WS-ERROR-DETAIL
                    END-IF
                END-IF
            END-IF
        END-IF
    END-PERFORM.

C-DOCKET.
    MOVE 7 TO RPT-COL-COUNT
    MOVE "kind" TO RPT-HEADER(1)
    MOVE "id" TO RPT-HEADER(2)
    MOVE "ref" TO RPT-HEADER(3)
    MOVE "unit" TO RPT-HEADER(4)
    MOVE "amount" TO RPT-HEADER(5)
    MOVE "status" TO RPT-HEADER(6)
    MOVE "date" TO RPT-HEADER(7)
    PERFORM VARYING L-I FROM 1 BY 1 UNTIL L-I > CLAIM-COUNT
        ADD 1 TO RPT-ROW-COUNT
        MOVE RPT-ROW-COUNT TO L-ROW
        MOVE "CLAIM" TO RPT-CELL(L-ROW, 1)
        MOVE CLAIM-ID(L-I) TO RPT-CELL(L-ROW, 2)
        MOVE CLAIM-ACCOUNT(L-I) TO RPT-CELL(L-ROW, 3)
        MOVE CLAIM-UNIT(L-I) TO RPT-CELL(L-ROW, 4)
        MOVE CLAIM-MINOR(L-I) TO WS-FMT-VAL
        MOVE "FMT-INT" TO WS-MODE
        CALL "CARTO-STATEMENTS"
        MOVE WS-FMT-STR TO RPT-CELL(L-ROW, 5)
        MOVE CLAIM-STATUS(L-I) TO RPT-CELL(L-ROW, 6)
        MOVE "-" TO RPT-CELL(L-ROW, 7)
    END-PERFORM.
END PROGRAM CARTO-CLAIMS.

*> =================================================================
*> CARTO-NOTICES: pending notice validation (duplicate id,
*> named claim must exist) and docket rows.
*> =================================================================
IDENTIFICATION DIVISION.
PROGRAM-ID. CARTO-NOTICES IS COMMON PROGRAM.
DATA DIVISION.
WORKING-STORAGE SECTION.
01 L-I                          PIC 9(9) COMP.
01 L-J                          PIC 9(9) COMP.
01 L-ROW                        PIC 9(9) COMP.
01 L-FOUND                      PIC X.
PROCEDURE DIVISION.
NOTICES-MAIN.
    EVALUATE WS-MODE
        WHEN "VALIDATE-PENDING"
            PERFORM N-VALIDATE
        WHEN "BUILD-DOCKET-NOTICES"
            PERFORM N-DOCKET
        WHEN OTHER
            MOVE "BAD-MODE" TO WS-ERROR-CODE
            MOVE WS-MODE TO WS-ERROR-DETAIL
    END-EVALUATE
    GOBACK.

N-VALIDATE.
    PERFORM VARYING L-I FROM 1 BY 1 UNTIL L-I > NOTICE-COUNT
        OR WS-ERROR-CODE NOT = SPACES
        IF L-I > SV-NOTICE-COUNT
            PERFORM VARYING L-J FROM 1 BY 1 UNTIL L-J >= L-I
                OR WS-ERROR-CODE NOT = SPACES
                IF NOTICE-ID(L-J) = NOTICE-ID(L-I)
                    MOVE "DUPLICATE-NOTICE" TO WS-ERROR-CODE
                    MOVE NOTICE-ID(L-I) TO WS-ERROR-DETAIL
                END-IF
            END-PERFORM
            IF WS-ERROR-CODE = SPACES
                MOVE "N" TO L-FOUND
                PERFORM VARYING L-J FROM 1 BY 1
                    UNTIL L-J > CLAIM-COUNT
                    IF CLAIM-ID(L-J) = NOTICE-CLAIM-ID(L-I)
                        MOVE "Y" TO L-FOUND
                    END-IF
                END-PERFORM
                IF L-FOUND NOT = "Y"
                    MOVE "CLAIM-NOT-FOUND" TO WS-ERROR-CODE
                    MOVE NOTICE-CLAIM-ID(L-I)
                        TO WS-ERROR-DETAIL
                END-IF
            END-IF
        END-IF
    END-PERFORM.

N-DOCKET.
    IF RPT-COL-COUNT = 0
        MOVE 7 TO RPT-COL-COUNT
        MOVE "kind" TO RPT-HEADER(1)
        MOVE "id" TO RPT-HEADER(2)
        MOVE "ref" TO RPT-HEADER(3)
        MOVE "unit" TO RPT-HEADER(4)
        MOVE "amount" TO RPT-HEADER(5)
        MOVE "status" TO RPT-HEADER(6)
        MOVE "date" TO RPT-HEADER(7)
    END-IF
    PERFORM VARYING L-I FROM 1 BY 1 UNTIL L-I > NOTICE-COUNT
        ADD 1 TO RPT-ROW-COUNT
        MOVE RPT-ROW-COUNT TO L-ROW
        MOVE "NOTICE" TO RPT-CELL(L-ROW, 1)
        MOVE NOTICE-ID(L-I) TO RPT-CELL(L-ROW, 2)
        MOVE NOTICE-CLAIM-ID(L-I) TO RPT-CELL(L-ROW, 3)
        MOVE NOTICE-RECIPIENT(L-I) TO RPT-CELL(L-ROW, 4)
        MOVE "-" TO RPT-CELL(L-ROW, 5)
        MOVE NOTICE-STATUS(L-I) TO RPT-CELL(L-ROW, 6)
        MOVE NOTICE-DATE(L-I) TO RPT-CELL(L-ROW, 7)
    END-PERFORM.
END PROGRAM CARTO-NOTICES.

*> =================================================================
*> CARTO-RECONCILIATION: per-transaction debit=credit balance
*> check for pending imports (single unit per transaction,
*> at least two postings, ON SIZE ERROR overflow rejection),
*> derived transaction/unit tables for reporting, trial
*> balance per unit, and closing view. A journal transaction
*> that is unbalanced (interrupted append) is marked
*> INCOMPLETE-REJECTED and excluded from every balance.
*> =================================================================
IDENTIFICATION DIVISION.
PROGRAM-ID. CARTO-RECONCILIATION IS COMMON PROGRAM.
DATA DIVISION.
WORKING-STORAGE SECTION.
01 L-I                          PIC 9(9) COMP.
01 L-J                          PIC 9(9) COMP.
01 L-K                          PIC 9(9) COMP.
01 L-ROW                        PIC 9(9) COMP.
01 L-FROM                       PIC 9(9) COMP.
01 L-TO                         PIC 9(9) COMP.
01 L-STRICT                     PIC X.
01 L-DIFF                       PIC S9(18) COMP-3.
01 L-REV                        PIC S9(18) COMP-3.
01 L-EXP                        PIC S9(18) COMP-3.
01 L-NET                        PIC S9(18) COMP-3.
01 L-D-STR                      PIC X(32).
01 L-C-STR                      PIC X(32).
PROCEDURE DIVISION.
RECON-MAIN.
    EVALUATE WS-MODE
        WHEN "CHECK-PENDING"
            PERFORM R-CHECK-PENDING
        WHEN "BUILD-ALL"
            PERFORM R-BUILD-ALL
        WHEN "BUILD-TRIAL"
            PERFORM R-TRIAL
        WHEN "BUILD-CLOSING"
            PERFORM R-CLOSING
        WHEN OTHER
            MOVE "BAD-MODE" TO WS-ERROR-CODE
            MOVE WS-MODE TO WS-ERROR-DETAIL
    END-EVALUATE
    GOBACK.

R-BUILD-TXN.
    MOVE 0 TO TXN-COUNT
    PERFORM VARYING L-I FROM L-FROM BY 1 UNTIL L-I > L-TO
        OR WS-ERROR-CODE NOT = SPACES
        MOVE 0 TO L-K
        PERFORM VARYING L-J FROM 1 BY 1 UNTIL L-J > TXN-COUNT
            IF TXN-ID(L-J) = POST-TXN-ID(L-I)
                MOVE L-J TO L-K
            END-IF
        END-PERFORM
        IF L-K = 0
            IF TXN-COUNT >= 2048
                MOVE "TABLE-OVERFLOW" TO WS-ERROR-CODE
                MOVE "TRANSACTION" TO WS-ERROR-DETAIL
            ELSE
                ADD 1 TO TXN-COUNT
                MOVE TXN-COUNT TO L-K
                MOVE POST-TXN-ID(L-I) TO TXN-ID(L-K)
                MOVE POST-DATE(L-I) TO TXN-DATE(L-K)
                MOVE POST-AUTH-ID(L-I) TO TXN-AUTH-ID(L-K)
                MOVE POST-MEMO(L-I) TO TXN-MEMO(L-K)
                MOVE "ACTIVE" TO TXN-STATUS(L-K)
                MOVE 0 TO TXN-D-TOT(L-K) TXN-C-TOT(L-K)
                MOVE POST-UNIT(L-I) TO TXN-UNIT-X(L-K)
                MOVE 0 TO TXN-POST-N(L-K)
            END-IF
        END-IF
        IF WS-ERROR-CODE = SPACES
            IF POST-UNIT(L-I) NOT = TXN-UNIT-X(L-K)
                IF L-STRICT = "Y"
                    MOVE "UNIT-MISMATCH" TO WS-ERROR-CODE
                    STRING FUNCTION TRIM(POST-TXN-ID(L-I))
                        " mixed-units "
                        FUNCTION TRIM(TXN-UNIT-X(L-K)) "/"
                        FUNCTION TRIM(POST-UNIT(L-I))
                        INTO WS-ERROR-DETAIL
                    END-STRING
                ELSE
                    MOVE "INCOMPLETE-REJECTED" TO TXN-STATUS(L-K)
                END-IF
            END-IF
            ADD 1 TO TXN-POST-N(L-K)
            IF POST-SIDE(L-I) = "D"
                ADD POST-MINOR(L-I) TO TXN-D-TOT(L-K)
                    ON SIZE ERROR
                        MOVE "OVERFLOW" TO WS-ERROR-CODE
                        MOVE POST-TXN-ID(L-I) TO WS-ERROR-DETAIL
                END-ADD
            ELSE
                ADD POST-MINOR(L-I) TO TXN-C-TOT(L-K)
                    ON SIZE ERROR
                        MOVE "OVERFLOW" TO WS-ERROR-CODE
                        MOVE POST-TXN-ID(L-I) TO WS-ERROR-DETAIL
                END-ADD
            END-IF
        END-IF
    END-PERFORM.

R-CHECK-PENDING.
    COMPUTE L-FROM = SV-POST-COUNT + 1 END-COMPUTE
    MOVE POST-COUNT TO L-TO
    MOVE "Y" TO L-STRICT
    PERFORM R-BUILD-TXN
    PERFORM VARYING L-J FROM 1 BY 1 UNTIL L-J > TXN-COUNT
        OR WS-ERROR-CODE NOT = SPACES
        IF TXN-POST-N(L-J) < 2
            MOVE "UNBALANCED" TO WS-ERROR-CODE
            STRING FUNCTION TRIM(TXN-ID(L-J))
                " single-posting"
                INTO WS-ERROR-DETAIL
            END-STRING
        ELSE
            IF TXN-D-TOT(L-J) NOT = TXN-C-TOT(L-J)
                MOVE TXN-D-TOT(L-J) TO WS-FMT-VAL
                MOVE "FMT-INT" TO WS-MODE
                CALL "CARTO-STATEMENTS"
                MOVE WS-FMT-STR TO L-D-STR
                MOVE TXN-C-TOT(L-J) TO WS-FMT-VAL
                MOVE "FMT-INT" TO WS-MODE
                CALL "CARTO-STATEMENTS"
                MOVE WS-FMT-STR TO L-C-STR
                MOVE "UNBALANCED" TO WS-ERROR-CODE
                STRING FUNCTION TRIM(TXN-ID(L-J))
                    " debit=" FUNCTION TRIM(L-D-STR)
                    " credit=" FUNCTION TRIM(L-C-STR)
                    INTO WS-ERROR-DETAIL
                END-STRING
            END-IF
        END-IF
    END-PERFORM.

R-BUILD-ALL.
    MOVE 1 TO L-FROM
    MOVE POST-COUNT TO L-TO
    MOVE "N" TO L-STRICT
    PERFORM R-BUILD-TXN
    IF WS-ERROR-CODE NOT = SPACES
        EXIT PARAGRAPH
    END-IF
    MOVE 0 TO WS-INCOMPLETE-COUNT
    PERFORM VARYING L-J FROM 1 BY 1 UNTIL L-J > TXN-COUNT
        IF TXN-D-TOT(L-J) NOT = TXN-C-TOT(L-J)
           OR TXN-POST-N(L-J) < 2
           OR TXN-STATUS(L-J) = "INCOMPLETE-REJECTED"
            MOVE "INCOMPLETE-REJECTED" TO TXN-STATUS(L-J)
            ADD 1 TO WS-INCOMPLETE-COUNT
        END-IF
    END-PERFORM
    PERFORM VARYING L-I FROM 1 BY 1 UNTIL L-I > POST-COUNT
        MOVE "ACTIVE" TO POST-STATUS(L-I)
        PERFORM VARYING L-J FROM 1 BY 1 UNTIL L-J > TXN-COUNT
            IF TXN-ID(L-J) = POST-TXN-ID(L-I)
               AND TXN-STATUS(L-J) = "INCOMPLETE-REJECTED"
                MOVE "INCOMPLETE-REJECTED" TO POST-STATUS(L-I)
            END-IF
        END-PERFORM
    END-PERFORM
*> Trial totals per unit over ACTIVE postings only.
    MOVE 0 TO UNIT-COUNT
    PERFORM VARYING L-I FROM 1 BY 1 UNTIL L-I > POST-COUNT
        OR WS-ERROR-CODE NOT = SPACES
        IF POST-STATUS(L-I) = "ACTIVE"
            MOVE 0 TO L-K
            PERFORM VARYING L-J FROM 1 BY 1 UNTIL L-J > UNIT-COUNT
                IF UNIT-NAME(L-J) = POST-UNIT(L-I)
                    MOVE L-J TO L-K
                END-IF
            END-PERFORM
            IF L-K = 0
                IF UNIT-COUNT >= 64
                    MOVE "TABLE-OVERFLOW" TO WS-ERROR-CODE
                    MOVE "UNIT" TO WS-ERROR-DETAIL
                ELSE
                    ADD 1 TO UNIT-COUNT
                    MOVE UNIT-COUNT TO L-K
                    MOVE POST-UNIT(L-I) TO UNIT-NAME(L-K)
                    MOVE 0 TO UNIT-D-TOT(L-K) UNIT-C-TOT(L-K)
                END-IF
            END-IF
            IF WS-ERROR-CODE = SPACES
                IF POST-SIDE(L-I) = "D"
                    ADD POST-MINOR(L-I) TO UNIT-D-TOT(L-K)
                        ON SIZE ERROR
                            MOVE "OVERFLOW" TO WS-ERROR-CODE
                            MOVE POST-UNIT(L-I)
                                TO WS-ERROR-DETAIL
                    END-ADD
                ELSE
                    ADD POST-MINOR(L-I) TO UNIT-C-TOT(L-K)
                        ON SIZE ERROR
                            MOVE "OVERFLOW" TO WS-ERROR-CODE
                            MOVE POST-UNIT(L-I)
                                TO WS-ERROR-DETAIL
                    END-ADD
                END-IF
            END-IF
        END-IF
    END-PERFORM.

R-TRIAL.
    MOVE 5 TO RPT-COL-COUNT
    MOVE "unit" TO RPT-HEADER(1)
    MOVE "debit" TO RPT-HEADER(2)
    MOVE "credit" TO RPT-HEADER(3)
    MOVE "difference" TO RPT-HEADER(4)
    MOVE "status" TO RPT-HEADER(5)
    PERFORM VARYING L-I FROM 1 BY 1 UNTIL L-I > UNIT-COUNT
        ADD 1 TO RPT-ROW-COUNT
        MOVE RPT-ROW-COUNT TO L-ROW
        MOVE UNIT-NAME(L-I) TO RPT-CELL(L-ROW, 1)
        MOVE UNIT-D-TOT(L-I) TO WS-FMT-VAL
        MOVE "FMT-INT" TO WS-MODE
        CALL "CARTO-STATEMENTS"
        MOVE WS-FMT-STR TO RPT-CELL(L-ROW, 2)
        MOVE UNIT-C-TOT(L-I) TO WS-FMT-VAL
        MOVE "FMT-INT" TO WS-MODE
        CALL "CARTO-STATEMENTS"
        MOVE WS-FMT-STR TO RPT-CELL(L-ROW, 3)
        COMPUTE L-DIFF = UNIT-D-TOT(L-I) - UNIT-C-TOT(L-I)
            ON SIZE ERROR MOVE 0 TO L-DIFF
        END-COMPUTE
        MOVE L-DIFF TO WS-FMT-VAL
        MOVE "FMT-INT" TO WS-MODE
        CALL "CARTO-STATEMENTS"
        MOVE WS-FMT-STR TO RPT-CELL(L-ROW, 4)
        IF L-DIFF = 0
            MOVE "BALANCED" TO RPT-CELL(L-ROW, 5)
        ELSE
            MOVE "DIFFERENCE" TO RPT-CELL(L-ROW, 5)
        END-IF
    END-PERFORM.

R-CLOSING.
    MOVE 5 TO RPT-COL-COUNT
    MOVE "unit" TO RPT-HEADER(1)
    MOVE "revenue" TO RPT-HEADER(2)
    MOVE "expenditure" TO RPT-HEADER(3)
    MOVE "net-to-equity" TO RPT-HEADER(4)
    MOVE "status" TO RPT-HEADER(5)
    PERFORM VARYING L-I FROM 1 BY 1 UNTIL L-I > UNIT-COUNT
        OR WS-ERROR-CODE NOT = SPACES
        MOVE 0 TO L-REV L-EXP L-NET
        PERFORM VARYING L-J FROM 1 BY 1 UNTIL L-J > ACCT-COUNT
            OR WS-ERROR-CODE NOT = SPACES
            IF ACCT-UNIT(L-J) = UNIT-NAME(L-I)
                IF ACCT-TYPE(L-J) = "REVENUE"
                    COMPUTE L-REV = L-REV - AB-BALANCE(L-J)
                        ON SIZE ERROR
                            MOVE "OVERFLOW" TO WS-ERROR-CODE
                            MOVE UNIT-NAME(L-I)
                                TO WS-ERROR-DETAIL
                    END-COMPUTE
                END-IF
                IF ACCT-TYPE(L-J) = "EXPENSE"
                    COMPUTE L-EXP = L-EXP + AB-BALANCE(L-J)
                        ON SIZE ERROR
                            MOVE "OVERFLOW" TO WS-ERROR-CODE
                            MOVE UNIT-NAME(L-I)
                                TO WS-ERROR-DETAIL
                    END-COMPUTE
                END-IF
            END-IF
        END-PERFORM
        COMPUTE L-NET = L-REV - L-EXP
            ON SIZE ERROR
                MOVE "OVERFLOW" TO WS-ERROR-CODE
                MOVE UNIT-NAME(L-I) TO WS-ERROR-DETAIL
        END-COMPUTE
        IF WS-ERROR-CODE = SPACES
            ADD 1 TO RPT-ROW-COUNT
            MOVE RPT-ROW-COUNT TO L-ROW
            MOVE UNIT-NAME(L-I) TO RPT-CELL(L-ROW, 1)
            MOVE L-REV TO WS-FMT-VAL
            MOVE "FMT-INT" TO WS-MODE
            CALL "CARTO-STATEMENTS"
            MOVE WS-FMT-STR TO RPT-CELL(L-ROW, 2)
            MOVE L-EXP TO WS-FMT-VAL
            MOVE "FMT-INT" TO WS-MODE
            CALL "CARTO-STATEMENTS"
            MOVE WS-FMT-STR TO RPT-CELL(L-ROW, 3)
            MOVE L-NET TO WS-FMT-VAL
            MOVE "FMT-INT" TO WS-MODE
            CALL "CARTO-STATEMENTS"
            MOVE WS-FMT-STR TO RPT-CELL(L-ROW, 4)
            MOVE "CLOSES-TO-EQUITY" TO RPT-CELL(L-ROW, 5)
        END-IF
    END-PERFORM.
END PROGRAM CARTO-RECONCILIATION.

*> =================================================================
*> CARTO-STATEMENTS: account statement rows (with running
*> balance, ON SIZE ERROR checked), exact integer formatting,
*> and emission of the report row table as FIXED, TSV, CSV,
*> XML, or HTML. CSV quoting and XML/HTML escaping are done
*> character by character here.
*> =================================================================
IDENTIFICATION DIVISION.
PROGRAM-ID. CARTO-STATEMENTS IS COMMON PROGRAM.
DATA DIVISION.
WORKING-STORAGE SECTION.
01 L-I                          PIC 9(9) COMP.
01 L-J                          PIC 9(9) COMP.
01 L-K                          PIC 9(9) COMP.
01 L-ROW                        PIC 9(9) COMP.
01 L-EDIT                       PIC -ZZZZZZZZZZZZZZZZZZ9.
01 L-FI                         PIC 9(9) COMP.
01 L-FK                         PIC 9(9) COMP.
01 L-RUN-BAL                    PIC S9(18) COMP-3.
01 L-OUT                        PIC X(4096).
01 L-OPOS                       PIC 9(9) COMP.
01 L-CELL                       PIC X(96).
01 L-CELL-LEN                   PIC 9(9) COMP.
01 L-ESC                        PIC X(512).
01 L-EPOS                       PIC 9(9) COMP.
01 L-TEXT                       PIC X(512).
01 L-TEXT-LEN                   PIC 9(9) COMP.
01 L-CH                         PIC X.
PROCEDURE DIVISION.
STATEMENTS-MAIN.
    EVALUATE WS-MODE
        WHEN "FMT-INT"
            PERFORM S-FMT-INT
        WHEN "BUILD-STATEMENT"
            PERFORM S-BUILD-STATEMENT
        WHEN "EMIT"
            PERFORM S-EMIT
        WHEN OTHER
            MOVE "BAD-MODE" TO WS-ERROR-CODE
            MOVE WS-MODE TO WS-ERROR-DETAIL
    END-EVALUATE
    GOBACK.

S-FMT-INT.
    MOVE WS-FMT-VAL TO L-EDIT
    MOVE SPACES TO WS-FMT-STR
    MOVE 1 TO L-FK
    PERFORM VARYING L-FI FROM 1 BY 1
        UNTIL L-FI > FUNCTION LENGTH(L-EDIT)
        IF L-EDIT(L-FI:1) NOT = SPACE
            MOVE L-EDIT(L-FI:1) TO WS-FMT-STR(L-FK:1)
            ADD 1 TO L-FK
        END-IF
    END-PERFORM.

S-BUILD-STATEMENT.
    MOVE 7 TO RPT-COL-COUNT
    MOVE "txn" TO RPT-HEADER(1)
    MOVE "date" TO RPT-HEADER(2)
    MOVE "side" TO RPT-HEADER(3)
    MOVE "minor" TO RPT-HEADER(4)
    MOVE "unit" TO RPT-HEADER(5)
    MOVE "running-balance" TO RPT-HEADER(6)
    MOVE "memo" TO RPT-HEADER(7)
    MOVE 0 TO L-RUN-BAL
    PERFORM VARYING L-I FROM 1 BY 1 UNTIL L-I > POST-COUNT
        OR WS-ERROR-CODE NOT = SPACES
        IF POST-ACCOUNT(L-I) = WS-ARG1(1:32)
           AND POST-STATUS(L-I) = "ACTIVE"
            IF POST-SIDE(L-I) = "D"
                ADD POST-MINOR(L-I) TO L-RUN-BAL
                    ON SIZE ERROR
                        MOVE "OVERFLOW" TO WS-ERROR-CODE
                        MOVE POST-ACCOUNT(L-I)
                            TO WS-ERROR-DETAIL
                END-ADD
            ELSE
                SUBTRACT POST-MINOR(L-I) FROM L-RUN-BAL
                    ON SIZE ERROR
                        MOVE "OVERFLOW" TO WS-ERROR-CODE
                        MOVE POST-ACCOUNT(L-I)
                            TO WS-ERROR-DETAIL
                END-SUBTRACT
            END-IF
            IF WS-ERROR-CODE = SPACES
                ADD 1 TO RPT-ROW-COUNT
                MOVE RPT-ROW-COUNT TO L-ROW
                MOVE POST-TXN-ID(L-I) TO RPT-CELL(L-ROW, 1)
                MOVE POST-DATE(L-I) TO RPT-CELL(L-ROW, 2)
                MOVE POST-SIDE(L-I) TO RPT-CELL(L-ROW, 3)
                MOVE POST-MINOR(L-I) TO WS-FMT-VAL
                PERFORM S-FMT-INT
                MOVE WS-FMT-STR TO RPT-CELL(L-ROW, 4)
                MOVE POST-UNIT(L-I) TO RPT-CELL(L-ROW, 5)
                MOVE L-RUN-BAL TO WS-FMT-VAL
                PERFORM S-FMT-INT
                MOVE WS-FMT-STR TO RPT-CELL(L-ROW, 6)
                MOVE POST-MEMO(L-I) TO RPT-CELL(L-ROW, 7)
            END-IF
        END-IF
    END-PERFORM
    IF WS-ERROR-CODE = SPACES
        ADD 1 TO RPT-ROW-COUNT
        MOVE RPT-ROW-COUNT TO L-ROW
        MOVE "TOTAL" TO RPT-CELL(L-ROW, 1)
        MOVE "-" TO RPT-CELL(L-ROW, 2)
        MOVE "-" TO RPT-CELL(L-ROW, 3)
        MOVE "-" TO RPT-CELL(L-ROW, 4)
        MOVE "-" TO RPT-CELL(L-ROW, 5)
        MOVE L-RUN-BAL TO WS-FMT-VAL
        PERFORM S-FMT-INT
        MOVE WS-FMT-STR TO RPT-CELL(L-ROW, 6)
        MOVE WS-ARG1 TO RPT-CELL(L-ROW, 7)
    END-IF.

*> ---- emit helpers ----
S-CELL-LEN-CALC.
    MOVE 96 TO L-CELL-LEN
    PERFORM UNTIL L-CELL-LEN = 0
        OR L-CELL(L-CELL-LEN:1) NOT = SPACE
        SUBTRACT 1 FROM L-CELL-LEN
    END-PERFORM.

S-APPEND.
*> Append L-TEXT(1:L-TEXT-LEN) to L-OUT at L-OPOS.
    IF L-TEXT-LEN > 0
        MOVE L-TEXT(1:L-TEXT-LEN) TO L-OUT(L-OPOS:L-TEXT-LEN)
        ADD L-TEXT-LEN TO L-OPOS
    END-IF.

S-APPEND-CELL-RAW.
    PERFORM S-CELL-LEN-CALC
    IF L-CELL-LEN > 0
        MOVE L-CELL(1:L-CELL-LEN) TO L-OUT(L-OPOS:L-CELL-LEN)
        ADD L-CELL-LEN TO L-OPOS
    END-IF.

S-ESCAPE-MARKUP.
*> L-CELL -> L-ESC with & < > " ' escaped; L-EPOS past end.
    PERFORM S-CELL-LEN-CALC
    MOVE SPACES TO L-ESC
    MOVE 1 TO L-EPOS
    PERFORM VARYING L-K FROM 1 BY 1 UNTIL L-K > L-CELL-LEN
        MOVE L-CELL(L-K:1) TO L-CH
        EVALUATE L-CH
            WHEN "&"
                MOVE "&amp;" TO L-ESC(L-EPOS:5)
                ADD 5 TO L-EPOS
            WHEN "<"
                MOVE "&lt;" TO L-ESC(L-EPOS:4)
                ADD 4 TO L-EPOS
            WHEN ">"
                MOVE "&gt;" TO L-ESC(L-EPOS:4)
                ADD 4 TO L-EPOS
            WHEN '"'
                MOVE "&quot;" TO L-ESC(L-EPOS:6)
                ADD 6 TO L-EPOS
            WHEN "'"
                MOVE "&apos;" TO L-ESC(L-EPOS:6)
                ADD 6 TO L-EPOS
            WHEN OTHER
                MOVE L-CH TO L-ESC(L-EPOS:1)
                ADD 1 TO L-EPOS
        END-EVALUATE
    END-PERFORM.

S-APPEND-CELL-MARKUP.
    PERFORM S-ESCAPE-MARKUP
    COMPUTE L-TEXT-LEN = L-EPOS - 1 END-COMPUTE
    IF L-TEXT-LEN > 0
        MOVE L-ESC(1:L-TEXT-LEN) TO L-OUT(L-OPOS:L-TEXT-LEN)
        ADD L-TEXT-LEN TO L-OPOS
    END-IF.

S-APPEND-CELL-CSV.
    PERFORM S-CELL-LEN-CALC
    MOVE '"' TO L-OUT(L-OPOS:1)
    ADD 1 TO L-OPOS
    PERFORM VARYING L-K FROM 1 BY 1 UNTIL L-K > L-CELL-LEN
        IF L-CELL(L-K:1) = '"'
            MOVE '""' TO L-OUT(L-OPOS:2)
            ADD 2 TO L-OPOS
        ELSE
            MOVE L-CELL(L-K:1) TO L-OUT(L-OPOS:1)
            ADD 1 TO L-OPOS
        END-IF
    END-PERFORM
    MOVE '"' TO L-OUT(L-OPOS:1)
    ADD 1 TO L-OPOS.

S-EMIT.
    EVALUATE WS-FORMAT
        WHEN "FIXED"
            PERFORM S-EMIT-FIXED
        WHEN "TSV"
            PERFORM S-EMIT-DELIMITED
        WHEN "CSV"
            PERFORM S-EMIT-DELIMITED
        WHEN "XML"
            PERFORM S-EMIT-XML
        WHEN "HTML"
            PERFORM S-EMIT-HTML
    END-EVALUATE.

S-EMIT-FIXED.
    DISPLAY "VIEW " FUNCTION TRIM(WS-VIEW)
    MOVE SPACES TO L-OUT
    MOVE 1 TO L-OPOS
    PERFORM VARYING L-J FROM 1 BY 1 UNTIL L-J > RPT-COL-COUNT
        MOVE RPT-HEADER(L-J) TO L-CELL
        MOVE L-CELL(1:24) TO L-OUT(L-OPOS:24)
        ADD 25 TO L-OPOS
    END-PERFORM
    DISPLAY FUNCTION TRIM(L-OUT)
    PERFORM VARYING L-I FROM 1 BY 1 UNTIL L-I > RPT-ROW-COUNT
        MOVE SPACES TO L-OUT
        MOVE 1 TO L-OPOS
        PERFORM VARYING L-J FROM 1 BY 1 UNTIL L-J > RPT-COL-COUNT
            MOVE RPT-CELL(L-I, L-J) TO L-CELL
            MOVE L-CELL(1:24) TO L-OUT(L-OPOS:24)
            ADD 25 TO L-OPOS
        END-PERFORM
        DISPLAY FUNCTION TRIM(L-OUT)
    END-PERFORM.

S-EMIT-DELIMITED.
    MOVE SPACES TO L-OUT
    MOVE 1 TO L-OPOS
    PERFORM VARYING L-J FROM 1 BY 1 UNTIL L-J > RPT-COL-COUNT
        IF L-J > 1
            IF WS-FORMAT = "TSV"
                MOVE X"09" TO L-OUT(L-OPOS:1)
            ELSE
                MOVE "," TO L-OUT(L-OPOS:1)
            END-IF
            ADD 1 TO L-OPOS
        END-IF
        MOVE RPT-HEADER(L-J) TO L-CELL
        IF WS-FORMAT = "TSV"
            PERFORM S-APPEND-CELL-RAW
        ELSE
            PERFORM S-APPEND-CELL-CSV
        END-IF
    END-PERFORM
    DISPLAY FUNCTION TRIM(L-OUT)
    PERFORM VARYING L-I FROM 1 BY 1 UNTIL L-I > RPT-ROW-COUNT
        MOVE SPACES TO L-OUT
        MOVE 1 TO L-OPOS
        PERFORM VARYING L-J FROM 1 BY 1 UNTIL L-J > RPT-COL-COUNT
            IF L-J > 1
                IF WS-FORMAT = "TSV"
                    MOVE X"09" TO L-OUT(L-OPOS:1)
                ELSE
                    MOVE "," TO L-OUT(L-OPOS:1)
                END-IF
                ADD 1 TO L-OPOS
            END-IF
            MOVE RPT-CELL(L-I, L-J) TO L-CELL
            IF WS-FORMAT = "TSV"
                PERFORM S-APPEND-CELL-RAW
            ELSE
                PERFORM S-APPEND-CELL-CSV
            END-IF
        END-PERFORM
        DISPLAY FUNCTION TRIM(L-OUT)
    END-PERFORM.

S-EMIT-XML.
    DISPLAY '<?xml version="1.0" encoding="UTF-8"?>'
    MOVE SPACES TO L-OUT
    MOVE 1 TO L-OPOS
    MOVE '<report view="' TO L-TEXT
    MOVE 14 TO L-TEXT-LEN
    PERFORM S-APPEND
    MOVE WS-VIEW TO L-CELL
    PERFORM S-APPEND-CELL-MARKUP
    MOVE '">' TO L-TEXT
    MOVE 2 TO L-TEXT-LEN
    PERFORM S-APPEND
    DISPLAY FUNCTION TRIM(L-OUT)
    MOVE SPACES TO L-OUT
    MOVE 1 TO L-OPOS
    MOVE "<columns>" TO L-TEXT
    MOVE 9 TO L-TEXT-LEN
    PERFORM S-APPEND
    PERFORM VARYING L-J FROM 1 BY 1 UNTIL L-J > RPT-COL-COUNT
        MOVE "<column>" TO L-TEXT
        MOVE 8 TO L-TEXT-LEN
        PERFORM S-APPEND
        MOVE RPT-HEADER(L-J) TO L-CELL
        PERFORM S-APPEND-CELL-MARKUP
        MOVE "</column>" TO L-TEXT
        MOVE 9 TO L-TEXT-LEN
        PERFORM S-APPEND
    END-PERFORM
    MOVE "</columns>" TO L-TEXT
    MOVE 10 TO L-TEXT-LEN
    PERFORM S-APPEND
    DISPLAY FUNCTION TRIM(L-OUT)
    PERFORM VARYING L-I FROM 1 BY 1 UNTIL L-I > RPT-ROW-COUNT
        MOVE SPACES TO L-OUT
        MOVE 1 TO L-OPOS
        MOVE "<row>" TO L-TEXT
        MOVE 5 TO L-TEXT-LEN
        PERFORM S-APPEND
        PERFORM VARYING L-J FROM 1 BY 1 UNTIL L-J > RPT-COL-COUNT
            MOVE "<cell>" TO L-TEXT
            MOVE 6 TO L-TEXT-LEN
            PERFORM S-APPEND
            MOVE RPT-CELL(L-I, L-J) TO L-CELL
            PERFORM S-APPEND-CELL-MARKUP
            MOVE "</cell>" TO L-TEXT
            MOVE 7 TO L-TEXT-LEN
            PERFORM S-APPEND
        END-PERFORM
        MOVE "</row>" TO L-TEXT
        MOVE 6 TO L-TEXT-LEN
        PERFORM S-APPEND
        DISPLAY FUNCTION TRIM(L-OUT)
    END-PERFORM
    DISPLAY "</report>".

S-EMIT-HTML.
    DISPLAY "<table>"
    MOVE SPACES TO L-OUT
    MOVE 1 TO L-OPOS
    MOVE "<caption>" TO L-TEXT
    MOVE 9 TO L-TEXT-LEN
    PERFORM S-APPEND
    MOVE WS-VIEW TO L-CELL
    PERFORM S-APPEND-CELL-MARKUP
    MOVE "</caption>" TO L-TEXT
    MOVE 10 TO L-TEXT-LEN
    PERFORM S-APPEND
    DISPLAY FUNCTION TRIM(L-OUT)
    MOVE SPACES TO L-OUT
    MOVE 1 TO L-OPOS
    MOVE "<thead><tr>" TO L-TEXT
    MOVE 11 TO L-TEXT-LEN
    PERFORM S-APPEND
    PERFORM VARYING L-J FROM 1 BY 1 UNTIL L-J > RPT-COL-COUNT
        MOVE "<th>" TO L-TEXT
        MOVE 4 TO L-TEXT-LEN
        PERFORM S-APPEND
        MOVE RPT-HEADER(L-J) TO L-CELL
        PERFORM S-APPEND-CELL-MARKUP
        MOVE "</th>" TO L-TEXT
        MOVE 5 TO L-TEXT-LEN
        PERFORM S-APPEND
    END-PERFORM
    MOVE "</tr></thead>" TO L-TEXT
    MOVE 13 TO L-TEXT-LEN
    PERFORM S-APPEND
    DISPLAY FUNCTION TRIM(L-OUT)
    DISPLAY "<tbody>"
    PERFORM VARYING L-I FROM 1 BY 1 UNTIL L-I > RPT-ROW-COUNT
        MOVE SPACES TO L-OUT
        MOVE 1 TO L-OPOS
        MOVE "<tr>" TO L-TEXT
        MOVE 4 TO L-TEXT-LEN
        PERFORM S-APPEND
        PERFORM VARYING L-J FROM 1 BY 1 UNTIL L-J > RPT-COL-COUNT
            MOVE "<td>" TO L-TEXT
            MOVE 4 TO L-TEXT-LEN
            PERFORM S-APPEND
            MOVE RPT-CELL(L-I, L-J) TO L-CELL
            PERFORM S-APPEND-CELL-MARKUP
            MOVE "</td>" TO L-TEXT
            MOVE 5 TO L-TEXT-LEN
            PERFORM S-APPEND
        END-PERFORM
        MOVE "</tr>" TO L-TEXT
        MOVE 5 TO L-TEXT-LEN
        PERFORM S-APPEND
        DISPLAY FUNCTION TRIM(L-OUT)
    END-PERFORM
    DISPLAY "</tbody>"
    DISPLAY "</table>".
END PROGRAM CARTO-STATEMENTS.

*> =================================================================
*> CARTO-RECEIPT-REGISTER: pending receipt / execution-credit /
*> examination-finding validation (duplicate ids, named
*> transaction and account must exist, unit must match the
*> account, severity must be a known level) and the
*> proof-portfolio, artifact, and examination views.
*> Receipt references are recorded verbatim; a reference is
*> not treated as verification of anything.
*> =================================================================
IDENTIFICATION DIVISION.
PROGRAM-ID. CARTO-RECEIPT-REGISTER IS COMMON PROGRAM.
DATA DIVISION.
WORKING-STORAGE SECTION.
01 L-I                          PIC 9(9) COMP.
01 L-J                          PIC 9(9) COMP.
01 L-K                          PIC 9(9) COMP.
01 L-ROW                        PIC 9(9) COMP.
01 L-FOUND                      PIC X.
PROCEDURE DIVISION.
REGISTER-MAIN.
    EVALUATE WS-MODE
        WHEN "VALIDATE-PENDING"
            PERFORM G-VALIDATE
        WHEN "BUILD-PROOF"
            PERFORM G-PROOF
        WHEN "BUILD-ARTIFACT"
            PERFORM G-ARTIFACT
        WHEN "BUILD-EXAMINATION"
            PERFORM G-EXAMINATION
        WHEN OTHER
            MOVE "BAD-MODE" TO WS-ERROR-CODE
            MOVE WS-MODE TO WS-ERROR-DETAIL
    END-EVALUATE
    GOBACK.

G-VALIDATE.
    PERFORM VARYING L-I FROM 1 BY 1 UNTIL L-I > RCPT-COUNT
        OR WS-ERROR-CODE NOT = SPACES
        IF L-I > SV-RCPT-COUNT
            PERFORM VARYING L-J FROM 1 BY 1 UNTIL L-J >= L-I
                OR WS-ERROR-CODE NOT = SPACES
                IF RCPT-ID(L-J) = RCPT-ID(L-I)
                    MOVE "DUPLICATE-RECEIPT" TO WS-ERROR-CODE
                    MOVE RCPT-ID(L-I) TO WS-ERROR-DETAIL
                END-IF
            END-PERFORM
            IF WS-ERROR-CODE = SPACES
                MOVE "N" TO L-FOUND
                PERFORM VARYING L-J FROM 1 BY 1
                    UNTIL L-J > POST-COUNT
                    IF POST-TXN-ID(L-J) = RCPT-TXN-ID(L-I)
                        MOVE "Y" TO L-FOUND
                    END-IF
                END-PERFORM
                IF L-FOUND NOT = "Y"
                    MOVE "TXN-NOT-FOUND" TO WS-ERROR-CODE
                    MOVE RCPT-TXN-ID(L-I) TO WS-ERROR-DETAIL
                END-IF
            END-IF
        END-IF
    END-PERFORM
    PERFORM VARYING L-I FROM 1 BY 1 UNTIL L-I > CRED-COUNT
        OR WS-ERROR-CODE NOT = SPACES
        IF L-I > SV-CRED-COUNT
            PERFORM VARYING L-J FROM 1 BY 1 UNTIL L-J >= L-I
                OR WS-ERROR-CODE NOT = SPACES
                IF CRED-ID(L-J) = CRED-ID(L-I)
                    MOVE "DUPLICATE-CREDIT" TO WS-ERROR-CODE
                    MOVE CRED-ID(L-I) TO WS-ERROR-DETAIL
                END-IF
            END-PERFORM
            IF WS-ERROR-CODE = SPACES
                MOVE "N" TO L-FOUND
                PERFORM VARYING L-J FROM 1 BY 1
                    UNTIL L-J > POST-COUNT
                    IF POST-TXN-ID(L-J) = CRED-TXN-ID(L-I)
                        MOVE "Y" TO L-FOUND
                    END-IF
                END-PERFORM
                IF L-FOUND NOT = "Y"
                    MOVE "TXN-NOT-FOUND" TO WS-ERROR-CODE
                    MOVE CRED-TXN-ID(L-I) TO WS-ERROR-DETAIL
                END-IF
            END-IF
            IF WS-ERROR-CODE = SPACES
                MOVE 0 TO L-K
                PERFORM VARYING L-J FROM 1 BY 1
                    UNTIL L-J > ACCT-COUNT
                    IF ACCT-ID(L-J) = CRED-ACCOUNT(L-I)
                        MOVE L-J TO L-K
                    END-IF
                END-PERFORM
                IF L-K = 0
                    MOVE "ACCOUNT-NOT-FOUND" TO WS-ERROR-CODE
                    MOVE CRED-ACCOUNT(L-I) TO WS-ERROR-DETAIL
                ELSE
                    IF CRED-UNIT(L-I) NOT = ACCT-UNIT(L-K)
                        MOVE "UNIT-MISMATCH" TO WS-ERROR-CODE
                        MOVE CRED-ID(L-I) TO WS-ERROR-DETAIL
                    END-IF
                END-IF
            END-IF
        END-IF
    END-PERFORM
    PERFORM VARYING L-I FROM 1 BY 1 UNTIL L-I > FIND-COUNT
        OR WS-ERROR-CODE NOT = SPACES
        IF L-I > SV-FIND-COUNT
            PERFORM VARYING L-J FROM 1 BY 1 UNTIL L-J >= L-I
                OR WS-ERROR-CODE NOT = SPACES
                IF FIND-ID(L-J) = FIND-ID(L-I)
                    MOVE "DUPLICATE-FINDING" TO WS-ERROR-CODE
                    MOVE FIND-ID(L-I) TO WS-ERROR-DETAIL
                END-IF
            END-PERFORM
            IF WS-ERROR-CODE = SPACES
                IF FIND-SEVERITY(L-I) NOT = "INFO"
                   AND FIND-SEVERITY(L-I) NOT = "LOW"
                   AND FIND-SEVERITY(L-I) NOT = "MEDIUM"
                   AND FIND-SEVERITY(L-I) NOT = "HIGH"
                   AND FIND-SEVERITY(L-I) NOT = "CRITICAL"
                    MOVE "BAD-SEVERITY" TO WS-ERROR-CODE
                    MOVE FIND-ID(L-I) TO WS-ERROR-DETAIL
                END-IF
            END-IF
        END-IF
    END-PERFORM.

G-PROOF.
    MOVE 7 TO RPT-COL-COUNT
    MOVE "kind" TO RPT-HEADER(1)
    MOVE "id" TO RPT-HEADER(2)
    MOVE "account" TO RPT-HEADER(3)
    MOVE "unit" TO RPT-HEADER(4)
    MOVE "amount" TO RPT-HEADER(5)
    MOVE "status" TO RPT-HEADER(6)
    MOVE "ref" TO RPT-HEADER(7)
    PERFORM VARYING L-I FROM 1 BY 1 UNTIL L-I > CRED-COUNT
        ADD 1 TO RPT-ROW-COUNT
        MOVE RPT-ROW-COUNT TO L-ROW
        MOVE "EXECUTION-CREDIT" TO RPT-CELL(L-ROW, 1)
        MOVE CRED-ID(L-I) TO RPT-CELL(L-ROW, 2)
        MOVE CRED-ACCOUNT(L-I) TO RPT-CELL(L-ROW, 3)
        MOVE CRED-UNIT(L-I) TO RPT-CELL(L-ROW, 4)
        MOVE CRED-MINOR(L-I) TO WS-FMT-VAL
        MOVE "FMT-INT" TO WS-MODE
        CALL "CARTO-STATEMENTS"
        MOVE WS-FMT-STR TO RPT-CELL(L-ROW, 5)
        MOVE CRED-STATUS(L-I) TO RPT-CELL(L-ROW, 6)
        MOVE CRED-TXN-ID(L-I) TO RPT-CELL(L-ROW, 7)
    END-PERFORM
    PERFORM VARYING L-I FROM 1 BY 1 UNTIL L-I > ACCT-COUNT
        IF ACCT-TYPE(L-I) = "PROOF"
            ADD 1 TO RPT-ROW-COUNT
            MOVE RPT-ROW-COUNT TO L-ROW
            MOVE "PROOF-ACCOUNT" TO RPT-CELL(L-ROW, 1)
            MOVE ACCT-ID(L-I) TO RPT-CELL(L-ROW, 2)
            MOVE ACCT-ID(L-I) TO RPT-CELL(L-ROW, 3)
            MOVE ACCT-UNIT(L-I) TO RPT-CELL(L-ROW, 4)
            MOVE AB-BALANCE(L-I) TO WS-FMT-VAL
            MOVE "FMT-INT" TO WS-MODE
            CALL "CARTO-STATEMENTS"
            MOVE WS-FMT-STR TO RPT-CELL(L-ROW, 5)
            MOVE ACCT-TYPE(L-I) TO RPT-CELL(L-ROW, 6)
            MOVE ACCT-NAME(L-I) TO RPT-CELL(L-ROW, 7)
        END-IF
    END-PERFORM.

G-ARTIFACT.
    MOVE 6 TO RPT-COL-COUNT
    MOVE "kind" TO RPT-HEADER(1)
    MOVE "id" TO RPT-HEADER(2)
    MOVE "ref" TO RPT-HEADER(3)
    MOVE "status" TO RPT-HEADER(4)
    MOVE "date" TO RPT-HEADER(5)
    MOVE "amount" TO RPT-HEADER(6)
    PERFORM VARYING L-I FROM 1 BY 1 UNTIL L-I > RCPT-COUNT
        ADD 1 TO RPT-ROW-COUNT
        MOVE RPT-ROW-COUNT TO L-ROW
        MOVE "RECEIPT" TO RPT-CELL(L-ROW, 1)
        MOVE RCPT-ID(L-I) TO RPT-CELL(L-ROW, 2)
        MOVE RCPT-REF(L-I) TO RPT-CELL(L-ROW, 3)
        MOVE RCPT-STATUS(L-I) TO RPT-CELL(L-ROW, 4)
        MOVE RCPT-DATE(L-I) TO RPT-CELL(L-ROW, 5)
        MOVE "-" TO RPT-CELL(L-ROW, 6)
    END-PERFORM
    PERFORM VARYING L-I FROM 1 BY 1 UNTIL L-I > ACCT-COUNT
        IF ACCT-TYPE(L-I) = "ARTIFACT"
            ADD 1 TO RPT-ROW-COUNT
            MOVE RPT-ROW-COUNT TO L-ROW
            MOVE "ARTIFACT-ACCOUNT" TO RPT-CELL(L-ROW, 1)
            MOVE ACCT-ID(L-I) TO RPT-CELL(L-ROW, 2)
            MOVE ACCT-NAME(L-I) TO RPT-CELL(L-ROW, 3)
            MOVE ACCT-TYPE(L-I) TO RPT-CELL(L-ROW, 4)
            MOVE "-" TO RPT-CELL(L-ROW, 5)
            MOVE AB-BALANCE(L-I) TO WS-FMT-VAL
            MOVE "FMT-INT" TO WS-MODE
            CALL "CARTO-STATEMENTS"
            MOVE WS-FMT-STR TO RPT-CELL(L-ROW, 6)
        END-IF
    END-PERFORM.

G-EXAMINATION.
    MOVE 4 TO RPT-COL-COUNT
    MOVE "id" TO RPT-HEADER(1)
    MOVE "severity" TO RPT-HEADER(2)
    MOVE "status" TO RPT-HEADER(3)
    MOVE "description" TO RPT-HEADER(4)
    PERFORM VARYING L-I FROM 1 BY 1 UNTIL L-I > FIND-COUNT
        ADD 1 TO RPT-ROW-COUNT
        MOVE RPT-ROW-COUNT TO L-ROW
        MOVE FIND-ID(L-I) TO RPT-CELL(L-ROW, 1)
        MOVE FIND-SEVERITY(L-I) TO RPT-CELL(L-ROW, 2)
        MOVE FIND-STATUS(L-I) TO RPT-CELL(L-ROW, 3)
        MOVE FIND-DESC(L-I) TO RPT-CELL(L-ROW, 4)
    END-PERFORM.
END PROGRAM CARTO-RECEIPT-REGISTER.
END PROGRAM CARTO-DSPY-LEDGER.
