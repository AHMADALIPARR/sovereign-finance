       >>SOURCE FORMAT FREE
*> =================================================================
*> deed-statement -- deed-boxed statement / trial / check program.
*> Replacement for the Perl ledger/statement script class.  Records
*> are read from the TSV file named on the command line; every
*> reported number is computed from those records, none hardcoded.
*>
*> Usage:
*>   deed-statement check     <records.tsv>
*>   deed-statement statement <records.tsv>
*>   deed-statement trial     <records.tsv>
*>
*> Records (TAB separated, final END record required):
*>   DEED    id digest vector verdict authority
*>   AUTH    id authorizer scope status deed_id deed_digest
*>   ACCT    id name unit type
*>   POST    txn date account D|C minor num den unit auth memo
*>   FINDING id severity status examiner remediator closer
*>           deed_id deed_digest remark
*>   END
*>
*> Money: exact integer minor units S9(18) COMP-3; rational num/den
*> preserved verbatim and emitted as RATIONAL lines by check mode
*> for the SF Haskell bridge (arbitrary precision lives there).
*> Decimal, exponent, signed-minor, empty and over-width fields are
*> rejected, never coerced or truncated.  Accumulation uses
*> ON SIZE ERROR: overflow is REJECTED, never wrapped.
*> A statement commits only under an authenticated-deed reference:
*> DEED present, authority=active, vector=111111, verdict=1, and
*> every AUTH/FINDING deed reference matching id+digest.  COBOL
*> checks references; it does not verify signatures.
*> Trial-balance-zero is reported only when established: END seen,
*> at least one posting, every transaction balanced in minor units
*> in a single unit.  Empty input is NOT_ESTABLISHED, never zero.
*> Exit: 0 ok, 2 rejected / not established, 3 usage / I-O error.
*> =================================================================
IDENTIFICATION DIVISION.
PROGRAM-ID. DEED-STATEMENT.

ENVIRONMENT DIVISION.
INPUT-OUTPUT SECTION.
FILE-CONTROL.
    SELECT OPTIONAL IN-FILE ASSIGN TO WS-PATH
        ORGANIZATION IS LINE SEQUENTIAL
        FILE STATUS IS WS-FILE-STATUS.

DATA DIVISION.
FILE SECTION.
FD IN-FILE.
01 IN-REC                       PIC X(2048).

WORKING-STORAGE SECTION.
01 WS-MODE                      PIC X(16).
01 WS-PATH                      PIC X(256).
01 WS-ARG-COUNT                 PIC 9(4) COMP.
01 WS-FILE-STATUS               PIC XX.
01 WS-EOF                       PIC X VALUE "N".
01 WS-END-SEEN                  PIC X VALUE "N".
01 WS-REASON                    PIC X(48).
01 WS-DETAIL                    PIC X(128).
01 TAB-CHAR                     PIC X VALUE X"09".
01 F1                           PIC X(256).
01 F2                           PIC X(256).
01 F3                           PIC X(256).
01 F4                           PIC X(256).
01 F5                           PIC X(256).
01 F6                           PIC X(256).
01 F7                           PIC X(256).
01 F8                           PIC X(256).
01 F9                           PIC X(256).
01 F10                          PIC X(256).
01 F11                          PIC X(256).
01 F12                          PIC X(256).
*> ---- deed (single) ----
01 DEED-COUNT                   PIC 9(4) COMP VALUE 0.
01 DEED-RECORD.
    COPY "DEED".
*> ---- authorizations ----
01 AUTH-COUNT                   PIC 9(4) COMP VALUE 0.
01 AUTH-TABLE.
   05 AUTH-ENTRY OCCURS 128.
      10 A-ID                   PIC X(32).
      10 A-STATUS               PIC X(16).
      10 A-DEED-ID              PIC X(32).
      10 A-DEED-DIGEST          PIC X(64).
*> ---- accounts ----
01 ACCT-COUNT                   PIC 9(4) COMP VALUE 0.
01 ACCT-TABLE.
   05 ACCT-ENTRY OCCURS 128.
      10 C-ID                   PIC X(32).
      10 C-NAME                 PIC X(64).
      10 C-UNIT                 PIC X(16).
      10 C-TYPE                 PIC X(16).
      10 C-DEBIT                PIC S9(18) COMP-3 VALUE 0.
      10 C-CREDIT               PIC S9(18) COMP-3 VALUE 0.
*> ---- postings ----
01 POST-COUNT                   PIC 9(4) COMP VALUE 0.
01 POST-TABLE.
   05 POST-ENTRY OCCURS 512.
      10 P-TXN                  PIC X(32).
      10 P-DATE                 PIC X(10).
      10 P-ACCT                 PIC X(32).
      10 P-SIDE                 PIC X.
      10 P-MINOR                PIC S9(18) COMP-3.
      10 P-NUM                  PIC S9(18) COMP-3.
      10 P-DEN                  PIC 9(18) COMP-3.
      10 P-UNIT                 PIC X(16).
      10 P-AUTH                 PIC X(32).
      10 P-MEMO                 PIC X(64).
*> ---- findings ----
01 FIND-COUNT                   PIC 9(4) COMP VALUE 0.
01 FIND-TABLE.
   05 FIND-ENTRY OCCURS 128.
      10 FI-ID                  PIC X(32).
      10 FI-SEVERITY            PIC X(16).
      10 FI-STATUS              PIC X(16).
      10 FI-EXAMINER            PIC X(32).
      10 FI-REMEDIATOR          PIC X(32).
      10 FI-CLOSER              PIC X(32).
      10 FI-DEED-ID             PIC X(32).
      10 FI-DEED-DIGEST         PIC X(64).
      10 FI-REMARK              PIC X(96).
*> ---- derived transactions ----
01 TXN-COUNT                    PIC 9(4) COMP VALUE 0.
01 TXN-TABLE.
   05 TXN-ENTRY OCCURS 256.
      10 T-ID                   PIC X(32).
      10 T-UNIT                 PIC X(16).
      10 T-DEBIT                PIC S9(18) COMP-3 VALUE 0.
      10 T-CREDIT               PIC S9(18) COMP-3 VALUE 0.
*> ---- scratch ----
01 I                            PIC 9(4) COMP.
01 J                            PIC 9(4) COMP.
01 K                            PIC 9(4) COMP.
01 WS-LEN                       PIC 9(4) COMP.
01 WS-LIMIT                     PIC 9(4) COMP.
01 WS-FIELD                     PIC X(256).
01 WS-PARSE-STR                 PIC X(256).
01 WS-PARSE-VAL                 PIC S9(18) COMP-3.
01 WS-PARSE-OK                  PIC X.
01 WS-SIGN                      PIC S9(4) COMP.
01 WS-DIGIT                     PIC 9(4) COMP.
01 WS-CHAR                      PIC X.
01 WS-FOUND                     PIC X.
01 WS-NET                       PIC S9(18) COMP-3.
01 WS-FMT-VAL                   PIC S9(18) COMP-3.
01 WS-FMT-EDIT                  PIC -ZZZZZZZZZZZZZZZZZ9.
01 WS-FMT-STR                   PIC X(32).
01 WS-BOX                       PIC X(76).
01 WS-LINE-OUT                  PIC X(256).

PROCEDURE DIVISION.
MAIN.
    ACCEPT WS-ARG-COUNT FROM ARGUMENT-NUMBER
    IF WS-ARG-COUNT < 2
        DISPLAY "USAGE: deed-statement check|statement|trial FILE"
        MOVE 3 TO RETURN-CODE
        STOP RUN
    END-IF
    MOVE 1 TO I
    ACCEPT I FROM ARGUMENT-NUMBER
    ACCEPT WS-MODE FROM ARGUMENT-VALUE
    MOVE 2 TO I
    ACCEPT I FROM ARGUMENT-NUMBER
    ACCEPT WS-PATH FROM ARGUMENT-VALUE
    IF WS-MODE NOT = "check" AND WS-MODE NOT = "statement"
       AND WS-MODE NOT = "trial"
        DISPLAY "REJECTED BAD-MODE " FUNCTION TRIM(WS-MODE)
        MOVE 3 TO RETURN-CODE
        STOP RUN
    END-IF
    OPEN INPUT IN-FILE
    IF WS-FILE-STATUS NOT = "00"
        DISPLAY "REJECTED INPUT-NOT-FOUND " FUNCTION TRIM(WS-PATH)
        MOVE 3 TO RETURN-CODE
        STOP RUN
    END-IF
    PERFORM UNTIL WS-EOF = "Y"
        READ IN-FILE
            AT END MOVE "Y" TO WS-EOF
            NOT AT END PERFORM LOAD-RECORD
        END-READ
    END-PERFORM
    CLOSE IN-FILE
    IF WS-END-SEEN NOT = "Y"
        MOVE "INCOMPLETE-REJECTED" TO WS-REASON
        MOVE "missing END sentinel; truncated input is never PASS"
            TO WS-DETAIL
        PERFORM REJECT
    END-IF
    PERFORM VALIDATE-DEED
    PERFORM VALIDATE-AUTHS
    PERFORM VALIDATE-POSTS
    PERFORM VALIDATE-FINDINGS
    PERFORM BUILD-TXNS
    EVALUATE WS-MODE
        WHEN "check"     PERFORM EMIT-CHECK
        WHEN "statement" PERFORM EMIT-STATEMENT
        WHEN "trial"     PERFORM EMIT-TRIAL
    END-EVALUATE
    MOVE 0 TO RETURN-CODE
    STOP RUN.

REJECT.
    DISPLAY "REJECTED " FUNCTION TRIM(WS-REASON) " "
        FUNCTION TRIM(WS-DETAIL)
    MOVE 2 TO RETURN-CODE
    STOP RUN.

*> ---------- field helpers ----------
CHECK-WIDTH.
*> WS-FIELD / WS-LIMIT in; reject if trimmed length exceeds limit.
    COMPUTE WS-LEN = FUNCTION LENGTH(FUNCTION TRIM(WS-FIELD))
    IF WS-LEN > WS-LIMIT OR WS-LEN = 0
        MOVE "OVERWIDTH-OR-EMPTY" TO WS-REASON
        MOVE WS-FIELD TO WS-DETAIL
        PERFORM REJECT
    END-IF.

PARSE-UNSIGNED.
*> WS-PARSE-STR in (digits only, 1..18), WS-PARSE-VAL/OK out.
    MOVE "Y" TO WS-PARSE-OK
    MOVE 0 TO WS-PARSE-VAL
    COMPUTE WS-LEN = FUNCTION LENGTH(FUNCTION TRIM(WS-PARSE-STR))
    IF WS-LEN = 0 OR WS-LEN > 18
        MOVE "N" TO WS-PARSE-OK
    END-IF
    PERFORM VARYING K FROM 1 BY 1 UNTIL K > WS-LEN
        MOVE WS-PARSE-STR(K:1) TO WS-CHAR
        IF WS-CHAR < "0" OR WS-CHAR > "9"
            MOVE "N" TO WS-PARSE-OK
        ELSE
            COMPUTE WS-DIGIT = FUNCTION ORD(WS-CHAR)
                - FUNCTION ORD("0")
            COMPUTE WS-PARSE-VAL = WS-PARSE-VAL * 10 + WS-DIGIT
                ON SIZE ERROR MOVE "N" TO WS-PARSE-OK
            END-COMPUTE
        END-IF
    END-PERFORM.

PARSE-SIGNED.
*> Optional leading '-', then digits; total digits 1..18.
    MOVE 1 TO WS-SIGN
    MOVE WS-PARSE-STR TO WS-FIELD
    IF WS-PARSE-STR(1:1) = "-"
        MOVE -1 TO WS-SIGN
        MOVE SPACES TO WS-PARSE-STR
        MOVE WS-FIELD(2:) TO WS-PARSE-STR
    END-IF
    PERFORM PARSE-UNSIGNED
    IF WS-PARSE-OK = "Y"
        COMPUTE WS-PARSE-VAL = WS-PARSE-VAL * WS-SIGN
    END-IF.

FORMAT-SIGNED.
*> WS-FMT-VAL in, WS-FMT-STR trimmed out.
    MOVE WS-FMT-VAL TO WS-FMT-EDIT
    MOVE FUNCTION TRIM(WS-FMT-EDIT) TO WS-FMT-STR.

*> ---------- load ----------
LOAD-RECORD.
    IF IN-REC = SPACES
        EXIT PARAGRAPH
    END-IF
    IF WS-END-SEEN = "Y"
        MOVE "RECORD-AFTER-END" TO WS-REASON
        MOVE IN-REC TO WS-DETAIL
        PERFORM REJECT
    END-IF
    MOVE SPACES TO F1 F2 F3 F4 F5 F6 F7 F8 F9 F10 F11 F12
    UNSTRING IN-REC DELIMITED BY TAB-CHAR
        INTO F1 F2 F3 F4 F5 F6 F7 F8 F9 F10 F11 F12
    END-UNSTRING
    EVALUATE FUNCTION TRIM(F1)
        WHEN "END"
            MOVE "Y" TO WS-END-SEEN
        WHEN "DEED"    PERFORM LOAD-DEED
        WHEN "AUTH"    PERFORM LOAD-AUTH
        WHEN "ACCT"    PERFORM LOAD-ACCT
        WHEN "POST"    PERFORM LOAD-POST
        WHEN "FINDING" PERFORM LOAD-FINDING
        WHEN OTHER
            MOVE "BAD-RECORD-TYPE" TO WS-REASON
            MOVE F1 TO WS-DETAIL
            PERFORM REJECT
    END-EVALUATE.

LOAD-DEED.
    IF F7 NOT = SPACES
        MOVE "BAD-FIELD-COUNT" TO WS-REASON
        MOVE "DEED" TO WS-DETAIL
        PERFORM REJECT
    END-IF
    ADD 1 TO DEED-COUNT
    MOVE F2 TO WS-FIELD MOVE 32 TO WS-LIMIT PERFORM CHECK-WIDTH
    MOVE F2 TO DEED-ID
    MOVE F3 TO WS-FIELD MOVE 64 TO WS-LIMIT PERFORM CHECK-WIDTH
    MOVE F3 TO DEED-DIGEST
    MOVE F4 TO DEED-VECTOR
    MOVE F5 TO DEED-VERDICT
    MOVE F6 TO DEED-AUTHORITY
    MOVE "RECORDED" TO DEED-STATUS.

LOAD-AUTH.
    IF F8 NOT = SPACES
        MOVE "BAD-FIELD-COUNT" TO WS-REASON
        MOVE "AUTH" TO WS-DETAIL
        PERFORM REJECT
    END-IF
    IF AUTH-COUNT >= 128
        MOVE "TABLE-FULL" TO WS-REASON
        MOVE "AUTH" TO WS-DETAIL
        PERFORM REJECT
    END-IF
    MOVE F2 TO WS-FIELD MOVE 32 TO WS-LIMIT PERFORM CHECK-WIDTH
    PERFORM VARYING I FROM 1 BY 1 UNTIL I > AUTH-COUNT
        IF A-ID(I) = FUNCTION TRIM(F2)
            MOVE "DUPLICATE-AUTH" TO WS-REASON
            MOVE F2 TO WS-DETAIL
            PERFORM REJECT
        END-IF
    END-PERFORM
    ADD 1 TO AUTH-COUNT
    MOVE F2 TO A-ID(AUTH-COUNT)
    MOVE F5 TO A-STATUS(AUTH-COUNT)
    MOVE F6 TO WS-FIELD MOVE 32 TO WS-LIMIT PERFORM CHECK-WIDTH
    MOVE F6 TO A-DEED-ID(AUTH-COUNT)
    MOVE F7 TO WS-FIELD MOVE 64 TO WS-LIMIT PERFORM CHECK-WIDTH
    MOVE F7 TO A-DEED-DIGEST(AUTH-COUNT).

LOAD-ACCT.
    IF F6 NOT = SPACES
        MOVE "BAD-FIELD-COUNT" TO WS-REASON
        MOVE "ACCT" TO WS-DETAIL
        PERFORM REJECT
    END-IF
    IF ACCT-COUNT >= 128
        MOVE "TABLE-FULL" TO WS-REASON
        MOVE "ACCT" TO WS-DETAIL
        PERFORM REJECT
    END-IF
    MOVE F2 TO WS-FIELD MOVE 32 TO WS-LIMIT PERFORM CHECK-WIDTH
    MOVE F3 TO WS-FIELD MOVE 64 TO WS-LIMIT PERFORM CHECK-WIDTH
    MOVE F4 TO WS-FIELD MOVE 16 TO WS-LIMIT PERFORM CHECK-WIDTH
    PERFORM VARYING I FROM 1 BY 1 UNTIL I > ACCT-COUNT
        IF C-ID(I) = FUNCTION TRIM(F2)
            MOVE "DUPLICATE-ACCT" TO WS-REASON
            MOVE F2 TO WS-DETAIL
            PERFORM REJECT
        END-IF
    END-PERFORM
    ADD 1 TO ACCT-COUNT
    MOVE F2 TO C-ID(ACCT-COUNT)
    MOVE F3 TO C-NAME(ACCT-COUNT)
    MOVE F4 TO C-UNIT(ACCT-COUNT)
    MOVE F5 TO C-TYPE(ACCT-COUNT)
    MOVE 0 TO C-DEBIT(ACCT-COUNT) C-CREDIT(ACCT-COUNT).

LOAD-POST.
    IF F12 NOT = SPACES
        MOVE "BAD-FIELD-COUNT" TO WS-REASON
        MOVE "POST" TO WS-DETAIL
        PERFORM REJECT
    END-IF
    IF POST-COUNT >= 512
        MOVE "TABLE-FULL" TO WS-REASON
        MOVE "POST" TO WS-DETAIL
        PERFORM REJECT
    END-IF
    MOVE F2 TO WS-FIELD MOVE 32 TO WS-LIMIT PERFORM CHECK-WIDTH
    MOVE F4 TO WS-FIELD MOVE 32 TO WS-LIMIT PERFORM CHECK-WIDTH
    MOVE F9 TO WS-FIELD MOVE 16 TO WS-LIMIT PERFORM CHECK-WIDTH
    MOVE F10 TO WS-FIELD MOVE 32 TO WS-LIMIT PERFORM CHECK-WIDTH
    MOVE F11 TO WS-FIELD MOVE 64 TO WS-LIMIT PERFORM CHECK-WIDTH
    IF FUNCTION TRIM(F5) NOT = "D" AND FUNCTION TRIM(F5) NOT = "C"
        MOVE "BAD-SIDE" TO WS-REASON
        MOVE F5 TO WS-DETAIL
        PERFORM REJECT
    END-IF
    ADD 1 TO POST-COUNT
    MOVE F2 TO P-TXN(POST-COUNT)
    MOVE F3 TO P-DATE(POST-COUNT)
    MOVE F4 TO P-ACCT(POST-COUNT)
    MOVE FUNCTION TRIM(F5) TO P-SIDE(POST-COUNT)
    MOVE F6 TO WS-PARSE-STR
    PERFORM PARSE-UNSIGNED
    IF WS-PARSE-OK NOT = "Y" OR WS-PARSE-VAL <= 0
        MOVE "BAD-MINOR" TO WS-REASON
        MOVE F6 TO WS-DETAIL
        PERFORM REJECT
    END-IF
    MOVE WS-PARSE-VAL TO P-MINOR(POST-COUNT)
    MOVE F7 TO WS-PARSE-STR
    PERFORM PARSE-SIGNED
    IF WS-PARSE-OK NOT = "Y"
        MOVE "BAD-NUM" TO WS-REASON
        MOVE F7 TO WS-DETAIL
        PERFORM REJECT
    END-IF
    MOVE WS-PARSE-VAL TO P-NUM(POST-COUNT)
    MOVE F8 TO WS-PARSE-STR
    PERFORM PARSE-UNSIGNED
    IF WS-PARSE-OK NOT = "Y" OR WS-PARSE-VAL <= 0
        MOVE "BAD-DEN" TO WS-REASON
        MOVE F8 TO WS-DETAIL
        PERFORM REJECT
    END-IF
    MOVE WS-PARSE-VAL TO P-DEN(POST-COUNT)
    MOVE F9 TO P-UNIT(POST-COUNT)
    MOVE F10 TO P-AUTH(POST-COUNT)
    MOVE F11 TO P-MEMO(POST-COUNT)
*> Exact duplicate posting = duplicate import; never double count.
    PERFORM VARYING I FROM 1 BY 1 UNTIL I >= POST-COUNT
        IF P-TXN(I) = P-TXN(POST-COUNT)
           AND P-ACCT(I) = P-ACCT(POST-COUNT)
           AND P-SIDE(I) = P-SIDE(POST-COUNT)
           AND P-MINOR(I) = P-MINOR(POST-COUNT)
           AND P-NUM(I) = P-NUM(POST-COUNT)
           AND P-DEN(I) = P-DEN(POST-COUNT)
            MOVE "DUPLICATE-POSTING" TO WS-REASON
            MOVE P-TXN(POST-COUNT) TO WS-DETAIL
            PERFORM REJECT
        END-IF
    END-PERFORM.

LOAD-FINDING.
    IF F12 NOT = SPACES
        MOVE "BAD-FIELD-COUNT" TO WS-REASON
        MOVE "FINDING" TO WS-DETAIL
        PERFORM REJECT
    END-IF
    IF FIND-COUNT >= 128
        MOVE "TABLE-FULL" TO WS-REASON
        MOVE "FINDING" TO WS-DETAIL
        PERFORM REJECT
    END-IF
    MOVE F2 TO WS-FIELD MOVE 32 TO WS-LIMIT PERFORM CHECK-WIDTH
    MOVE F11 TO WS-FIELD MOVE 96 TO WS-LIMIT PERFORM CHECK-WIDTH
    ADD 1 TO FIND-COUNT
    MOVE F2 TO FI-ID(FIND-COUNT)
    MOVE F3 TO FI-SEVERITY(FIND-COUNT)
    MOVE F4 TO FI-STATUS(FIND-COUNT)
    MOVE F5 TO FI-EXAMINER(FIND-COUNT)
    MOVE F6 TO FI-REMEDIATOR(FIND-COUNT)
    MOVE F7 TO FI-CLOSER(FIND-COUNT)
    MOVE F8 TO FI-DEED-ID(FIND-COUNT)
    MOVE F9 TO FI-DEED-DIGEST(FIND-COUNT)
    MOVE F10 TO FI-REMARK(FIND-COUNT).
*> F10 is remark, F11 reserved must be empty for FINDING shape:
*> fields are id sev status examiner remediator closer deed digest
*> remark = 10 fields total including the FINDING tag.
    IF F11 NOT = SPACES
        MOVE "BAD-FIELD-COUNT" TO WS-REASON
        MOVE "FINDING" TO WS-DETAIL
        PERFORM REJECT
    END-IF.

*> ---------- validation ----------
VALIDATE-DEED.
    IF DEED-COUNT NOT = 1
        MOVE "DEED-ABSENT-OR-DUPLICATE" TO WS-REASON
        MOVE "exactly one DEED record required" TO WS-DETAIL
        PERFORM REJECT
    END-IF
    COMPUTE WS-LEN = FUNCTION LENGTH(FUNCTION TRIM(DEED-DIGEST))
    IF WS-LEN NOT = 64
        MOVE "DEED-DIGEST-BAD" TO WS-REASON
        MOVE DEED-ID TO WS-DETAIL
        PERFORM REJECT
    END-IF
    PERFORM VARYING K FROM 1 BY 1 UNTIL K > 64
        MOVE DEED-DIGEST(K:1) TO WS-CHAR
        IF NOT ((WS-CHAR >= "0" AND WS-CHAR <= "9")
             OR (WS-CHAR >= "a" AND WS-CHAR <= "f"))
            MOVE "DEED-DIGEST-BAD" TO WS-REASON
            MOVE DEED-ID TO WS-DETAIL
            PERFORM REJECT
        END-IF
    END-PERFORM
    IF FUNCTION TRIM(DEED-AUTHORITY) NOT = "active"
       OR DEED-VECTOR NOT = "111111"
       OR DEED-VERDICT NOT = "1"
        MOVE "DEED-NOT-COMMITTED" TO WS-REASON
        MOVE "draft/inactive/verdict-not-1 deed commits nothing"
            TO WS-DETAIL
        PERFORM REJECT
    END-IF.

VALIDATE-AUTHS.
    PERFORM VARYING I FROM 1 BY 1 UNTIL I > AUTH-COUNT
        IF FUNCTION TRIM(A-DEED-ID(I)) NOT = FUNCTION TRIM(DEED-ID)
           OR FUNCTION TRIM(A-DEED-DIGEST(I))
              NOT = FUNCTION TRIM(DEED-DIGEST)
            MOVE "AUTH-DEED-MISMATCH" TO WS-REASON
            MOVE A-ID(I) TO WS-DETAIL
            PERFORM REJECT
        END-IF
    END-PERFORM.

VALIDATE-POSTS.
    PERFORM VARYING I FROM 1 BY 1 UNTIL I > POST-COUNT
        MOVE "N" TO WS-FOUND
        PERFORM VARYING J FROM 1 BY 1 UNTIL J > ACCT-COUNT
            IF C-ID(J) = P-ACCT(I)
                MOVE "Y" TO WS-FOUND
                IF FUNCTION TRIM(C-UNIT(J))
                   NOT = FUNCTION TRIM(P-UNIT(I))
                    MOVE "UNIT-MISMATCH" TO WS-REASON
                    MOVE P-TXN(I) TO WS-DETAIL
                    PERFORM REJECT
                END-IF
                IF P-SIDE(I) = "D"
                    COMPUTE C-DEBIT(J) = C-DEBIT(J) + P-MINOR(I)
                        ON SIZE ERROR
                            MOVE "OVERFLOW" TO WS-REASON
                            MOVE P-TXN(I) TO WS-DETAIL
                            PERFORM REJECT
                    END-COMPUTE
                ELSE
                    COMPUTE C-CREDIT(J) = C-CREDIT(J) + P-MINOR(I)
                        ON SIZE ERROR
                            MOVE "OVERFLOW" TO WS-REASON
                            MOVE P-TXN(I) TO WS-DETAIL
                            PERFORM REJECT
                    END-COMPUTE
                END-IF
            END-IF
        END-PERFORM
        IF WS-FOUND NOT = "Y"
            MOVE "UNKNOWN-ACCT" TO WS-REASON
            MOVE P-ACCT(I) TO WS-DETAIL
            PERFORM REJECT
        END-IF
        MOVE "N" TO WS-FOUND
        PERFORM VARYING J FROM 1 BY 1 UNTIL J > AUTH-COUNT
            IF A-ID(J) = P-AUTH(I)
                IF FUNCTION TRIM(A-STATUS(J)) = "AUTHORIZED"
                    MOVE "Y" TO WS-FOUND
                END-IF
            END-IF
        END-PERFORM
        IF WS-FOUND NOT = "Y"
            MOVE "UNAUTHORIZED" TO WS-REASON
            MOVE P-AUTH(I) TO WS-DETAIL
            PERFORM REJECT
        END-IF
    END-PERFORM.

VALIDATE-FINDINGS.
    PERFORM VARYING I FROM 1 BY 1 UNTIL I > FIND-COUNT
        IF FUNCTION TRIM(FI-DEED-ID(I)) NOT = FUNCTION TRIM(DEED-ID)
           OR FUNCTION TRIM(FI-DEED-DIGEST(I))
              NOT = FUNCTION TRIM(DEED-DIGEST)
            MOVE "FINDING-DEED-MISMATCH" TO WS-REASON
            MOVE FI-ID(I) TO WS-DETAIL
            PERFORM REJECT
        END-IF
        EVALUATE FUNCTION TRIM(FI-SEVERITY(I))
            WHEN "INFO" WHEN "LOW" WHEN "MEDIUM"
            WHEN "HIGH" WHEN "CRITICAL"
                CONTINUE
            WHEN OTHER
                MOVE "BAD-SEVERITY" TO WS-REASON
                MOVE FI-ID(I) TO WS-DETAIL
                PERFORM REJECT
        END-EVALUATE
        EVALUATE FUNCTION TRIM(FI-STATUS(I))
            WHEN "ISSUED" WHEN "RESPONDED"
                CONTINUE
            WHEN "CLOSED"
                IF FUNCTION TRIM(FI-EXAMINER(I)) = SPACES
                   OR FUNCTION TRIM(FI-CLOSER(I)) = SPACES
                   OR FUNCTION TRIM(FI-EXAMINER(I))
                      = FUNCTION TRIM(FI-REMEDIATOR(I))
                   OR FUNCTION TRIM(FI-CLOSER(I))
                      = FUNCTION TRIM(FI-REMEDIATOR(I))
                    MOVE "FINDING-LIFECYCLE" TO WS-REASON
                    MOVE "closer/examiner must differ from remediator"
                        TO WS-DETAIL
                    PERFORM REJECT
                END-IF
            WHEN OTHER
                MOVE "BAD-FINDING-STATUS" TO WS-REASON
                MOVE FI-ID(I) TO WS-DETAIL
                PERFORM REJECT
        END-EVALUATE
    END-PERFORM.

BUILD-TXNS.
    PERFORM VARYING I FROM 1 BY 1 UNTIL I > POST-COUNT
        MOVE 0 TO J
        PERFORM VARYING K FROM 1 BY 1 UNTIL K > TXN-COUNT
            IF T-ID(K) = P-TXN(I)
                MOVE K TO J
            END-IF
        END-PERFORM
        IF J = 0
            IF TXN-COUNT >= 256
                MOVE "TABLE-FULL" TO WS-REASON
                MOVE "TXN" TO WS-DETAIL
                PERFORM REJECT
            END-IF
            ADD 1 TO TXN-COUNT
            MOVE TXN-COUNT TO J
            MOVE P-TXN(I) TO T-ID(J)
            MOVE P-UNIT(I) TO T-UNIT(J)
            MOVE 0 TO T-DEBIT(J) T-CREDIT(J)
        END-IF
        IF FUNCTION TRIM(T-UNIT(J)) NOT = FUNCTION TRIM(P-UNIT(I))
            MOVE "UNIT-MISMATCH" TO WS-REASON
            MOVE P-TXN(I) TO WS-DETAIL
            PERFORM REJECT
        END-IF
        IF P-SIDE(I) = "D"
            COMPUTE T-DEBIT(J) = T-DEBIT(J) + P-MINOR(I)
                ON SIZE ERROR
                    MOVE "OVERFLOW" TO WS-REASON
                    MOVE P-TXN(I) TO WS-DETAIL
                    PERFORM REJECT
            END-COMPUTE
        ELSE
            COMPUTE T-CREDIT(J) = T-CREDIT(J) + P-MINOR(I)
                ON SIZE ERROR
                    MOVE "OVERFLOW" TO WS-REASON
                    MOVE P-TXN(I) TO WS-DETAIL
                    PERFORM REJECT
            END-COMPUTE
        END-IF
    END-PERFORM
    PERFORM VARYING J FROM 1 BY 1 UNTIL J > TXN-COUNT
        IF T-DEBIT(J) NOT = T-CREDIT(J)
            MOVE "UNBALANCED" TO WS-REASON
            MOVE T-ID(J) TO WS-DETAIL
            PERFORM REJECT
        END-IF
    END-PERFORM.

*> ---------- emit ----------
EMIT-CHECK.
    DISPLAY "ACCEPTED posts=" POST-COUNT " txns=" TXN-COUNT
        " accts=" ACCT-COUNT " findings=" FIND-COUNT
        " deed=" FUNCTION TRIM(DEED-ID)
    PERFORM VARYING I FROM 1 BY 1 UNTIL I > POST-COUNT
        MOVE P-NUM(I) TO WS-FMT-VAL
        PERFORM FORMAT-SIGNED
        MOVE WS-FMT-STR TO WS-LINE-OUT
        MOVE P-DEN(I) TO WS-FMT-VAL
        PERFORM FORMAT-SIGNED
        DISPLAY "RATIONAL" TAB-CHAR FUNCTION TRIM(P-TXN(I))
            TAB-CHAR FUNCTION TRIM(P-UNIT(I))
            TAB-CHAR P-SIDE(I)
            TAB-CHAR FUNCTION TRIM(WS-LINE-OUT)
            TAB-CHAR FUNCTION TRIM(WS-FMT-STR)
    END-PERFORM.

EMIT-TRIAL.
    IF POST-COUNT = 0
        DISPLAY "TRIAL_BALANCE=NOT_ESTABLISHED empty"
        MOVE 2 TO RETURN-CODE
        STOP RUN
    END-IF
    PERFORM VARYING J FROM 1 BY 1 UNTIL J > TXN-COUNT
        COMPUTE WS-NET = T-DEBIT(J) - T-CREDIT(J)
        MOVE WS-NET TO WS-FMT-VAL
        PERFORM FORMAT-SIGNED
        DISPLAY "txn=" FUNCTION TRIM(T-ID(J))
            " unit=" FUNCTION TRIM(T-UNIT(J))
            " net_minor=" FUNCTION TRIM(WS-FMT-STR)
    END-PERFORM
    DISPLAY "TRIAL_BALANCE_ZERO=ESTABLISHED txns=" TXN-COUNT.

BOX-LINE.
    DISPLAY "|" WS-BOX "|"
    MOVE SPACES TO WS-BOX.

EMIT-STATEMENT.
    DISPLAY "+"
        "--------------------------------------------------"
        "--------------------------+"
    MOVE SPACES TO WS-BOX
    STRING " SNAPKITTY TRUST DEED STATEMENT"
        "          constitution v1" DELIMITED BY SIZE
        INTO WS-BOX
    END-STRING
    PERFORM BOX-LINE
    DISPLAY "+"
        "--------------------------------------------------"
        "--------------------------+"
    MOVE SPACES TO WS-BOX
    STRING " deed_id   : " FUNCTION TRIM(DEED-ID)
        DELIMITED BY SIZE INTO WS-BOX
    END-STRING
    PERFORM BOX-LINE
    MOVE SPACES TO WS-BOX
    STRING " digest    : " FUNCTION TRIM(DEED-DIGEST)
        DELIMITED BY SIZE INTO WS-BOX
    END-STRING
    PERFORM BOX-LINE
    MOVE SPACES TO WS-BOX
    STRING " vector    : " DEED-VECTOR
        "   verdict : " DEED-VERDICT
        "   authority : " FUNCTION TRIM(DEED-AUTHORITY)
        DELIMITED BY SIZE INTO WS-BOX
    END-STRING
    PERFORM BOX-LINE
    MOVE SPACES TO WS-BOX
    STRING " production: PRODUCTION_AUTHORIZATION=FALSE"
        DELIMITED BY SIZE INTO WS-BOX
    END-STRING
    PERFORM BOX-LINE
    DISPLAY "+"
        "--------------------------------------------------"
        "--------------------------+"
    PERFORM VARYING J FROM 1 BY 1 UNTIL J > ACCT-COUNT
        MOVE SPACES TO WS-BOX
        STRING " acct " FUNCTION TRIM(C-ID(J))
            " unit " FUNCTION TRIM(C-UNIT(J))
            " " FUNCTION TRIM(C-NAME(J))
            DELIMITED BY SIZE INTO WS-BOX
        END-STRING
        PERFORM BOX-LINE
        MOVE C-DEBIT(J) TO WS-FMT-VAL
        PERFORM FORMAT-SIGNED
        MOVE WS-FMT-STR TO WS-LINE-OUT
        MOVE C-CREDIT(J) TO WS-FMT-VAL
        PERFORM FORMAT-SIGNED
        MOVE SPACES TO WS-BOX
        STRING "   debit_minor=" FUNCTION TRIM(WS-LINE-OUT)
            " credit_minor=" FUNCTION TRIM(WS-FMT-STR)
            DELIMITED BY SIZE INTO WS-BOX
        END-STRING
        PERFORM BOX-LINE
        COMPUTE WS-NET = C-DEBIT(J) - C-CREDIT(J)
        MOVE WS-NET TO WS-FMT-VAL
        PERFORM FORMAT-SIGNED
        MOVE SPACES TO WS-BOX
        STRING "   net_minor=" FUNCTION TRIM(WS-FMT-STR)
            DELIMITED BY SIZE INTO WS-BOX
        END-STRING
        PERFORM BOX-LINE
    END-PERFORM
    PERFORM VARYING I FROM 1 BY 1 UNTIL I > FIND-COUNT
        DISPLAY "+"
            "--------------------------------------------------"
            "--------------------------+"
        MOVE SPACES TO WS-BOX
        STRING " EXAMINATION REMARK  finding "
            FUNCTION TRIM(FI-ID(I))
            DELIMITED BY SIZE INTO WS-BOX
        END-STRING
        PERFORM BOX-LINE
        MOVE SPACES TO WS-BOX
        STRING " severity: " FUNCTION TRIM(FI-SEVERITY(I))
            " status: " FUNCTION TRIM(FI-STATUS(I))
            " examiner: " FUNCTION TRIM(FI-EXAMINER(I))
            DELIMITED BY SIZE INTO WS-BOX
        END-STRING
        PERFORM BOX-LINE
        MOVE SPACES TO WS-BOX
        STRING " remark  : " FUNCTION TRIM(FI-REMARK(I))
            DELIMITED BY SIZE INTO WS-BOX
        END-STRING
        PERFORM BOX-LINE
    END-PERFORM
    DISPLAY "+"
        "--------------------------------------------------"
        "--------------------------+"
    DISPLAY "STATEMENT=DEED_BOXED deed=" FUNCTION TRIM(DEED-ID).
