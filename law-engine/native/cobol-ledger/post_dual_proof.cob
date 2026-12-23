       IDENTIFICATION DIVISION.
       PROGRAM-ID. POST-DUAL-PROOF.

       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT DUAL-JOURNAL
               ASSIGN TO "dual_proof_journal.dat"
               ORGANIZATION IS LINE SEQUENTIAL
               FILE STATUS IS WS-FS.

       DATA DIVISION.
       FILE SECTION.
       FD  DUAL-JOURNAL.
       01  DJ-LINE                   PIC X(512).

       WORKING-STORAGE SECTION.
       01  WS-FS                     PIC X(02).
       01  WS-EXPECTED-PREV-HASH     PIC X(64) VALUE ALL "0".

       COPY "dual_proof_ledger.cpy".

       PROCEDURE DIVISION.
       MAIN-PROC.
           PERFORM LOAD-SAMPLE-DUAL-TX
           PERFORM VERIFY-AND-COMMIT

           IF PROOF-VALID
               MOVE 0 TO RETURN-CODE
               DISPLAY "COMMITTED TX=" DJ-TX-ID
                       " SETTLE=" DC-SETTLE-DEBIT
                       " POW=" DC-POW-DEBIT
                       " HASH=" PW-ENTRY-PROOF-HASH(1:16)
           ELSE
               MOVE DC-STATUS TO RETURN-CODE
               DISPLAY "REJECTED TX=" DJ-TX-ID
                       " CODE=" DC-STATUS
           END-IF
           STOP RUN.

       LOAD-SAMPLE-DUAL-TX.
           MOVE "TX-POW-000001" TO DJ-TX-ID
           MOVE "Y" TO DJ-FINALIZED-FLAG
           MOVE 4 TO DJ-LEG-COUNT

           *> Domain 1: Settlement (exact integer atoms, no float)
           MOVE "SETTLEMENT" TO DJ-LEG-DOMAIN(1)
           MOVE "ACCT-GOV-RESERVE" TO DJ-LEG-REF(1)
           MOVE "D" TO DJ-LEG-SIDE(1)
           MOVE 5000000000 TO DJ-LEG-ATOMS(1)
           MOVE "FINAL" TO DJ-LEG-STATE(1)

           MOVE "SETTLEMENT" TO DJ-LEG-DOMAIN(2)
           MOVE "ACCT-PROOF-ESCROW" TO DJ-LEG-REF(2)
           MOVE "C" TO DJ-LEG-SIDE(2)
           MOVE 5000000000 TO DJ-LEG-ATOMS(2)
           MOVE "FINAL" TO DJ-LEG-STATE(2)

           *> Domain 2: Solidity PoW Contract Mirror
           MOVE "POW-CONTRACT" TO DJ-LEG-DOMAIN(3)
           MOVE "0x71C7656EC7ab88b098defB751B7401B5f6d8976F" TO DJ-LEG-REF(3)
           MOVE "D" TO DJ-LEG-SIDE(3)
           MOVE 5000000000 TO DJ-LEG-ATOMS(3)
           MOVE "FINAL" TO DJ-LEG-STATE(3)

           MOVE "POW-CONTRACT" TO DJ-LEG-DOMAIN(4)
           MOVE "0x9965507D1a55bcC2695C58ba16FB37859B0E1aB3" TO DJ-LEG-REF(4)
           MOVE "C" TO DJ-LEG-SIDE(4)
           MOVE 5000000000 TO DJ-LEG-ATOMS(4)
           MOVE "FINAL" TO DJ-LEG-STATE(4)

           MOVE "POW-CONTRACT" TO PW-LEDGER-DOMAIN
           MOVE DJ-TX-ID TO PW-TX-ID
           MOVE 21450912 TO PW-BLOCK-HEIGHT
           MOVE "0000000000a9f1c2" TO PW-POW-NONCE
           MOVE 64 TO PW-POW-TARGET-BITS
           MOVE WS-EXPECTED-PREV-HASH TO PW-PREV-PROOF-HASH
           MOVE "lean4-solidity-witness" TO PW-PROVER-ID
           *> Replace with real SHA-256/Keccak call to C11 helper in prod
           MOVE "9F86D081884C7D659A2FEAA0C55AD015A3BF4F1B2B0B822CD15D6C15B0F00A08"
               TO PW-ENTRY-PROOF-HASH.

       VERIFY-AND-COMMIT.
           MOVE 0 TO DC-SETTLE-DEBIT DC-SETTLE-CREDIT
                     DC-POW-DEBIT DC-POW-CREDIT DC-STATUS

           IF DJ-FINALIZED-FLAG NOT = "Y"
               SET UNFINALIZED-FLOAT TO TRUE
               EXIT PARAGRAPH
           END-IF

           IF PW-ENTRY-PROOF-HASH = SPACES OR PW-PROVER-ID = SPACES
               SET PROOF-MISSING TO TRUE
               EXIT PARAGRAPH
           END-IF

           IF PW-PREV-PROOF-HASH NOT = WS-EXPECTED-PREV-HASH
               SET CHAIN-BROKEN TO TRUE
               EXIT PARAGRAPH
           END-IF

           PERFORM VARYING DC-IDX FROM 1 BY 1 UNTIL DC-IDX > DJ-LEG-COUNT
               EVALUATE DJ-LEG-DOMAIN(DC-IDX)
                   WHEN "SETTLEMENT"
                       IF DJ-LEG-SIDE(DC-IDX) = "D"
                           ADD DJ-LEG-ATOMS(DC-IDX) TO DC-SETTLE-DEBIT
                       ELSE
                           ADD DJ-LEG-ATOMS(DC-IDX) TO DC-SETTLE-CREDIT
                       END-IF
                   WHEN "POW-CONTRACT"
                       IF DJ-LEG-SIDE(DC-IDX) = "D"
                           ADD DJ-LEG-ATOMS(DC-IDX) TO DC-POW-DEBIT
                       ELSE
                           ADD DJ-LEG-ATOMS(DC-IDX) TO DC-POW-CREDIT
                       END-IF
               END-EVALUATE
           END-PERFORM

           IF DC-SETTLE-DEBIT NOT = DC-SETTLE-CREDIT
               SET SETTLE-IMBALANCED TO TRUE
               EXIT PARAGRAPH
           END-IF

           IF DC-POW-DEBIT NOT = DC-POW-CREDIT
               SET POW-IMBALANCED TO TRUE
               EXIT PARAGRAPH
           END-IF

           OPEN EXTEND DUAL-JOURNAL
           IF WS-FS = "35"
               OPEN OUTPUT DUAL-JOURNAL
           END-IF

           STRING DJ-TX-ID DELIMITED BY SPACE
                  "|" DELIMITED BY SIZE
                  PW-BLOCK-HEIGHT DELIMITED BY SIZE
                  "|" DELIMITED BY SIZE
                  DC-SETTLE-DEBIT DELIMITED BY SIZE
                  "|" DELIMITED BY SIZE
                  DC-POW-DEBIT DELIMITED BY SIZE
                  "|" DELIMITED BY SIZE
                  PW-ENTRY-PROOF-HASH DELIMITED BY SPACE
                  INTO DJ-LINE
           END-STRING

           WRITE DJ-LINE
           CLOSE DUAL-JOURNAL.
