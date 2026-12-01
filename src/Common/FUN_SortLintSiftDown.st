// Helper for FUN_SortLint: restores the max-heap property below diRoot (up to index diEnd).
FUNCTION FUN_SortLintSiftDown
VAR_INPUT
    pValues : POINTER TO LINT;
    diRoot : DINT;
    diEnd : DINT;
END_VAR
VAR
    diChild : DINT;
    lTemp : LINT;
END_VAR

WHILE diRoot * 2 + 1 <= diEnd DO
    diChild := diRoot * 2 + 1;
    IF diChild + 1 <= diEnd AND_THEN pValues[diChild] < pValues[diChild + 1] THEN
        diChild := diChild + 1;
    END_IF
    IF pValues[diRoot] < pValues[diChild] THEN
        lTemp := pValues[diRoot];
        pValues[diRoot] := pValues[diChild];
        pValues[diChild] := lTemp;
        diRoot := diChild;
    ELSE
        RETURN;
    END_IF
END_WHILE
END_FUNCTION
