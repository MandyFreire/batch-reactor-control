// What a phase asks the equipment to do. Interlocks are applied afterwards.
TYPE ST_ReactorRequest :
STRUCT
    xSolvent : BOOL;
    xReactantA : BOOL;
    xReagentB : BOOL;
    xOutlet : BOOL;
    xPump : BOOL;
    xAgitate : BOOL;
    xTempControl : BOOL;
    rTempSp_C : REAL;
    xFullCool : BOOL;           // wins over temperature control
END_STRUCT
END_TYPE
