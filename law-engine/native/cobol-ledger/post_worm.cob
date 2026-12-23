      * SPDX-License-Identifier: AGPL-3.0-only
      * post_worm.cob -- Integration bridge: my COBOL journal to the
      * Sovereign Finance canonical WORM record format.
      * Reads the ACTUAL committed transaction from journal.dat
      * (the persisted LINE SEQUENTIAL ledger, TX|DATE|DR|CR) and
      * writes one canonical SF WORM-LEDGER-RECORD to
      * worm_ingest.dat, the file BATCH-INGEST.CBL consumes.
      * The TX identity, debit and credit are DERIVED from the
      * persisted journal record, NOT accepted from the caller:
      * the caller supplies only the TX-ID to look up; amounts
      * come from the journal. A TX-ID with no committed journal
      * record is rejected (no WORM record is written).
      * Sequence and prev-hash chain are maintained across runs:
      * WR-SEQUENCE = prior ledger sequence + 1, WR-PREV-HASH =
      * prior WR-RECORD-HASH (64 zeros for the first record).
      * Payload and record hashes are real SHA-256 (via the C
      * sha256_hex_cob function), not fixtures. COBOL never
      * recomputes crypto upstream (Ada/SPARK owns that); here it
      * binds the posted transaction to its WORM record by hash.
      * The WORM record uses the ACTUAL canonical copybook
      * (COPY WORM-RECORD.CPY); no duplicated layout.
      * Usage: ./post_worm TX-ID
      *   TX-ID 16 chars, must match a committed journal record.
      * Exit 0 = WORM record written; nonzero = not written.
       IDENTIFICATION DIVISION.
       PROGRAM-ID. POST-WORM.

       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT WORM-OUT
               ASSIGN TO "worm_ingest.dat"
               ORGANIZATION IS LINE SEQUENTIAL
               FILE STATUS IS WS-WORM-FS.
           SELECT JOURNAL-FILE
               ASSIGN TO "journal.dat"
               ORGANIZATION IS SEQUENTIAL
               FILE STATUS IS WS-JRN-FS.

       DATA DIVISION.
       FILE SECTION.
       FD  WORM-OUT.
      * The file record IS the canonical WORM record (2459 bytes).
      * No pipe-delimited summary: BATCH-INGEST.CBL reads this
      * exact fixed-format record. The COPY renames the copybook
      * 01 to the FD record name.
           COPY WORM-RECORD REPLACING ==WORM-LEDGER-RECORD==
      -        BY ==WORM-OUT-RECORD==.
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
       01  WS-WORM-FS              PIC X(02).
       01  WS-JRN-FS               PIC X(02).
       01  WS-CMDLINE              PIC X(80).
       01  WS-ARG-TX               PIC X(16).
       01  WS-RAW-TX               PIC X(32).
       01  WS-FOUND                PIC X(01) VALUE "N".
       01  WS-DUP                  PIC X(01) VALUE "N".
       01  WS-EOF                  PIC X(01) VALUE "N".
       01  WS-DR-AMT               PIC S9(15)V99 COMP-3.
       01  WS-CR-AMT               PIC S9(15)V99 COMP-3.
       01  WS-DR-DISP              PIC +9(09).99.
       01  WS-CR-DISP              PIC +9(09).99.
       01  WS-DR-TXT               PIC X(20).
       01  WS-CR-TXT               PIC X(20).
       01  WS-PAYLOAD-TEXT         PIC X(80).
       01  WS-LEN80                PIC 9(09) COMP-5 VALUE 80.
       01  WS-LEN128               PIC 9(09) COMP-5 VALUE 128.
       01  WS-SEQ                  PIC 9(18) COMP-5 VALUE 1.
       01  WS-PREV-HASH            PIC X(64) VALUE ALL "0".
       01  WS-REC-HASH-INPUT       PIC X(128).
       01  WS-DATE-TIME            PIC X(21).
       01  WS-RET                  PIC 9(09) COMP-5.

       PROCEDURE DIVISION.
       MAIN-POST-WORM.
           MOVE FUNCTION TRIM(FUNCTION CURRENT-DATE)
               TO WS-DATE-TIME
           PERFORM GET-ARGS
           PERFORM READ-JOURNAL-TX
           PERFORM READ-LAST-WORM
           PERFORM BUILD-WORM-RECORD
           PERFORM WRITE-WORM-RECORD
           DISPLAY "WORM-POSTED TX=" WS-ARG-TX
      -        " SEQ=" WR-SEQUENCE
      -        " HASH=" WR-RECORD-HASH
           STOP RUN RETURNING 0.

       GET-ARGS.
           ACCEPT WS-CMDLINE FROM COMMAND-LINE
           UNSTRING FUNCTION TRIM(WS-CMDLINE) DELIMITED BY SPACE
               INTO WS-RAW-TX
           IF WS-RAW-TX = SPACES
               DISPLAY "USAGE: post_worm TX-ID"
               STOP RUN RETURNING 1
           END-IF
      *    TX-ID must be exactly 16 chars (the fixed-width
      *    field). UNSTRING into a 32-char field first so a
      *    long TX-ID is NOT silently truncated before the
      *    length check. Compare the TRIMMED LENGTH.
           IF FUNCTION LENGTH(FUNCTION TRIM(WS-RAW-TX)) NOT = 16
               DISPLAY "WORM-REJECTED TX-ID NOT 16 CHARS"
               STOP RUN RETURNING 22
           END-IF
           MOVE WS-RAW-TX TO WS-ARG-TX.

      * Read journal.dat (fixed 257-byte records, the read_journal
      * layout) and find the committed record for this TX-ID.
      * Derive DR/CR from the persisted COMP-3 fields IN PLACE
      * (no alphanumeric MOVE, which corrupts packed decimal).
      * Reject if the TX-ID has no committed journal record, or
      * if the persisted record is imbalanced.
       READ-JOURNAL-TX.
           MOVE "N" TO WS-FOUND
           MOVE "N" TO WS-EOF
           OPEN INPUT JOURNAL-FILE
           IF WS-JRN-FS NOT = "00"
               DISPLAY "WORM-REJECTED JOURNAL OPEN FS="
                   WS-JRN-FS
               STOP RUN RETURNING 2
           END-IF
           PERFORM UNTIL WS-EOF = "Y"
               READ JOURNAL-FILE
                   AT END MOVE "Y" TO WS-EOF
                   NOT AT END
                       IF JR-TX-ID = WS-ARG-TX
                           MOVE "Y" TO WS-FOUND
                           MOVE JR-DR TO WS-DR-AMT
                           MOVE JR-CR TO WS-CR-AMT
                       END-IF
               END-READ
           END-PERFORM
           CLOSE JOURNAL-FILE
           IF WS-JRN-FS NOT = "00"
               DISPLAY "WORM-REJECTED JOURNAL CLOSE FS="
                   WS-JRN-FS
               STOP RUN RETURNING 2
           END-IF
           IF WS-FOUND NOT = "Y"
               DISPLAY "WORM-REJECTED NO COMMITTED TX="
                   WS-ARG-TX
               STOP RUN RETURNING 23
           END-IF
           IF WS-DR-AMT NOT = WS-CR-AMT
               MOVE WS-DR-AMT TO WS-DR-DISP
               MOVE WS-CR-AMT TO WS-CR-DISP
               DISPLAY "WORM-REJECTED IMBALANCED DR=" WS-DR-DISP
      -            " CR=" WS-CR-DISP
               STOP RUN RETURNING 20
           END-IF
           MOVE WS-DR-AMT TO WS-DR-DISP
           MOVE WS-CR-AMT TO WS-CR-DISP
           MOVE FUNCTION TRIM(WS-DR-DISP) TO WS-DR-TXT
           MOVE FUNCTION TRIM(WS-CR-DISP) TO WS-CR-TXT.

      * Read worm_ingest.dat (canonical fixed-format WORM records)
      * to find the last sequence + record hash. The FD record IS
      * a WORM record, so WR-SEQUENCE and WR-RECORD-HASH are read
      * directly from it. If the file is absent/empty, seq stays
      * 1 and prev stays zeros.
       READ-LAST-WORM.
           MOVE 1 TO WS-SEQ
           MOVE ALL "0" TO WS-PREV-HASH
           MOVE "N" TO WS-DUP
           OPEN INPUT WORM-OUT
           IF WS-WORM-FS NOT = "00"
               EXIT PARAGRAPH
           END-IF
           PERFORM UNTIL WS-WORM-FS NOT = "00"
               READ WORM-OUT
                   AT END EXIT PERFORM
                   NOT AT END
                       MOVE WR-SEQUENCE TO WS-SEQ
                       MOVE WR-RECORD-HASH TO WS-PREV-HASH
                       IF WR-RECORD-ID = WS-ARG-TX
                           MOVE "Y" TO WS-DUP
                       END-IF
               END-READ
           END-PERFORM
           CLOSE WORM-OUT
      *    WS-SEQ now holds the last seq, WS-PREV-HASH the last
      *    record hash. Advance the sequence for the new record.
           ADD 1 TO WS-SEQ
      *    A TX-ID already in the WORM is a duplicate: one POST
      *    per invocation, no second WORM record for the same TX.
      *    Exit 21 matches post_tx's DUPLICATE code.
           IF WS-DUP = "Y"
               DISPLAY "WORM-DUPLICATE TX=" WS-ARG-TX
                   " NOT-POSTED"
               STOP RUN RETURNING 21
           END-IF.

       BUILD-WORM-RECORD.
           MOVE "WORM0001" TO WR-SCHEMA-ID
           MOVE WS-SEQ TO WR-SEQUENCE
           MOVE WS-ARG-TX TO WR-RECORD-ID
           MOVE WS-DATE-TIME(1:14) TO WR-TIMESTAMP(1:14)
           MOVE "POST" TO WR-EVENT-TYPE
           STRING FUNCTION TRIM(WS-ARG-TX) "|"
               FUNCTION TRIM(WS-DR-TXT) "|"
               FUNCTION TRIM(WS-CR-TXT)
               DELIMITED BY SIZE INTO WS-PAYLOAD-TEXT
           MOVE WS-PAYLOAD-TEXT TO WR-PAYLOAD
           MOVE WS-PREV-HASH TO WR-PREV-HASH
           MOVE "SHA256" TO WR-POW-ALGORITHM
           MOVE 0 TO WR-POW-NONCE
           MOVE 0 TO WR-POW-DIFFICULTY
           MOVE "APPEND-ONLY" TO WR-WORM-MODE
           MOVE "Y" TO WR-WORM-APPEND-ONLY
           MOVE "Y" TO WR-WORM-IMMUTABLE
      *    payload hash = sha256(payload text); check the return.
           CALL "sha256_hex_cob" USING WS-PAYLOAD-TEXT WS-LEN80
               WR-PAYLOAD-HASH RETURNING WS-RET
           IF WS-RET NOT = 0
               DISPLAY "WORM-REJECTED SHA256 PAYLOAD RET="
                   WS-RET
               STOP RUN RETURNING 24
           END-IF
           MOVE WR-PAYLOAD-HASH TO WR-POW-HASH
      *    record hash = sha256(payload-hash || prev-hash)
           STRING WR-PAYLOAD-HASH WR-PREV-HASH
               DELIMITED BY SIZE INTO WS-REC-HASH-INPUT
           CALL "sha256_hex_cob" USING WS-REC-HASH-INPUT
               WS-LEN128 WR-RECORD-HASH RETURNING WS-RET
           IF WS-RET NOT = 0
               DISPLAY "WORM-REJECTED SHA256 RECORD RET="
                   WS-RET
               STOP RUN RETURNING 24
           END-IF.

       WRITE-WORM-RECORD.
           OPEN EXTEND WORM-OUT
           IF WS-WORM-FS NOT = "00"
               OPEN OUTPUT WORM-OUT
           END-IF
           IF WS-WORM-FS NOT = "00"
               DISPLAY "WORM-OPEN-FAILED FS=" WS-WORM-FS
               STOP RUN RETURNING 2
           END-IF
      *    Write the canonical fixed-format WORM record itself
      *    (2459 bytes). No pipe-delimited summary.
           WRITE WORM-OUT-RECORD
           IF WS-WORM-FS NOT = "00"
               DISPLAY "WORM-WRITE-FAILED FS=" WS-WORM-FS
               STOP RUN RETURNING 2
           END-IF
           CLOSE WORM-OUT
           IF WS-WORM-FS NOT = "00"
               DISPLAY "WORM-CLOSE-FAILED FS=" WS-WORM-FS
               STOP RUN RETURNING 2
           END-IF.
