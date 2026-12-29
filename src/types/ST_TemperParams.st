// Recipe parameters of a phase that brings the reactor to a temperature.
TYPE ST_TemperParams :
STRUCT
    xCooling : BOOL;                    // FALSE = heat up, TRUE = cool down
    rTarget_C : REAL := 70.0;
    rTolerance_C : REAL := 1.5;
    rStable_s : REAL := 60.0;           // time inside the tolerance
    rTimeout_s : REAL := 2400.0;
END_STRUCT
END_TYPE
