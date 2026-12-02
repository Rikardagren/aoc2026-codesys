// Advent of Code 2026 - Day 2: Fulminating Farmland
// Waypoints repeat in the order r o y g b v (positions 0..5 within the cycle).
// Parse:  convert the program into a list of colour indices 0..5.
// Part 1: sum of distances when always moving to the next waypoint of the given colour.
// Part 2: greedy reordering of the instructions to maximise the total distance.
FUNCTION_BLOCK FB_Day02 EXTENDS FB_SolverBase
VAR
    fbReader : FB_TextReader;
    aProgram : ARRAY[0..MAX_STEPS - 1] OF BYTE;   // Colour index 0..5 per instruction
    diSteps : DINT;                                // Number of instructions
END_VAR
VAR CONSTANT
    MAX_STEPS : DINT := 262144;
    COLOURS : BYTE := 6;
END_VAR

// Examples from the puzzle text (-1 = no answer given for that part)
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
CASE iExample OF
    1: lExpected1 := 16;     // obbvb
    2: lExpected1 := 11;     // roygbv
    3: lExpected1 := 30;     // vbgyor
    4: lExpected1 := 35;     // vvvvvv
    5: lExpected2 := 32;     // rybryb
    6: lExpected2 := 33;     // vrvbvg
    7: lExpected2 := 55;     // groovyyoyo
    8: lExpected2 := 103;    // roygbvroygbvroygbv
END_CASE
END_METHOD

METHOD Parse : BOOL
VAR_INPUT
    pData : POINTER TO BYTE;
    udiLength : UDINT;
END_VAR
VAR
    byChar : BYTE;
    byColour : BYTE;
END_VAR
fbReader.Init(pDataIn := pData, udiLengthIn := udiLength);
diSteps := 0;
WHILE NOT fbReader.AtEnd() DO
    byChar := fbReader.Next();
    CASE byChar OF
        16#72: byColour := 0;   // 'r'
        16#6F: byColour := 1;   // 'o'
        16#79: byColour := 2;   // 'y'
        16#67: byColour := 3;   // 'g'
        16#62: byColour := 4;   // 'b'
        16#76: byColour := 5;   // 'v'
    ELSE
        CONTINUE;               // Ignore line breaks and anything else
    END_CASE
    IF diSteps >= MAX_STEPS THEN
        sError := 'Program too long for buffer';
        RETURN;
    END_IF
    aProgram[diSteps] := byColour;
    diSteps := diSteps + 1;
END_WHILE

IF diSteps = 0 THEN
    sError := 'Empty program';
    RETURN;
END_IF
Parse := TRUE;
END_METHOD

METHOD SolvePart1 : BOOL
VAR
    i : DINT;
    byPos : BYTE;         // Current colour index, start at red
    byDistance : BYTE;
END_VAR
FOR i := 0 TO diSteps - 1 DO
    // Distance forward to the next waypoint of the target colour (1..6, never 0)
    byDistance := (aProgram[i] + COLOURS - byPos) MOD COLOURS;
    IF byDistance = 0 THEN
        byDistance := COLOURS;
    END_IF
    lPart1 := lPart1 + byDistance;
    byPos := aProgram[i];
END_FOR
SolvePart1 := TRUE;
END_METHOD

// Part 2: greedy reordering. From the current position, always take the available colour
// that gives the longest move: same colour (6), then one step behind (5), and so on.
METHOD SolvePart2 : BOOL
VAR
    aCount : ARRAY[0..5] OF DINT;   // Remaining instructions per colour
    i : DINT;
    k : DINT;                       // 0 = distance 6, 1 = distance 5, ... 5 = distance 1
    diPos : DINT;                   // Current colour index, start at red
    diColour : DINT;
END_VAR
FOR i := 0 TO diSteps - 1 DO
    aCount[aProgram[i]] := aCount[aProgram[i]] + 1;
END_FOR

FOR i := 0 TO diSteps - 1 DO
    FOR k := 0 TO COLOURS - 1 DO
        diColour := (diPos + COLOURS - k) MOD COLOURS;
        IF aCount[diColour] > 0 THEN
            EXIT;
        END_IF
    END_FOR
    aCount[diColour] := aCount[diColour] - 1;
    lPart2 := lPart2 + (COLOURS - k);
    diPos := diColour;
END_FOR
SolvePart2 := TRUE;
END_METHOD

END_FUNCTION_BLOCK
