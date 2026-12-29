// Simplified jacketed batch reactor. Generic liquid-phase reaction A + B -> P that
// gives off heat, second order, faster when hot. Mass and energy balances with ideal
// mixing. Good enough to exercise the control logic, not to design a process.
FUNCTION_BLOCK FB_ReactorSim
VAR_INPUT
    xInit : BOOL;               // reload the initial condition
    stOut : ST_ReactorOutputs;  // from the controller
    xNoCooling : BOOL;          // fault injection: cooling water supply lost
    xNoSteam : BOOL;
    xNoSolvent : BOOL;
    xNoReagentB : BOOL;
    xNoReaction : BOOL;         // wrong or dead reagent
    xAgitatorTrip : BOOL;
    xPumpTrip : BOOL;
    xJamXV201 : BOOL;
    xJamXV203 : BOOL;
    xJamXV220 : BOOL;
    xProbeBroken : BOOL;        // TT-200 reads far below zero
END_VAR
VAR_OUTPUT
    stIn : ST_ReactorInputs;    // to the controller
    rTemp_C : REAL := 20.0;     // true temperature
    rTempMax_C : REAL := 20.0;  // highest since xInit
    rHeat_kW : REAL;            // released by the reaction
    rB_kmol : REAL;             // reagent B waiting to react
END_VAR
VAR
    fbXV201 : FB_SimValve;
    fbXV202 : FB_SimValve;
    fbXV203 : FB_SimValve;
    fbXV220 : FB_SimValve;
    rVolume_L : REAL;
    rJacket_C : REAL := 20.0;
    rA_kmol : REAL;
    rP_kmol : REAL;
    rSteamPos : REAL;           // control valve positions, 0..1
    rCoolPos : REAL;
    rSolvent_L : REAL;          // volumes moved in this scan
    rFeedA_L : REAL;
    rFeedB_L : REAL;
    rOut_L : REAL;
    rFrac : REAL;
    rMix : REAL;                // 1 = stirred
    rRate_1s : REAL;
    rReacted_kmol : REAL;
    rCapacity_kJK : REAL;
    rTransfer_kW : REAL;        // jacket to reactor
END_VAR
VAR CONSTANT
    rChargeRate_Lmin : REAL := 100.0;
    rDoseRate_Lmin : REAL := 3.5;
    rPumpRate_Lmin : REAL := 100.0;
    rStrengthA_kmolL : REAL := 0.005;
    rStrengthB_kmolL : REAL := 0.0105;      // 5 % more than A needs
    rHeat_kJkmol : REAL := 100000.0;
    rK70_Lkmols : REAL := 40.0;             // rate constant at 70 degC
    rEaR_K : REAL := 7216.0;                // activation energy / R, 60 kJ/mol
    rCp_kJLK : REAL := 3.5;
    rUA_kWK : REAL := 3.0;                  // jacket to a full, stirred reactor
    rJacketCap_kJK : REAL := 420.0;
    rSteam_kWK : REAL := 3.0;
    rSteam_C : REAL := 130.0;
    rCool_kWK : REAL := 6.0;
    rCoolWater_C : REAL := 15.0;
    rLoss_kWK : REAL := 0.05;
    rAmbient_C : REAL := 20.0;
    rValveTau_s : REAL := 3.0;
END_VAR

IF xInit THEN
    rVolume_L := 0.0;
    rTemp_C := rAmbient_C;
    rTempMax_C := rAmbient_C;
    rJacket_C := rAmbient_C;
    rA_kmol := 0.0;
    rB_kmol := 0.0;
    rP_kmol := 0.0;
END_IF

fbXV201(xCmd := stOut.xXV201, xJam := xJamXV201);
fbXV202(xCmd := stOut.xXV202);
fbXV203(xCmd := stOut.xXV203, xJam := xJamXV203);
fbXV220(xCmd := stOut.xXV220, xJam := xJamXV220);
rSteamPos := rSteamPos + (stOut.rTV210_pct / 100.0 - rSteamPos) * GVL_Const.rDt_s / rValveTau_s;
rCoolPos := rCoolPos + (stOut.rTV211_pct / 100.0 - rCoolPos) * GVL_Const.rDt_s / rValveTau_s;
stIn.xM200_Running := stOut.xM200_Run AND NOT xAgitatorTrip;
stIn.xP220_Running := stOut.xP220_Run AND NOT xPumpTrip;

// Feeds, all at room temperature
rSolvent_L := rChargeRate_Lmin / 60.0 * GVL_Const.rDt_s * fbXV201.rPos;
IF xNoSolvent THEN
    rSolvent_L := 0.0;
END_IF
rFeedA_L := rChargeRate_Lmin / 60.0 * GVL_Const.rDt_s * fbXV202.rPos;
rFeedB_L := rDoseRate_Lmin / 60.0 * GVL_Const.rDt_s * fbXV203.rPos;
IF xNoReagentB THEN
    rFeedB_L := 0.0;
END_IF
rTemp_C := (rTemp_C * rVolume_L + rAmbient_C * (rSolvent_L + rFeedA_L + rFeedB_L))
    / MAX(rVolume_L + rSolvent_L + rFeedA_L + rFeedB_L, 0.001);
IF rVolume_L < 0.5 THEN
    rTemp_C := rAmbient_C;      // empty: the probe reads the room
END_IF
rVolume_L := rVolume_L + rSolvent_L + rFeedA_L + rFeedB_L;
rA_kmol := rA_kmol + rFeedA_L * rStrengthA_kmolL;
rB_kmol := rB_kmol + rFeedB_L * rStrengthB_kmolL;

// Reaction. Without the agitator, B stays where it lands and reacts slowly.
rMix := 0.1;
IF stIn.xM200_Running THEN
    rMix := 1.0;
END_IF
rRate_1s := 0.0;
IF rVolume_L > 1.0 AND NOT xNoReaction THEN
    rRate_1s := rMix * rK70_Lkmols * EXP(rEaR_K * (1.0 / 343.15 - 1.0 / (rTemp_C + 273.15)))
        * rA_kmol / rVolume_L;
END_IF
rReacted_kmol := MIN(rA_kmol, rB_kmol * MIN(1.0, rRate_1s * GVL_Const.rDt_s));
rA_kmol := rA_kmol - rReacted_kmol;
rB_kmol := rB_kmol - rReacted_kmol;
rP_kmol := rP_kmol + rReacted_kmol;
rHeat_kW := rReacted_kmol * rHeat_kJkmol / GVL_Const.rDt_s;

// Heat: reaction, jacket and loss to the room
rCapacity_kJK := rCp_kJLK * MAX(rVolume_L, 20.0);
rTransfer_kW := rUA_kWK * (0.3 + 0.7 * rMix) * MIN(1.0, rVolume_L / 400.0) * (rJacket_C - rTemp_C);
rTemp_C := rTemp_C + (rHeat_kW + rTransfer_kW - rLoss_kWK * (rTemp_C - rAmbient_C))
    * GVL_Const.rDt_s / rCapacity_kJK;
rTempMax_C := MAX(rTempMax_C, rTemp_C);
rJacket_C := rJacket_C - rTransfer_kW * GVL_Const.rDt_s / rJacketCap_kJK;
IF NOT xNoSteam THEN
    rJacket_C := rJacket_C + rSteamPos * rSteam_kWK * (rSteam_C - rJacket_C)
        * GVL_Const.rDt_s / rJacketCap_kJK;
END_IF
IF NOT xNoCooling THEN
    rJacket_C := rJacket_C - rCoolPos * rCool_kWK * (rJacket_C - rCoolWater_C)
        * GVL_Const.rDt_s / rJacketCap_kJK;
END_IF

// Bottom outlet and transfer pump
rOut_L := 0.0;
IF stIn.xP220_Running THEN
    rOut_L := MIN(rVolume_L, rPumpRate_Lmin / 60.0 * GVL_Const.rDt_s * fbXV220.rPos);
END_IF
rFrac := rOut_L / MAX(rVolume_L, 0.001);
rVolume_L := rVolume_L - rOut_L;
rA_kmol := rA_kmol * (1.0 - rFrac);
rB_kmol := rB_kmol * (1.0 - rFrac);
rP_kmol := rP_kmol * (1.0 - rFrac);

// Instruments
stIn.rLT200_L := rVolume_L;
stIn.rTT200_C := rTemp_C;
IF xProbeBroken THEN
    stIn.rTT200_C := -50.0;
END_IF
stIn.rTT210_C := rJacket_C;
stIn.rFT203_Lmin := rFeedB_L * 60.0 / GVL_Const.rDt_s;
stIn.rAT200_pct := 0.0;
IF rA_kmol + rP_kmol > 0.001 THEN
    stIn.rAT200_pct := 100.0 * rA_kmol / (rA_kmol + rP_kmol);
END_IF
stIn.xXV201_Open := fbXV201.xLsOpen;
stIn.xXV201_Closed := fbXV201.xLsClosed;
stIn.xXV202_Open := fbXV202.xLsOpen;
stIn.xXV202_Closed := fbXV202.xLsClosed;
stIn.xXV203_Open := fbXV203.xLsOpen;
stIn.xXV203_Closed := fbXV203.xLsClosed;
stIn.xXV220_Open := fbXV220.xLsOpen;
stIn.xXV220_Closed := fbXV220.xLsClosed;
END_FUNCTION_BLOCK
