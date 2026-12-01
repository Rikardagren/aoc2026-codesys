// Sorts an array of LINT in ascending order (in place, heapsort, no recursion).
FUNCTION FUN_SortLint
VAR_INPUT
    pValues : POINTER TO LINT;  // First element of the array
    diCount : DINT;             // Number of elements
END_VAR
VAR
    diStart : DINT;
    diEnd : DINT;
    lTemp : LINT;
END_VAR

IF pValues = 0 OR diCount < 2 THEN
    RETURN;
END_IF

// Build max heap
diStart := diCount / 2 - 1;
WHILE diStart >= 0 DO
    FUN_SortLintSiftDown(pValues := pValues, diRoot := diStart, diEnd := diCount - 1);
    diStart := diStart - 1;
END_WHILE

// Move the largest element to the end, repeatedly
diEnd := diCount - 1;
WHILE diEnd > 0 DO
    lTemp := pValues[0];
    pValues[0] := pValues[diEnd];
    pValues[diEnd] := lTemp;
    diEnd := diEnd - 1;
    FUN_SortLintSiftDown(pValues := pValues, diRoot := 0, diEnd := diEnd);
END_WHILE
END_FUNCTION
