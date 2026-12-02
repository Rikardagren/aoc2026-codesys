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
    xLadder : BOOL;             // Run the ladder (LD) version instead of ST, one step per PLC cycle
    xRun : BOOL;

    // Results
    sStatus : STRING(255) := 'Idle';
    lPart1 : LINT;
    lPart2 : LINT;
    sPart1 : STRING(255);
    sPart2 : STRING(255);
    tElapsed : TIME;            // Wall-clock time from start to done
    lrCpuMs : LREAL;            // Pure computation time in ms (sum of all solver calls, ns clock)
    lExpected1 : LINT;
    lExpected2 : LINT;
    xExampleOk1 : BOOL;
    xExampleOk2 : BOOL;
    sFileName : STRING(255);

    // Internals
    iState : INT;               // 0 = idle, 1 = loading input, 2 = running ladder
    fbInput : FB_InputFile;
    pSolver : POINTER TO FB_SolverBase;
    tStart : TIME;
    xSolved : BOOL;
    ulT0 : ULINT;               // ns tick before a solver call
    ulT1 : ULINT;               // ns tick after a solver call
    ulCpuNs : ULINT;            // Accumulated computation time in ns

    // Solvers
    fbDay01 : FB_Day01;
    fbDay02 : FB_Day02;

    // Ladder solvers (step-per-cycle, results checked against the ST solver's examples)
    fbDay02LD : FB_Day02_LD;
    udiLadderCycles : UDINT;    // PLC cycles used by the ladder run
END_VAR
VAR CONSTANT
    STATE_IDLE : INT := 0;
    STATE_LOADING : INT := 1;
    STATE_LADDER : INT := 2;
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
        lrCpuMs := 0;
        ulCpuNs := 0;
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
        IF xLadder AND iDay <> 2 THEN
            sStatus := 'No ladder version for this day';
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

        IF xLadder THEN
            tStart := TIME();
            udiLadderCycles := 1;
            SysTimeGetNs(ulT0);
            fbDay02LD(xStart := TRUE, pData := fbInput.pData, udiLength := fbInput.udiLength);
            SysTimeGetNs(ulT1);
            ulCpuNs := ulT1 - ulT0;
            sStatus := 'Running ladder...';
            iState := STATE_LADDER;
            RETURN;
        END_IF

        tStart := TIME();
        pSolver^.Reset();
        SysTimeGetNs(ulT0);
        xSolved := pSolver^.Solve(pData := fbInput.pData, udiLength := fbInput.udiLength);
        SysTimeGetNs(ulT1);
        tElapsed := TIME() - tStart;
        ulCpuNs := ulT1 - ulT0;
        lrCpuMs := ULINT_TO_LREAL(ulCpuNs) / 1.0E6;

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

    STATE_LADDER:
        // The ladder FB does one step per call; keep calling until it reports done
        SysTimeGetNs(ulT0);
        fbDay02LD(xStart := FALSE, pData := fbInput.pData, udiLength := fbInput.udiLength);
        SysTimeGetNs(ulT1);
        ulCpuNs := ulCpuNs + (ulT1 - ulT0);
        lrCpuMs := ULINT_TO_LREAL(ulCpuNs) / 1.0E6;
        udiLadderCycles := udiLadderCycles + 1;
        lPart1 := fbDay02LD.lPart1;
        lPart2 := fbDay02LD.lPart2;
        IF NOT fbDay02LD.xDone THEN
            RETURN;
        END_IF
        tElapsed := TIME() - tStart;
        iState := STATE_IDLE;

        IF xExample THEN
            pSolver^.ExampleAnswers(iExample := iExample, lExpected1 => lExpected1, lExpected2 => lExpected2);
            xExampleOk1 := lExpected1 >= 0 AND lPart1 = lExpected1;
            xExampleOk2 := lExpected2 >= 0 AND lPart2 = lExpected2;
        END_IF
        sStatus := 'Done (ladder)';
END_CASE
END_PROGRAM
