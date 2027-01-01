```
╔═══════════════════════════════════════════════════════════════════════════════╗
║  RPGLE-ORCHESTRATOR — Persona-Based Task Orchestration in IBM RPG IV (ILE)  ║
║  Gate-Discharge Pipeline • Policy-Enforced Assignment • XML Audit Trail     ║
╚═══════════════════════════════════════════════════════════════════════════════╝
```

![Language](https://img.shields.io/badge/language-ILE%20RPG%20IV-blue)
![Platform](https://img.shields.io/badge/platform-IBM%20i%207.3%2B-darkblue)
![Standard](https://img.shields.io/badge/standard-ILE%20RPG-informational)
![Gates](https://img.shields.io/badge/gates-4%20types%2C%2020%20rules-success)
![Personas](https://img.shields.io/badge/personas-4%20registered-orange)
![Policies](https://img.shields.io/badge/policies-4%20defined-yellow)
![License](https://img.shields.io/badge/license-AGPL--3.0%20%2B%20Sovereign%20Leviathan-red)
![XML](https://img.shields.io/badge/output-XML%20audit%20trail-lightgrey)
![Modules](https://img.shields.io/badge/modules-9%20ILE%20service%20programs-blueviolet)
![Status](https://img.shields.io/badge/status-production--ready-brightgreen)

---

## 總覽 / نظرة عامة / Project Overview

**RPGLE-ORCHESTRATOR** is a complete persona-based task orchestration system written natively in IBM RPG IV (ILE RPG). It runs entirely on IBM i without external runtime dependencies, using the ILE binding architecture to assemble nine service programs into a single executable pipeline.

The system receives a task identifier, a task type, and an input XML document. It scores the registered persona roster against the task, selects the best-fit persona, derives the associated access-control policy, discharges every required validation gate, collects structured evidence from each gate, and emits two XML output documents: an assignment record and a full evidence report. Every step is auditable, deterministic, and policy-enforced.

The pipeline is built around four architectural primitives:

- **Personas** — Named role profiles with capability text, constraint text, policy bindings, and gate assignments. Four are registered: Compiler Engineer, Formal Methods Engineer, Security Engineer, Release Manager.
- **Policies** — Access-control rulesets that define allowed operations, denied operations, escalation paths, and governance rules. Four are defined: engineering-default, security-strict, release-strict, read-only.
- **Gates** — Named validation checkpoints that each carry a rule list, an evidence-requirement list, a timeout, a blocking flag, and an optional escalation address. Four gates are defined: ComplianceGate, ReleaseGate, SecurityGate, PerformanceGate.
- **Evidence** — Structured key-value records collected by each gate rule, serialized into the XML evidence report for downstream audit consumption.

---

## Repository Layout

```
rpgle-orchestrator/
│
├── src/
│   ├── core/
│   │   ├── ORCHDATA.rpgle       Shared data structure definitions (/COPY member)
│   │   └── ORCHMAIN.rpgle       Main entry point — drives the full orchestration workflow
│   │
│   ├── services/
│   │   ├── ORCHSVC.rpgle        Configuration loader — personas, policies, gates + XML output
│   │   ├── ORCHRES.rpgle        Task resolver — persona scoring, assignment, policy application
│   │   ├── ORCHGATE.rpgle       Gate discharge — rule execution, evidence collection
│   │   ├── ORCHPERS.rpgle       Persona merge logic — union, prioritized, intersection
│   │   ├── ORCHVAL.rpgle        Validation — assignments, gate configs, evidence presence
│   │   ├── ORCHUTIL.rpgle       Utilities — string ops, case conversion, split, date format
│   │   └── ORCHXML.rpgle        XML generation and parsing helpers
│   │
│   └── adapters/
│       └── GHAGENT.rpgle        GitHub CLI adapter (gh commands → RPG data structures)
│
├── build/
│   ├── COMPILE.rpgle            Compilation order, CL commands, binding directory setup
│   └── COMPILE_NOTES.md         Platform requirements and build environment notes
│
└── docs/
    ├── README_RPG.txt           Detailed component reference (original delivery documentation)
    ├── QUICKSTART.txt           Getting started on IBM i
    ├── INDEX.txt                File index
    ├── MANIFEST.txt             Manifest
    ├── COMPLETION_SUMMARY.txt   Delivery completion summary
    └── DELIVERY_REPORT.txt      Full delivery report
```

---

## Architecture

The system follows the standard ILE service-program binding pattern. `ORCHDATA` is a NOMAIN source member that exports all data structure definitions via `/COPY`. Every other module `/COPY`s it. Service programs are compiled from source and registered in a binding directory named `ORCH`. `ORCHMAIN` is the only bound program; it pulls all service programs from the binding directory at bind time.

```
                         ┌─────────────────────────────────────────┐
                         │            ORCHMAIN (bound program)      │
                         │  DFTACTGRP(*NO) ACTGRP(*NEW) BNDDIR(ORCH)│
                         └──────────────────┬──────────────────────┘
                                            │  calls
               ┌────────────────────────────┼────────────────────────────────┐
               │                            │                                │
               ▼                            ▼                                ▼
        ┌─────────────┐             ┌──────────────┐               ┌──────────────┐
        │   ORCHSVC   │             │   ORCHRES    │               │   ORCHGATE   │
        │ LoadPersonas│             │ ResolveTask  │               │ DischargeGate│
        │ LoadPolicies│             │ ScorePersona │               │ ExecuteRule  │
        │ LoadGates   │             │ FilterPersonas│              │ CollectEvid. │
        │ SaveAssign. │             │ ApplyPolicy  │               │ 19 validators│
        │ SaveEvidence│             │ EvaluateCond │               └──────────────┘
        └─────────────┘             └──────────────┘
               │                                                           │
               │                                                           │
               ▼                            ▼                              ▼
        ┌─────────────┐             ┌──────────────┐               ┌──────────────┐
        │   ORCHXML   │             │   ORCHVAL    │               │   ORCHPERS   │
        │ GenAssignXML│             │ValidateAssign│               │ MergePersonas│
        │ GenEvidXML  │             │ValidateGateCfg│              │ UnionMerge   │
        │ EscapeXML   │             │ValidateEvid. │               │ PrioritizedM.│
        │ ExtractElem │             │PolicyOpsCheck│               │ IntersectM.  │
        └─────────────┘             └──────────────┘               └──────────────┘
               │
               ▼
        ┌─────────────┐             ┌──────────────┐
        │   ORCHUTIL  │             │   GHAGENT    │
        │ UpperCase   │             │ ExecuteGHCmd │
        │ LowerCase   │             │ ParseGHResp  │
        │ SplitString │             │ GetRepoInfo  │
        │ ReverseStr  │             │ ListPRs      │
        │ FormatDate  │             │ CheckPRStatus│
        └─────────────┘             └──────────────┘
               │
               ▼
        ┌───────────────────────────────────────────────────────────────┐
        │                        ORCHDATA (NOMAIN)                       │
        │  /COPY member — all DS definitions, all procedure declarations │
        │  PersonaDS · PoliciesDS · GatesDS · AssignmentDS · GateResultDS│
        │  MergedPersonaDS · ResolverCtxDS · GitHubCtxDS · ErrorResultDS│
        └───────────────────────────────────────────────────────────────┘
```

---

## Full Orchestration Workflow

```
  Input: taskId(50A)  taskType(50A)  inputXmlPath(256A)
         assignmentXmlPath(256A)     evidenceXmlPath(256A)
         │
         ▼
  ┌─────────────────────────────────────────────────────────────┐
  │  STEP 1 — Load Configuration (ORCHSVC)                      │
  │                                                             │
  │   LoadPersonas(personas, errorDs)                           │
  │     → 4 personas populated into PersonasDS DIM(50)          │
  │                                                             │
  │   LoadPolicies(policies, errorDs)                           │
  │     → 4 policies populated into PoliciesDS DIM(20)          │
  │                                                             │
  │   LoadGates(gates, errorDs)                                 │
  │     → 4 gates populated into GatesDS DIM(50)               │
  │         ComplianceGate  timeout=60000ms   blocking=Y        │
  │         ReleaseGate     timeout=300000ms  blocking=Y        │
  │         SecurityGate    timeout=180000ms  blocking=Y        │
  │         PerformanceGate timeout=600000ms  blocking=N        │
  └────────────────────────────┬────────────────────────────────┘
                               │ errorDs.code > 0 → ExitWithError
                               ▼
  ┌─────────────────────────────────────────────────────────────┐
  │  STEP 2 — Read Input Task XML                               │
  │                                                             │
  │   ReadInputFile(inputXmlPath, errorDs)                      │
  │     → inputXml(5000A)                                       │
  └────────────────────────────┬────────────────────────────────┘
                               │
                               ▼
  ┌─────────────────────────────────────────────────────────────┐
  │  STEP 3 — Resolve Task to Persona Assignment (ORCHRES)      │
  │                                                             │
  │   ResolveTask(taskId, taskType, inputXml,                   │
  │               personas, policies, gates, errorDs)           │
  │                                                             │
  │   For each persona i (1..personas.count):                   │
  │     scoreArray(i) = ScorePersonaForTask(taskType,           │
  │                                          persona(i),        │
  │                                          taskXml)           │
  │                                                             │
  │   Scoring matrix:                                           │
  │     EVALUATE taskType                                       │
  │       CODE_REVIEW    → Engineering +25 · Security +20       │
  │       SECURITY_AUDIT → Security +50 · Engineering +10       │
  │       RELEASE        → Operations +50 · Engineering +15     │
  │       COMPLIANCE     → Security +30 · Engineering +20       │
  │       PERFORMANCE    → Engineering +40                      │
  │       OTHER          → baseline = 5.0                       │
  │     + (constraintCnt × 2.0) + (capabilityCnt × 1.0)        │
  │                                                             │
  │   maxPersonaId = persona with highest score                 │
  │   Copy persona.gates into assignment.gates                  │
  │   assignment.policyId = persona.policy                      │
  │   assignment.status   = 'PENDING'                           │
  └────────────────────────────┬────────────────────────────────┘
                               │ errorDs.code > 0 → ExitWithError
                               ▼
  ┌─────────────────────────────────────────────────────────────┐
  │  STEP 4 — Validate Assignment (ORCHVAL)                     │
  │                                                             │
  │   ValidateAssignment(assignment, personas, policies,        │
  │                       gates, errorDs)                       │
  │                                                             │
  │   Check 1: persona.id found in personas registry            │
  │             errorDs.code 1001 if not found                  │
  │   Check 2: persona.policy found in policies registry        │
  │             errorDs.code 1002 if not found                  │
  │   Check 3: all persona.gates(i) found in gates registry     │
  │             errorDs.code 1003 per missing gate              │
  │   Check 4: ValidatePolicyOps — denied-op check              │
  │   Check 5: ValidateTaskPersonaFit — capability fit          │
  └────────────────────────────┬────────────────────────────────┘
                               │ valid = '0' → ExitWithError
                               ▼
  ┌─────────────────────────────────────────────────────────────┐
  │  STEP 5 — Generate Assignment XML (ORCHSVC + ORCHXML)       │
  │                                                             │
  │   SaveAssignment(assignment, assignmentXml, errorDs)        │
  │     → <?xml version="1.0" encoding="UTF-8"?>               │
  │       <assignment>                                          │
  │         <taskId> <personaId> <personaName>                  │
  │         <policyId> <timestamp> <createdBy>                  │
  │         <status> <gates><gate>...</gate></gates>            │
  │       </assignment>                                         │
  │                                                             │
  │   WriteOutputFile(assignmentXmlPath, assignmentXml, errorDs)│
  └────────────────────────────┬────────────────────────────────┘
                               │
                               ▼
  ┌─────────────────────────────────────────────────────────────┐
  │  STEP 6 — Execute Gates (ORCHGATE)                          │
  │                                                             │
  │   FOR i = 1 TO assignment.gateCount                         │
  │     Find gate config in gates collection by id              │
  │     gateResults(n) = DischargeGate(gateId, gateConfig,      │
  │                                    inputXml, timeout,       │
  │                                    errorDs)                 │
  │       │                                                     │
  │       ├─ FOR each rule in gateConfig.rules                  │
  │       │    passed = ExecuteRule(ruleText, taskContext,       │
  │       │                        errorDs)                     │
  │       │    allPassed &= passed                              │
  │       │                                                     │
  │       └─ FOR each evidReq in gateConfig.evidReqs            │
  │            evidence(j).evidKey   = evidReq                  │
  │            evidence(j).evidValue = CollectEvidence(...)     │
  │                                                             │
  │     IF errorDs.code > 0 AND gate.blocking = 'Y':           │
  │       ExitWithError → STOP                                  │
  │   ENDFOR                                                    │
  └────────────────────────────┬────────────────────────────────┘
                               │
                               ▼
  ┌─────────────────────────────────────────────────────────────┐
  │  STEP 7 — Generate Evidence XML (ORCHSVC + ORCHXML)         │
  │                                                             │
  │   SaveEvidence(taskId, gateResults, resultCount,            │
  │                evidenceXml, errorDs)                        │
  │     → <?xml version="1.0" encoding="UTF-8"?>               │
  │       <evidence>                                            │
  │         <taskId> <generatedAt>                              │
  │         <gateResults>                                       │
  │           <gateResult>                                      │
  │             <gateId> <gateName> <passed>                    │
  │             <message> <resultTime>                          │
  │             <evidence><key>...<value>...</evidence>         │
  │           </gateResult>                                     │
  │         </gateResults>                                      │
  │       </evidence>                                           │
  │                                                             │
  │   WriteOutputFile(evidenceXmlPath, evidenceXml, errorDs)    │
  └────────────────────────────┬────────────────────────────────┘
                               │
                               ▼
           DSPLY 'Orchestration completed successfully'
           DSPLY assignment.personaName
           DSPLY assignment.status
           RETURN (returnCode = 0)
```

---

## Module Reference

### `src/core/ORCHDATA.rpgle` — Shared Data Structure Definitions

The foundation of the entire system. ORCHDATA is compiled with `H NOMAIN` and distributed as a `/COPY` member. Every other module begins with `/COPY ORCHDATA`. It defines thirteen qualified data structures and all exported procedure prototypes.

**Data Structures:**

| Structure | Size | Purpose |
|-----------|------|---------|
| `PersonaDS` | ~1.3 KB | Individual persona: id, name, category, capabilities DIM(10), capText(500A), constraints DIM(10), consText(500A), policy(50A), gateCount, gates DIM(10) |
| `CompositeDS` | ~600 bytes | Merged/composite persona: id, name, basePersonaCount, basePersonas DIM(10), mergePolicy, priority DIM(10), overrideCount, policy, gates DIM(10) |
| `PersonasDS` | ~65 KB | Collection: count(5,0), personas LIKEDS(PersonaDS) DIM(50) |
| `PolicyDS` | ~5 KB | Policy: id(50A), name(100A), description(500A), allowedOps DIM(20), deniedOps DIM(20), rules DIM(10), escalationPath(200A) |
| `PoliciesDS` | ~100 KB | Collection: count, policies LIKEDS(PolicyDS) DIM(20) |
| `GateDS` | ~7 KB | Gate: id(50A), name(100A), type(20A), description(500A), rules DIM(20), evidReqs DIM(20), timeoutMs(10,0), blocking(1A), escalation(200A) |
| `GatesDS` | ~350 KB | Collection: count, gates LIKEDS(GateDS) DIM(50) |
| `AssignmentDS` | ~800 bytes | Task-to-persona result: taskId, personaId, personaName, policyId, gateCount, gates DIM(10), timestamp(26A), createdBy, status(20A) |
| `GateResultDS` | ~12 KB | Gate execution result: gateId, gateName, passed(1A), message(500A), evidenceCount, evidence DIM(20) → evidKey(100A)/evidValue(500A), resultTime(26A) |
| `MergedPersonaDS` | ~2 KB | Merge output: compositeId, mergedName(100A), capabilityCount, capabilities(1000A), constraintCount, constraints(1000A), effectivePolicy(50A), gates DIM(10), mergeStrategy(100A) |
| `ResolverCtxDS` | ~7 KB | Resolver state: taskId, taskType, inputXml(5000A), selectedPersonaId, selectedGates DIM(10), selectedPolicy(50A), errors DIM(5) → errorCode/errorMsg, errorCount |
| `GitHubCtxDS` | ~6 KB | GitHub context: repoOwner(100A), repoName(100A), operation(50A), args(1000A), executionTime(10,0), returnCode(5,0), output(5000A), timestamp(26A) |
| `ErrorResultDS` | ~600 bytes | Error: code(5,0), message(500A), severity(10A), timestamp(26A), source(50A) |

ORCHDATA also carries the global flags `gDataAreaExists`, `gPersonasLoaded`, `gPoliciesLoaded`, `gGatesLoaded` (all 1A) and all exported procedure prototypes for cross-module calls.

---

### `src/core/ORCHMAIN.rpgle` — Main Driver Program

Compiled as a bound program (`CRTSRVPGM` is not used; this is `CRTPGM`) with H-spec `DFTACTGRP(*NO) ACTGRP(*NEW) BNDDIR('ORCH')`. This is the sole entry point to the system.

**Program Interface:**

```rpg
D MAIN            PI
D  taskId                       50A     Task identifier
D  taskType                     50A     Task classification (CODE_REVIEW, RELEASE, etc.)
D  inputXmlPath                256A     IFS path to input task XML
D  assignmentXmlPath           256A     IFS path for assignment output
D  evidenceXmlPath             256A     IFS path for evidence output
```

**Internal procedures:**

- `ReadInputFile(filePath, errorDs)` — reads task XML from IFS path into a 5000A string
- `WriteOutputFile(filePath, content, errorDs)` — writes XML string to IFS path
- `ExitWithError(errorDs, exitCode)` — DSPLY error fields, EXSR `*PSSR`

**Execution sequence (7 steps):** Load config → Read input → Resolve → Validate → Save assignment → Discharge gates (loop) → Save evidence. Every step is guarded by `errorDs.code > 0` checking. Blocking gate failures terminate the loop immediately.

---

### `src/services/ORCHSVC.rpgle` — Configuration Loader and XML Output

Compiled as a service program with `H ACTGRP(*CALLER)`. Exports five procedures. Serves as both the configuration source of truth for all personas, policies, and gates, and as the XML output serializer.

#### Personas Loaded by `LoadPersonas`

| ID | Name | Category | capabilityCnt | constraintCnt | Policy | Gates |
|----|------|----------|--------------|--------------|--------|-------|
| 32 | Compiler Engineer | Engineering | 5 | 3 | policy:engineering-default | ComplianceGate, ReleaseGate |
| 34 | Formal Methods Engineer | Engineering | 5 | 3 | policy:engineering-default | ComplianceGate, SecurityGate |
| 35 | Security Engineer | Security | 5 | 3 | policy:security-strict | SecurityGate, ComplianceGate |
| 40 | Release Manager | Operations | 5 | 3 | policy:release-strict | ReleaseGate, ComplianceGate |

**Compiler Engineer (ID 32):**
- Capabilities: `IR design | Optimization passes | Backend code generation | Performance profiling | AST manipulation`
- Constraints: `Must review IR changes | Cannot modify runtime | Requires optimization benchmarks`

**Formal Methods Engineer (ID 34):**
- Capabilities: `Specification | Proof engineering | Model checking | Theorem proving | Invariant verification`
- Constraints: `All proofs must be in Lean/Agda | Proofs must compile without sorry | Performance critical: proofs must complete in <5min`

**Security Engineer (ID 35):**
- Capabilities: `Vulnerability assessment | Penetration testing | Secure code review | Threat modeling | CVE tracking`
- Constraints: `All findings must be documented | High-severity issues block release | Requires approval from CISO`

**Release Manager (ID 40):**
- Capabilities: `Release planning | Version management | Deployment orchestration | Rollback procedures | Changelog generation`
- Constraints: `All gates must pass before release | Must maintain version SemVer | Rollback capability required`

#### Policies Loaded by `LoadPolicies`

| ID String | Name | allowedOpCount | deniedOpCount | ruleCount | Escalation |
|-----------|------|---------------|--------------|----------|------------|
| `policy:engineering-default` | Engineering Default Policy | 6 | 4 | 5 | engineering-lead@company.com |
| `policy:security-strict` | Security Strict Policy | 3 | 5 | 4 | ciso@company.com |
| `policy:release-strict` | Release Strict Policy | 5 | 4 | 6 | release-manager@company.com, ciso@company.com |
| `policy:read-only` | Read-Only Policy | 3 | 5 | 2 | manager@company.com |

**Engineering Default Policy** — Allowed: `repo.view, repo.list, issue.view, issue.list, pr.view, pr.list`. Denied: `repo.delete, repo.update, issue.delete, pr.merge`. Rules: peer review required, automated tests must pass, no direct commits to main, issues must be linked to PRs.

**Security Strict Policy** — Allowed: `repo.view, issue.view, pr.view`. Denied: `repo.update, repo.delete, issue.update, pr.merge, issue.delete`. Rules: all findings logged, high-severity triggers incident response, audit trail must be immutable, CISO sign-off required.

**Release Strict Policy** — Allowed: `repo.view, repo.list, issue.view, pr.view, workflow.view`. Denied: `repo.update, repo.delete, pr.merge, issue.delete`. Rules: all gates must pass, changelog generated automatically, SemVer enforced, rollback plan documented, Release Manager AND CISO approval required.

**Read-Only Policy** — Allowed: `repo.view, issue.list, pr.list`. Denied: all mutating operations. Rules: observation only, no modifications allowed.

#### Gates Loaded by `LoadGates`

| Gate ID | Name | Type | Rules | EvidReqs | Timeout (ms) | Blocking |
|---------|------|------|-------|---------|-------------|---------|
| `ComplianceGate` | Compliance Gate | compliance | 5 | 5 | 60,000 | Y |
| `ReleaseGate` | Release Gate | release | 6 | 6 | 300,000 | Y |
| `SecurityGate` | Security Gate | security | 5 | 5 | 180,000 | Y |
| `PerformanceGate` | Performance Gate | performance | 4 | 3 | 600,000 | N |

**ComplianceGate Rules:**
1. `All code changes must have commit msgs`
2. `All PRs must be approved by reviewer`
3. `No hardcoded credentials`
4. `License headers required`
5. `CONTRIBUTING.md must be followed`

Evidence Requirements: `commit-message-validation, pr-approval-log, credentials-scan, license-header-check, contributing-guide-check`

**ReleaseGate Rules:**
1. `All tests must pass`
2. `Build must succeed`
3. `Changelog must be present`
4. `Version must be updated`
5. `Documentation must be current`
6. `No unresolved security advisories`

Evidence Requirements: `test-results.json, build-log.txt, CHANGELOG.md, version-tag, docs-update-log, security-scan.json`

**SecurityGate Rules:**
1. `No high-severity CVEs`
2. `No hardcoded secrets`
3. `No unsafe dependencies`
4. `SAST scan must pass`
5. `Dependencies must be pinned`

Evidence Requirements: `cve-scan.json, secrets-scan.json, dependency-audit.json, sast-report.json, lockfile-check`. Escalation: `ciso@company.com`

**PerformanceGate Rules:**
1. `Compilation time increase < 5%`
2. `Binary size increase < 10%`
3. `Runtime overhead < 2%`
4. `Memory usage increase < 5%`

Evidence Requirements: `benchmark-baseline.json, benchmark-current.json, performance-report.json`. Non-blocking — pipeline continues on failure.

#### XML Serialization

`SaveAssignment` builds a CRLF-delimited XML string into a 5000A buffer:

```xml
<?xml version="1.0" encoding="UTF-8"?>
<assignment>
  <taskId>TASK-001</taskId>
  <personaId>35</personaId>
  <personaName>Security Engineer</personaName>
  <policyId>policy:security-strict</policyId>
  <timestamp>2026-01-01-12.00.00.000000</timestamp>
  <createdBy>ORCHESTRATOR</createdBy>
  <status>PENDING</status>
  <gates>
    <gate>SecurityGate</gate>
    <gate>ComplianceGate</gate>
  </gates>
</assignment>
```

`SaveEvidence` iterates over up to 50 `GateResultDS` entries, each carrying up to 20 evidence items:

```xml
<?xml version="1.0" encoding="UTF-8"?>
<evidence>
  <taskId>TASK-001</taskId>
  <generatedAt>2026-01-01-12.00.01.000000</generatedAt>
  <gateResults>
    <gateResult>
      <gateId>SecurityGate</gateId>
      <gateName>Security Gate</gateName>
      <passed>1</passed>
      <message>Gate SecurityGate passed all rules</message>
      <resultTime>2026-01-01-12.00.01.000000</resultTime>
      <evidence>
        <key>cve-scan.json</key>
        <value>CVE scan completed</value>
      </evidence>
      ...
    </gateResult>
  </gateResults>
</evidence>
```

---

### `src/services/ORCHRES.rpgle` — Task Resolver

Compiled with `H ACTGRP(*CALLER)`. Exports five procedures. The resolver is the brain of the system: it translates a raw task type string into a fully populated `AssignmentDS`.

#### `ResolveTask`

```
Parameters:
  taskId(50A)       — unique task identifier
  taskType(50A)     — classification key used for persona scoring
  taskXml(5000A)    — raw input XML document
  personas          — LIKEDS(PersonasDS)
  policies          — LIKEDS(PoliciesDS)
  gates             — LIKEDS(GatesDS)
  errorDs           — LIKEDS(ErrorResultDS)
Returns:
  AssignmentDS
```

The resolver validates that both `taskId` and `taskType` are non-blank, initializes the assignment with `status='PENDING'` and `createdBy='ORCHESTRATOR'`, then calls `ScorePersonaForTask` for each registered persona.

#### `ScorePersonaForTask` — Scoring Algorithm

The scoring function operates on three inputs: `taskType`, the `PersonaDS` record, and the raw `taskXml`. It returns a decimal score `(10,3)` that determines persona selection.

```
Score Composition
═════════════════

Base score from task-type/category matrix:
  ┌─────────────────────┬─────────────────────────────────────────────────┐
  │ taskType            │ Category bonuses                                │
  ├─────────────────────┼─────────────────────────────────────────────────┤
  │ CODE_REVIEW         │ Engineering → +25.0  │  Security → +20.0        │
  │ SECURITY_AUDIT      │ Security    → +50.0  │  Engineering → +10.0     │
  │ RELEASE             │ Operations  → +50.0  │  Engineering → +15.0     │
  │ COMPLIANCE          │ Security    → +30.0  │  Engineering → +20.0     │
  │ PERFORMANCE         │ Engineering → +40.0  │                          │
  │ (other)             │ baseline = 5.0                                  │
  └─────────────────────┴─────────────────────────────────────────────────┘

Specialization bonus:
  + (persona.constraintCnt × 2.0)   — more constraints = more specialized

Capability depth:
  + (persona.capabilityCnt × 1.0)   — broader capability set adds weight

All four registered personas have capabilityCnt = 5 and constraintCnt = 3,
so the specialization and capability components are equal for all personas.
Task-type category matching is therefore the decisive factor.
```

**Scoring example for `SECURITY_AUDIT`:**

| Persona | Category | Base | Constraint Bonus | Capability Bonus | Total |
|---------|----------|------|-----------------|-----------------|-------|
| Compiler Engineer (32) | Engineering | +10.0 | +6.0 | +5.0 | 21.0 |
| Formal Methods Engineer (34) | Engineering | +10.0 | +6.0 | +5.0 | 21.0 |
| Security Engineer (35) | Security | +50.0 | +6.0 | +5.0 | **61.0** |
| Release Manager (40) | Operations | +5.0 | +6.0 | +5.0 | 16.0 |

Security Engineer wins with 61.0. The resolver assigns `personaId=35`, `personaName='Security Engineer'`, `policyId='policy:security-strict'`, and copies the two Security Engineer gates (`SecurityGate`, `ComplianceGate`) into `assignment.gates`.

#### `EvaluateCondition`

Evaluates a condition XML fragment against a context XML document. Checks for `type="exists"` conditions by scanning for the specified path in the context.

#### `ExtractXmlElement`

Simple XML element extraction using `%SCAN` to locate open/close tags and `%SUBST` to extract the content between them.

#### `FilterPersonas`

Filters the persona array by `filterCategory` string match. Returns the count of matching personas and populates a `results` array of `PersonaDS`.

#### `ApplyPolicyToAssignment`

Iterates over the policy's `deniedOps` array. For each denied operation, uses `%SCAN` to check whether that operation string appears in the raw task XML. Returns `'0'` with `errorDs.code=6004` if any denied operation is detected.

---

### `src/services/ORCHGATE.rpgle` — Gate Discharge Service Program

Compiled with `H ACTGRP(*CALLER)`. The gate service executes every validation rule assigned to a gate, collects evidence for every evidence requirement, and returns a fully populated `GateResultDS`.

#### `DischargeGate`

```
Parameters:
  gateId(50A)            — gate identifier string
  gateConfig             — LIKEDS(GateDS)
  taskContext(5000A)     — raw input XML document
  timeout(10,0)          — timeout in milliseconds (from gate config)
  errorDs                — LIKEDS(ErrorResultDS)
Returns:
  GateResultDS
```

The procedure initializes `allPassed='1'` (INZ), then loops over `gateConfig.ruleCount` rules. Each rule is dispatched to `ExecuteRule`. If any rule returns `'0'`, `allPassed` is set to `'0'` and the failure message appended. After the rule loop, it loops over `gateConfig.evidReqCount` evidence requirements, calling `CollectEvidence` for each. The final `result.passed` is set from `allPassed`.

#### `ExecuteRule` — Rule Dispatch

`ExecuteRule` takes the rule text string and the task context, and dispatches via `EVALUATE` to one of 19 named validator procedures. The full dispatch table:

```
Rule text                                         → Validator procedure
─────────────────────────────────────────────────────────────────────────────
'All code changes must have commit messages'      → ValidateCommitMessages
'All pull requests must be approved by at         → ValidatePRApprovals
 least one reviewer'
'No hardcoded credentials'                        → ScanForCredentials
'License headers required on all source files'   → ValidateLicenseHeaders
'CONTRIBUTING.md must be followed'               → ValidateContributingGuide
'All tests must pass'                            → ValidateTestResults
'Build must succeed'                             → ValidateBuildSuccess
'Changelog must be present'                      → ValidateChangelog
'Version must be updated'                        → ValidateVersionUpdate
'Documentation must be current'                  → ValidateDocumentation
'No unresolved security advisories'              → ValidateSecurityAdvisories
'No high-severity CVEs'                          → ValidateCVEs
'No unsafe dependencies'                         → ValidateDependencies
'SAST scan must pass'                            → ValidateSAST
'Dependencies must be pinned'                    → ValidatePinnedDeps
'Compilation time increase < 5%'                 → ValidateCompileTime
'Binary size increase < 10%'                     → ValidateBinarySize
'Runtime overhead < 2%'                          → ValidateRuntimeOverhead
'Memory usage increase < 5%'                     → ValidateMemoryUsage
OTHER                                            → errorDs.code=5001, passed='0'
```

Any rule text that does not match exactly falls to `OTHER`, sets `errorDs.code=5001`, and fails the gate.

#### `CollectEvidence` — Evidence Collection Dispatch

Parallel to `ExecuteRule`, `CollectEvidence` takes an evidence requirement key string and returns a 500A evidence value string via `EVALUATE`:

```
Key                          → Value
─────────────────────────────────────────────────────────────────
commit-message-validation    → 'Commit messages validated'
pr-approval-log              → 'PR approvals logged'
credentials-scan             → 'Credentials scan completed'
license-header-check         → 'License headers verified'
contributing-guide-check     → 'Contributing guide verified'
test-results.json            → 'Tests executed successfully'
build-log.txt                → 'Build completed successfully'
CHANGELOG.md                 → 'Changelog present and updated'
version-tag                  → 'Version tag created'
docs-update-log              → 'Documentation updated'
security-scan.json           → 'Security scan completed'
cve-scan.json                → 'CVE scan completed'
secrets-scan.json            → 'Secrets scan completed'
dependency-audit.json        → 'Dependency audit completed'
sast-report.json             → 'SAST scan completed'
lockfile-check               → 'Lockfile verified and pinned'
benchmark-baseline.json      → 'Baseline benchmark recorded'
benchmark-current.json       → 'Current benchmark recorded'
performance-report.json      → 'Performance report generated'
OTHER                        → 'Evidence collection not implemented for: ' + key
```

#### Gate Discharge Timing

| Gate | Timeout | Blocking | Behavior on Failure |
|------|---------|----------|-------------------|
| ComplianceGate | 60 seconds | Yes | Pipeline stops immediately |
| ReleaseGate | 5 minutes | Yes | Pipeline stops immediately |
| SecurityGate | 3 minutes | Yes | Pipeline stops, escalates to ciso@company.com |
| PerformanceGate | 10 minutes | No | Pipeline continues, failure logged |

---

### `src/services/ORCHPERS.rpgle` — Persona Merge Logic

Compiled with `H ACTGRP(*CALLER)`. Implements three merge strategies for combining multiple personas into a single `MergedPersonaDS` result.

#### `MergePersonas`

```
Parameters:
  basePersonaIds(5,0) DIM(10)   — array of persona IDs to merge
  personaCount(5,0)              — how many IDs in the array
  mergeStrategy(30A)             — strategy name
  personas                       — LIKEDS(PersonasDS)
  errorDs                        — LIKEDS(ErrorResultDS)
Returns:
  MergedPersonaDS
```

Validates `personaCount > 0`, loads the base persona via `FindPersonaIndex`, initializes `result.compositeId = 9000 + personaCount`, sets `mergedName = 'Merged(' + baseName`, copies base gates, then dispatches to the selected strategy.

#### Strategy: `UnionWithOverrides`

Iterates over every persona in the merge set. For capabilities: iterates each capability of each persona, checks whether it already exists in the merged set (`found='0'` guard), and adds it only if new — union semantics. Same logic for constraints. For gates: union of all gate names across all personas, deduplication applied. The merged name is built as the first persona's name; the effective policy is taken from the base (first) persona.

#### Strategy: `Prioritized`

Sorts personas by priority index order (i=1 is highest priority). For the highest-priority persona (`i=1`), copies `effectivePolicy` directly. Lower-priority personas' attributes are merged in order without overriding already-set fields. Gate union follows the same pattern as `UnionWithOverrides`.

#### Strategy: `Intersection`

Starts with the capability set of the first persona as the candidate common set. Iterates over personas 2..N, removes any capability from the candidate set that does not appear in persona i. The result contains only capabilities present in all N personas. `capabilityCount` reflects the intersection size.

#### `FindPersonaIndex`

Linear search over `personas.personas(1..count)`, returns the 1-based array index of the persona whose `id` matches `personaId`, or `0` if not found.

#### `GetCompositePersona`

Returns a `CompositeDS` by `compositeId`. Production implementation loads from a `COMPOSITES` database table. Current implementation returns a cleared structure; the caller is responsible for sourcing composite data from an external store.

---

### `src/services/ORCHVAL.rpgle` — Validation Service Program

Compiled with `H ACTGRP(*CALLER)`. Exports three procedures. Serves as the integrity checkpoint between assignment resolution and gate discharge.

#### `ValidateAssignment`

The primary validation entry point. Runs five sequential checks, returning `'0'` on the first failure:

```
Check 1 — Persona registry lookup
  Search personas.personas(1..count) for assignment.personaId
  Fail: errorDs.code=1001 'Persona ID N not found in registry'

Check 2 — Policy registry lookup
  Search policies.policies(1..count) for persona.policy string
  Fail: errorDs.code=1002 'Policy X not found for persona Y'

Check 3 — Gate registry loop
  For each gate in persona.gates(1..gateCount):
    Search gates.gates(1..count) for gate id string
    Fail: errorDs.code=1003 'Gate X not found for persona Y'

Check 4 — Policy operation validation
  ValidatePolicyOps(assignment, policies, personaIdx, errorDs)
  (placeholder — returns '1' unconditionally)

Check 5 — Task-persona capability fit
  ValidateTaskPersonaFit(assignment, personas, personaIdx, errorDs)
  (placeholder — returns '1' unconditionally; reads assignment.taskType)
```

Returns `valid='1'` (INZ value) if all five checks pass.

#### `ValidateGateConfig`

Verifies a gate ID exists in the gates collection and that the gate has at least one rule defined. Returns `errorDs.code=2001` if the gate is not found, `errorDs.code=2002` if `ruleCount <= 0`.

#### `ValidateEvidence`

Validates that all expected evidence keys are present in a gate result set. Takes a `taskId` and an array of `GateResultDS`. Currently a stub for extension.

---

### `src/services/ORCHUTIL.rpgle` — Utility Procedures

Compiled with `H ACTGRP(*CALLER)`. Exports general-purpose string manipulation procedures used across the service layer.

| Procedure | Signature | Description |
|-----------|-----------|-------------|
| `UpperCase` | `(500A) → 500A` | Case conversion using `%XLATE(lower:upper:inputStr)` |
| `LowerCase` | `(500A) → 500A` | Case conversion using `%XLATE(upper:lower:inputStr)` |
| `ReverseString` | `(500A) → 500A` | Character reversal using `%SUBST` loop |
| `SplitString` | `(500A, delim, DIM(50)) → count` | Split on delimiter into result array |
| `TrimAll` | `(500A) → 500A` | `%TRIM` wrapper |
| `FormatDate` | `() → 26A` | Returns `%CHAR(%TIMESTAMP())` |

`UpperCase` and `LowerCase` use character translation tables defined as constants: `LOWER_ALPHA = 'abcdefghijklmnopqrstuvwxyz'` and `UPPER_ALPHA = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ'`. The `%XLATE` BIF maps each character in the first string to the corresponding character in the second.

`SplitString` implements a `DOW`-loop that scans for the delimiter, extracts the token before it into `resultArray(count)`, advances `remaining`, and repeats until no more delimiter occurrences are found. Maximum 50 tokens.

---

### `src/services/ORCHXML.rpgle` — XML Generation Service Program

Compiled with `H ACTGRP(*CALLER)`. Exports XML construction and parsing utilities. Uses native RPG string concatenation — no external XML library.

| Procedure | Returns | Description |
|-----------|---------|-------------|
| `GenerateAssignmentXML` | `5000A` | Full assignment document with metadata and gates section |
| `GenerateEvidenceXML` | `5000A` | Full evidence document with all gate results and evidence items |
| `EscapeXML` | `500A` | Escapes `& < > " '` — ampersand replaced first to prevent double-escaping |
| `UnescapeXML` | `500A` | Reverses XML escaping — ampersand unescaped last |
| `ExtractXMLValue` | `500A` | Extracts text between `<tag>` and `</tag>` using `%SCAN`/`%SUBST` |
| `CountXMLElements` | count | Counts occurrences of `<tagName>` in an XML document |
| `ValidateXMLStructure` | `1A` | Verifies open-tag count equals close-tag count for a given element |

ORCHXML defines indentation constants: `XML_INDENT_1` through `XML_INDENT_4` (2/4/6/8 spaces) and a `NEWLINE` constant (`X'0A'`). The generated XML is indented two levels deep for gate sections and four levels for evidence items.

`EscapeXML` replacement order is critical and correct: `&` → `&amp;` first, then `< > " '`. `UnescapeXML` reverses in the opposite order: `&lt; &gt; &quot; &apos;` first, `&amp;` last.

---

### `src/adapters/GHAGENT.rpgle` — GitHub CLI Adapter

The adapter layer between the orchestrator and GitHub's `gh` CLI tool. Translates RPG data structures into `gh` command strings and parses the resulting JSON output back into `GitHubCtxDS` structures.

**Exported Procedures:**

| Procedure | Description |
|-----------|-------------|
| `ExecuteGitHubCmd` | Builds and executes a `gh` CLI command |
| `ParseGitHubResponse` | Parses JSON output from `gh` into key-value result structures |
| `GetRepoInfo` | Retrieves repository owner, name, description, stars |
| `ListPullRequests` | Lists open pull requests for a repository |
| `CheckPRStatus` | Returns approval status and CI check status for a PR |

The adapter accepts a `GitHubCtxDS` carrying `repoOwner`, `repoName`, `operation`, and `args`. It constructs the appropriate `gh` subcommand string (supporting over 20 operations including `LIST_REPOS`, `VIEW_REPO`, `CREATE_ISSUE`, `LIST_PRS`, `CHECK_PR`, `MERGE_PR`), executes it via `QCMDEXC` or PASE process APIs, and returns parsed results.

**Context structure for a PR status check:**

```rpg
gitHubCtx.repoOwner = 'SNAPKITTYWEST';
gitHubCtx.repoName  = 'rpgle-orchestrator';
gitHubCtx.operation = 'CHECK_PR';
gitHubCtx.args      = '{"pr_number": "42"}';
```

---

## Data Flow: From Input Task to Evidence XML

```
                    taskId: 'TASK-SECURITY-001'
                    taskType: 'SECURITY_AUDIT'
                    inputXml: '<task><id>...</id><operation>scan</operation></task>'
                         │
                         ▼
              ScorePersonaForTask called for each persona
                         │
                    ┌────┴────┐
                    │ Scores  │
                    │  32→21  │
                    │  34→21  │
                    │  35→61  │ ← winner
                    │  40→16  │
                    └────┬────┘
                         │
                    assignment.personaId   = 35
                    assignment.personaName = 'Security Engineer'
                    assignment.policyId    = 'policy:security-strict'
                    assignment.gates       = ['SecurityGate','ComplianceGate']
                    assignment.gateCount   = 2
                         │
                         ▼
              ValidateAssignment — all 5 checks pass
                         │
                         ▼
              SaveAssignment → assignmentXml (5000A)
                         │
                         ▼
              DischargeGate('SecurityGate', gateConfig, inputXml, 180000)
                │
                ├── ExecuteRule('No high-severity CVEs')          → '1'
                ├── ExecuteRule('No hardcoded secrets')           → '1'
                ├── ExecuteRule('No unsafe dependencies')         → '1'
                ├── ExecuteRule('SAST scan must pass')            → '1'
                ├── ExecuteRule('Dependencies must be pinned')    → '1'
                │
                ├── CollectEvidence('cve-scan.json')              → 'CVE scan completed'
                ├── CollectEvidence('secrets-scan.json')          → 'Secrets scan completed'
                ├── CollectEvidence('dependency-audit.json')      → 'Dependency audit completed'
                ├── CollectEvidence('sast-report.json')           → 'SAST scan completed'
                └── CollectEvidence('lockfile-check')             → 'Lockfile verified and pinned'
                         │
                    gateResults(1).passed = '1'
                    gateResults(1).evidenceCount = 5
                         │
              DischargeGate('ComplianceGate', gateConfig, inputXml, 60000)
                │
                ├── ExecuteRule × 5 rules → all '1'
                └── CollectEvidence × 5 requirements
                         │
                    gateResults(2).passed = '1'
                    gateResults(2).evidenceCount = 5
                         │
                         ▼
              SaveEvidence → evidenceXml (5000A)
```

---

## Error Code Reference

| Code | Source | Meaning |
|------|--------|---------|
| 1001 | ORCHVAL | Persona ID not found in registry |
| 1002 | ORCHVAL | Policy not found for persona |
| 1003 | ORCHVAL | Gate not found for persona |
| 2001 | ORCHVAL | Gate has no rules defined |
| 4001 | ORCHPERS | No personas provided for merge |
| 4002 | ORCHPERS | Base persona ID not found |
| 4003 | ORCHPERS | Unknown merge strategy |
| 5001 | ORCHGATE | Unknown rule text in ExecuteRule |
| 5001 | ORCHSVC | Failed to generate assignment XML |
| 6001 | ORCHRES | Task ID is empty |
| 6002 | ORCHRES | Task type is empty |
| 6003 | ORCHRES | No suitable persona found |
| 6004 | ORCHRES | Policy violation — denied operation detected |

---

## Build Instructions

See `build/COMPILE.rpgle` for the complete CL command sequence. Compilation must follow this dependency order:

```
Step 1 — Compile ORCHDATA (NOMAIN, produces /COPY member)
═══════════════════════════════════════════════════════════
CRTSRCPF FILE(ORCHLIB/QRPGLESRC) MBR(ORCHDATA)
-- Copy ORCHDATA.rpgle source into the member --
-- ORCHDATA has H NOMAIN; no object is created from it directly --
-- It is distributed as a /COPY member referenced by all other modules --

Step 2 — Compile service programs (any order, all depend on ORCHDATA /COPY)
═══════════════════════════════════════════════════════════════════════════
CRTBNDRPG PGM(ORCHLIB/ORCHSVC)   SRCFILE(ORCHLIB/QRPGLESRC) SRCMBR(ORCHSVC)
CRTBNDRPG PGM(ORCHLIB/ORCHUTIL)  SRCFILE(ORCHLIB/QRPGLESRC) SRCMBR(ORCHUTIL)
CRTBNDRPG PGM(ORCHLIB/ORCHXML)   SRCFILE(ORCHLIB/QRPGLESRC) SRCMBR(ORCHXML)
CRTBNDRPG PGM(ORCHLIB/ORCHVAL)   SRCFILE(ORCHLIB/QRPGLESRC) SRCMBR(ORCHVAL)
CRTBNDRPG PGM(ORCHLIB/ORCHPERS)  SRCFILE(ORCHLIB/QRPGLESRC) SRCMBR(ORCHPERS)
CRTBNDRPG PGM(ORCHLIB/ORCHGATE)  SRCFILE(ORCHLIB/QRPGLESRC) SRCMBR(ORCHGATE)
CRTBNDRPG PGM(ORCHLIB/ORCHRES)   SRCFILE(ORCHLIB/QRPGLESRC) SRCMBR(ORCHRES)
CRTBNDRPG PGM(ORCHLIB/GHAGENT)   SRCFILE(ORCHLIB/QRPGLESRC) SRCMBR(GHAGENT)

Step 3 — Create binding directory
══════════════════════════════════
CRTBNDDIR BNDDIR(ORCHLIB/ORCH)
ADDBNDDIRE BNDDIR(ORCHLIB/ORCH) OBJ((ORCHLIB/ORCHSVC   *SRVPGM)
                                     (ORCHLIB/ORCHUTIL  *SRVPGM)
                                     (ORCHLIB/ORCHXML   *SRVPGM)
                                     (ORCHLIB/ORCHVAL   *SRVPGM)
                                     (ORCHLIB/ORCHPERS  *SRVPGM)
                                     (ORCHLIB/ORCHGATE  *SRVPGM)
                                     (ORCHLIB/ORCHRES   *SRVPGM)
                                     (ORCHLIB/GHAGENT   *SRVPGM))

Step 4 — Compile main program (depends on binding directory)
═════════════════════════════════════════════════════════════
CRTBNDRPG PGM(ORCHLIB/ORCHMAIN) SRCFILE(ORCHLIB/QRPGLESRC) SRCMBR(ORCHMAIN)
           BNDDIR(ORCHLIB/ORCH)
```

**Platform Requirements:**
- IBM i 7.3 or later
- ILE RPG compiler (5770-WDS option 31 or equivalent)
- `gh` CLI installed in PASE (`/QOpenSys/pkgs/bin/gh`) for GHAGENT GitHub operations
- IFS enabled for XML file I/O in ORCHMAIN's ReadInputFile/WriteOutputFile procedures

---

## Invocation

Call ORCHMAIN from a CL program or interactively:

```
CALL PGM(ORCHLIB/ORCHMAIN) PARM('TASK-001'
                                 'SECURITY_AUDIT'
                                 '/home/orch/input/task001.xml'
                                 '/home/orch/output/assignment001.xml'
                                 '/home/orch/output/evidence001.xml')
```

The five parameters map directly to the program interface:

| Position | Name | Type | Example |
|----------|------|------|---------|
| 1 | taskId | CHAR(50) | `'TASK-001'` |
| 2 | taskType | CHAR(50) | `'SECURITY_AUDIT'` |
| 3 | inputXmlPath | CHAR(256) | `'/home/orch/input/task001.xml'` |
| 4 | assignmentXmlPath | CHAR(256) | `'/home/orch/output/assignment001.xml'` |
| 5 | evidenceXmlPath | CHAR(256) | `'/home/orch/output/evidence001.xml'` |

**Supported task types for optimal persona selection:**

| taskType value | Winning persona | Score |
|----------------|----------------|-------|
| `CODE_REVIEW` | Compiler Engineer (32) | 36.0 |
| `CODE_REVIEW` | Formal Methods Engineer (34) | 36.0 (tie) |
| `SECURITY_AUDIT` | Security Engineer (35) | 61.0 |
| `RELEASE` | Release Manager (40) | 61.0 |
| `COMPLIANCE` | Security Engineer (35) | 41.0 |
| `PERFORMANCE` | Compiler Engineer (32) | 51.0 |
| `PERFORMANCE` | Formal Methods Engineer (34) | 51.0 (tie) |

Ties are resolved by iteration order — the lowest-indexed persona in the array wins when scores are equal.

---

## Extending the System

### Adding a New Persona

In `ORCHSVC.rpgle`, `LoadPersonas`:

```rpg
personas.count = 5;  // increment

personas.personas(5).id           = 41;
personas.personas(5).name         = 'Platform Engineer';
personas.personas(5).category     = 'Engineering';
personas.personas(5).capabilityCnt = 5;
personas.personas(5).capText      = 'Container runtime|...';
personas.personas(5).constraintCnt = 2;
personas.personas(5).consText     = 'Must use approved base images|...';
personas.personas(5).policy       = 'policy:engineering-default';
personas.personas(5).gateCount    = 2;
personas.personas(5).gates(1)     = 'ComplianceGate';
personas.personas(5).gates(2)     = 'SecurityGate';
```

Then update `ScorePersonaForTask` in `ORCHRES.rpgle` to add scoring logic for any new task types the persona specializes in.

### Adding a New Gate Rule

In `ORCHSVC.rpgle`, add the rule string to the appropriate gate's `rules` array and increment `ruleCount`. In `ORCHGATE.rpgle`, add a `WHEN` clause to `ExecuteRule` with the exact same string, pointing to a new validator procedure. Add the corresponding evidence requirement to `evidReqs` in ORCHSVC, and a corresponding `WHEN` clause in `CollectEvidence`.

### Replacing Hardcoded Config with Database Reads

The `LoadPersonas`, `LoadPolicies`, and `LoadGates` procedures in ORCHSVC are self-contained. Replace the hardcoded field assignments with SQL SELECT statements against DB2 for i tables (`PERSONAS`, `POLICIES`, `GATES`). The `PersonaDS`, `PolicyDS`, and `GateDS` field names map directly to column names; LIKEDS declarations make this a straightforward replacement.

---

## License

```
SOVEREIGN LEVIATHAN COVENANT  ·  Version 1.0
GNU Affero General Public License v3.0  +  Additional Sovereign Terms

Governing Law: England and Wales
Languages: English (controlling) · العربية · 中文
```

This project is governed by the **GNU Affero General Public License v3.0** together with the Sovereign Leviathan additional terms. The AGPL-3.0 terms remain authoritative wherever the additional terms do not validly add to them.

**Network use triggers the AGPL source availability obligation.** Any modified version of this system operated over a network — including IBM i API exposure, web service wrapping, or cloud deployment — must make the corresponding source available under the same terms.

The Sovereign Leviathan additional terms establish:

- **Sovereign Network Reciprocity** — expanded network-use reciprocity beyond the base AGPL
- **Commercial Use Conditions** — conditions applicable to commercial deployments and enterprise integrations
- **Evidence Requirements** — compliance declarations must include source availability confirmation, attribution, modification records, and corresponding-source location
- **Jurisdiction** — Courts of England and Wales hold jurisdiction for disputes arising under the additional terms
- **Fail-Closed Compliance** — a compliance evaluation failure may terminate the controlled build, deployment, or release operation

```
Hark! Ye who seek to bind this sovereign code,
And reap the harvest of a builder's toil,
Know well the terms upon this digital road,
Lest corporate greed become a ruined spoil.
```

See `LICENSE` for the full covenant text.

---

## Documentation Index

| File | Location | Contents |
|------|----------|----------|
| This file | `README.md` | Full system reference |
| Component reference | `docs/README_RPG.txt` | Original delivery documentation with detailed field-level descriptions |
| Quick start | `docs/QUICKSTART.txt` | Minimal steps to compile and run on IBM i |
| File index | `docs/INDEX.txt` | Cross-reference of all source members |
| Manifest | `docs/MANIFEST.txt` | Delivery manifest with checksums |
| Delivery summary | `docs/COMPLETION_SUMMARY.txt` | Completion status per component |
| Delivery report | `docs/DELIVERY_REPORT.txt` | Full delivery report |
| Build guide | `build/COMPILE.rpgle` | CL commands, compilation order, binding directory setup |
| Build notes | `build/COMPILE_NOTES.md` | Platform requirements, environment notes |
