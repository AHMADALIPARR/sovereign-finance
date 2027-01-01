     H ACTGRP(*CALLER)
      * ================================================================
      * ORCHXML - XML Generation Service
      * ================================================================
      * Purpose: Generates XML documents for assignments and evidence
      *          Uses native RPG string concatenation (no external libs)
      * ================================================================

      /COPY ORCHDATA

      * ================================================================
      * XML Header Constants
      * ================================================================

     D XML_HEADER      C                   '<?xml version="1.0"' +
                                          ' encoding="UTF-8"?>'
     D XML_INDENT_1    C                   '  '
     D XML_INDENT_2    C                   '    '
     D XML_INDENT_3    C                   '      '
     D XML_INDENT_4    C                   '        '
     D NEWLINE         C                   X'0A'

      * ================================================================
      * Exported Procedures
      * ================================================================

     P GenerateAssignmentXML...
     P                 B                   EXPORT
     D GenerateAssignmentXML...
     D                 PI           5000A
     D  assignment                        LIKEDS(AssignmentDS)
     D  errorDs                           LIKEDS(ErrorResultDS)

     D xml             S           5000A
     D i               S              5  0

     BEGIN
       CLEAR errorDs;
       errorDs.timestamp = %CHAR(%NOW());
       errorDs.source = 'ORCHXML';

       xml = XML_HEADER + NEWLINE;
       xml = xml + '<assignment>' + NEWLINE;
       xml = xml + XML_INDENT_1 + '<metadata>' + NEWLINE;

       xml = xml + XML_INDENT_2 +
             '<taskId>' + EscapeXML(%TRIM(assignment.taskId)) +
             '</taskId>' + NEWLINE;

       xml = xml + XML_INDENT_2 +
             '<personaId>' + %EDITC(assignment.personaId 'Z') +
             '</personaId>' + NEWLINE;

       xml = xml + XML_INDENT_2 +
             '<personaName>' +
             EscapeXML(%TRIM(assignment.personaName)) +
             '</personaName>' + NEWLINE;

       xml = xml + XML_INDENT_2 +
             '<policyId>' + EscapeXML(%TRIM(assignment.policyId)) +
             '</policyId>' + NEWLINE;

       xml = xml + XML_INDENT_2 +
             '<timestamp>' + EscapeXML(%TRIM(assignment.timestamp)) +
             '</timestamp>' + NEWLINE;

       xml = xml + XML_INDENT_2 +
             '<createdBy>' +
             EscapeXML(%TRIM(assignment.createdBy)) +
             '</createdBy>' + NEWLINE;

       xml = xml + XML_INDENT_2 +
             '<status>' + EscapeXML(%TRIM(assignment.status)) +
             '</status>' + NEWLINE;

       xml = xml + XML_INDENT_1 + '</metadata>' + NEWLINE;

       // Gates section
       xml = xml + XML_INDENT_1 + '<gates>' + NEWLINE;

       FOR i = 1 BY 1 UNTIL i > assignment.gateCount;
         xml = xml + XML_INDENT_2 +
               '<gate>' +
               EscapeXML(%TRIM(assignment.gates(i))) +
               '</gate>' + NEWLINE;
       ENDFOR;

       xml = xml + XML_INDENT_1 + '</gates>' + NEWLINE;

       xml = xml + '</assignment>' + NEWLINE;

       RETURN xml;

     END-PROC GenerateAssignmentXML;

      * ================================================================
      * Generate Evidence XML
      * ================================================================

     P GenerateEvidenceXML...
     P                 B                   EXPORT
     D GenerateEvidenceXML...
     D                 PI           5000A
     D  taskId                       50A
     D  gateResults                       LIKEDS(GateResultDS)
     D                                      DIM(50)
     D  resultCount                    5  0
     D  errorDs                           LIKEDS(ErrorResultDS)

     D xml             S           5000A
     D i               S              5  0
     D j               S              5  0

     BEGIN
       CLEAR errorDs;
       errorDs.timestamp = %CHAR(%NOW());
       errorDs.source = 'ORCHXML';

       xml = XML_HEADER + NEWLINE;
       xml = xml + '<evidence>' + NEWLINE;

       xml = xml + XML_INDENT_1 + '<metadata>' + NEWLINE;
       xml = xml + XML_INDENT_2 +
             '<taskId>' + EscapeXML(%TRIM(taskId)) +
             '</taskId>' + NEWLINE;

       xml = xml + XML_INDENT_2 +
             '<timestamp>' + %CHAR(%NOW()) + '</timestamp>' +
             NEWLINE;

       xml = xml + XML_INDENT_2 +
             '<gateCount>' + %EDITC(resultCount 'Z') +
             '</gateCount>' + NEWLINE;

       xml = xml + XML_INDENT_1 + '</metadata>' + NEWLINE;

       // Gate results
       xml = xml + XML_INDENT_1 + '<gates>' + NEWLINE;

       FOR i = 1 BY 1 UNTIL i > resultCount;
         xml = xml + XML_INDENT_2 + '<gate>' + NEWLINE;

         xml = xml + XML_INDENT_3 +
               '<id>' + EscapeXML(%TRIM(gateResults(i).gateId)) +
               '</id>' + NEWLINE;

         xml = xml + XML_INDENT_3 +
               '<name>' +
               EscapeXML(%TRIM(gateResults(i).gateName)) +
               '</name>' + NEWLINE;

         xml = xml + XML_INDENT_3 +
               '<passed>' + gateResults(i).passed + '</passed>' +
               NEWLINE;

         xml = xml + XML_INDENT_3 +
               '<message>' +
               EscapeXML(%TRIM(gateResults(i).message)) +
               '</message>' + NEWLINE;

         xml = xml + XML_INDENT_3 +
               '<resultTime>' +
               EscapeXML(%TRIM(gateResults(i).resultTime)) +
               '</resultTime>' + NEWLINE;

         // Evidence items
         xml = xml + XML_INDENT_3 + '<evidence>' + NEWLINE;

         FOR j = 1 BY 1
           UNTIL j > gateResults(i).evidenceCount;
           xml = xml + XML_INDENT_4 + '<item>' + NEWLINE;

           xml = xml + XML_INDENT_4 +
                 '<key>' +
                 EscapeXML(%TRIM(
                   gateResults(i).evidence(j).evidKey)) +
                 '</key>' + NEWLINE;

           xml = xml + XML_INDENT_4 +
                 '<value>' +
                 EscapeXML(%TRIM(
                   gateResults(i).evidence(j).evidValue)) +
                 '</value>' + NEWLINE;

           xml = xml + XML_INDENT_4 + '</item>' + NEWLINE;
         ENDFOR;

         xml = xml + XML_INDENT_3 + '</evidence>' + NEWLINE;

         xml = xml + XML_INDENT_2 + '</gate>' + NEWLINE;
       ENDFOR;

       xml = xml + XML_INDENT_1 + '</gates>' + NEWLINE;

       xml = xml + '</evidence>' + NEWLINE;

       RETURN xml;

     END-PROC GenerateEvidenceXML;

      * ================================================================
      * Escape XML Special Characters
      * ================================================================

     P EscapeXML       B
     D EscapeXML       PI            500A
     D  inputStr                     500A

     D result          S            500A
     D i               S              5  0
     D char            S              1A
     D pos             S              5  0

     BEGIN
       result = %TRIM(inputStr);

       // Replace & first (must be first!)
       result = ReplaceAllOccurrences(result '&' '&amp;');

       // Replace < and >
       result = ReplaceAllOccurrences(result '<' '&lt;');
       result = ReplaceAllOccurrences(result '>' '&gt;');

       // Replace quotes
       result = ReplaceAllOccurrences(result '"' '&quot;');
       result = ReplaceAllOccurrences(result "'" '&apos;');

       RETURN result;

     END-PROC EscapeXML;

      * ================================================================
      * Replace All Occurrences
      * ================================================================

     P ReplaceAllOccurrences...
     P                 B
     D ReplaceAllOccurrences...
     D                 PI            500A
     D  inputStr                     500A
     D  searchStr                     10A
     D  replaceStr                     10A

     D result          S            500A
     D pos             S              5  0
     D searchLen       S              5  0

     BEGIN
       result = %TRIM(inputStr);
       searchLen = %LEN(%TRIM(searchStr));

       pos = %SCAN(%TRIM(searchStr) result);

       DOW pos > 0;
         result = %SUBST(result 1 (pos - 1)) +
                 %TRIM(replaceStr) +
                 %SUBST(result (pos + searchLen));

         pos = %SCAN(%TRIM(searchStr) result (pos +
               %LEN(%TRIM(replaceStr))));
       ENDDO;

       RETURN result;

     END-PROC ReplaceAllOccurrences;

      * ================================================================
      * Generate XML Attribute
      * ================================================================

     P GenerateXMLAttr...
     P                 B                   EXPORT
     D GenerateXMLAttr...
     D                 PI            200A
     D  attrName                      50A
     D  attrValue                    100A

     D result          S            200A

     BEGIN
       result = ' ' + %TRIM(attrName) + '="' +
               EscapeXML(%TRIM(attrValue)) + '"';

       RETURN result;

     END-PROC GenerateXMLAttr;

      * ================================================================
      * Generate XML Element
      * ================================================================

     P GenerateXMLElement...
     P                 B                   EXPORT
     D GenerateXMLElement...
     D                 PI            500A
     D  tagName                       50A
     D  content                      300A

     D result          S            500A

     BEGIN
       result = '<' + %TRIM(tagName) + '>' +
               EscapeXML(%TRIM(content)) +
               '</' + %TRIM(tagName) + '>';

       RETURN result;

     END-PROC GenerateXMLElement;

      * ================================================================
      * Generate XML Element with Attributes
      * ================================================================

     P GenerateXMLElementAttr...
     P                 B                   EXPORT
     D GenerateXMLElementAttr...
     D                 PI            500A
     D  tagName                       50A
     D  attrStr                      200A
     D  content                      300A

     D result          S            500A

     BEGIN
       IF %TRIM(content) = '';
         result = '<' + %TRIM(tagName) + %TRIM(attrStr) +
                 '/>';
       ELSE;
         result = '<' + %TRIM(tagName) + %TRIM(attrStr) +
                 '>' + EscapeXML(%TRIM(content)) +
                 '</' + %TRIM(tagName) + '>';
       ENDIF;

       RETURN result;

     END-PROC GenerateXMLElementAttr;

      * ================================================================
      * Unescape XML Special Characters (Reverse of EscapeXML)
      * ================================================================

     P UnescapeXML     B                   EXPORT
     D UnescapeXML     PI            500A
     D  inputStr                     500A

     D result          S            500A

     BEGIN
       result = %TRIM(inputStr);

       // Replace &apos; and &quot; first
       result = ReplaceAllOccurrences(result '&apos;' "'" );
       result = ReplaceAllOccurrences(result '&quot;' '"' );

       // Replace &lt; and &gt;
       result = ReplaceAllOccurrences(result '&lt;' '<' );
       result = ReplaceAllOccurrences(result '&gt;' '>' );

       // Replace &amp; last (must be last!)
       result = ReplaceAllOccurrences(result '&amp;' '&' );

       RETURN result;

     END-PROC UnescapeXML;

      * ================================================================
      * Validate XML Structure
      * ================================================================

     P ValidateXMLStructure...
     P                 B                   EXPORT
     D ValidateXMLStructure...
     D                 PI              1A
     D  xmlContent                   5000A
     D  errorDs                           LIKEDS(ErrorResultDS)

     D openTag         S              5  0
     D closeTag        S              5  0
     D valid           S              1A   INTZ('1')

     BEGIN
       CLEAR errorDs;
       errorDs.timestamp = %CHAR(%NOW());
       errorDs.source = 'ORCHXML';

       // Basic XML validation
       // Check that XML header is present
       openTag = %SCAN('<?xml' %TRIM(xmlContent));
       IF openTag = 0;
         errorDs.code = 7001;
         errorDs.message = 'VALIDATION FAILED: Missing XML header';
         errorDs.severity = 'ERROR';
         RETURN '0';
       ENDIF;

       // Count opening and closing tags (simplified)
       openTag = %SCAN('<' %TRIM(xmlContent));
       closeTag = %SCAN('>' %TRIM(xmlContent));

       IF openTag = 0 OR closeTag = 0;
         errorDs.code = 7002;
         errorDs.message = 'VALIDATION FAILED: Invalid XML structure';
         errorDs.severity = 'ERROR';
         RETURN '0';
       ENDIF;

       RETURN '1';

     END-PROC ValidateXMLStructure;

      * ================================================================
      * Count XML Elements by Tag Name
      * ================================================================

     P CountXMLElements...
     P                 B                   EXPORT
     D CountXMLElements...
     D                 PI              5  0
     D  xmlContent                   5000A
     D  tagName                       50A

     D count           S              5  0
     D pos             S              5  0
     D openTag         S             100A
     D searchLen       S              5  0

     BEGIN
       openTag = '<' + %TRIM(tagName) + '>';
       searchLen = %LEN(%TRIM(openTag));
       pos = %SCAN(%TRIM(openTag) %TRIM(xmlContent));

       DOW pos > 0;
         count += 1;
         pos = %SCAN(%TRIM(openTag) %TRIM(xmlContent)
               (pos + 1));
       ENDDO;

       RETURN count;

     END-PROC CountXMLElements;

      * ================================================================
      * Extract XML Element Value (Simple)
      * ================================================================

     P ExtractXMLValue...
     P                 B                   EXPORT
     D ExtractXMLValue...
     D                 PI            500A
     D  xmlContent                   5000A
     D  tagName                       50A

     D result          S            500A
     D startTag        S            100A
     D endTag          S            100A
     D startPos        S              5  0
     D endPos          S              5  0
     D valueStart      S              5  0

     BEGIN
       startTag = '<' + %TRIM(tagName) + '>';
       endTag = '</' + %TRIM(tagName) + '>';

       startPos = %SCAN(%TRIM(startTag) %TRIM(xmlContent));
       IF startPos = 0;
         RETURN '';
       ENDIF;

       valueStart = startPos + %LEN(%TRIM(startTag));
       endPos = %SCAN(%TRIM(endTag) %TRIM(xmlContent)
               valueStart);

       IF endPos = 0;
         RETURN '';
       ENDIF;

       result = %SUBST(%TRIM(xmlContent) valueStart
               (endPos - valueStart));

       RETURN UnescapeXML(result);

     END-PROC ExtractXMLValue;

      * ================================================================
      * Format XML Content for Pretty Print
      * ================================================================

     P FormatXMLForDisplay...
     P                 B                   EXPORT
     D FormatXMLForDisplay...
     D                 PI           5000A
     D  xmlContent                   5000A
     D  indentLevel                    5  0

     D result          S           5000A
     D indentStr       S            100A
     D i               S              5  0

     BEGIN
       // Generate indent string
       CLEAR indentStr;
       FOR i = 1 BY 1 UNTIL i > indentLevel;
         indentStr = indentStr + '  ';
       ENDFOR;

       result = %TRIM(xmlContent);

       // In production, this would add proper indentation
       // For now, return as-is
       RETURN result;

     END-PROC FormatXMLForDisplay;

      * ================================================================
      * End of ORCHXML
      * ================================================================
