// Signals from the controller to the field (or to FB_ReactorSim).
// The on/off valves and the steam valve fail closed. The cooling valve fails open.
TYPE ST_ReactorOutputs :
STRUCT
    xXV201 : BOOL;              // solvent
    xXV202 : BOOL;              // reactant A
    xXV203 : BOOL;              // reagent B dosing
    xXV220 : BOOL;              // bottom outlet
    xM200_Run : BOOL;           // agitator
    xP220_Run : BOOL;           // transfer pump
    rTV210_pct : REAL;          // steam to the jacket [%]
    rTV211_pct : REAL;          // cooling water to the jacket [%]
END_STRUCT
END_TYPE
