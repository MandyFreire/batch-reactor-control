// Commands to a phase or to the unit. All act on the rising edge.
TYPE ST_Commands :
STRUCT
    xStart : BOOL;
    xHold : BOOL;
    xRestart : BOOL;
    xStop : BOOL;
    xAbort : BOOL;
    xReset : BOOL;
END_STRUCT
END_TYPE
