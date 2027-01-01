     H ACTGRP(*CALLER)
      * ================================================================
      * ORCHUTIL - Utility Procedures for Orchestrator
      * ================================================================
      * Purpose: Provides common utility functions for:
      *          - Date/Time operations
      *          - String manipulation
      *          - Array operations
      *          - Error handling
      *          - File I/O
      * ================================================================

      /COPY ORCHDATA

      * ================================================================
      * Exported Procedures
      * ================================================================

     P GetCurrentTimestamp...
     P                 B                   EXPORT
     D GetCurrentTimestamp...
     D                 PI            26A

     D timestamp       S            26A

     BEGIN
       timestamp = %CHAR(%NOW());
       RETURN timestamp;

     END-PROC GetCurrentTimestamp;

      * ================================================================
      * Trim All Spaces
      * ================================================================

     P TrimString      B                   EXPORT
     D TrimString      PI           1000A
     D  inputStr                    1000A

     D result          S           1000A

     BEGIN
       result = %TRIM(inputStr);
       RETURN result;

     END-PROC TrimString;

      * ================================================================
      * String Concatenation Helper
      * ================================================================

     P ConcatStrings   B                   EXPORT
     D ConcatStrings   PI           2000A
     D  str1                        1000A
     D  str2                        1000A

     D result          S           2000A

     BEGIN
       result = %TRIM(str1) + %TRIM(str2);
       RETURN result;

     END-PROC ConcatStrings;

      * ================================================================
      * Find Array Index by String
      * ================================================================

     P FindInArray     B                   EXPORT
     D FindInArray     PI              5  0
     D  searchArray                   50A DIM(100)
     D  arraySize                     5  0
     D  searchValue                   50A

     D i               S              5  0

     BEGIN
       FOR i = 1 BY 1 UNTIL i > arraySize;
         IF %TRIM(searchArray(i)) = %TRIM(searchValue);
           RETURN i;
         ENDIF;
       ENDFOR;

       RETURN 0;

     END-PROC FindInArray;

      * ================================================================
      * Find Array Index by Numeric
      * ================================================================

     P FindInNumArray  B                   EXPORT
     D FindInNumArray  PI              5  0
     D  searchArray                    5  0 DIM(100)
     D  arraySize                     5  0
     D  searchValue                    5  0

     D i               S              5  0

     BEGIN
       FOR i = 1 BY 1 UNTIL i > arraySize;
         IF searchArray(i) = searchValue;
           RETURN i;
         ENDIF;
       ENDFOR;

       RETURN 0;

     END-PROC FindInNumArray;

      * ================================================================
      * Count Non-Empty Array Elements
      * ================================================================

     P CountArrayElements...
     P                 B                   EXPORT
     D CountArrayElements...
     D                 PI              5  0
     D  strArray                      50A DIM(100)
     D  maxSize                       5  0

     D i               S              5  0
     D count           S              5  0

     BEGIN
       count = 0;
       FOR i = 1 BY 1 UNTIL i > maxSize;
         IF %TRIM(strArray(i)) <> '';
           count += 1;
         ELSE;
           LEAVE;
         ENDIF;
       ENDFOR;

       RETURN count;

     END-PROC CountArrayElements;

      * ================================================================
      * Reverse String
      * ================================================================

     P ReverseString   B                   EXPORT
     D ReverseString   PI           1000A
     D  inputStr                    1000A

     D result          S           1000A
     D len             S              5  0
     D i               S              5  0
     D j               S              5  0

     BEGIN
       len = %LEN(%TRIM(inputStr));
       CLEAR result;
       j = 1;

       FOR i = len BY -1 UNTIL i < 1;
         result = result + inputStr(i:1);
       ENDFOR;

       RETURN result;

     END-PROC ReverseString;

      * ================================================================
      * Convert String to Uppercase
      * ================================================================

     P ToUpperCase     B                   EXPORT
     D ToUpperCase     PI            100A
     D  inputStr                     100A

     D result          S            100A

     BEGIN
       result = %UPPER(%TRIM(inputStr));
       RETURN result;

     END-PROC ToUpperCase;

      * ================================================================
      * Convert String to Lowercase
      * ================================================================

     P ToLowerCase     B                   EXPORT
     D ToLowerCase     PI            100A
     D  inputStr                     100A

     D result          S            100A

     BEGIN
       result = %LOWER(%TRIM(inputStr));
       RETURN result;

     END-PROC ToLowerCase;

      * ================================================================
      * Pad String to Length
      * ================================================================

     P PadString       B                   EXPORT
     D PadString       PI            500A
     D  inputStr                     500A
     D  padChar                        1A
     D  targetLen                     5  0

     D result          S            500A
     D currentLen      S              5  0
     D padding         S            500A
     D i               S              5  0

     BEGIN
       currentLen = %LEN(%TRIM(inputStr));

       IF currentLen >= targetLen;
         result = %SUBST(inputStr 1 targetLen);
       ELSE;
         result = %TRIM(inputStr);
         FOR i = currentLen BY 1 UNTIL i >= targetLen;
           result = result + padChar;
         ENDFOR;
       ENDIF;

       RETURN result;

     END-PROC PadString;

      * ================================================================
      * Split String by Delimiter
      * ================================================================

     P SplitString     B                   EXPORT
     D SplitString     PI              5  0
     D  inputStr                     1000A
     D  delimiter                        1A
     D  resultArray                   200A DIM(50)

     D i               S              5  0
     D startPos        S              5  0
     D endPos          S              5  0
     D count           S              5  0
     D remaining       S           1000A

     BEGIN
       count = 0;
       remaining = %TRIM(inputStr);

       DOW %LEN(%TRIM(remaining)) > 0 AND count < 50;
         count += 1;
         endPos = %SCAN(delimiter remaining);

         IF endPos = 0;
           resultArray(count) = %TRIM(remaining);
           remaining = '';
         ELSE;
           resultArray(count) = %SUBST(remaining 1 (endPos - 1));
           remaining = %SUBST(remaining (endPos + 1));
         ENDIF;
       ENDDO;

       RETURN count;

     END-PROC SplitString;

      * ================================================================
      * Join Array Elements with Delimiter
      * ================================================================

     P JoinArray       B                   EXPORT
     D JoinArray       PI           1000A
     D  strArray                      200A DIM(50)
     D  arraySize                     5  0
     D  delimiter                        1A

     D result          S           1000A
     D i               S              5  0

     BEGIN
       CLEAR result;

       FOR i = 1 BY 1 UNTIL i > arraySize;
         IF %TRIM(strArray(i)) <> '';
           IF %LEN(%TRIM(result)) = 0;
             result = %TRIM(strArray(i));
           ELSE;
             result = %TRIM(result) + delimiter +
                     %TRIM(strArray(i));
           ENDIF;
         ENDIF;
       ENDFOR;

       RETURN result;

     END-PROC JoinArray;

      * ================================================================
      * Format Timestamp for Display
      * ================================================================

     P FormatTimestamp...
     P                 B                   EXPORT
     D FormatTimestamp...
     D                 PI            20A
     D  timestampStr                  26A
     D  format                        10A

     D result          S             20A

     BEGIN
       EVALUATE %TRIM(format)
         WHEN 'ISO'
           result = %SUBST(timestampStr 1 19);

         WHEN 'SHORT'
           result = %SUBST(timestampStr 1 10);

         WHEN 'TIME'
           result = %SUBST(timestampStr 12 8);

         OTHER
           result = %SUBST(timestampStr 1 19);
       ENDEVAL;

       RETURN result;

     END-PROC FormatTimestamp;

      * ================================================================
      * Edit Numeric to String
      * ================================================================

     P NumToString     B                   EXPORT
     D NumToString     PI            20A
     D  numValue                      9  0

     D result          S             20A

     BEGIN
       result = %EDITC(numValue 'Z');
       RETURN %TRIM(result);

     END-PROC NumToString;

      * ================================================================
      * Edit Numeric to String with Decimals
      * ================================================================

     P DecToString     B                   EXPORT
     D DecToString     PI            20A
     D  decValue                     10  3

     D result          S             20A

     BEGIN
       result = %EDITC(decValue 'Z');
       RETURN %TRIM(result);

     END-PROC DecToString;

      * ================================================================
      * Check String for Substring
      * ================================================================

     P ContainsString  B                   EXPORT
     D ContainsString  PI              1A
     D  haystack                     1000A
     D  needle                        100A

     D pos             S              5  0

     BEGIN
       pos = %SCAN(%TRIM(needle) %TRIM(haystack));
       IF pos > 0;
         RETURN '1';
       ELSE;
         RETURN '0';
       ENDIF;

     END-PROC ContainsString;

      * ================================================================
      * Replace String Occurrence
      * ================================================================

     P ReplaceString   B                   EXPORT
     D ReplaceString   PI           1000A
     D  inputStr                    1000A
     D  searchStr                     100A
     D  replaceStr                    100A

     D result          S           1000A
     D pos             S              5  0
     D searchLen       S              5  0

     BEGIN
       result = %TRIM(inputStr);
       pos = %SCAN(%TRIM(searchStr) result);
       searchLen = %LEN(%TRIM(searchStr));

       IF pos > 0;
         result = %SUBST(result 1 (pos - 1)) +
                 %TRIM(replaceStr) +
                 %SUBST(result (pos + searchLen));
       ENDIF;

       RETURN result;

     END-PROC ReplaceString;

      * ================================================================
      * Validate Email Format
      * ================================================================

     P ValidateEmail   B                   EXPORT
     D ValidateEmail   PI              1A
     D  emailStr                     100A

     D hasAt           S              1A
     D hasDot          S              1A
     D atPos           S              5  0
     D dotPos          S              5  0

     BEGIN
       atPos = %SCAN('@' %TRIM(emailStr));
       dotPos = %SCAN('.' %TRIM(emailStr));

       IF atPos > 0 AND dotPos > atPos;
         RETURN '1';
       ELSE;
         RETURN '0';
       ENDIF;

     END-PROC ValidateEmail;

      * ================================================================
      * Generate UUID-like String
      * ================================================================

     P GenerateId      B                   EXPORT
     D GenerateId      PI            50A

     D result          S             50A
     D timestamp       S             26A
     D counter         S              5  0 STATIC

     BEGIN
       counter += 1;
       timestamp = %CHAR(%NOW());
       result = %SUBST(timestamp 1 10) + '-' +
               %SUBST(timestamp 12 8) + '-' +
               %EDITC(counter 'Z');

       RETURN %TRIM(result);

     END-PROC GenerateId;

      * ================================================================
      * End of ORCHUTIL
      * ================================================================
