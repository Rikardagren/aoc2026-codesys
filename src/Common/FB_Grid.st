// 2D character grid. Cells are stored in an own buffer so they can be modified.
// Coordinates: x = column (0..iWidth-1), y = row (0..iHeight-1).
FUNCTION_BLOCK FB_Grid
VAR_OUTPUT
    iWidth : DINT;
    iHeight : DINT;
END_VAR
VAR
    aCells : ARRAY[0..GRID_MAX_CELLS - 1] OF BYTE;
END_VAR
VAR CONSTANT
    GRID_MAX_CELLS : DINT := 262144;
END_VAR

// Counts all cells containing byValue.
METHOD Count : DINT
VAR_INPUT
    byValue : BYTE;
END_VAR
VAR
    i : DINT;
END_VAR
FOR i := 0 TO iWidth * iHeight - 1 DO
    IF aCells[i] = byValue THEN
        Count := Count + 1;
    END_IF
END_FOR
END_METHOD

// Finds the first cell (row by row) containing byValue.
METHOD Find : BOOL
VAR_INPUT
    byValue : BYTE;
END_VAR
VAR_OUTPUT
    x : DINT;
    y : DINT;
END_VAR
VAR
    i : DINT;
END_VAR
FOR i := 0 TO iWidth * iHeight - 1 DO
    IF aCells[i] = byValue THEN
        x := i MOD iWidth;
        y := i / iWidth;
        Find := TRUE;
        RETURN;
    END_IF
END_FOR
END_METHOD

// Returns the cell value, 0 if out of bounds.
METHOD Get : BYTE
VAR_INPUT
    x : DINT;
    y : DINT;
END_VAR
IF InBounds(x, y) THEN
    Get := aCells[y * iWidth + x];
END_IF
END_METHOD

METHOD InBounds : BOOL
VAR_INPUT
    x : DINT;
    y : DINT;
END_VAR
InBounds := x >= 0 AND x < iWidth AND y >= 0 AND y < iHeight;
END_METHOD

// Creates an empty grid filled with byFill.
METHOD InitEmpty : BOOL
VAR_INPUT
    iNewWidth : DINT;
    iNewHeight : DINT;
    byFill : BYTE;
END_VAR
VAR
    i : DINT;
END_VAR
IF iNewWidth <= 0 OR iNewHeight <= 0 OR iNewWidth * iNewHeight > GRID_MAX_CELLS THEN
    RETURN;
END_IF
iWidth := iNewWidth;
iHeight := iNewHeight;
FOR i := 0 TO iWidth * iHeight - 1 DO
    aCells[i] := byFill;
END_FOR
InitEmpty := TRUE;
END_METHOD

// Reads grid lines from the reader until an empty line or end of data.
// The reader is left positioned after the grid (and after the empty separator line).
// Returns FALSE if the grid is empty, ragged or too large.
METHOD Load : BOOL
VAR_IN_OUT
    rReader : FB_TextReader;
END_VAR
VAR
    udiStart : UDINT;
    udiLen : UDINT;
    udiCol : UDINT;
END_VAR
iWidth := 0;
iHeight := 0;
WHILE rReader.ReadLine(udiStart => udiStart, udiLen => udiLen) DO
    IF udiLen = 0 THEN
        EXIT;
    END_IF
    IF iHeight = 0 THEN
        iWidth := TO_DINT(udiLen);
    ELSIF TO_DINT(udiLen) <> iWidth THEN
        RETURN;
    END_IF
    IF (iHeight + 1) * iWidth > GRID_MAX_CELLS THEN
        RETURN;
    END_IF
    FOR udiCol := 0 TO udiLen - 1 DO
        aCells[iHeight * iWidth + TO_DINT(udiCol)] := rReader.GetByte(udiStart + udiCol);
    END_FOR
    iHeight := iHeight + 1;
END_WHILE
Load := iHeight > 0;
END_METHOD

METHOD Set
VAR_INPUT
    x : DINT;
    y : DINT;
    byValue : BYTE;
END_VAR
IF InBounds(x, y) THEN
    aCells[y * iWidth + x] := byValue;
END_IF
END_METHOD

END_FUNCTION_BLOCK
