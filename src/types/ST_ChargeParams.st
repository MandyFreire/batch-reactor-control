// Recipe parameters of a charge phase.
TYPE ST_ChargeParams :
STRUCT
    xReactantA : BOOL;                  // FALSE = solvent, TRUE = reactant A
    rVolume_L : REAL := 300.0;
    rPreact_L : REAL := 1.7;            // arrives while the valve is closing
    rTimeout_s : REAL := 360.0;
END_STRUCT
END_TYPE
