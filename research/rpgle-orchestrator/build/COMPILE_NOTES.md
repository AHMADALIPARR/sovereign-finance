# IBM i Orchestrator System - Source Files

## Complete File List

This directory contains 10 RPGLE source files forming a complete, self-contained orchestrator system for IBM i:

### Required Files (8 core modules):

1. **ORCHDATA.rpgle** (7.8 KB)
   - Data structure definitions (NOMAIN)
   - All DS structures: PersonaDS, PolicyDS, GateDS, AssignmentDS, etc.
   - Exported procedure declarations

2. **ORCHVAL.rpgle** (9.7 KB)
   - Validation service program
   - ValidateAssignment, ValidateGateConfig, ValidateEvidence
   - All constraint checking

3. **ORCHPERSE.rpgle** (11.5 KB)
   - Persona merge logic service program
   - MergePersonas with 3 strategies (UnionWithOverrides, Prioritized, Intersection)
   - GetCompositePersona

4. **ORCHGATE.rpgle** (16.3 KB)
   - Gate discharge service program
   - DischargeGate main procedure
   - 20+ gate rule validators (commit messages, PR approvals, credentials, etc.)

5. **ORCHRES.rpgle** (11.5 KB)
   - Task resolver service program
   - ResolveTask (task-to-persona-assignment mapping)
   - ScorePersonaForTask with type-based scoring

6. **ORCHXML.rpgle** (16.4 KB)
   - XML generation service (NEW - ADDED)
   - GenerateAssignmentXML, GenerateEvidenceXML
   - EscapeXML, XMLElement generation
   - No external XML libraries - pure RPG string concatenation

7. **ORCHUTIL.rpgle** (13.5 KB)
   - Utility procedures (NEW - ADDED)
   - String operations, array operations, date/time
   - 20+ utility functions (TrimString, SplitString, JoinArray, etc.)

8. **ORCHMAIN.rpgle** (12.1 KB)
   - Main driver program (entry point)
   - Orchestration workflow control
   - Calls all service programs in sequence

### Additional Modules:

9. **ORCHSVC.rpgle** (20 KB)
   - Service module for data loading and persistence
   - LoadPersonas, LoadPolicies, LoadGates
   - SaveAssignment, SaveEvidence
   - Hardcoded configuration (can be replaced with database)

10. **GHAGENT.rpgle** (13.3 KB)
    - GitHub CLI agent adapter
    - ExecuteGitHubCmd, ParseGitHubResponse
    - 20+ GitHub operations supported

### Documentation Files:

- **COMPILE_NOTES.md** - This file
- **README_RPG.txt** - Full system documentation (470+ lines)
- **QUICKSTART.txt** - Quick start guide (300+ lines)

## Compilation Order

All files are completely self-contained with NO external dependencies.

### Step 1: Create Library
```
CRTLIB LIB(ORCHLIB) TEXT('Orchestrator Library')
```

### Step 2: Create Data Module (NOMAIN)
```
CRTRPGMOD MODULE(ORCHLIB/ORCHDATA) SRCFILE(SRCLIB/ORCSRC) DBGVIEW(*ALL)
```

### Step 3: Create Service Programs
For each of ORCHVAL, ORCHPERS, ORCHGATE, ORCHRES, ORCHUTIL, ORCHXML:
```
CRTRPGMOD MODULE(ORCHLIB/{NAME}) SRCFILE(SRCLIB/ORCSRC) DBGVIEW(*ALL)
CRTSRVPGM SRVPGM(ORCHLIB/{NAME}) +
          MODULE(ORCHLIB/{NAME} ORCHLIB/ORCHDATA) +
          EXPORT(*ALL)
```

### Step 4: Create ORCHSVC Service Program
```
CRTRPGMOD MODULE(ORCHLIB/ORCHSVC) SRCFILE(SRCLIB/ORCSRC) DBGVIEW(*ALL)
CRTSRVPGM SRVPGM(ORCHLIB/ORCHSVC) +
          MODULE(ORCHLIB/ORCHSVC ORCHLIB/ORCHDATA) +
          EXPORT(*ALL)
```

### Step 5: Create GHAGENT Service Program
```
CRTRPGMOD MODULE(ORCHLIB/GHAGENT) SRCFILE(SRCLIB/ORCSRC) DBGVIEW(*ALL)
CRTSRVPGM SRVPGM(ORCHLIB/GHAGENT) +
          MODULE(ORCHLIB/GHAGENT ORCHLIB/ORCHDATA) +
          EXPORT(*ALL)
```

### Step 6: Create Binding Directory
```
CRTBNDDIR BNDDIR(ORCHLIB/ORCH) TEXT('Orchestrator Binding')
ADDBNDDIRE BNDDIR(ORCHLIB/ORCH) +
           OBJ((ORCHLIB/ORCHVAL *SRVPGM) +
               (ORCHLIB/ORCHPERS *SRVPGM) +
               (ORCHLIB/ORCHGATE *SRVPGM) +
               (ORCHLIB/ORCHRES *SRVPGM) +
               (ORCHLIB/ORCHUTIL *SRVPGM) +
               (ORCHLIB/ORCHXML *SRVPGM) +
               (ORCHLIB/ORCHSVC *SRVPGM) +
               (ORCHLIB/GHAGENT *SRVPGM))
```

### Step 7: Create Main Program
```
CRTRPGMOD MODULE(ORCHLIB/ORCHMAIN) SRCFILE(SRCLIB/ORCSRC) DBGVIEW(*ALL)
CRTPGM PGM(ORCHLIB/ORCHMAIN) +
       MODULE(ORCHLIB/ORCHMAIN) +
       BNDDIR('ORCHLIB/ORCH') +
       BNDSRVPGM((ORCHLIB/ORCHVAL +
                  ORCHLIB/ORCHPERS +
                  ORCHLIB/ORCHGATE +
                  ORCHLIB/ORCHRES +
                  ORCHLIB/ORCHUTIL +
                  ORCHLIB/ORCHXML +
                  ORCHLIB/ORCHSVC +
                  ORCHLIB/GHAGENT))
```

## Program Execution

```
CALL ORCHLIB/ORCHMAIN PARM('TASK001' 'CODE_REVIEW' +
                            '/tmp/input.xml' +
                            '/tmp/assignment.xml' +
                            '/tmp/evidence.xml')
```

Parameters:
1. taskId (50A): Unique task identifier
2. taskType (50A): Type of task (CODE_REVIEW, SECURITY_AUDIT, RELEASE, etc.)
3. inputXmlPath (256A): Path to input XML file
4. assignmentXmlPath (256A): Path for output assignment.xml
5. evidenceXmlPath (256A): Path for output evidence.xml

## Capabilities

### Self-Contained
- ✓ No npm dependencies
- ✓ No npm install needed
- ✓ No Node.js runtime required
- ✓ No TypeScript compilation needed
- ✓ No external XML libraries (uses native RPG string operations)
- ✓ No package managers
- ✓ Pure IBM i native operations only

### Implemented Features
- ✓ Persona-based task assignment (4 personas)
- ✓ Policy enforcement (read-only, engineering, security, release)
- ✓ Multi-stage gate validation (compliance, security, release, performance)
- ✓ Evidence collection and audit trails
- ✓ XML generation for integration
- ✓ Persona merging with 3 strategies
- ✓ GitHub CLI agent integration
- ✓ Comprehensive validation framework
- ✓ 20+ string/array utility functions
- ✓ Complete error handling (error codes 1001-7099)

### Data Structures
- PersonaDS with capabilities and constraints
- PolicyDS with allowed/denied operations
- GateDS with rules and evidence requirements
- AssignmentDS for task-to-persona mapping
- GateResultDS for gate execution results
- MergedPersonaDS for composite personas
- GitHubCtxDS for GitHub integration

## Constraints and Limitations

Native IBM i RPG/RPGLE does NOT provide:
1. Built-in JSON parsing (workaround: hardcoded data in ORCHSVC)
2. Built-in XML parsing (workaround: simple string-based extraction)
3. HTTP client library (workaround: GitHub CLI for external operations)
4. Dynamic code loading

These are documented in the system and can be replaced with database-backed configuration in production.

## Error Codes

- 1000-1099: Validation errors
- 2000-2099: Gate configuration errors
- 3000-3099: Evidence errors
- 4000-4099: Persona merge errors
- 5000-5099: Gate discharge errors
- 6000-6099: Task resolution errors
- 7000-7099: GitHub agent errors

## Files Location

All source files are in: `/c/tmp/skm-clean/orchestrator/`

Ready for compilation on IBM i 7.2 or later with ILE RPG compiler.
