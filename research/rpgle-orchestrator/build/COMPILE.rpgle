     H NOMAIN
      * ================================================================
      * COMPILE.rpgle - Orchestrator System Build Information
      * ================================================================
      * This file documents the compilation order and dependencies
      * for the Persona-Based Orchestrator System
      *
      * System: IBM i RPG-IV (ILE RPG)
      * Language Level: Free-form (RPG IV fixed can also be used)
      * Target Library: ORCHLIB (recommended)
      * ================================================================
      *
      * COMPILATION ORDER AND DEPENDENCIES:
      *
      * 1. ORCHDATA - Data Structure Definitions Module (No binding)
      *    - NOMAIN - defines only data structures and exports
      *    - No dependencies
      *    - Command: CRTRPGMOD MODULE(ORCHLIB/ORCHDATA) +
      *             SRCFILE(SRCLIB/ORCSRC) DBGVIEW(*ALL)
      *
      * 2. ORCHVAL - Validation Service Program
      *    - Depends on: ORCHDATA
      *    - Command: CRTRPGMOD MODULE(ORCHLIB/ORCHVAL) +
      *             SRCFILE(SRCLIB/ORCSRC) DBGVIEW(*ALL) +
      *             INCDIR('/qsys.lib/ORCHLIB.lib')
      *             CRTSRVPGM SRVPGM(ORCHLIB/ORCHVAL) +
      *             MODULE(ORCHLIB/ORCHVAL ORCHLIB/ORCHDATA) +
      *             BNDDIR('*LIBL/ORCH') EXPORT(*ALL)
      *
      * 3. ORCHPERS - Persona Merge Logic Service Program
      *    - Depends on: ORCHDATA
      *    - Command: CRTRPGMOD MODULE(ORCHLIB/ORCHPERS) +
      *             SRCFILE(SRCLIB/ORCSRC) DBGVIEW(*ALL) +
      *             INCDIR('/qsys.lib/ORCHLIB.lib')
      *             CRTSRVPGM SRVPGM(ORCHLIB/ORCHPERS) +
      *             MODULE(ORCHLIB/ORCHPERS ORCHLIB/ORCHDATA) +
      *             BNDDIR('*LIBL/ORCH') EXPORT(*ALL)
      *
      * 4. ORCHGATE - Gate Discharge Service Program
      *    - Depends on: ORCHDATA
      *    - Command: CRTRPGMOD MODULE(ORCHLIB/ORCHGATE) +
      *             SRCFILE(SRCLIB/ORCSRC) DBGVIEW(*ALL) +
      *             INCDIR('/qsys.lib/ORCHLIB.lib')
      *             CRTSRVPGM SRVPGM(ORCHLIB/ORCHGATE) +
      *             MODULE(ORCHLIB/ORCHGATE ORCHLIB/ORCHDATA) +
      *             BNDDIR('*LIBL/ORCH') EXPORT(*ALL)
      *
      * 5. GHAGENT - GitHub CLI Agent Service Program
      *    - Depends on: ORCHDATA
      *    - Command: CRTRPGMOD MODULE(ORCHLIB/GHAGENT) +
      *             SRCFILE(SRCLIB/ORCSRC) DBGVIEW(*ALL) +
      *             INCDIR('/qsys.lib/ORCHLIB.lib')
      *             CRTSRVPGM SRVPGM(ORCHLIB/GHAGENT) +
      *             MODULE(ORCHLIB/GHAGENT ORCHLIB/ORCHDATA) +
      *             BNDDIR('*LIBL/ORCH') EXPORT(*ALL)
      *
      * 6. ORCHRES - Resolver Service Program
      *    - Depends on: ORCHDATA
      *    - Command: CRTRPGMOD MODULE(ORCHLIB/ORCHRES) +
      *             SRCFILE(SRCLIB/ORCSRC) DBGVIEW(*ALL) +
      *             INCDIR('/qsys.lib/ORCHLIB.lib')
      *             CRTSRVPGM SRVPGM(ORCHLIB/ORCHRES) +
      *             MODULE(ORCHLIB/ORCHRES ORCHLIB/ORCHDATA) +
      *             BNDDIR('*LIBL/ORCH') EXPORT(*ALL)
      *
      * 7. ORCHSVC - Service Module (Data Loading & XML Output)
      *    - Depends on: ORCHDATA
      *    - Command: CRTRPGMOD MODULE(ORCHLIB/ORCHSVC) +
      *             SRCFILE(SRCLIB/ORCSRC) DBGVIEW(*ALL) +
      *             INCDIR('/qsys.lib/ORCHLIB.lib')
      *             CRTSRVPGM SRVPGM(ORCHLIB/ORCHSVC) +
      *             MODULE(ORCHLIB/ORCHSVC ORCHLIB/ORCHDATA) +
      *             BNDDIR('*LIBL/ORCH') EXPORT(*ALL)
      *
      * 8. Create Binding Directory
      *    - Command: CRTBNDDIR BNDDIR(ORCHLIB/ORCH) +
      *             TEXT('Orchestrator Binding Directory')
      *             ADDBNDDIRE BNDDIR(ORCHLIB/ORCH) +
      *             OBJ((ORCHLIB/ORCHVAL *SRVPGM) +
      *                 (ORCHLIB/ORCHPERS *SRVPGM) +
      *                 (ORCHLIB/ORCHGATE *SRVPGM) +
      *                 (ORCHLIB/GHAGENT *SRVPGM) +
      *                 (ORCHLIB/ORCHRES *SRVPGM) +
      *                 (ORCHLIB/ORCHSVC *SRVPGM))
      *
      * 9. ORCHMAIN - Main Driver Program
      *    - Depends on: All service programs (via binding directory)
      *    - Command: CRTRPGMOD MODULE(ORCHLIB/ORCHMAIN) +
      *             SRCFILE(SRCLIB/ORCSRC) DBGVIEW(*ALL) +
      *             INCDIR('/qsys.lib/ORCHLIB.lib')
      *             CRTPGM PGM(ORCHLIB/ORCHMAIN) +
      *             MODULE(ORCHLIB/ORCHMAIN) +
      *             BNDDIR('ORCHLIB/ORCH') +
      *             BNDSRVPGM((ORCHLIB/ORCHVAL +
      *                        ORCHLIB/ORCHPERS +
      *                        ORCHLIB/ORCHGATE +
      *                        ORCHLIB/GHAGENT +
      *                        ORCHLIB/ORCHRES +
      *                        ORCHLIB/ORCHSVC))
      *
      * ================================================================
      * PROGRAM CALLING CONVENTION:
      * ================================================================
      *
      * Main Program Call:
      * CALL ORCHLIB/ORCHMAIN PARM('TASK001' 'CODE_REVIEW' +
      *                             '/tmp/input.xml' +
      *                             '/tmp/assignment.xml' +
      *                             '/tmp/evidence.xml')
      *
      * Parameters:
      * - taskId (50A): Unique task identifier
      * - taskType (50A): Type of task (CODE_REVIEW, SECURITY_AUDIT, etc)
      * - inputXmlPath (256A): Path to input XML file (IFS path)
      * - assignmentXmlPath (256A): Path for assignment output XML
      * - evidenceXmlPath (256A): Path for evidence output XML
      *
      * Return Code:
      * 0 = Success
      * Non-zero = Error (see error description in output)
      *
      * ================================================================
      * DATABASE TABLES (Recommended):
      * ================================================================
      *
      * PERSONAS table:
      *   - Stores persona definitions from personas.json
      *   - Fields: ID, NAME, CATEGORY, CAPABILITIES, CONSTRAINTS,
      *            POLICY, GATES, CREATED, MODIFIED
      *
      * POLICIES table:
      *   - Stores policy definitions from policies.json
      *   - Fields: ID, NAME, DESCRIPTION, ALLOWED_OPS, DENIED_OPS,
      *            RULES, ESCALATION_PATH, CREATED, MODIFIED
      *
      * GATES table:
      *   - Stores gate definitions from gates.json
      *   - Fields: ID, NAME, TYPE, DESCRIPTION, RULES,
      *            EVIDENCE_REQUIREMENTS, TIMEOUT_MS, BLOCKING,
      *            ESCALATION, CREATED, MODIFIED
      *
      * ASSIGNMENTS table:
      *   - Stores persona assignments for tasks
      *   - Fields: TASK_ID, PERSONA_ID, POLICY_ID, GATES,
      *            TIMESTAMP, CREATED_BY, STATUS, ASSIGNMENT_XML
      *
      * GATE_RESULTS table:
      *   - Stores gate discharge results and evidence
      *   - Fields: TASK_ID, GATE_ID, PASSED, MESSAGE, EVIDENCE,
      *            RESULT_TIME, EVIDENCE_XML
      *
      * ================================================================
      * COMPILATION SCRIPT EXAMPLE (REXX):
      * ================================================================
      *
      * /* Compile Orchestrator System */
      * CALL QCMDEXC('CRTLIB LIB(ORCHLIB)')
      * CALL QCMDEXC('CRTRPGMOD MODULE(ORCHLIB/ORCHDATA) +
      *              SRCFILE(SRCLIB/ORCSRC)')
      * CALL QCMDEXC('CRTRPGMOD MODULE(ORCHLIB/ORCHVAL) +
      *              SRCFILE(SRCLIB/ORCSRC)')
      * CALL QCMDEXC('CRTSRVPGM SRVPGM(ORCHLIB/ORCHVAL) +
      *              MODULE(ORCHLIB/ORCHVAL ORCHLIB/ORCHDATA)')
      * /* ... repeat for all modules ... */
      * CALL QCMDEXC('CRTPGM PGM(ORCHLIB/ORCHMAIN) +
      *              MODULE(ORCHLIB/ORCHMAIN) +
      *              BNDDIR(ORCHLIB/ORCH)')
      *
      * ================================================================
      * ERROR CODES:
      * ================================================================
      *
      * 1001-1099: Validation errors (ORCHVAL)
      *   1001 = Persona not found
      *   1002 = Policy not found
      *   1003 = Gate not found
      *
      * 2001-2099: Gate configuration errors
      *   2001 = Gate has no rules
      *   2002 = Gate has no evidence requirements
      *   2003 = Gate not found
      *
      * 3001-3099: Evidence validation errors
      *   3001 = Missing required evidence
      *
      * 4001-4099: Persona merge errors (ORCHPERS)
      *   4001 = No personas provided
      *   4002 = Base persona not found
      *   4003 = Unknown merge strategy
      *
      * 5001-5099: Gate discharge errors (ORCHGATE)
      *   5001 = Unknown rule
      *
      * 6001-6099: Resolution errors (ORCHRES)
      *   6001 = Task ID empty
      *   6002 = Task type empty
      *   6003 = No suitable persona found
      *   6004 = Policy violation
      *
      * 7001-7099: GitHub CLI errors (GHAGENT)
      *   7001 = Repository owner empty
      *   7002 = Repository name empty
      *   7003 = Operation empty
      *   7004 = Command execution failed
      *   7010 = Unknown operation
      *
      * ================================================================
      * PERFORMANCE NOTES:
      * ================================================================
      *
      * - All data structures use fixed-length fields for efficiency
      * - Array-based storage for personas/policies/gates (max 50)
      * - Gate discharge operations use timeouts (configurable)
      * - XML generation uses string concatenation (suitable for i)
      * - Consider connection pooling for GitHub API calls
      * - Evidence collection can run in parallel (future enhancement)
      *
      * ================================================================
      * SECURITY CONSIDERATIONS:
      * ================================================================
      *
      * - All user inputs validated before processing
      * - Policy enforcement before allowing operations
      * - Gate execution prevents unauthorized actions
      * - Evidence collection provides audit trail
      * - CISO escalation path for security-sensitive operations
      * - Immutable audit log recommended in GATE_RESULTS table
      * - GitHub credentials must be managed via secure mechanism
      * - Consider using IBM i *USRPRF for authorization
      *
      * ================================================================
      * End of Compilation Guide
      * ================================================================
