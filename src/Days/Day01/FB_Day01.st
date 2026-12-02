// Advent of Code 2026 - Day 1: Dusty Shed
// Parse:  read all IDs, sort them and count how often each distinct ID occurs.
// Part 1: product of the three most common IDs.
// Part 2: product of the three least common IDs.
FUNCTION_BLOCK FB_Day01 EXTENDS FB_SolverBase
VAR
    fbReader : FB_TextReader;
    aIds : ARRAY[0..MAX_IDS - 1] OF LINT;      // After Parse: distinct IDs (ascending)
    aCounts : ARRAY[0..MAX_IDS - 1] OF DINT;   // After Parse: occurrences per distinct ID
    diDistinct : DINT;                          // Number of distinct IDs
END_VAR
VAR CONSTANT
    MAX_IDS : DINT := 131072;
END_VAR

METHOD ExampleAnswers
VAR_INPUT
    iExample : INT;
END_VAR
VAR_OUTPUT
    lExpected1 : LINT;
    lExpected2 : LINT;
END_VAR
lExpected1 := -1;
lExpected2 := -1;
IF iExample = 1 THEN
    lExpected1 := 186276;
    lExpected2 := 193050;
END_IF
END_METHOD

METHOD Parse : BOOL
VAR_INPUT
    pData : POINTER TO BYTE;
    udiLength : UDINT;
END_VAR
VAR
    lValue : LINT;
    diCount : DINT;
    i : DINT;
    diRun : DINT;
END_VAR
// Read all IDs
fbReader.Init(pDataIn := pData, udiLengthIn := udiLength);
WHILE fbReader.NextInt(xStayInLine := FALSE, xAllowNegative := FALSE, lValue => lValue) DO
    IF diCount >= MAX_IDS THEN
        sError := 'Too many IDs for buffer';
        RETURN;
    END_IF
    aIds[diCount] := lValue;
    diCount := diCount + 1;
END_WHILE

// Sort so equal IDs end up next to each other, then compact to (ID, count) pairs in place
FUN_SortLint(pValues := ADR(aIds), diCount := diCount);
diDistinct := 0;
i := 0;
WHILE i < diCount DO
    diRun := 1;
    WHILE i + diRun < diCount AND_THEN aIds[i + diRun] = aIds[i] DO
        diRun := diRun + 1;
    END_WHILE
    aIds[diDistinct] := aIds[i];
    aCounts[diDistinct] := diRun;
    diDistinct := diDistinct + 1;
    i := i + diRun;
END_WHILE

IF diDistinct < 3 THEN
    sError := 'Fewer than three distinct IDs';
    RETURN;
END_IF
Parse := TRUE;
END_METHOD

METHOD SolvePart1 : BOOL
VAR
    i : DINT;
    aTopCount : ARRAY[0..2] OF DINT;
    aTopId : ARRAY[0..2] OF LINT;
END_VAR
FOR i := 0 TO diDistinct - 1 DO
    IF aCounts[i] > aTopCount[0] THEN
        aTopCount[2] := aTopCount[1];  aTopId[2] := aTopId[1];
        aTopCount[1] := aTopCount[0];  aTopId[1] := aTopId[0];
        aTopCount[0] := aCounts[i];    aTopId[0] := aIds[i];
    ELSIF aCounts[i] > aTopCount[1] THEN
        aTopCount[2] := aTopCount[1];  aTopId[2] := aTopId[1];
        aTopCount[1] := aCounts[i];    aTopId[1] := aIds[i];
    ELSIF aCounts[i] > aTopCount[2] THEN
        aTopCount[2] := aCounts[i];    aTopId[2] := aIds[i];
    END_IF
END_FOR
lPart1 := aTopId[0] * aTopId[1] * aTopId[2];
SolvePart1 := TRUE;
END_METHOD

METHOD SolvePart2 : BOOL
VAR
    i : DINT;
    aLowCount : ARRAY[0..2] OF DINT := [3(DINT#2147483647)];
    aLowId : ARRAY[0..2] OF LINT;
END_VAR
FOR i := 0 TO diDistinct - 1 DO
    IF aCounts[i] < aLowCount[0] THEN
        aLowCount[2] := aLowCount[1];  aLowId[2] := aLowId[1];
        aLowCount[1] := aLowCount[0];  aLowId[1] := aLowId[0];
        aLowCount[0] := aCounts[i];    aLowId[0] := aIds[i];
    ELSIF aCounts[i] < aLowCount[1] THEN
        aLowCount[2] := aLowCount[1];  aLowId[2] := aLowId[1];
        aLowCount[1] := aCounts[i];    aLowId[1] := aIds[i];
    ELSIF aCounts[i] < aLowCount[2] THEN
        aLowCount[2] := aCounts[i];    aLowId[2] := aIds[i];
    END_IF
END_FOR
lPart2 := aLowId[0] * aLowId[1] * aLowId[2];
SolvePart2 := TRUE;
END_METHOD

END_FUNCTION_BLOCK
