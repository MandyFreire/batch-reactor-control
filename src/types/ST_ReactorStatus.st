// What a phase can see of the equipment.
TYPE ST_ReactorStatus :
STRUCT
    rLevel_L : REAL;
    rTemp_C : REAL;
    rDoseFlow_Lmin : REAL;
    rUnreacted_pct : REAL;
    xTempValid : BOOL := TRUE;
    xValveFault : BOOL;
    xAgitatorFault : BOOL;
    xPumpFault : BOOL;
    xAllClosed : BOOL;          // every on/off valve confirmed closed
    xOutletOpen : BOOL;
    xPumpStopped : BOOL := TRUE;
    xSteamShut : BOOL := TRUE;
END_STRUCT
END_TYPE
