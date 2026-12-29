// Signals from the field (or from FB_ReactorSim) to the controller.
TYPE ST_ReactorInputs :
STRUCT
    rLT200_L : REAL;            // reactor volume [L]
    rTT200_C : REAL;            // reactor temperature [degC]
    rTT210_C : REAL;            // jacket temperature [degC]
    rFT203_Lmin : REAL;         // reagent B flow [L/min]
    rAT200_pct : REAL;          // unreacted A, percent of what was charged
    xM200_Running : BOOL;       // agitator run feedback
    xP220_Running : BOOL;       // transfer pump run feedback
    xXV201_Open : BOOL;         // solvent
    xXV201_Closed : BOOL;
    xXV202_Open : BOOL;         // reactant A
    xXV202_Closed : BOOL;
    xXV203_Open : BOOL;         // reagent B dosing
    xXV203_Closed : BOOL;
    xXV220_Open : BOOL;         // bottom outlet
    xXV220_Closed : BOOL;
END_STRUCT
END_TYPE
