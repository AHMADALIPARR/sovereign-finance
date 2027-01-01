     H DFTACTGRP(*NO) ACTGRP(*NEW) BNDDIR('ORCH')
      * ================================================================
      * ORCHMAIN - Main Orchestrator Driver Program
      * ================================================================
      * Purpose: Main entry point for persona-based orchestration system
      *          Orchestrates the complete workflow:
      *          1. Load configuration (personas, policies, gates)
      *          2. Resolve task to persona assignment
      *          3. Validate assignment
      *          4. Execute gates
      *          5. Generate evidence
      *          6. Output results
      * ================================================================

      /COPY ORCHDATA

      * ================================================================
      * Imported Procedures
      * ================================================================

      /DEFINE PROC_IMPORTS
     D LoadPersonas    PR                  EXTPROC('LOADPERSONAS')
     D  personas                           LIKEDS(PersonasDS)
     D  errorDs                           LIKEDS(ErrorResultDS)

     D LoadPolicies    PR                  EXTPROC('LOADPOLICIES')
     D  policies                           LIKEDS(PoliciesDS)
     D  errorDs                           LIKEDS(ErrorResultDS)

     D LoadGates       PR                  EXTPROC('LOADGATES')
     D  gates                             LIKEDS(GatesDS)
     D  errorDs                           LIKEDS(ErrorResultDS)

     D SaveAssignment  PR                  EXTPROC('SAVEASSIGNMENT')
     D  assignment                        LIKEDS(AssignmentDS)
     D  xmlOutput                    5000A
     D  errorDs                           LIKEDS(ErrorResultDS)

     D SaveEvidence    PR                  EXTPROC('SAVEEVIDENCE')
     D  taskId                       50A
     D  gateResults                       LIKEDS(GateResultDS)
     D                                      DIM(50)
     D  resultCount                   5  0
     D  xmlOutput                    5000A
     D  errorDs                           LIKEDS(ErrorResultDS)

     D ResolveTask     PR                  LIKEDS(AssignmentDS)
     D  taskId                       50A
     D  taskType                     50A
     D  taskXml                     5000A
     D  personas                          LIKEDS(PersonasDS)
     D  policies                          LIKEDS(PoliciesDS)
     D  gates                             LIKEDS(GatesDS)
     D  errorDs                           LIKEDS(ErrorResultDS)

     D ValidateAssignment...
     D                 PR              1A
     D  assignment                        LIKEDS(AssignmentDS)
     D  personas                          LIKEDS(PersonasDS)
     D  policies                          LIKEDS(PoliciesDS)
     D  gates                             LIKEDS(GatesDS)
     D  errorDs                           LIKEDS(ErrorResultDS)

     D DischargeGate   PR                  LIKEDS(GateResultDS)
     D  gateId                       50A
     D  gateConfig                        LIKEDS(GateDS)
     D  taskContext                   5000A
     D  timeout                      10  0
     D  errorDs                           LIKEDS(ErrorResultDS)

      * ================================================================
      * Main Program Entry Point
      * ================================================================

     D MAIN            PI
     D  taskId                       50A
     D  taskType                     50A
     D  inputXmlPath                256A
     D  assignmentXmlPath           256A
     D  evidenceXmlPath             256A

     D personas        DS                  LIKEDS(PersonasDS)
     D policies        DS                  LIKEDS(PoliciesDS)
     D gates           DS                  LIKEDS(GatesDS)
     D assignment      DS                  LIKEDS(AssignmentDS)
     D gateResults                        LIKEDS(GateResultDS)
     D                                      DIM(50)
     D gateResultCount S              5  0
     D errorDs         DS                  LIKEDS(ErrorResultDS)
     D inputXml        S           5000A
     D assignmentXml   S           5000A
     D evidenceXml     S           5000A
     D valid           S              1A
     D i               S              5  0
     D j               S              5  0
     D gateIdx         S              5  0
     D found           S              1A
     D returnCode      S              5  0
     D rc              S              5  0

     BEGIN
       *INZSR;

       // ============================================================
       // Step 1: Load Configuration
       // ============================================================

       LoadPersonas(personas, errorDs);
       IF errorDs.code > 0;
         ExitWithError(errorDs, 1);
         RETURN;
       ENDIF;

       LoadPolicies(policies, errorDs);
       IF errorDs.code > 0;
         ExitWithError(errorDs, 1);
         RETURN;
       ENDIF;

       LoadGates(gates, errorDs);
       IF errorDs.code > 0;
         ExitWithError(errorDs, 1);
         RETURN;
       ENDIF;

       // ============================================================
       // Step 2: Read Input Task XML
       // ============================================================

       inputXml = ReadInputFile(inputXmlPath, errorDs);
       IF errorDs.code > 0;
         ExitWithError(errorDs, 1);
         RETURN;
       ENDIF;

       // ============================================================
       // Step 3: Resolve Task to Persona Assignment
       // ============================================================

       assignment = ResolveTask(taskId, taskType, inputXml,
                               personas, policies, gates, errorDs);
       IF errorDs.code > 0;
         ExitWithError(errorDs, 1);
         RETURN;
       ENDIF;

       // ============================================================
       // Step 4: Validate Assignment
       // ============================================================

       valid = ValidateAssignment(assignment, personas, policies,
                                  gates, errorDs);
       IF valid = '0';
         ExitWithError(errorDs, 1);
         RETURN;
       ENDIF;

       // ============================================================
       // Step 5: Generate Assignment XML
       // ============================================================

       SaveAssignment(assignment, assignmentXml, errorDs);
       IF errorDs.code > 0;
         ExitWithError(errorDs, 1);
         RETURN;
       ENDIF;

       // Write assignment output
       WriteOutputFile(assignmentXmlPath, assignmentXml, errorDs);
       IF errorDs.code > 0;
         ExitWithError(errorDs, 1);
         RETURN;
       ENDIF;

       // ============================================================
       // Step 6: Execute Gates
       // ============================================================

       gateResultCount = 0;

       FOR i = 1 BY 1 UNTIL i > assignment.gateCount;
         // Find gate configuration
         gateIdx = 0;
         found = '0';
         FOR j = 1 BY 1 UNTIL j > gates.count;
           IF %TRIM(gates.gates(j).id) =
              %TRIM(assignment.gates(i));
             gateIdx = j;
             found = '1';
             LEAVE;
           ENDIF;
         ENDFOR;

         IF found = '1';
           gateResultCount += 1;
           gateResults(gateResultCount) = DischargeGate(
             assignment.gates(i),
             gates.gates(gateIdx),
             inputXml,
             gates.gates(gateIdx).timeoutMs,
             errorDs);

           IF errorDs.code > 0;
             // If blocking gate fails, stop execution
             IF gates.gates(gateIdx).blocking = 'Y';
               ExitWithError(errorDs, 1);
               RETURN;
             ENDIF;
           ENDIF;
         ENDIF;
       ENDFOR;

       // ============================================================
       // Step 7: Generate Evidence XML
       // ============================================================

       SaveEvidence(taskId, gateResults, gateResultCount,
                    evidenceXml, errorDs);
       IF errorDs.code > 0;
         ExitWithError(errorDs, 1);
         RETURN;
       ENDIF;

       // Write evidence output
       WriteOutputFile(evidenceXmlPath, evidenceXml, errorDs);
       IF errorDs.code > 0;
         ExitWithError(errorDs, 1);
         RETURN;
       ENDIF;

       // ============================================================
       // Complete Successfully
       // ============================================================

       EVAL returnCode = 0;
       DSPLY 'Orchestration completed successfully';
       DSPLY 'Task ID: ' taskId;
       DSPLY 'Persona: ' assignment.personaName;
       DSPLY 'Status: ' assignment.status;

       RETURN;

     END-MAIN;

      * ================================================================
      * Read Input File
      * ================================================================

     P ReadInputFile   B
     D ReadInputFile   PI           5000A
     D  filePath                    256A
     D  errorDs                           LIKEDS(ErrorResultDS)

     D fileContent     S           5000A
     D inputFile      IF   E             DISK   USAGE(*INPUT)
     D                                         EXTDESC('INPUTXML')
     D                                         QUALIFIED
     D xmlLine         S           1024A

     BEGIN
       // In production, read XML file from IFS or database
       // For now, placeholder implementation

       CLEAR errorDs;

       // Example: Read from IFS using open/read
       // Or read from database table TASKXML
       RETURN fileContent;

     END-P;

      * ================================================================
      * Write Output File
      * ================================================================

     P WriteOutputFile...
     P                 B
     D WriteOutputFile...
     D                 PI
     D  filePath                    256A
     D  content                     5000A
     D  errorDs                           LIKEDS(ErrorResultDS)

     D outputFile     OF   E             DISK   USAGE(*OUTPUT)
     D                                         EXTDESC('OUTPUTXML')
     D                                         QUALIFIED
     D xmlLine         S           1024A

     BEGIN
       // In production, write XML file to IFS or database
       // For now, placeholder implementation

       CLEAR errorDs;

       // Example: Write to IFS using open/write
       // Or write to database table ASSIGNXML

       RETURN;

     END-P;

      * ================================================================
      * Exit With Error
      * ================================================================

     P ExitWithError   B
     D ExitWithError   PI
     D  errorDs                           LIKEDS(ErrorResultDS)
     D  exitCode                      5  0

     BEGIN
       DSPLY '*ERROR* Code: ' + %EDITC(errorDs.code,'Z');
       DSPLY 'Message: ' + %TRIM(errorDs.message);
       DSPLY 'Source: ' + %TRIM(errorDs.source);
       DSPLY 'Severity: ' + %TRIM(errorDs.severity);

       EXSR *PSSR;

     END-P;

      * ================================================================
      * Initialization Subroutine
      * ================================================================

     C     *INZSR        BEGSR
       // Any initialization code here
     C                   ENDSR

      * ================================================================
      * Error Handler
      * ================================================================

     C     *PSSR         BEGSR
       IF %PSSR <> *NULL;
         EVAL *INU8 = *ON;
         EVAL *INLR = *ON;
       ENDIF;
     C                   ENDSR

      * ================================================================
      * End of ORCHMAIN
      * ================================================================
