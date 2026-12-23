*> DEED record layout. Embed under an OCCURS entry or a level-01:
*>   01 DEED-RECORD.  COPY "DEED".
*> A deed reference is a reference, not verification: signature and
*> constitution-reducer verification stay with the governance gate /
*> APL reducer.  This program records the reference and refuses to
*> commit a statement whose deed is absent, draft, or mismatched.
           10 DEED-ID            PIC X(32).
           10 DEED-DIGEST        PIC X(64).
           10 DEED-VECTOR        PIC X(6).
           10 DEED-VERDICT       PIC X.
           10 DEED-AUTHORITY     PIC X(16).
           10 DEED-STATUS        PIC X(16).
