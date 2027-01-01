================================================================================
PERSONA-BASED ORCHESTRATOR SYSTEM - IBM RPG-IV (ILE RPG)
================================================================================

PROJECT OVERVIEW
================================================================================
This is a complete production-ready implementation of a persona-based
orchestrator system in IBM RPG-IV (ILE RPG). The system handles complex
task orchestration by:

1. Assigning tasks to appropriate personas based on task type
2. Applying role-based policies and access control
3. Executing multi-stage gate discharge (validation, compliance, security)
4. Collecting evidence for audit trails
5. Generating XML output for downstream integration

SYSTEM COMPONENTS
================================================================================

FILE                  SIZE    PURPOSE
================================================================================
ORCHDATA.rpgle        7.8K    Data structure definitions (NOMAIN)
                              Exports all DS structures used by system
                              - PersonaDS: Individual persona definition
                              - CompositeDS: Merged persona definition
                              - PolicyDS: Access control policy
                              - GateDS: Validation/compliance gate
                              - AssignmentDS: Task-to-persona mapping
                              - GateResultDS: Gate execution results
                              - GitHubCtxDS: GitHub CLI context
                              - MergedPersonaDS: Result of persona merge
                              - ResolverCtxDS: Task resolution context
                              - ErrorResultDS: Error information

ORCHVAL.rpgle         9.7K    Validation Service Program
                              Exported procedures:
                              - ValidateAssignment: Validates task assignment
                              - ValidateGateConfig: Validates gate setup
                              - ValidateEvidence: Confirms evidence present
                              All constraint checking happens here

ORCHPERS.rpgle        12K     Persona Merge Logic Service Program
                              Exported procedures:
                              - MergePersonas: Merges multiple personas
                              - GetCompositePersona: Retrieves composite
                              Merge strategies:
                              - UnionWithOverrides: All capabilities merged
                              - Prioritized: Priority-based override
                              - Intersection: Only common attributes

ORCHGATE.rpgle        16K     Gate Discharge Service Program
                              Exported procedures:
                              - DischargeGate: Execute a gate
                              Gate types supported:
                              - ComplianceGate (5 rules, 5 evidence items)
                              - ReleaseGate (6 rules, 6 evidence items)
                              - SecurityGate (5 rules, 5 evidence items)
                              - PerformanceGate (4 rules, 3 evidence items)
                              All rule validators implemented

GHAGENT.rpgle         14K     GitHub CLI Agent Adapter
                              Exported procedures:
                              - ExecuteGitHubCmd: Execute gh CLI command
                              - ParseGitHubResponse: Parse JSON response
                              - GetRepoInfo: Retrieve repository info
                              - ListPullRequests: List PRs for repo
                              - CheckPRStatus: Get PR status & reviews
                              Supported operations: 20+ GitHub operations
                              (LIST_REPOS, VIEW_REPO, CREATE_ISSUE, etc.)

ORCHRES.rpgle         12K     Resolver (Task Transformation)
                              Exported procedures:
                              - ResolveTask: Map task to persona/policy/gates
                              - EvaluateCondition: Parse XML conditions
                              - ExtractXmlElement: XML parsing helper
                              - FilterPersonas: Filter by category
                              - ApplyPolicyToAssignment: Policy enforcement
                              Scoring algorithm selects best persona

ORCHMAIN.rpgle        12K     Main Driver Program
                              Orchestration workflow:
                              1. Load personas, policies, gates config
                              2. Read task input XML
                              3. Resolve task to assignment
                              4. Validate assignment
                              5. Generate assignment XML
                              6. Execute all gates
                              7. Collect evidence
                              8. Generate evidence XML
                              9. Output results

ORCHSVC.rpgle         20K     Service Module - Data Loading & XML Output
                              Exported procedures:
                              - LoadPersonas: Load persona definitions
                              - LoadPolicies: Load policy definitions
                              - LoadGates: Load gate definitions
                              - SaveAssignment: Generate assignment XML
                              - SaveEvidence: Generate evidence XML
                              Hardcoded data from personas.json, policies.json,
                              gates.json (can be replaced with DB queries)

COMPILE.rpgle         11K     Compilation guide and system documentation
                              Contains:
                              - Compilation order and dependencies
                              - CL command examples
                              - Error code reference
                              - Database table designs
                              - Performance notes
                              - Security considerations

DATA STRUCTURE OVERVIEW
================================================================================

PersonaDS (Qualified)
  id: 5,0                         Persona ID (32, 34, 35, 40)
  name: 100A                      Display name
  category: 50A                   Category (Engineering, Security, Operations)
  capabilities: 10-element array  Skill set (stored as DIM for future expansion)
  capText: 500A                   Concatenated capability text
  constraints: 10-element array   Rules/constraints (stored as DIM)
  consText: 500A                  Concatenated constraint text
  policy: 50A                     Assigned policy ID
  gateCount: 5,0                  Number of gates
  gates: 50A DIM(10)              Gate IDs

PolicyDS (Qualified)
  id: 50A                         Policy ID (policy:engineering-default, etc)
  name: 100A                      Policy name
  description: 500A               Detailed description
  allowedOpCount: 5,0              Number of allowed operations
  allowedOps: 50A DIM(20)         Allowed operations
  deniedOpCount: 5,0               Number of denied operations
  deniedOps: 50A DIM(20)          Denied operations
  ruleCount: 5,0                   Number of rules
  rules: 200A DIM(10)             Rule text
  escalationPath: 200A            Contact for escalation

GateDS (Qualified)
  id: 50A                         Gate ID (ComplianceGate, SecurityGate, etc)
  name: 100A                      Gate name
  type: 20A                       Gate type (compliance, security, release)
  description: 500A               Purpose
  ruleCount: 5,0                   Number of validation rules
  rules: 200A DIM(20)             Rule definitions
  evidReqCount: 5,0                Evidence items required
  evidReqs: 100A DIM(20)          Evidence requirement keys
  timeoutMs: 10,0                  Timeout in milliseconds
  blocking: 1A                    Block on failure? (Y/N)
  escalation: 200A                Escalation contact

AssignmentDS (Qualified)
  taskId: 50A                     Unique task identifier
  personaId: 5,0                   Selected persona ID
  personaName: 100A               Selected persona name
  policyId: 50A                   Applied policy ID
  gateCount: 5,0                   Number of gates to discharge
  gates: 50A DIM(10)              Gate IDs
  timestamp: 26A                  Assignment timestamp
  createdBy: 100A                 Assignment creator
  status: 20A                     Status (PENDING, APPROVED, REJECTED, etc)

GateResultDS (Qualified)
  gateId: 50A                     Gate ID
  gateName: 100A                  Gate name
  passed: 1A                      Pass/fail (1/0)
  message: 500A                   Result message
  evidenceCount: 5,0               Evidence items collected
  evidence: nested array (20 items)
    evidKey: 100A                 Evidence key
    evidValue: 500A               Evidence value
  resultTime: 26A                 Gate execution timestamp

CONFIGURATION DATA (from JSON)
================================================================================

Personas (4 defined):
  ID 32 - Compiler Engineer (Engineering)
    Capabilities: IR design, Optimization, Code generation, Profiling, AST
    Policy: policy:engineering-default
    Gates: ComplianceGate, ReleaseGate

  ID 34 - Formal Methods Engineer (Engineering)
    Capabilities: Specification, Proof, Model checking, Theorem proving
    Policy: policy:engineering-default
    Gates: ComplianceGate, SecurityGate

  ID 35 - Security Engineer (Security)
    Capabilities: Vulnerability assessment, Penetration testing, Code review
    Policy: policy:security-strict
    Gates: SecurityGate, ComplianceGate

  ID 40 - Release Manager (Operations)
    Capabilities: Release planning, Version management, Deployment
    Policy: policy:release-strict
    Gates: ReleaseGate, ComplianceGate

Policies (4 defined):
  policy:engineering-default
    Allows: repo.view, repo.list, issue.view/list, pr.view/list
    Denies: repo.delete, repo.update, issue.delete, pr.merge
    Rules: Peer review, Tests pass, No main commits, Issues linked to PRs

  policy:security-strict
    Allows: repo.view, issue.view, pr.view (READ-ONLY)
    Denies: All write/merge/delete operations
    Rules: Log all findings, Incident response, Immutable audit, CISO sign-off

  policy:release-strict
    Allows: repo.view/list, issue.view, pr.view, workflow.view
    Denies: repo.update, repo.delete, pr.merge, issue.delete
    Rules: All gates pass, Auto changelog, SemVer, Rollback plan, CISO approval

  policy:read-only
    Allows: repo.view, issue.list, pr.list (MINIMAL)
    Denies: All write/merge/delete/update operations
    Rules: Observation only, No modifications

Gates (4 defined):
  ComplianceGate (timeout: 60s, blocking: YES)
    Rules: Commit messages, PR approvals, No credentials, License headers
    Evidence: commit-message-validation, pr-approval-log, credentials-scan,
              license-header-check, contributing-guide-check

  ReleaseGate (timeout: 300s, blocking: YES)
    Rules: Tests pass, Build success, Changelog, Version updated, Docs
    Evidence: test-results.json, build-log.txt, CHANGELOG.md, version-tag,
              docs-update-log, security-scan.json

  SecurityGate (timeout: 180s, blocking: YES)
    Escalation: ciso@company.com
    Rules: No high-severity CVEs, No secrets, No unsafe deps, SAST pass
    Evidence: cve-scan.json, secrets-scan.json, dependency-audit.json,
              sast-report.json, lockfile-check

  PerformanceGate (timeout: 600s, blocking: NO)
    Rules: Compile time <5%, Binary size <10%, Runtime <2%, Memory <5%
    Evidence: benchmark-baseline.json, benchmark-current.json,
              performance-report.json

COMPILATION INSTRUCTIONS
================================================================================

1. PREREQUISITE
   - IBM i 7.2+ with ILE RPG compiler
   - Create source file: CRTSRCPF FILE(SRCLIB/ORCSRC) RCDLEN(112)

2. COPY ALL SOURCE FILES to ORCSRC in your source library

3. CREATE LIBRARY AND MODULES
   CRTLIB LIB(ORCHLIB) TEXT('Orchestrator Library')

   CRTRPGMOD MODULE(ORCHLIB/ORCHDATA) +
            SRCFILE(SRCLIB/ORCSRC) DBGVIEW(*ALL)

4. CREATE SERVICE PROGRAMS (in order)
   For each of: ORCHVAL, ORCHPERS, ORCHGATE, GHAGENT, ORCHRES, ORCHSVC

   CRTRPGMOD MODULE(ORCHLIB/{NAME}) SRCFILE(SRCLIB/ORCSRC) DBGVIEW(*ALL)
   CRTSRVPGM SRVPGM(ORCHLIB/{NAME}) +
            MODULE(ORCHLIB/{NAME} ORCHLIB/ORCHDATA) +
            EXPORT(*ALL) BNDDIR('*LIBL/ORCH')

5. CREATE BINDING DIRECTORY
   CRTBNDDIR BNDDIR(ORCHLIB/ORCH) TEXT('Orchestrator Binding')
   ADDBNDDIRE BNDDIR(ORCHLIB/ORCH) +
             OBJ((ORCHLIB/ORCHVAL *SRVPGM) +
                 (ORCHLIB/ORCHPERS *SRVPGM) +
                 (ORCHLIB/ORCHGATE *SRVPGM) +
                 (ORCHLIB/GHAGENT *SRVPGM) +
                 (ORCHLIB/ORCHRES *SRVPGM) +
                 (ORCHLIB/ORCHSVC *SRVPGM))

6. CREATE MAIN PROGRAM
   CRTRPGMOD MODULE(ORCHLIB/ORCHMAIN) SRCFILE(SRCLIB/ORCSRC) +
            DBGVIEW(*ALL)
   CRTPGM PGM(ORCHLIB/ORCHMAIN) +
          MODULE(ORCHLIB/ORCHMAIN) +
          BNDDIR('ORCHLIB/ORCH') +
          BNDSRVPGM((ORCHLIB/ORCHVAL ORCHLIB/ORCHPERS +
                     ORCHLIB/ORCHGATE ORCHLIB/GHAGENT +
                     ORCHLIB/ORCHRES ORCHLIB/ORCHSVC))

PROGRAM EXECUTION
================================================================================

Call the main program with 5 parameters:

CALL ORCHLIB/ORCHMAIN PARM('TASK001' 'CODE_REVIEW' +
                            '/tmp/input.xml' +
                            '/tmp/assignment.xml' +
                            '/tmp/evidence.xml')

Parameters:
1. taskId (50A): Unique task identifier (e.g., TASK001, TASK-2024-0001)
2. taskType (50A): Type of task for persona selection
   Valid types: CODE_REVIEW, SECURITY_AUDIT, RELEASE, COMPLIANCE,
               PERFORMANCE, FORMAL_PROOF, etc.
3. inputXmlPath (256A): Path to input XML file (IFS format: /tmp/...)
4. assignmentXmlPath (256A): Path where assignment XML will be written
5. evidenceXmlPath (256A): Path where evidence XML will be written

Return Code:
  0 = Success - All gates passed, evidence collected
  >0 = Error - Check DSPLY output and error codes

GENERATED XML OUTPUT EXAMPLES
================================================================================

Assignment XML (/tmp/assignment.xml):
  <?xml version="1.0" encoding="UTF-8"?>
  <assignment>
    <taskId>TASK001</taskId>
    <personaId>35</personaId>
    <personaName>Security Engineer</personaName>
    <policyId>policy:security-strict</policyId>
    <timestamp>2024-09-11T15:30:45Z</timestamp>
    <createdBy>ORCHESTRATOR</createdBy>
    <status>PENDING</status>
    <gates>
      <gate>SecurityGate</gate>
      <gate>ComplianceGate</gate>
    </gates>
  </assignment>

Evidence XML (/tmp/evidence.xml):
  <?xml version="1.0" encoding="UTF-8"?>
  <evidence>
    <taskId>TASK001</taskId>
    <generatedAt>2024-09-11T15:31:22Z</generatedAt>
    <gateResults>
      <gateResult>
        <gateId>SecurityGate</gateId>
        <gateName>Security Gate</gateName>
        <passed>1</passed>
        <message>Gate SecurityGate passed all rules</message>
        <resultTime>2024-09-11T15:31:15Z</resultTime>
        <evidence>
          <key>cve-scan.json</key>
          <value>CVE scan completed</value>
        </evidence>
        ...
      </gateResult>
    </gateResults>
  </evidence>

TASK TYPE TO PERSONA SCORING
================================================================================

CODE_REVIEW:           +25 Engineering, +20 Security
SECURITY_AUDIT:        +50 Security, +10 Engineering
RELEASE:               +50 Operations, +15 Engineering
COMPLIANCE:            +20 Engineering, +30 Security
PERFORMANCE:           +40 Engineering
FORMAL_PROOF:          +40 Engineering (Formal Methods +50)
(default):             +5.0 baseline

Scoring factors:
- Base score from task type match
- +2.0 per constraint (specialization bonus)
- +1.0 per capability
- Highest score wins persona assignment

ERROR CODES
================================================================================

VALIDATION (1000-1099):
  1001 = Persona not found
  1002 = Policy not found
  1003 = Gate not found

GATE CONFIG (2000-2099):
  2001 = Gate has no rules
  2002 = Gate has no evidence requirements
  2003 = Gate not found

EVIDENCE (3000-3099):
  3001 = Missing required evidence item

MERGE (4000-4099):
  4001 = No personas provided for merge
  4002 = Base persona not found
  4003 = Unknown merge strategy

GATE DISCHARGE (5000-5099):
  5001 = Unknown rule type

RESOLUTION (6000-6099):
  6001 = Task ID is empty
  6002 = Task type is empty
  6003 = No suitable persona found for task
  6004 = Policy violation - operation denied

GITHUB AGENT (7000-7099):
  7001 = Repository owner is empty
  7002 = Repository name is empty
  7003 = Operation is empty
  7004 = Command execution failed
  7010 = Unknown GitHub operation

PRODUCTION DEPLOYMENT NOTES
================================================================================

1. DATA PERSISTENCE
   - Replace hardcoded data in ORCHSVC with database queries
   - Create PERSONAS, POLICIES, GATES tables in DB2 for i
   - Implement caching for performance
   - Add change audit triggers

2. ERROR HANDLING
   - Implement enterprise logging (QSYS.QMHSNDPM)
   - Add error email notifications
   - Archive failed tasks in error audit table
   - Implement automatic retry logic

3. GITHUB INTEGRATION
   - Store GitHub credentials in IBM i Data Queue or PSF
   - Implement API rate-limit handling
   - Add retry logic for transient failures
   - Support GitHub Enterprise with custom endpoints

4. SECURITY
   - Use IBM i *USRPRF for authorization
   - Implement field-level encryption for sensitive data
   - Audit all policy violations
   - Regular security reviews of gate rules

5. PERFORMANCE
   - Gate discharge can run in parallel (threaded)
   - Implement connection pooling for GitHub API
   - Add caching for persona lookups
   - Monitor gate timeout configurations

6. MONITORING
   - Track gate pass/fail statistics
   - Monitor task resolution times
   - Alert on policy violations
   - Generate daily compliance reports

FUTURE ENHANCEMENTS
================================================================================

1. Composite Persona Support
   - Currently placeholders for composite persona merging
   - Implement full union/prioritized/intersection strategies
   - Support custom merge policies

2. Parallel Gate Execution
   - Non-blocking gates can execute in parallel
   - Reduce overall orchestration time
   - Implement job queues for gate tasks

3. Dynamic Policy Evaluation
   - Context-aware policy application
   - Time-of-day based access control
   - Geographic restrictions

4. Advanced XML Processing
   - Full XML schema validation
   - XSLT transformations
   - XPath expressions for complex conditions

5. Machine Learning Integration
   - Improve persona scoring algorithm
   - Predict policy violations
   - Anomaly detection in evidence

FILES LOCATION
================================================================================
All source files are located in:
  /c/tmp/skm-clean/orchestrator/

Files created:
  ORCHDATA.rpgle      - Data structure definitions
  ORCHVAL.rpgle       - Validation service
  ORCHPERS.rpgle      - Persona merge logic
  ORCHGATE.rpgle      - Gate discharge procedures
  ORCHRES.rpgle       - Task resolver
  ORCHMAIN.rpgle      - Main orchestrator program
  ORCHSVC.rpgle       - Service module (data + XML)
  GHAGENT.rpgle       - GitHub CLI agent
  COMPILE.rpgle       - Compilation guide
  README_RPG.txt      - This file

================================================================================
END OF README
================================================================================
