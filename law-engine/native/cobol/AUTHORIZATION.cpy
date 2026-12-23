      *> AUTHORIZATION record layout. Embed under an OCCURS entry.
      *> A posting is accepted only if its AUTH-ID names a record
      *> here with AUTH-STATUS = AUTHORIZED. No record, or any
      *> other status, means the posting is rejected.
           10 AUTH-ID            PIC X(32).
           10 AUTH-AUTHORIZER    PIC X(48).
           10 AUTH-SCOPE         PIC X(48).
           10 AUTH-STATUS        PIC X(16).
