// Cursor-based reader over a byte buffer (typically FB_InputFile data).
// No 255-character limits: works directly on the buffer.
// Line endings LF and CRLF are both handled.
FUNCTION_BLOCK FB_TextReader
VAR_OUTPUT
    udiPos : UDINT;       // Current read position (0-based)
    udiLength : UDINT;    // Total length of the data
END_VAR
VAR
    pData : POINTER TO BYTE;
END_VAR
VAR CONSTANT
    CHAR_LF : BYTE := 10;
    CHAR_CR : BYTE := 13;
    CHAR_SPACE : BYTE := 32;
    CHAR_TAB : BYTE := 9;
    CHAR_MINUS : BYTE := 45;
    CHAR_0 : BYTE := 48;
    CHAR_9 : BYTE := 57;
END_VAR

METHOD AtEnd : BOOL
AtEnd := udiPos >= udiLength;
END_METHOD

// TRUE at CR, LF or end of data.
METHOD AtLineEnd : BOOL
VAR
    byChar : BYTE;
END_VAR
IF udiPos >= udiLength THEN
    AtLineEnd := TRUE;
ELSE
    byChar := pData[udiPos];
    AtLineEnd := byChar = CHAR_LF OR byChar = CHAR_CR;
END_IF
END_METHOD

// Returns the byte at an absolute index, 0 if out of range.
METHOD GetByte : BYTE
VAR_INPUT
    udiIndex : UDINT;
END_VAR
IF udiIndex < udiLength THEN
    GetByte := pData[udiIndex];
END_IF
END_METHOD

METHOD Init
VAR_INPUT
    pDataIn : POINTER TO BYTE;
    udiLengthIn : UDINT;
END_VAR
pData := pDataIn;
udiLength := udiLengthIn;
udiPos := 0;
END_METHOD

// Returns the current byte and advances, 0 at end.
METHOD Next : BYTE
IF udiPos < udiLength THEN
    Next := pData[udiPos];
    udiPos := udiPos + 1;
END_IF
END_METHOD

// Scans forward to the next integer and parses it.
// xStayInLine = TRUE: stops (without consuming LF) at the end of the current line.
// A '-' only counts as sign if xAllowNegative and it is directly followed by a digit.
METHOD NextInt : BOOL
VAR_INPUT
    xStayInLine : BOOL;
    xAllowNegative : BOOL := TRUE;
END_VAR
VAR_OUTPUT
    lValue : LINT;
END_VAR
VAR
    byChar : BYTE;
END_VAR
WHILE udiPos < udiLength DO
    byChar := pData[udiPos];
    IF byChar >= CHAR_0 AND byChar <= CHAR_9 THEN
        EXIT;
    END_IF
    IF xAllowNegative AND byChar = CHAR_MINUS AND udiPos + 1 < udiLength
       AND_THEN pData[udiPos + 1] >= CHAR_0 AND_THEN pData[udiPos + 1] <= CHAR_9 THEN
        EXIT;
    END_IF
    IF xStayInLine AND byChar = CHAR_LF THEN
        RETURN;
    END_IF
    udiPos := udiPos + 1;
END_WHILE
IF udiPos < udiLength THEN
    NextInt := ReadInt(lValue => lValue);
END_IF
END_METHOD

// Returns the current byte without consuming it, 0 at end.
METHOD Peek : BYTE
IF udiPos < udiLength THEN
    Peek := pData[udiPos];
END_IF
END_METHOD

// Parses an integer (optional leading '-') at the current position.
// Returns FALSE (cursor unchanged) if no integer starts here.
METHOD ReadInt : BOOL
VAR_OUTPUT
    lValue : LINT;
END_VAR
VAR
    udiStartPos : UDINT;
    xNegative : BOOL;
END_VAR
udiStartPos := udiPos;
IF udiPos < udiLength AND_THEN pData[udiPos] = CHAR_MINUS THEN
    xNegative := TRUE;
    udiPos := udiPos + 1;
END_IF
IF udiPos >= udiLength OR_ELSE pData[udiPos] < CHAR_0 OR_ELSE pData[udiPos] > CHAR_9 THEN
    udiPos := udiStartPos;
    RETURN;
END_IF
WHILE udiPos < udiLength AND_THEN pData[udiPos] >= CHAR_0 AND_THEN pData[udiPos] <= CHAR_9 DO
    lValue := lValue * 10 + (pData[udiPos] - CHAR_0);
    udiPos := udiPos + 1;
END_WHILE
IF xNegative THEN
    lValue := -lValue;
END_IF
ReadInt := TRUE;
END_METHOD

// Reads the current line as a span (without CR/LF) and moves to the next line.
// Returns FALSE when no more lines exist. Empty lines return udiLen = 0.
METHOD ReadLine : BOOL
VAR_OUTPUT
    udiStart : UDINT;
    udiLen : UDINT;
END_VAR
IF udiPos >= udiLength THEN
    RETURN;
END_IF
udiStart := udiPos;
WHILE udiPos < udiLength AND_THEN pData[udiPos] <> CHAR_LF DO
    udiPos := udiPos + 1;
END_WHILE
udiLen := udiPos - udiStart;
IF udiLen > 0 AND_THEN pData[udiStart + udiLen - 1] = CHAR_CR THEN
    udiLen := udiLen - 1;
END_IF
IF udiPos < udiLength THEN
    udiPos := udiPos + 1;   // Consume LF
END_IF
ReadLine := TRUE;
END_METHOD

// Reads a run of non-whitespace characters (max 255) and returns it as a string.
METHOD ReadWord : STRING(255)
VAR
    pTarget : POINTER TO BYTE;
    iCount : INT;
END_VAR
pTarget := ADR(ReadWord);
WHILE udiPos < udiLength AND_THEN pData[udiPos] > CHAR_SPACE DO
    IF iCount < 255 THEN
        pTarget[iCount] := pData[udiPos];
        iCount := iCount + 1;
    END_IF
    udiPos := udiPos + 1;
END_WHILE
pTarget[iCount] := 0;
END_METHOD

// Moves the cursor to an absolute position.
METHOD Seek
VAR_INPUT
    udiNewPos : UDINT;
END_VAR
udiPos := MIN(udiNewPos, udiLength);
END_METHOD

// Consumes the given character if it is the current one.
METHOD SkipChar : BOOL
VAR_INPUT
    byChar : BYTE;
END_VAR
IF udiPos < udiLength AND_THEN pData[udiPos] = byChar THEN
    udiPos := udiPos + 1;
    SkipChar := TRUE;
END_IF
END_METHOD

// Moves the cursor past the next LF (or to the end).
METHOD SkipLine
WHILE udiPos < udiLength AND_THEN pData[udiPos] <> CHAR_LF DO
    udiPos := udiPos + 1;
END_WHILE
IF udiPos < udiLength THEN
    udiPos := udiPos + 1;
END_IF
END_METHOD

// Skips spaces and tabs (stays on the current line).
METHOD SkipSpaces
WHILE udiPos < udiLength AND_THEN (pData[udiPos] = CHAR_SPACE OR pData[udiPos] = CHAR_TAB) DO
    udiPos := udiPos + 1;
END_WHILE
END_METHOD

// Skips spaces, tabs, CR and LF.
METHOD SkipWhitespace
WHILE udiPos < udiLength AND_THEN pData[udiPos] <= CHAR_SPACE DO
    udiPos := udiPos + 1;
END_WHILE
END_METHOD

END_FUNCTION_BLOCK
