// Base class for all daily solvers.
// Each day implements three separate methods:
//   Parse()      - reads the input into the day's own data structures (shared by both parts)
//   SolvePart1() - sets lPart1 (or sPart1). Left untouched once part 1 is accepted.
//   SolvePart2() - sets lPart2 (or sPart2). Added when part 2 is unlocked.
FUNCTION_BLOCK ABSTRACT FB_SolverBase
VAR_OUTPUT
    lPart1 : LINT;
    lPart2 : LINT;
    sPart1 : STRING(255);   // Used when the answer is not a number
    sPart2 : STRING(255);
    sError : STRING(255);
END_VAR

// Expected answers for example number iExample. -1 = unknown / not applicable.
// Example 1 is read from dayNN_example.txt, example N > 1 from dayNN_exampleN.txt.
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
END_METHOD

METHOD ABSTRACT Parse : BOOL
VAR_INPUT
    pData : POINTER TO BYTE;
    udiLength : UDINT;
END_VAR
END_METHOD

METHOD Reset
lPart1 := 0;
lPart2 := 0;
sPart1 := '';
sPart2 := '';
sError := '';
END_METHOD

METHOD Solve : BOOL
VAR_INPUT
    pData : POINTER TO BYTE;
    udiLength : UDINT;
END_VAR
IF NOT Parse(pData := pData, udiLength := udiLength) THEN
    RETURN;
END_IF
IF NOT SolvePart1() THEN
    RETURN;
END_IF
Solve := SolvePart2();
END_METHOD

METHOD ABSTRACT SolvePart1 : BOOL
END_METHOD

// Default until part 2 is unlocked and implemented.
METHOD SolvePart2 : BOOL
sPart2 := 'Not implemented yet';
SolvePart2 := TRUE;
END_METHOD

END_FUNCTION_BLOCK
