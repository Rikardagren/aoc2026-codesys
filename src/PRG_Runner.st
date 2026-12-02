// Runs one Advent of Code day on request.
// Online: set iDay and xExample, then set xRun := TRUE.
// Input files: <INPUT_DIRECTORY>dayNN.txt and <INPUT_DIRECTORY>dayNN_example.txt
// Called from SolverTask (cyclic 100 ms, low priority, watchdog disabled).
PROGRAM PRG_Runner
VAR
    // Control
    iDay : INT := 1;
    xExample : BOOL := TRUE;
    iExample : INT := 1;        // 1 = dayNN_example.txt, N > 1 = dayNN_exampleN.txt
    xRun : BOOL;

    // Results
    sStatus : STRING(255) := 'Idle';
    lPart1 : LINT;
    lPart2 : LINT;
    sPart1 : STRING(255);
    sPart2 : STRING(255);
    tElapsed : TIME;
    lExpected1 : LINT;
    lExpected2 : LINT;
    xExampleOk1 : BOOL;
    xExampleOk2 : BOOL;
    sFileName : STRING(255);

    // Internals
    iState : INT;               // 0 = idle, 1 = loading input
    fbInput : FB_InputFile;
    pSolver : POINTER TO FB_SolverBase;
    tStart : TIME;
    xSolved : BOOL;

    // Solvers
    fbDay01 : FB_Day01;
    fbDay02 : FB_Day02;
END_VAR
VAR CONSTANT
    STATE_IDLE : INT := 0;
    STATE_LOADING : INT := 1;
    INPUT_DIRECTORY : STRING := 'HOME://PlcLogic/aoc/';  // WAGO prefix HOME:// = /home/codesys/ (the path the runtime allows)
END_VAR

fbInput();

CASE iState OF
    STATE_IDLE:
        IF NOT xRun THEN
            RETURN;
        END_IF
        xRun := FALSE;

        lPart1 := 0;
        lPart2 := 0;
        sPart1 := '';
        sPart2 := '';
        tElapsed := T#0S;
        lExpected1 := -1;
        lExpected2 := -1;
        xExampleOk1 := FALSE;
        xExampleOk2 := FALSE;

        CASE iDay OF
            1: pSolver := ADR(fbDay01);
            2: pSolver := ADR(fbDay02);
        ELSE
            pSolver := 0;
        END_CASE

        IF pSolver = 0 THEN
            sStatus := 'Day not implemented';
            RETURN;
        END_IF

        sFileName := CONCAT(INPUT_DIRECTORY, 'day');
        sFileName := CONCAT(sFileName, WagoAppString.PaddLeft(INT_TO_STRING(iDay), 2, 16#30));
        IF xExample THEN
            sFileName := CONCAT(sFileName, '_example');
            IF iExample > 1 THEN
                sFileName := CONCAT(sFileName, INT_TO_STRING(iExample));
            END_IF
        END_IF
        sFileName := CONCAT(sFileName, '.txt');

        fbInput.Start(sFileName := sFileName);
        sStatus := 'Loading input...';
        iState := STATE_LOADING;

    STATE_LOADING:
        IF fbInput.xBusy THEN
            RETURN;
        END_IF
        iState := STATE_IDLE;

        IF fbInput.xError THEN
            sStatus := fbInput.sError;
            RETURN;
        END_IF

        tStart := TIME();
        pSolver^.Reset();
        xSolved := pSolver^.Solve(pData := fbInput.pData, udiLength := fbInput.udiLength);
        tElapsed := TIME() - tStart;

        lPart1 := pSolver^.lPart1;
        lPart2 := pSolver^.lPart2;
        sPart1 := pSolver^.sPart1;
        sPart2 := pSolver^.sPart2;

        IF NOT xSolved THEN
            sStatus := CONCAT('Error: ', pSolver^.sError);
            RETURN;
        END_IF

        IF xExample THEN
            pSolver^.ExampleAnswers(iExample := iExample, lExpected1 => lExpected1, lExpected2 => lExpected2);
            xExampleOk1 := lExpected1 >= 0 AND lPart1 = lExpected1;
            xExampleOk2 := lExpected2 >= 0 AND lPart2 = lExpected2;
        END_IF
        sStatus := 'Done';
END_CASE
END_PROGRAM
