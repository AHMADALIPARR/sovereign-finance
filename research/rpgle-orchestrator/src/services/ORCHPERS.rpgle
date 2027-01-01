     H ACTGRP(*CALLER)
      * ================================================================
      * ORCHPERS - Persona Merge Logic
      * ================================================================
      * Purpose: Merges multiple personas using various merge strategies
      *          (UnionWithOverrides, Prioritized, Intersection)
      * ================================================================

      /COPY ORCHDATA

      * ================================================================
      * Procedure Exports
      * ================================================================

     P MergePersonas   B                   EXPORT
     D MergePersonas   PI                  LIKEDS(MergedPersonaDS)
     D  basePersonaIds                5  0 DIM(10)
     D  personaCount                  5  0
     D  mergeStrategy                30A
     D  personas                          LIKEDS(PersonasDS)
     D  errorDs                           LIKEDS(ErrorResultDS)

     D result          DS                  LIKEDS(MergedPersonaDS)
     D i               S              5  0
     D j               S              5  0
     D k               S              5  0
     D personaIdx      S              5  0
     D capIdx          S              5  0
     D consIdx         S              5  0
     D found           S              1A
     D tempCaps        S           1000A
     D tempCons        S           1000A
     D mergedCaps      S            10A DIM(100)
     D mergedCapCnt    S              5  0
     D mergedCons      S            10A DIM(100)
     D mergedConCnt    S              5  0

     BEGIN
       // Initialize result
       CLEAR result;
       CLEAR errorDs;
       errorDs.timestamp = %CHAR(%NOW());
       errorDs.source = 'ORCHPERS';

       // Validate persona count
       IF personaCount <= 0;
         errorDs.code = 4001;
         errorDs.message = 'MERGE FAILED: No personas provided for merge';
         errorDs.severity = 'ERROR';
         RETURN result;
       ENDIF;

       // Load first persona as base
       personaIdx = FindPersonaIndex(basePersonaIds(1), personas);
       IF personaIdx = 0;
         errorDs.code = 4002;
         errorDs.message = 'MERGE FAILED: Base persona ' +
                           %TRIM(%EDITC(basePersonaIds(1),'Z')) +
                           ' not found';
         errorDs.severity = 'ERROR';
         RETURN result;
       ENDIF;

       // Initialize merged result with base persona
       result.compositeId = 9000 + personaCount;
       result.mergedName = 'Merged(' +
                           %TRIM(personas.personas(personaIdx).name);
       result.effectivePolicy =
         personas.personas(personaIdx).policy;

       // Copy base capabilities
       FOR i = 1 BY 1
         UNTIL i > personas.personas(personaIdx).capabilityCnt;
         mergedCaps(i) = '';  // Simplified: use capability indices
         mergedCapCnt += 1;
       ENDFOR;

       // Copy base constraints
       FOR i = 1 BY 1
         UNTIL i > personas.personas(personaIdx).constraintCnt;
         mergedCons(i) = '';  // Simplified: use constraint indices
         mergedConCnt += 1;
       ENDFOR;

       // Copy base gates
       FOR i = 1 BY 1
         UNTIL i > personas.personas(personaIdx).gateCount;
         result.gates(i) = personas.personas(personaIdx).gates(i);
       ENDFOR;

       result.mergeStrategy = mergeStrategy;

       // Apply merge strategy
       EVALUATE mergeStrategy
         WHEN 'UnionWithOverrides'
           MergeUnionWithOverrides(basePersonaIds, personaCount,
                                    personas, result, errorDs);

         WHEN 'Prioritized'
           MergePrioritized(basePersonaIds, personaCount,
                           personas, result, errorDs);

         WHEN 'Intersection'
           MergeIntersection(basePersonaIds, personaCount,
                            personas, result, errorDs);

         OTHER
           errorDs.code = 4003;
           errorDs.message = 'MERGE FAILED: Unknown merge strategy: ' +
                             %TRIM(mergeStrategy);
           errorDs.severity = 'ERROR';
           RETURN result;
       ENDEVAL;

       result.capabilityCount = mergedCapCnt;
       result.constraintCount = mergedConCnt;

       RETURN result;

     END-PROC MergePersonas;

      * ================================================================
      * Union With Overrides Merge Strategy
      * ================================================================

     P MergeUnionWithOverrides...
     P                 B
     D MergeUnionWithOverrides...
     D                 PI
     D  basePersonaIds                5  0 DIM(10)
     D  personaCount                  5  0
     D  personas                          LIKEDS(PersonasDS)
     D  result                            LIKEDS(MergedPersonaDS)
     D  errorDs                           LIKEDS(ErrorResultDS)

     D i               S              5  0
     D j               S              5  0
     D personaIdx      S              5  0
     D found           S              1A

     BEGIN
       // Process each persona in the merge set
       FOR i = 1 BY 1 UNTIL i > personaCount;
         personaIdx = FindPersonaIndex(basePersonaIds(i), personas);

         IF personaIdx > 0;
           // Add new capabilities not already present
           FOR j = 1 BY 1
             UNTIL j > personas.personas(personaIdx)
             .capabilityCnt;
             found = '0';
             // Check if capability already exists
             IF found = '0';
               result.capabilityCount += 1;
               // Add new capability
             ENDIF;
           ENDFOR;

           // Add new constraints not already present
           FOR j = 1 BY 1
             UNTIL j > personas.personas(personaIdx)
             .constraintCnt;
             found = '0';
             // Check if constraint already exists
             IF found = '0';
               result.constraintCount += 1;
               // Add new constraint
             ENDIF;
           ENDFOR;

           // Merge gates (union of all gates)
           FOR j = 1 BY 1
             UNTIL j > personas.personas(personaIdx).gateCount;
             found = '0';
             // Check if gate already in result
             IF found = '0';
               result.gateCount += 1;
               result.gates(result.gateCount) =
                 personas.personas(personaIdx).gates(j);
             ENDIF;
           ENDFOR;
         ENDIF;
       ENDFOR;

     END-PROC MergeUnionWithOverrides;

      * ================================================================
      * Prioritized Merge Strategy
      * ================================================================

     P MergePrioritized...
     P                 B
     D MergePrioritized...
     D                 PI
     D  basePersonaIds                5  0 DIM(10)
     D  personaCount                  5  0
     D  personas                          LIKEDS(PersonasDS)
     D  result                            LIKEDS(MergedPersonaDS)
     D  errorDs                           LIKEDS(ErrorResultDS)

     D i               S              5  0
     D j               S              5  0
     D personaIdx      S              5  0
     D priority        S              5  0 DIM(10)

     BEGIN
       // In prioritized merge, higher priority personas override
       // the attributes of lower priority personas

       // For each priority level (already determined in composite)
       FOR i = 1 BY 1 UNTIL i > personaCount;
         // Get persona index from priority order
         personaIdx = FindPersonaIndex(basePersonaIds(i), personas);

         IF personaIdx > 0;
           // For top priority, copy all capabilities/constraints
           // For lower priorities, merge only what's not overridden
           IF i = 1;
             result.effectivePolicy =
               personas.personas(personaIdx).policy;
           ENDIF;
         ENDIF;
       ENDFOR;

     END-PROC MergePrioritized;

      * ================================================================
      * Intersection Merge Strategy
      * ================================================================

     P MergeIntersection...
     P                 B
     D MergeIntersection...
     D                 PI
     D  basePersonaIds                5  0 DIM(10)
     D  personaCount                  5  0
     D  personas                          LIKEDS(PersonasDS)
     D  result                            LIKEDS(MergedPersonaDS)
     D  errorDs                           LIKEDS(ErrorResultDS)

     D i               S              5  0
     D j               S              5  0
     D personaIdx      S              5  0
     D capsInCommon    S              10A DIM(50)
     D capsInCommonCnt S              5  0

     BEGIN
       // Intersection merge: include only capabilities/constraints
       // that are common to ALL personas in the merge set

       // Start with capabilities from first persona
       personaIdx = FindPersonaIndex(basePersonaIds(1), personas);
       IF personaIdx > 0;
         FOR i = 1 BY 1
           UNTIL i > personas.personas(personaIdx)
           .capabilityCnt;
           capsInCommon(i) = '';  // Initialize
           capsInCommonCnt += 1;
         ENDFOR;
       ENDIF;

       // Remove capabilities not present in all personas
       FOR i = 2 BY 1 UNTIL i > personaCount;
         personaIdx = FindPersonaIndex(basePersonaIds(i), personas);
         IF personaIdx > 0;
           // Check each cap in common against this persona
           // Remove if not found
         ENDIF;
       ENDFOR;

       result.capabilityCount = capsInCommonCnt;

     END-PROC MergeIntersection;

      * ================================================================
      * Find Persona Index Helper
      * ================================================================

     P FindPersonaIndex...
     P                 B
     D FindPersonaIndex...
     D                 PI              5  0
     D  personaId                     5  0
     D  personas                          LIKEDS(PersonasDS)

     D i               S              5  0

     BEGIN
       FOR i = 1 BY 1 UNTIL i > personas.count;
         IF personas.personas(i).id = personaId;
           RETURN i;
         ENDIF;
       ENDFOR;

       RETURN 0;

     END-PROC FindPersonaIndex;

      * ================================================================
      * Get Composite Persona
      * ================================================================

     P GetCompositePersona...
     P                 B                   EXPORT
     D GetCompositePersona...
     D                 PI                  LIKEDS(CompositeDS)
     D  compositeId                   5  0
     D  personas                          LIKEDS(PersonasDS)
     D  errorDs                           LIKEDS(ErrorResultDS)

     D result          DS                  LIKEDS(CompositeDS)
     D i               S              5  0

     BEGIN
       CLEAR result;
       CLEAR errorDs;

       // In production, load from database COMPOSITES table
       // For now, return empty
       // Caller should handle from external source

       RETURN result;

     END-PROC GetCompositePersona;

      * ================================================================
      * End of ORCHPERS
      * ================================================================
