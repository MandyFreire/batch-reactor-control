// Cascade temperature control of a jacketed reactor.
// TIC-200 (reactor) sets the jacket temperature. TIC-210 (jacket) drives steam and
// cooling water in split range: above zero steam, below zero cooling water.
FUNCTION_BLOCK FB_TempControl
VAR_INPUT
    xEnable : BOOL;
    rSp_C : REAL;
    rReactor_C : REAL;
    rJacket_C : REAL;
END_VAR
VAR_OUTPUT
    rJacketSp_C : REAL;
    rSteam_pct : REAL;
    rCool_pct : REAL;
END_VAR
VAR
    fbReactor : FB_Pi;
    fbJacket : FB_Pi;
END_VAR

fbReactor(
    xEnable := xEnable,
    rSp := rSp_C,
    rPv := rReactor_C,
    rBias := rSp_C,
    rGain := 8.0,
    rTi_s := 900.0,
    rMin := 15.0,
    rMax := 110.0);
rJacketSp_C := fbReactor.rOut;
fbJacket(
    xEnable := xEnable,
    rSp := rJacketSp_C,
    rPv := rJacket_C,
    rGain := 4.0,
    rTi_s := 120.0,
    rMin := -100.0,
    rMax := 100.0);
rSteam_pct := MAX(0.0, fbJacket.rOut);
rCool_pct := MAX(0.0, -fbJacket.rOut);
END_FUNCTION_BLOCK
