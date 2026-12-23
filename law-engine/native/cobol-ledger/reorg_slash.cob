       IDENTIFICATION DIVISION.
       PROGRAM-ID. REORG-SLASH.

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
       01  DJ-LINE                     PIC X(640).

       WORKING-STORAGE SECTION.
       01  WS-FS                       PIC X(02).
       01  WS-EXPECTED-PREV-HASH       PIC X(64)
           VALUE "9F86D081884C7D659A2FEAA0C55AD015A3BF4F1B2B0B822CD15D6C15B0F00A08".
       01  WS-SLASH-NUMERATOR          PIC 9(18) COMP-5.
      *> Was PIC 9(28) COMP-5; GnuCOBOL COMP-5 max is 18 digits.
      *> Max numerator is (5000000003 * 10000) + 9999 = 50000000039999
      *> (14 digits), so 18 digits is sufficient. Exact integer math kept.
       01  WS-HALF-RESTORE             PIC 9(18) COMP-5.
       01  WS-SPLIT-REM                PIC 9(18) COMP-5.

       COPY "dual_proof_ledger.cpy".
       COPY "reorg_slash_ledger.cpy".

       PROCEDURE DIVISION.
       MAIN-REORG.
           PERFORM LOAD-SAMPLE-REORG
           PERFORM APPLY-REORG-RULES

           IF REORG-OK
               MOVE 0 TO RETURN-CODE
               DISPLAY "APPENDED " RV-ACTION-TYPE
                       " ID=" RV-EVENT-ID
                       " SLASH=" RV-SLASH-ATOMS
                       " RESTORE=" RV-RESTORE-ATOMS
                       " DUST-ATOMS=" RV-DUST-ATOMS
                       " CARRY-OUT-BPS=" RV-DUST-CARRY-OUT
           ELSE
               MOVE RC-STATUS TO RETURN-CODE
               DISPLAY "REJECTED REORG ID=" RV-EVENT-ID
                       " CODE=" RC-STATUS
           END-IF
           STOP RUN.

       LOAD-SAMPLE-REORG.
           MOVE "RV-POW-000001-B" TO RV-EVENT-ID
           MOVE "TX-POW-000001" TO RV-TARGET-TX-ID
           MOVE "REORG-SLASH" TO RV-ACTION-TYPE
           MOVE 21450912 TO RV-OLD-BLOCK-HEIGHT
           MOVE 21450909 TO RV-NEW-BLOCK-HEIGHT
           MOVE 3 TO RV-REORG-DEPTH
           MOVE 6 TO RV-MAX-SAFE-DEPTH
           MOVE 5000000003 TO RV-ORIGINAL-ATOMS    *> odd amount to exercise dust
           MOVE 3333 TO RV-SLASH-BPS               *> 33.33% partial slash
           MOVE 0 TO RV-DUST-CARRY-IN              *> loaded from last checkpoint
           MOVE "ACCT-GOV-SLASH-VAULT" TO RV-SLASH-VAULT-REF
           MOVE "ACCT-GOV-DUST-RESERVE" TO RV-DUST-RESERVE-REF
           MOVE WS-EXPECTED-PREV-HASH TO RV-PREV-CHAIN-HASH
           MOVE "4B227777D4DD1FC61C6F884F48641D02B4D121D3FD328CB08B5531FCACDABF8A"
               TO RV-REORG-PROOF-HASH.

       APPLY-REORG-RULES.
           MOVE 0 TO RC-STATUS RC-CONSERVED-SUM
                     RV-SLASH-ATOMS RV-RESTORE-ATOMS
                     RV-DUST-ATOMS RV-DUST-CARRY-OUT
                     WS-HALF-RESTORE WS-SPLIT-REM

           IF RV-TARGET-TX-ID = SPACES OR RV-EVENT-ID = SPACES
               SET REORG-MISSING-REF TO TRUE
               EXIT PARAGRAPH
           END-IF

           IF RV-REORG-DEPTH > RV-MAX-SAFE-DEPTH
               SET REORG-DEPTH-EXCEED TO TRUE
               EXIT PARAGRAPH
           END-IF

           IF RV-ACTION-TYPE = "REORG-REV"
               MOVE 0 TO RV-SLASH-BPS
           ELSE
               IF RV-ACTION-TYPE NOT = "REORG-SLASH"
                   SET REORG-BAD-BPS TO TRUE
                   EXIT PARAGRAPH
               END-IF
               IF RV-SLASH-BPS > 10000
                   SET REORG-BAD-BPS TO TRUE
                   EXIT PARAGRAPH
               END-IF
           END-IF

           IF RV-REORG-PROOF-HASH = SPACES
               SET REORG-NO-PROOF TO TRUE
               EXIT PARAGRAPH
           END-IF

           IF RV-PREV-CHAIN-HASH NOT = WS-EXPECTED-PREV-HASH
               SET REORG-BAD-CHAIN TO TRUE
               EXIT PARAGRAPH
           END-IF

           *> Exact integer slash with sub-atom bps carry (zero rounding drift)
           COMPUTE WS-SLASH-NUMERATOR =
               (RV-ORIGINAL-ATOMS * RV-SLASH-BPS) + RV-DUST-CARRY-IN
           DIVIDE 10000 INTO WS-SLASH-NUMERATOR
               GIVING RV-SLASH-ATOMS
               REMAINDER RV-DUST-CARRY-OUT

           IF RV-SLASH-ATOMS > RV-ORIGINAL-ATOMS
               SET REORG-OVER-SLASH TO TRUE
               EXIT PARAGRAPH
           END-IF

           *> Compute remainder to restore and route odd split dust to reserve
           COMPUTE RV-RESTORE-ATOMS =
               RV-ORIGINAL-ATOMS - RV-SLASH-ATOMS

           DIVIDE 2 INTO RV-RESTORE-ATOMS
               GIVING WS-HALF-RESTORE
               REMAINDER WS-SPLIT-REM

           IF WS-SPLIT-REM > 0
               MOVE WS-SPLIT-REM TO RV-DUST-ATOMS
               SUBTRACT RV-DUST-ATOMS FROM RV-RESTORE-ATOMS
           END-IF

           *> Hard conservation invariant:
           *> SLASH + RESTORE + DUST == ORIGINAL (exact integer equality)
           COMPUTE RC-CONSERVED-SUM =
               RV-SLASH-ATOMS + RV-RESTORE-ATOMS + RV-DUST-ATOMS
           IF RC-CONSERVED-SUM NOT = RV-ORIGINAL-ATOMS
               SET REORG-DRIFT-ERR TO TRUE
               EXIT PARAGRAPH
           END-IF

           *> Populate dual-ledger legs (SETTLEMENT includes dust reserve leg)
           MOVE 5 TO DJ-LEG-COUNT

           MOVE "SETTLEMENT" TO DJ-LEG-DOMAIN(1)
           MOVE "ACCT-PROOF-ESCROW" TO DJ-LEG-REF(1)
           MOVE "D" TO DJ-LEG-SIDE(1)
           MOVE RV-ORIGINAL-ATOMS TO DJ-LEG-ATOMS(1)
           MOVE "SLASHED" TO DJ-LEG-STATE(1)

           MOVE "SETTLEMENT" TO DJ-LEG-DOMAIN(2)
           MOVE RV-SLASH-VAULT-REF TO DJ-LEG-REF(2)
           MOVE "C" TO DJ-LEG-SIDE(2)
           MOVE RV-SLASH-ATOMS TO DJ-LEG-ATOMS(2)
           MOVE "FINAL" TO DJ-LEG-STATE(2)

           MOVE "SETTLEMENT" TO DJ-LEG-DOMAIN(3)
           MOVE RV-DUST-RESERVE-REF TO DJ-LEG-REF(3)
           MOVE "C" TO DJ-LEG-SIDE(3)
           MOVE RV-DUST-ATOMS TO DJ-LEG-ATOMS(3)
           MOVE "FINAL" TO DJ-LEG-STATE(3)

           MOVE "POW-CONTRACT" TO DJ-LEG-DOMAIN(4)
           MOVE "0x9965507D1a55bcC2695C58ba16FB37859B0E1aB3" TO DJ-LEG-REF(4)
           MOVE "D" TO DJ-LEG-SIDE(4)
           MOVE RV-RESTORE-ATOMS TO DJ-LEG-ATOMS(4)
           MOVE "SLASHED" TO DJ-LEG-STATE(4)

           MOVE "POW-CONTRACT" TO DJ-LEG-DOMAIN(5)
           MOVE "0x71C7656EC7ab88b098defB751B7401B5f6d8976F" TO DJ-LEG-REF(5)
           MOVE "C" TO DJ-LEG-SIDE(5)
           MOVE RV-RESTORE-ATOMS TO DJ-LEG-ATOMS(5)
           MOVE "FINAL" TO DJ-LEG-STATE(5)

           OPEN EXTEND DUAL-JOURNAL
           IF WS-FS = "35"
               OPEN OUTPUT DUAL-JOURNAL
           END-IF

           STRING RV-EVENT-ID DELIMITED BY SPACE
                  "|" DELIMITED BY SIZE
                  RV-ACTION-TYPE DELIMITED BY SPACE
                  "|" DELIMITED BY SIZE
                  RV-TARGET-TX-ID DELIMITED BY SPACE
                  "|" DELIMITED BY SIZE
                  RV-SLASH-ATOMS DELIMITED BY SIZE
                  "|" DELIMITED BY SIZE
                  RV-RESTORE-ATOMS DELIMITED BY SIZE
                  "|" DELIMITED BY SIZE
                  RV-DUST-ATOMS DELIMITED BY SIZE
                  "|" DELIMITED BY SIZE
                  RV-DUST-CARRY-OUT DELIMITED BY SIZE
                  "|" DELIMITED BY SIZE
                  RV-REORG-PROOF-HASH DELIMITED BY SPACE
                  INTO DJ-LINE
           END-STRING

           WRITE DJ-LINE
           CLOSE DUAL-JOURNAL.
