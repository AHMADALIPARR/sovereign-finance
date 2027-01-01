     H NOMAIN
      * ================================================================
      * ORCHDATA - Data Definitions for Persona-Based Orchestrator
      * ================================================================
      * Purpose: Defines all data structures for personas, policies,
      *          gates, and related orchestration data
      * ================================================================

      * Persona Structure
     D PersonaDS       DS                  QUALIFIED
     D  id                            5  0
     D  name                        100A
     D  category                     50A
     D  capabilities                  5  0 DIM(10)
     D  capabilityCnt                 5  0
     D  capText                     500A
     D  constraints                   5  0 DIM(10)
     D  constraintCnt                 5  0
     D  consText                     500A
     D  policy                       50A
     D  gateCount                     5  0
     D  gates                        50A DIM(10)

      * Composite Persona Structure
     D CompositeDS     DS                  QUALIFIED
     D  id                            5  0
     D  name                        100A
     D  basePersonaCount              5  0
     D  basePersonas                  5  0 DIM(10)
     D  mergePolicy                   30A
     D  priority                      5  0 DIM(10)
     D  overrideCount                 5  0
     D  policy                       50A
     D  gateCount                     5  0
     D  gates                        50A DIM(10)

      * Personas Collection
     D PersonasDS      DS                  QUALIFIED
     D  count                         5  0
     D  personas                            LIKEDS(PersonaDS)
     D                                      DIM(50)

      * Policy Structure
     D PolicyDS        DS                  QUALIFIED
     D  id                           50A
     D  name                        100A
     D  description                 500A
     D  allowedOpCount                5  0
     D  allowedOps                   50A DIM(20)
     D  deniedOpCount                 5  0
     D  deniedOps                    50A DIM(20)
     D  ruleCount                     5  0
     D  rules                       200A DIM(10)
     D  escalationPath               200A

      * Policies Collection
     D PoliciesDS      DS                  QUALIFIED
     D  count                         5  0
     D  policies                            LIKEDS(PolicyDS)
     D                                      DIM(20)

      * Gate Structure
     D GateDS          DS                  QUALIFIED
     D  id                           50A
     D  name                        100A
     D  type                         20A
     D  description                 500A
     D  ruleCount                     5  0
     D  rules                       200A DIM(20)
     D  evidReqCount                  5  0
     D  evidReqs                     100A DIM(20)
     D  timeoutMs                    10  0
     D  blocking                      1A
     D  escalation                   200A

      * Gates Collection
     D GatesDS         DS                  QUALIFIED
     D  count                         5  0
     D  gates                               LIKEDS(GateDS)
     D                                      DIM(50)

      * Assignment Structure (Task -> Persona/Policy/Gate mapping)
     D AssignmentDS    DS                  QUALIFIED
     D  taskId                       50A
     D  personaId                     5  0
     D  personaName                 100A
     D  policyId                     50A
     D  gateCount                     5  0
     D  gates                        50A DIM(10)
     D  timestamp                    26A
     D  createdBy                    100A
     D  status                       20A

      * Gate Discharge Result
     D GateResultDS    DS                  QUALIFIED
     D  gateId                       50A
     D  gateName                    100A
     D  passed                        1A
     D  message                     500A
     D  evidenceCount                 5  0
     D  evidence                             DIM(20)
     D    evidKey                   100A
     D    evidValue                 500A
     D  resultTime                   26A

      * Merged Persona Result
     D MergedPersonaDS DS                  QUALIFIED
     D  compositeId                   5  0
     D  mergedName                  100A
     D  capabilityCount               5  0
     D  capabilities               1000A
     D  constraintCount               5  0
     D  constraints                1000A
     D  effectivePolicy              50A
     D  gateCount                     5  0
     D  gates                        50A DIM(10)
     D  mergeStrategy               100A

      * Resolver Context
     D ResolverCtxDS   DS                  QUALIFIED
     D  taskId                       50A
     D  taskType                     50A
     D  inputXml                    5000A
     D  selectedPersonaId             5  0
     D  selectedGates                50A DIM(10)
     D  selectedPolicy              50A
     D  errors                                DIM(5)
     D    errorCode                   5  0
     D    errorMsg                  500A
     D  errorCount                    5  0

      * GitHub CLI Agent Context
     D GitHubCtxDS     DS                  QUALIFIED
     D  repoOwner                    100A
     D  repoName                     100A
     D  operation                     50A
     D  args                        1000A
     D  executionTime                10  0
     D  returnCode                    5  0
     D  output                      5000A
     D  timestamp                    26A

      * Error Result Structure
     D ErrorResultDS   DS                  QUALIFIED
     D  code                          5  0
     D  message                     500A
     D  severity                     10A
     D  timestamp                    26A
     D  source                       50A

      * ================================================================
      * Procedure Declarations
      * ================================================================

     D LoadPersonas    PR                  EXTPROC('LOADPERSONAS')
     D  personas                           LIKEDS(PersonasDS)
     D  errorDs                           LIKEDS(ErrorResultDS)

     D LoadPolicies    PR                  EXTPROC('LOADPOLICIES')
     D  policies                           LIKEDS(PoliciesDS)
     D  errorDs                           LIKEDS(ErrorResultDS)

     D LoadGates       PR                  EXTPROC('LOADGATES')
     D  gates                              LIKEDS(GatesDS)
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

      * ================================================================
      * Global Variables
      * ================================================================

     D gDataAreaExists SS            1A   INTZ('0')
     D gPersonasLoaded SS            1A   INTZ('0')
     D gPoliciesLoaded SS            1A   INTZ('0')
     D gGatesLoaded   SS            1A   INTZ('0')

      * ================================================================
      * End of ORCHDATA
      * ================================================================
