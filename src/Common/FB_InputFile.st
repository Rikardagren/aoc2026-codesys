// Loads a complete text file into a byte buffer using WagoAppFileDir.FbReadWholeFile_cpt.
// Usage: call Start(sFileName) once, then call the FB cyclically until xBusy = FALSE.
// The buffer is zero-terminated after a successful load.
FUNCTION_BLOCK FB_InputFile
VAR_OUTPUT
    xBusy : BOOL;               // Read in progress
    xDone : BOOL;               // Last read finished successfully
    xError : BOOL;              // Last read failed
    sError : STRING(255);       // Error text
    pData : POINTER TO BYTE;    // Start of the loaded data
    udiLength : UDINT;          // Number of bytes loaded
END_VAR
VAR
    fbReadFile : WagoAppFileDir.FbReadWholeFile_cpt;
    xTrigger : BOOL;
    sFile : STRING(255);
    aData : ARRAY[0..INPUT_BUFFER_SIZE] OF BYTE;
END_VAR
VAR CONSTANT
    INPUT_BUFFER_SIZE : UDINT := 262143;  // Max file size in bytes (256 KiB - 1 for terminator)
END_VAR

pData := ADR(aData);

fbReadFile(xTrigger := xTrigger,
           sName := sFile,
           pRxBuffer := ADR(aData),
           udiRxBufferSize := INPUT_BUFFER_SIZE);

IF xBusy AND NOT xTrigger THEN
    // Read finished
    xBusy := FALSE;
    IF fbReadFile.xError THEN
        xError := TRUE;
        sError := CONCAT('Could not read file: ', sFile);
        sError := CONCAT(sError, ' (');
        sError := CONCAT(sError, fbReadFile.oStatus.GetDescription());
        sError := CONCAT(sError, ')');
    ELSIF NOT fbReadFile.xEofReached THEN
        xError := TRUE;
        sError := 'File is larger than the input buffer';
    ELSE
        udiLength := fbReadFile.udiRxNBytes;
        aData[udiLength] := 0;
        xDone := TRUE;
    END_IF
END_IF

METHOD Start : BOOL
VAR_INPUT
    sFileName : STRING(255);
END_VAR
IF xBusy THEN
    RETURN;
END_IF
sFile := sFileName;
udiLength := 0;
aData[0] := 0;
xDone := FALSE;
xError := FALSE;
sError := '';
xTrigger := TRUE;
xBusy := TRUE;
Start := TRUE;
END_METHOD

END_FUNCTION_BLOCK
