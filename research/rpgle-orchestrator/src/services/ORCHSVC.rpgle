     H ACTGRP(*CALLER)
      * ================================================================
      * ORCHSVC - Orchestra Service Module
      * ================================================================
      * Purpose: Service procedures for loading configuration data
      *          and generating XML output for assignments and evidence
      * ================================================================

      /COPY ORCHDATA

      * Hardcoded JSON configuration data (from JSON files)
      D PERSONAS_JSON   C            'CONST PERSONAS'
      D POLICIES_JSON   C            'CONST POLICIES'
      D GATES_JSON      C            'CONST GATES'

      * ================================================================
      * Load Personas from Configuration
      * ================================================================

     P LoadPersonas    B                   EXPORT
     D LoadPersonas    PI
     D  personas                           LIKEDS(PersonasDS)
     D  errorDs                           LIKEDS(ErrorResultDS)

     D i               S              5  0

     BEGIN
       CLEAR personas;
       CLEAR errorDs;
       errorDs.timestamp = %CHAR(%NOW());
       errorDs.source = 'ORCHSVC';

       // Initialize personas collection
       personas.count = 4;

       // Compiler Engineer (ID 32)
       personas.personas(1).id = 32;
       personas.personas(1).name = 'Compiler Engineer';
       personas.personas(1).category = 'Engineering';
       personas.personas(1).capabilityCnt = 5;
       personas.personas(1).capText = 'IR design|Optimization passes' +
         '|Backend code generation|Performance profiling|' +
         'AST manipulation';
       personas.personas(1).constraintCnt = 3;
       personas.personas(1).consText = 'Must review IR changes|' +
         'Cannot modify runtime|Requires optimization benchmarks';
       personas.personas(1).policy = 'policy:engineering-default';
       personas.personas(1).gateCount = 2;
       personas.personas(1).gates(1) = 'ComplianceGate';
       personas.personas(1).gates(2) = 'ReleaseGate';

       // Formal Methods Engineer (ID 34)
       personas.personas(2).id = 34;
       personas.personas(2).name = 'Formal Methods Engineer';
       personas.personas(2).category = 'Engineering';
       personas.personas(2).capabilityCnt = 5;
       personas.personas(2).capText = 'Specification|Proof engineering' +
         '|Model checking|Theorem proving|Invariant verification';
       personas.personas(2).constraintCnt = 3;
       personas.personas(2).consText =
         'All proofs must be in Lean/Agda|' +
         'Proofs must compile without sorry|' +
         'Performance critical: proofs must complete in <5min';
       personas.personas(2).policy = 'policy:engineering-default';
       personas.personas(2).gateCount = 2;
       personas.personas(2).gates(1) = 'ComplianceGate';
       personas.personas(2).gates(2) = 'SecurityGate';

       // Security Engineer (ID 35)
       personas.personas(3).id = 35;
       personas.personas(3).name = 'Security Engineer';
       personas.personas(3).category = 'Security';
       personas.personas(3).capabilityCnt = 5;
       personas.personas(3).capText = 'Vulnerability assessment|' +
         'Penetration testing|Secure code review|Threat modeling|' +
         'CVE tracking';
       personas.personas(3).constraintCnt = 3;
       personas.personas(3).consText = 'All findings must be documented' +
         '|High-severity issues block release|' +
         'Requires approval from CISO';
       personas.personas(3).policy = 'policy:security-strict';
       personas.personas(3).gateCount = 2;
       personas.personas(3).gates(1) = 'SecurityGate';
       personas.personas(3).gates(2) = 'ComplianceGate';

       // Release Manager (ID 40)
       personas.personas(4).id = 40;
       personas.personas(4).name = 'Release Manager';
       personas.personas(4).category = 'Operations';
       personas.personas(4).capabilityCnt = 5;
       personas.personas(4).capText = 'Release planning|' +
         'Version management|Deployment orchestration|' +
         'Rollback procedures|Changelog generation';
       personas.personas(4).constraintCnt = 3;
       personas.personas(4).consText = 'All gates must pass before release' +
         '|Must maintain version SemVer|' +
         'Rollback capability required';
       personas.personas(4).policy = 'policy:release-strict';
       personas.personas(4).gateCount = 2;
       personas.personas(4).gates(1) = 'ReleaseGate';
       personas.personas(4).gates(2) = 'ComplianceGate';

       RETURN;

     END-P;

      * ================================================================
      * Load Policies from Configuration
      * ================================================================

     P LoadPolicies    B                   EXPORT
     D LoadPolicies    PI
     D  policies                           LIKEDS(PoliciesDS)
     D  errorDs                           LIKEDS(ErrorResultDS)

     D i               S              5  0

     BEGIN
       CLEAR policies;
       CLEAR errorDs;
       errorDs.timestamp = %CHAR(%NOW());
       errorDs.source = 'ORCHSVC';

       policies.count = 4;

       // Engineering Default Policy
       policies.policies(1).id = 'policy:engineering-default';
       policies.policies(1).name = 'Engineering Default Policy';
       policies.policies(1).description =
         'Standard policy for engineering tasks with compliance oversight';
       policies.policies(1).allowedOpCount = 6;
       policies.policies(1).allowedOps(1) = 'repo.view';
       policies.policies(1).allowedOps(2) = 'repo.list';
       policies.policies(1).allowedOps(3) = 'issue.view';
       policies.policies(1).allowedOps(4) = 'issue.list';
       policies.policies(1).allowedOps(5) = 'pr.view';
       policies.policies(1).allowedOps(6) = 'pr.list';
       policies.policies(1).deniedOpCount = 4;
       policies.policies(1).deniedOps(1) = 'repo.delete';
       policies.policies(1).deniedOps(2) = 'repo.update';
       policies.policies(1).deniedOps(3) = 'issue.delete';
       policies.policies(1).deniedOps(4) = 'pr.merge';
       policies.policies(1).ruleCount = 5;
       policies.policies(1).rules(1) = 'All changes require peer review';
       policies.policies(1).rules(2) = 'Must pass automated tests';
       policies.policies(1).rules(3) = 'No direct commits to main';
       policies.policies(1).rules(4) = 'Issues must be linked to PRs';
       policies.policies(1).escalationPath = 'engineering-lead@company.com';

       // Security Strict Policy
       policies.policies(2).id = 'policy:security-strict';
       policies.policies(2).name = 'Security Strict Policy';
       policies.policies(2).description =
         'Restrictive policy for security-sensitive operations';
       policies.policies(2).allowedOpCount = 3;
       policies.policies(2).allowedOps(1) = 'repo.view';
       policies.policies(2).allowedOps(2) = 'issue.view';
       policies.policies(2).allowedOps(3) = 'pr.view';
       policies.policies(2).deniedOpCount = 5;
       policies.policies(2).deniedOps(1) = 'repo.update';
       policies.policies(2).deniedOps(2) = 'repo.delete';
       policies.policies(2).deniedOps(3) = 'issue.update';
       policies.policies(2).deniedOps(4) = 'pr.merge';
       policies.policies(2).deniedOps(5) = 'issue.delete';
       policies.policies(2).ruleCount = 4;
       policies.policies(2).rules(1) =
         'All findings must be logged';
       policies.policies(2).rules(2) =
         'High-severity issues trigger incident response';
       policies.policies(2).rules(3) =
         'Audit trail must be immutable';
       policies.policies(2).rules(4) =
         'All security reviews require CISO sign-off';
       policies.policies(2).escalationPath = 'ciso@company.com';

       // Release Strict Policy
       policies.policies(3).id = 'policy:release-strict';
       policies.policies(3).name = 'Release Strict Policy';
       policies.policies(3).description =
         'Highly controlled policy for release operations';
       policies.policies(3).allowedOpCount = 5;
       policies.policies(3).allowedOps(1) = 'repo.view';
       policies.policies(3).allowedOps(2) = 'repo.list';
       policies.policies(3).allowedOps(3) = 'issue.view';
       policies.policies(3).allowedOps(4) = 'pr.view';
       policies.policies(3).allowedOps(5) = 'workflow.view';
       policies.policies(3).deniedOpCount = 4;
       policies.policies(3).deniedOps(1) = 'repo.update';
       policies.policies(3).deniedOps(2) = 'repo.delete';
       policies.policies(3).deniedOps(3) = 'pr.merge';
       policies.policies(3).deniedOps(4) = 'issue.delete';
       policies.policies(3).ruleCount = 6;
       policies.policies(3).rules(1) =
         'All gates must pass';
       policies.policies(3).rules(2) =
         'Changelog must be generated automatically';
       policies.policies(3).rules(3) =
         'Version must follow SemVer';
       policies.policies(3).rules(4) =
         'Rollback plan must be documented';
       policies.policies(3).rules(5) =
         'Requires approval from Release Manager and CISO';
       policies.policies(3).escalationPath =
         'release-manager@company.com,ciso@company.com';

       // Read-Only Policy
       policies.policies(4).id = 'policy:read-only';
       policies.policies(4).name = 'Read-Only Policy';
       policies.policies(4).description = 'Minimal policy: read access only';
       policies.policies(4).allowedOpCount = 3;
       policies.policies(4).allowedOps(1) = 'repo.view';
       policies.policies(4).allowedOps(2) = 'issue.list';
       policies.policies(4).allowedOps(3) = 'pr.list';
       policies.policies(4).deniedOpCount = 5;
       policies.policies(4).deniedOps(1) = 'repo.update';
       policies.policies(4).deniedOps(2) = 'repo.delete';
       policies.policies(4).deniedOps(3) = 'issue.update';
       policies.policies(4).deniedOps(4) = 'pr.merge';
       policies.policies(4).deniedOps(5) = 'issue.delete';
       policies.policies(4).ruleCount = 2;
       policies.policies(4).rules(1) = 'Observation only';
       policies.policies(4).rules(2) = 'No modifications allowed';
       policies.policies(4).escalationPath = 'manager@company.com';

       RETURN;

     END-P;

      * ================================================================
      * Load Gates from Configuration
      * ================================================================

     P LoadGates       B                   EXPORT
     D LoadGates       PI
     D  gates                             LIKEDS(GatesDS)
     D  errorDs                           LIKEDS(ErrorResultDS)

     D i               S              5  0

     BEGIN
       CLEAR gates;
       CLEAR errorDs;
       errorDs.timestamp = %CHAR(%NOW());
       errorDs.source = 'ORCHSVC';

       gates.count = 4;

       // Compliance Gate
       gates.gates(1).id = 'ComplianceGate';
       gates.gates(1).name = 'Compliance Gate';
       gates.gates(1).type = 'compliance';
       gates.gates(1).description =
         'Verifies compliance with organizational policies';
       gates.gates(1).ruleCount = 5;
       gates.gates(1).rules(1) = 'All code changes must have commit msgs';
       gates.gates(1).rules(2) = 'All PRs must be approved by reviewer';
       gates.gates(1).rules(3) = 'No hardcoded credentials';
       gates.gates(1).rules(4) = 'License headers required';
       gates.gates(1).rules(5) = 'CONTRIBUTING.md must be followed';
       gates.gates(1).evidReqCount = 5;
       gates.gates(1).evidReqs(1) = 'commit-message-validation';
       gates.gates(1).evidReqs(2) = 'pr-approval-log';
       gates.gates(1).evidReqs(3) = 'credentials-scan';
       gates.gates(1).evidReqs(4) = 'license-header-check';
       gates.gates(1).evidReqs(5) = 'contributing-guide-check';
       gates.gates(1).timeoutMs = 60000;
       gates.gates(1).blocking = 'Y';

       // Release Gate
       gates.gates(2).id = 'ReleaseGate';
       gates.gates(2).name = 'Release Gate';
       gates.gates(2).type = 'release';
       gates.gates(2).description =
         'Verifies readiness for production release';
       gates.gates(2).ruleCount = 6;
       gates.gates(2).rules(1) = 'All tests must pass';
       gates.gates(2).rules(2) = 'Build must succeed';
       gates.gates(2).rules(3) = 'Changelog must be present';
       gates.gates(2).rules(4) = 'Version must be updated';
       gates.gates(2).rules(5) = 'Documentation must be current';
       gates.gates(2).rules(6) = 'No unresolved security advisories';
       gates.gates(2).evidReqCount = 6;
       gates.gates(2).evidReqs(1) = 'test-results.json';
       gates.gates(2).evidReqs(2) = 'build-log.txt';
       gates.gates(2).evidReqs(3) = 'CHANGELOG.md';
       gates.gates(2).evidReqs(4) = 'version-tag';
       gates.gates(2).evidReqs(5) = 'docs-update-log';
       gates.gates(2).evidReqs(6) = 'security-scan.json';
       gates.gates(2).timeoutMs = 300000;
       gates.gates(2).blocking = 'Y';

       // Security Gate
       gates.gates(3).id = 'SecurityGate';
       gates.gates(3).name = 'Security Gate';
       gates.gates(3).type = 'security';
       gates.gates(3).description =
         'Verifies absence of known security vulnerabilities';
       gates.gates(3).ruleCount = 5;
       gates.gates(3).rules(1) = 'No high-severity CVEs';
       gates.gates(3).rules(2) = 'No hardcoded secrets';
       gates.gates(3).rules(3) = 'No unsafe dependencies';
       gates.gates(3).rules(4) = 'SAST scan must pass';
       gates.gates(3).rules(5) = 'Dependencies must be pinned';
       gates.gates(3).evidReqCount = 5;
       gates.gates(3).evidReqs(1) = 'cve-scan.json';
       gates.gates(3).evidReqs(2) = 'secrets-scan.json';
       gates.gates(3).evidReqs(3) = 'dependency-audit.json';
       gates.gates(3).evidReqs(4) = 'sast-report.json';
       gates.gates(3).evidReqs(5) = 'lockfile-check';
       gates.gates(3).timeoutMs = 180000;
       gates.gates(3).blocking = 'Y';
       gates.gates(3).escalation = 'ciso@company.com';

       // Performance Gate
       gates.gates(4).id = 'PerformanceGate';
       gates.gates(4).name = 'Performance Gate';
       gates.gates(4).type = 'performance';
       gates.gates(4).description =
         'Verifies performance regressions do not exceed thresholds';
       gates.gates(4).ruleCount = 4;
       gates.gates(4).rules(1) = 'Compilation time increase < 5%';
       gates.gates(4).rules(2) = 'Binary size increase < 10%';
       gates.gates(4).rules(3) = 'Runtime overhead < 2%';
       gates.gates(4).rules(4) = 'Memory usage increase < 5%';
       gates.gates(4).evidReqCount = 3;
       gates.gates(4).evidReqs(1) = 'benchmark-baseline.json';
       gates.gates(4).evidReqs(2) = 'benchmark-current.json';
       gates.gates(4).evidReqs(3) = 'performance-report.json';
       gates.gates(4).timeoutMs = 600000;
       gates.gates(4).blocking = 'N';

       RETURN;

     END-P;

      * ================================================================
      * Save Assignment as XML
      * ================================================================

     P SaveAssignment  B                   EXPORT
     D SaveAssignment  PI
     D  assignment                        LIKEDS(AssignmentDS)
     D  xmlOutput                    5000A
     D  errorDs                           LIKEDS(ErrorResultDS)

     D i               S              5  0
     D xmlBuilder      S           5000A

     BEGIN
       CLEAR errorDs;
       errorDs.timestamp = %CHAR(%NOW());
       errorDs.source = 'ORCHSVC';

       xmlBuilder = '<?xml version="1.0" encoding="UTF-8"?>' + x'0D0A';
       xmlBuilder = xmlBuilder +
         '<assignment>' + x'0D0A';
       xmlBuilder = xmlBuilder +
         '  <taskId>' + %TRIM(assignment.taskId) +
         '</taskId>' + x'0D0A';
       xmlBuilder = xmlBuilder +
         '  <personaId>' +
         %TRIM(%EDITC(assignment.personaId,'Z')) +
         '</personaId>' + x'0D0A';
       xmlBuilder = xmlBuilder +
         '  <personaName>' + %TRIM(assignment.personaName) +
         '</personaName>' + x'0D0A';
       xmlBuilder = xmlBuilder +
         '  <policyId>' + %TRIM(assignment.policyId) +
         '</policyId>' + x'0D0A';
       xmlBuilder = xmlBuilder +
         '  <timestamp>' + %TRIM(assignment.timestamp) +
         '</timestamp>' + x'0D0A';
       xmlBuilder = xmlBuilder +
         '  <createdBy>' + %TRIM(assignment.createdBy) +
         '</createdBy>' + x'0D0A';
       xmlBuilder = xmlBuilder +
         '  <status>' + %TRIM(assignment.status) +
         '</status>' + x'0D0A';
       xmlBuilder = xmlBuilder +
         '  <gates>' + x'0D0A';

       FOR i = 1 BY 1 UNTIL i > assignment.gateCount;
         xmlBuilder = xmlBuilder +
           '    <gate>' + %TRIM(assignment.gates(i)) +
           '</gate>' + x'0D0A';
       ENDFOR;

       xmlBuilder = xmlBuilder +
         '  </gates>' + x'0D0A';
       xmlBuilder = xmlBuilder +
         '</assignment>' + x'0D0A';

       xmlOutput = xmlBuilder;

       RETURN;

     END-P;

      * ================================================================
      * Save Evidence as XML
      * ================================================================

     P SaveEvidence    B                   EXPORT
     D SaveEvidence    PI
     D  taskId                       50A
     D  gateResults                       LIKEDS(GateResultDS)
     D                                      DIM(50)
     D  resultCount                   5  0
     D  xmlOutput                    5000A
     D  errorDs                           LIKEDS(ErrorResultDS)

     D i               S              5  0
     D j               S              5  0
     D xmlBuilder      S           5000A

     BEGIN
       CLEAR errorDs;
       errorDs.timestamp = %CHAR(%NOW());
       errorDs.source = 'ORCHSVC';

       xmlBuilder = '<?xml version="1.0" encoding="UTF-8"?>' + x'0D0A';
       xmlBuilder = xmlBuilder +
         '<evidence>' + x'0D0A';
       xmlBuilder = xmlBuilder +
         '  <taskId>' + %TRIM(taskId) + '</taskId>' + x'0D0A';
       xmlBuilder = xmlBuilder +
         '  <generatedAt>' + %CHAR(%NOW()) +
         '</generatedAt>' + x'0D0A';
       xmlBuilder = xmlBuilder +
         '  <gateResults>' + x'0D0A';

       FOR i = 1 BY 1 UNTIL i > resultCount;
         xmlBuilder = xmlBuilder +
           '    <gateResult>' + x'0D0A';
         xmlBuilder = xmlBuilder +
           '      <gateId>' + %TRIM(gateResults(i).gateId) +
           '</gateId>' + x'0D0A';
         xmlBuilder = xmlBuilder +
           '      <gateName>' + %TRIM(gateResults(i).gateName) +
           '</gateName>' + x'0D0A';
         xmlBuilder = xmlBuilder +
           '      <passed>' + %TRIM(gateResults(i).passed) +
           '</passed>' + x'0D0A';
         xmlBuilder = xmlBuilder +
           '      <message>' + %TRIM(gateResults(i).message) +
           '</message>' + x'0D0A';
         xmlBuilder = xmlBuilder +
           '      <resultTime>' + %TRIM(gateResults(i).resultTime) +
           '</resultTime>' + x'0D0A';

         FOR j = 1 BY 1
           UNTIL j > gateResults(i).evidenceCount;
           xmlBuilder = xmlBuilder +
             '      <evidence>' + x'0D0A';
           xmlBuilder = xmlBuilder +
             '        <key>' +
             %TRIM(gateResults(i).evidence(j).evidKey) +
             '</key>' + x'0D0A';
           xmlBuilder = xmlBuilder +
             '        <value>' +
             %TRIM(gateResults(i).evidence(j).evidValue) +
             '</value>' + x'0D0A';
           xmlBuilder = xmlBuilder +
             '      </evidence>' + x'0D0A';
         ENDFOR;

         xmlBuilder = xmlBuilder +
           '    </gateResult>' + x'0D0A';
       ENDFOR;

       xmlBuilder = xmlBuilder +
         '  </gateResults>' + x'0D0A';
       xmlBuilder = xmlBuilder +
         '</evidence>' + x'0D0A';

       xmlOutput = xmlBuilder;

       RETURN;

     END-P;

      * ================================================================
      * End of ORCHSVC
      * ================================================================
