     H ACTGRP(*CALLER)
      * ================================================================
      * ORCHRES - Resolver (Task -> Assignment Transformation)
      * ================================================================
      * Purpose: Resolves tasks into persona assignments, evaluates
      *          conditions, applies policies and gates
      * ================================================================

      /COPY ORCHDATA

      * ================================================================
      * Procedure Exports
      * ================================================================

     P ResolveTask      B                   EXPORT
     D ResolveTask      PI                  LIKEDS(AssignmentDS)
     D  taskId                       50A
     D  taskType                     50A
     D  taskXml                     5000A
     D  personas                          LIKEDS(PersonasDS)
     D  policies                          LIKEDS(PoliciesDS)
     D  gates                             LIKEDS(GatesDS)
     D  errorDs                           LIKEDS(ErrorResultDS)

     D assignment      DS                  LIKEDS(AssignmentDS)
     D selectedPersona S              5  0
     D policyId        S             50A
     D i               S              5  0
     D j               S              5  0
     D scoreArray      S             10  3 DIM(50)
     D maxScore        S             10  3
     D maxPersonaId    S              5  0

     BEGIN
       // Initialize result
       CLEAR assignment;
       CLEAR errorDs;
       errorDs.timestamp = %CHAR(%NOW());
       errorDs.source = 'ORCHRES';

       // Validate inputs
       IF %TRIM(taskId) = '';
         errorDs.code = 6001;
         errorDs.message = 'RESOLVE FAILED: Task ID is empty';
         errorDs.severity = 'ERROR';
         RETURN assignment;
       ENDIF;

       IF %TRIM(taskType) = '';
         errorDs.code = 6002;
         errorDs.message = 'RESOLVE FAILED: Task type is empty';
         errorDs.severity = 'ERROR';
         RETURN assignment;
       ENDIF;

       // Initialize assignment
       assignment.taskId = taskId;
       assignment.taskType = taskType;
       assignment.timestamp = %CHAR(%NOW());
       assignment.createdBy = 'ORCHESTRATOR';
       assignment.status = 'PENDING';

       // Score each persona against task
       FOR i = 1 BY 1 UNTIL i > personas.count;
         scoreArray(i) = ScorePersonaForTask(taskType,
                                              personas.personas(i),
                                              taskXml);
       ENDFOR;

       // Find best matching persona
       maxScore = 0;
       maxPersonaId = 0;
       FOR i = 1 BY 1 UNTIL i > personas.count;
         IF scoreArray(i) > maxScore;
           maxScore = scoreArray(i);
           maxPersonaId = personas.personas(i).id;
         ENDIF;
       ENDFOR;

       IF maxPersonaId = 0;
         errorDs.code = 6003;
         errorDs.message = 'RESOLVE FAILED: No suitable persona found' +
                           ' for task type ' + %TRIM(taskType);
         errorDs.severity = 'ERROR';
         RETURN assignment;
       ENDIF;

       // Populate assignment with selected persona
       assignment.personaId = maxPersonaId;

       FOR i = 1 BY 1 UNTIL i > personas.count;
         IF personas.personas(i).id = maxPersonaId;
           assignment.personaName =
             personas.personas(i).name;
           assignment.policyId =
             personas.personas(i).policy;

           // Copy gates from persona
           FOR j = 1 BY 1
             UNTIL j > personas.personas(i).gateCount;
             assignment.gates(j) =
               personas.personas(i).gates(j);
           ENDFOR;
           assignment.gateCount =
             personas.personas(i).gateCount;

           LEAVE;
         ENDIF;
       ENDFOR;

       RETURN assignment;

     END-PROC ResolveTask;

      * ================================================================
      * Score Persona Against Task
      * ================================================================

     P ScorePersonaForTask...
     P                 B
     D ScorePersonaForTask...
     D                 PI             10  3
     D  taskType                     50A
     D  persona                           LIKEDS(PersonaDS)
     D  taskXml                     5000A

     D score           S             10  3
     D i               S              5  0
     D j               S              5  0
     D xmlPos          S              5  0

     BEGIN
       // Initialize score
       score = 0.0;

       // Apply scoring algorithm based on task type and persona fit
       EVALUATE %TRIM(taskType)

         WHEN 'CODE_REVIEW'
           // Code review benefits from compiler and formal methods
           IF persona.category = 'Engineering';
             score += 25.0;
           ENDIF;
           IF persona.category = 'Security';
             score += 20.0;
           ENDIF;

         WHEN 'SECURITY_AUDIT'
           // Security audit requires security engineers
           IF persona.category = 'Security';
             score += 50.0;
           ENDIF;
           IF persona.category = 'Engineering';
             score += 10.0;
           ENDIF;

         WHEN 'RELEASE'
           // Release requires release manager
           IF persona.category = 'Operations';
             score += 50.0;
           ENDIF;
           IF persona.category = 'Engineering';
             score += 15.0;
           ENDIF;

         WHEN 'COMPLIANCE'
           // Compliance check needs multiple perspectives
           IF persona.category = 'Engineering';
             score += 20.0;
           ENDIF;
           IF persona.category = 'Security';
             score += 30.0;
           ENDIF;

         WHEN 'PERFORMANCE'
           // Performance optimization specialist
           IF persona.category = 'Engineering';
             score += 40.0;
           ENDIF;

         OTHER
           // Default scoring: apply small baseline
           score = 5.0;

       ENDEVAL;

       // Factor in persona constraints presence
       // Personas with constraints are more specialized
       IF persona.constraintCnt > 0;
         score += (persona.constraintCnt * 2.0);
       ENDIF;

       // Factor in persona capabilities
       IF persona.capabilityCnt > 0;
         score += (persona.capabilityCnt * 1.0);
       ENDIF;

       RETURN score;

     END-PROC ScorePersonaForTask;

      * ================================================================
      * Evaluate Condition
      * ================================================================

     P EvaluateCondition...
     P                 B                   EXPORT
     D EvaluateCondition...
     D                 PI              1A
     D  conditionXml                 500A
     D  contextXml                  5000A
     D  errorDs                           LIKEDS(ErrorResultDS)

     D result          S              1A   INTZ('0')

     BEGIN
       // Parse condition XML and evaluate against context
       // This is a simplified implementation
       // In production, use XML parser like LIBXML2

       // Example: <condition type="exists" path="/task/version"/>
       // Check if version element exists in contextXml

       IF %SCAN('type="exists"' %TRIM(conditionXml)) > 0;
         // Look for the path attribute
         IF %SCAN('/task/version' %TRIM(contextXml)) > 0;
           result = '1';
         ENDIF;
       ENDIF;

       RETURN result;

     END-PROC EvaluateCondition;

      * ================================================================
      * Extract XML Element
      * ================================================================

     P ExtractXmlElement...
     P                 B                   EXPORT
     D ExtractXmlElement...
     D                 PI            500A
     D  xml                         5000A
     D  elementPath                 500A
     D  errorDs                           LIKEDS(ErrorResultDS)

     D result          S            500A
     D startPos        S              5  0
     D endPos          S              5  0
     D tagName         S            100A

     BEGIN
       // Simple XML element extraction
       // For production, use proper XML parsing library

       // Example: extract /task/@id
       // Find <task id="..."> and extract value

       IF %SCAN(%TRIM(elementPath) %TRIM(xml)) > 0;
         // This is simplified - real implementation needs
         // proper XML parsing
         result = 'EXTRACTED';
       ENDIF;

       RETURN result;

     END-PROC ExtractXmlElement;

      * ================================================================
      * Filter Personas by Criteria
      * ================================================================

     P FilterPersonas   B                   EXPORT
     D FilterPersonas   PI              5  0
     D  personaArray                      LIKEDS(PersonaDS)
     D                                      DIM(50)
     D  filterCategory                50A
     D  results                           LIKEDS(PersonaDS)
     D                                      DIM(50)
     D  errorDs                           LIKEDS(ErrorResultDS)

     D i               S              5  0
     D j               S              5  0
     D resultCount     S              5  0

     BEGIN
       resultCount = 0;

       FOR i = 1 BY 1 UNTIL i > %ELEM(personaArray);
         IF %TRIM(personaArray(i).name) = '';
           LEAVE;
         ENDIF;

         IF %TRIM(personaArray(i).category) =
            %TRIM(filterCategory);
           resultCount += 1;
           results(resultCount) = personaArray(i);
         ENDIF;
       ENDFOR;

       RETURN resultCount;

     END-PROC FilterPersonas;

      * ================================================================
      * Apply Policy to Assignment
      * ================================================================

     P ApplyPolicyToAssignment...
     P                 B                   EXPORT
     D ApplyPolicyToAssignment...
     D                 PI              1A
     D  assignment                        LIKEDS(AssignmentDS)
     D  policy                            LIKEDS(PolicyDS)
     D  taskXml                     5000A
     D  errorDs                           LIKEDS(ErrorResultDS)

     D i               S              5  0
     D operation       S             50A
     D found           S              1A

     BEGIN
       // Validate task operations against policy
       // Extract operations from task XML
       // Check against policy.allowedOps and policy.deniedOps

       // Example operations: repo.view, pr.merge, issue.update
       // Check each operation in task against policy

       FOR i = 1 BY 1 UNTIL i > policy.deniedOpCount;
         IF %SCAN(%TRIM(policy.deniedOps(i)) %TRIM(taskXml)) > 0;
           errorDs.code = 6004;
           errorDs.message = 'POLICY VIOLATION: Operation ' +
                             %TRIM(policy.deniedOps(i)) +
                             ' is denied by policy ' +
                             %TRIM(policy.id);
           errorDs.severity = 'ERROR';
           RETURN '0';
         ENDIF;
       ENDFOR;

       RETURN '1';

     END-PROC ApplyPolicyToAssignment;

      * ================================================================
      * End of ORCHRES
      * ================================================================
