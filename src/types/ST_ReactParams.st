// Recipe parameters of the reaction phase.
TYPE ST_ReactParams :
STRUCT
    rTemp_C : REAL := 70.0;
    rTempMin_C : REAL := 66.0;          // below: dosing waits and time does not count
    rTempHigh_C : REAL := 75.0;         // above: the batch is held
    rDose_L : REAL := 100.0;            // reagent B
    rDoseTimeout_s : REAL := 3600.0;
    rAge_s : REAL := 600.0;             // minimum time at temperature after dosing
    rUnreactedMax_pct : REAL := 1.0;    // the reaction ends on this measurement
    rUnreactedHold_s : REAL := 60.0;
    rAgeMax_s : REAL := 3600.0;         // still not converted after this time: fault
END_STRUCT
END_TYPE
