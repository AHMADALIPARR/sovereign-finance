     H ACTGRP(*CALLER)
      * ================================================================
      * ORCHVAL - Validation Service Program
      * ================================================================
      * Purpose: Validates persona assignments, policies, and gates
      *          Ensures all constraints are satisfied before execution
      * ================================================================

      /COPY ORCHDATA

      * ================================================================
      * Procedure Exports
      * ================================================================

     P ValidateAssignment...
     P                 B                   EXPORT
     D ValidateAssignment...
     D                 PI              1A
     D  assignment                        LIKEDS(AssignmentDS)
     D  personas                          LIKEDS(PersonasDS)
     D  policies                          LIKEDS(PoliciesDS)
     D  gates                             LIKEDS(GatesDS)
     D  errorDs                           LIKEDS(ErrorResultDS)

     D personaIdx      S              5  0
     D policyIdx       S              5  0
     D gateIdx         S              5  0
     D i               S              5  0
     D j               S              5  0
     D found           S              1A
     D valid           S              1A   INTZ('1')

     BEGIN
       // Initialize error result
       CLEAR errorDs;
       errorDs.timestamp = %CHAR(%NOW());
       errorDs.source = 'ORCHVAL';

       // Validate persona exists
       personaIdx = 0;
       found = '0';
       FOR i = 1 BY 1 UNTIL i > personas.count;
         IF personas.personas(i).id = assignment.personaId;
           personaIdx = i;
           found = '1';
           LEAVE;
         ENDIF;
       ENDFOR;

       IF found = '0';
         errorDs.code = 1001;
         errorDs.message = 'VALIDATION FAILED: Persona ID ' +
                           %TRIM(%EDITC(assignment.personaId,'Z')) +
                           ' not found in registry';
         errorDs.severity = 'ERROR';
         RETURN '0';
       ENDIF;

       // Validate policy exists and is assigned to persona
       policyIdx = 0;
       found = '0';
       FOR i = 1 BY 1 UNTIL i > policies.count;
         IF policies.policies(i).id = personas.personas(personaIdx).policy;
           policyIdx = i;
           found = '1';
           LEAVE;
         ENDIF;
       ENDFOR;

       IF found = '0';
         errorDs.code = 1002;
         errorDs.message = 'VALIDATION FAILED: Policy ' +
                           %TRIM(personas.personas(personaIdx).policy) +
                           ' not found for persona ' +
                           %TRIM(personas.personas(personaIdx).name);
         errorDs.severity = 'ERROR';
         RETURN '0';
       ENDIF;

       // Validate all gates exist
       FOR i = 1 BY 1 UNTIL i > personas.personas(personaIdx).gateCount;
         gateIdx = 0;
         found = '0';
         FOR j = 1 BY 1 UNTIL j > gates.count;
           IF %TRIM(gates.gates(j).id) =
              %TRIM(personas.personas(personaIdx).gates(i));
             gateIdx = j;
             found = '1';
             LEAVE;
           ENDIF;
         ENDFOR;

         IF found = '0';
           errorDs.code = 1003;
           errorDs.message = 'VALIDATION FAILED: Gate ' +
                             %TRIM(personas.personas(personaIdx)
                             .gates(i)) +
                             ' not found for persona ' +
                             %TRIM(personas.personas(personaIdx).name);
           errorDs.severity = 'ERROR';
           RETURN '0';
         ENDIF;
       ENDFOR;

       // Validate policy operations are allowed
       IF ValidatePolicyOps(assignment, policies, personaIdx, errorDs)
          = '0';
         RETURN '0';
       ENDIF;

       // Validate task type is compatible with persona capabilities
       IF ValidateTaskPersonaFit(assignment, personas, personaIdx,
                                  errorDs) = '0';
         RETURN '0';
       ENDIF;

       RETURN valid;

     END-PROC ValidateAssignment;

      * ================================================================
      * Validate Policy Operations
      * ================================================================

     P ValidatePolicyOps...
     P                 B
     D ValidatePolicyOps...
     D                 PI              1A
     D  assignment                        LIKEDS(AssignmentDS)
     D  policies                          LIKEDS(PoliciesDS)
     D  policyIdx                     5  0
     D  errorDs                           LIKEDS(ErrorResultDS)

     D i               S              5  0
     D j               S              5  0
     D operationCount  S              5  0

     BEGIN
       // Placeholder for policy operation validation
       // In production, extract operations from task and validate
       // against policy allowedOps and deniedOps

       RETURN '1';

     END-PROC ValidatePolicyOps;

      * ================================================================
      * Validate Task-Persona Fit
      * ================================================================

     P ValidateTaskPersonaFit...
     P                 B
     D ValidateTaskPersonaFit...
     D                 PI              1A
     D  assignment                        LIKEDS(AssignmentDS)
     D  personas                          LIKEDS(PersonasDS)
     D  personaIdx                    5  0
     D  errorDs                           LIKEDS(ErrorResultDS)

     D taskType        S             50A
     D compatibleTasks S             10A DIM(20)
     D i               S              5  0
     D found           S              1A

     BEGIN
       // Extract task type from taskId or assignment
       // This is a simplified check - in production, maintain
       // a task-to-persona compatibility matrix

       taskType = assignment.taskType;

       // For now, allow all assignments
       // Future: check against persona.capabilities

       RETURN '1';

     END-PROC ValidateTaskPersonaFit;

      * ================================================================
      * Validate Gate Configuration
      * ================================================================

     P ValidateGateConfig...
     P                 B                   EXPORT
     D ValidateGateConfig...
     D                 PI              1A
     D  gateId                       50A
     D  gates                             LIKEDS(GatesDS)
     D  errorDs                           LIKEDS(ErrorResultDS)

     D i               S              5  0
     D found           S              1A

     BEGIN
       // Initialize error result
       CLEAR errorDs;
       errorDs.timestamp = %CHAR(%NOW());
       errorDs.source = 'ORCHVAL';

       found = '0';
       FOR i = 1 BY 1 UNTIL i > gates.count;
         IF %TRIM(gates.gates(i).id) = %TRIM(gateId);
           found = '1';

           // Validate gate has rules
           IF gates.gates(i).ruleCount <= 0;
             errorDs.code = 2001;
             errorDs.message = 'VALIDATION FAILED: Gate ' +
                               %TRIM(gateId) +
                               ' has no rules defined';
             errorDs.severity = 'ERROR';
             RETURN '0';
           ENDIF;

           // Validate gate has evidence requirements
           IF gates.gates(i).evidReqCount <= 0;
             errorDs.code = 2002;
             errorDs.message = 'VALIDATION FAILED: Gate ' +
                               %TRIM(gateId) +
                               ' has no evidence requirements';
             errorDs.severity = 'ERROR';
             RETURN '0';
           ENDIF;

           LEAVE;
         ENDIF;
       ENDFOR;

       IF found = '0';
         errorDs.code = 2003;
         errorDs.message = 'VALIDATION FAILED: Gate not found: ' +
                           %TRIM(gateId);
         errorDs.severity = 'ERROR';
         RETURN '0';
       ENDIF;

       RETURN '1';

     END-PROC ValidateGateConfig;

      * ================================================================
      * Validate Evidence Completeness
      * ================================================================

     P ValidateEvidence...
     P                 B                   EXPORT
     D ValidateEvidence...
     D                 PI              1A
     D  gateId                       50A
     D  evidenceArray                      DIM(20)
     D    evidKey                   100A
     D    evidValue                 500A
     D  evidenceCount                 5  0
     D  gateConfig                        LIKEDS(GateDS)
     D  errorDs                           LIKEDS(ErrorResultDS)

     D i               S              5  0
     D j               S              5  0
     D found           S              1A

     BEGIN
       // Initialize error result
       CLEAR errorDs;
       errorDs.timestamp = %CHAR(%NOW());
       errorDs.source = 'ORCHVAL';

       // Verify all required evidence items are present
       FOR i = 1 BY 1 UNTIL i > gateConfig.evidReqCount;
         found = '0';

         FOR j = 1 BY 1 UNTIL j > evidenceCount;
           IF %TRIM(evidenceArray(j).evidKey) =
              %TRIM(gateConfig.evidReqs(i));
             found = '1';
             LEAVE;
           ENDIF;
         ENDFOR;

         IF found = '0';
           errorDs.code = 3001;
           errorDs.message = 'VALIDATION FAILED: Missing evidence: ' +
                             %TRIM(gateConfig.evidReqs(i)) +
                             ' for gate ' + %TRIM(gateId);
           errorDs.severity = 'ERROR';
           RETURN '0';
         ENDIF;
       ENDFOR;

       RETURN '1';

     END-PROC ValidateEvidence;

      * ================================================================
      * End of ORCHVAL
      * ================================================================
