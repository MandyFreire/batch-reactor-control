// Interlocks and equipment modules: takes the request of a phase, drives the field.
FUNCTION_BLOCK FB_Equipment
VAR_INPUT
    stRequest : ST_ReactorRequest;
    stIn : ST_ReactorInputs;
    xReset : BOOL;
END_VAR
VAR_OUTPUT
    stOut : ST_ReactorOutputs;
    stStatus : ST_ReactorStatus;
END_VAR
VAR
    fbXV201 : FB_Valve;
    fbXV202 : FB_Valve;
    fbXV203 : FB_Valve;
    fbXV220 : FB_Valve;
    fbM200 : FB_Motor;
    fbP220 : FB_Motor;
    fbTemp : FB_TempControl;
    xTempValid : BOOL;
    xFeedPermit : BOOL;
    xForceCool : BOOL;
    rAgitatorReq_pct : REAL;
    rPumpReq_pct : REAL;
END_VAR

xTempValid := stIn.rTT200_C > GVL_Const.rTempValidMin_C
    AND stIn.rTT200_C < GVL_Const.rTempValidMax_C;

// I1 overfill, I7 feeds and outlet never open together
xFeedPermit := stIn.rLT200_L < GVL_Const.rLevelHighHigh_L
    AND stIn.xXV220_Closed AND NOT fbXV220.xOut;
fbXV201(
    xOpenReq := stRequest.xSolvent,
    xPermit := xFeedPermit,
    xLsOpen := stIn.xXV201_Open,
    xLsClosed := stIn.xXV201_Closed,
    xReset := xReset);
fbXV202(
    xOpenReq := stRequest.xReactantA,
    xPermit := xFeedPermit,
    xLsOpen := stIn.xXV202_Open,
    xLsClosed := stIn.xXV202_Closed,
    xReset := xReset);
// Reagent B feeds the reaction heat. It needs mixing (I2) and a reactor that is warm
// enough to consume it and cool enough to stay in control (I3).
fbXV203(
    xOpenReq := stRequest.xReagentB,
    xPermit := xFeedPermit AND stIn.xM200_Running AND xTempValid
        AND stIn.rTT200_C > GVL_Const.rDoseTempMin_C
        AND stIn.rTT200_C < GVL_Const.rDoseTempMax_C,
    xLsOpen := stIn.xXV203_Open,
    xLsClosed := stIn.xXV203_Closed,
    xReset := xReset);
// I7 and I8: nothing leaves during a charge, or while it is hot
fbXV220(
    xOpenReq := stRequest.xOutlet,
    xPermit := stIn.xXV201_Closed AND stIn.xXV202_Closed AND stIn.xXV203_Closed
        AND NOT fbXV201.xOut AND NOT fbXV202.xOut AND NOT fbXV203.xOut
        AND xTempValid AND stIn.rTT200_C < GVL_Const.rOutletTempMax_C,
    xLsOpen := stIn.xXV220_Open,
    xLsClosed := stIn.xXV220_Closed,
    xReset := xReset);

rAgitatorReq_pct := 0.0;
IF stRequest.xAgitate THEN
    rAgitatorReq_pct := 100.0;
END_IF
fbM200(
    rSpeedReq_pct := rAgitatorReq_pct,
    xPermit := stIn.rLT200_L > GVL_Const.rAgitatorCover_L,      // I10
    xRunFb := stIn.xM200_Running,
    xReset := xReset);
rPumpReq_pct := 0.0;
IF stRequest.xPump THEN
    rPumpReq_pct := 100.0;
END_IF
fbP220(
    rSpeedReq_pct := rPumpReq_pct,
    xPermit := stIn.rLT200_L > GVL_Const.rPumpLowLow_L AND stIn.xXV220_Open,    // I9
    xRunFb := stIn.xP220_Running,
    xReset := xReset);

fbTemp(
    xEnable := stRequest.xTempControl AND xTempValid,
    rSp_C := stRequest.rTempSp_C,
    rReactor_C := stIn.rTT200_C,
    rJacket_C := stIn.rTT210_C);
// I4: too hot, or a temperature that cannot be trusted, means full cooling
xForceCool := NOT xTempValid OR stIn.rTT200_C >= GVL_Const.rTempHighHigh_C;
IF xForceCool OR stRequest.xFullCool THEN
    stOut.rTV210_pct := 0.0;
    stOut.rTV211_pct := 100.0;
ELSE
    stOut.rTV210_pct := fbTemp.rSteam_pct;
    stOut.rTV211_pct := fbTemp.rCool_pct;
END_IF
// I5: steam only on a covered jacket and a stirred reactor
IF stIn.rLT200_L < GVL_Const.rJacketCover_L OR NOT stIn.xM200_Running THEN
    stOut.rTV210_pct := 0.0;
END_IF
// I6: steam and cooling water never together
IF stOut.rTV211_pct > 0.0 THEN
    stOut.rTV210_pct := 0.0;
END_IF

stOut.xXV201 := fbXV201.xOut;
stOut.xXV202 := fbXV202.xOut;
stOut.xXV203 := fbXV203.xOut;
stOut.xXV220 := fbXV220.xOut;
stOut.xM200_Run := fbM200.xRun;
stOut.xP220_Run := fbP220.xRun;

stStatus.rLevel_L := stIn.rLT200_L;
stStatus.rTemp_C := stIn.rTT200_C;
stStatus.rDoseFlow_Lmin := stIn.rFT203_Lmin;
stStatus.rUnreacted_pct := stIn.rAT200_pct;
stStatus.xTempValid := xTempValid;
stStatus.xValveFault := fbXV201.xFault OR fbXV202.xFault OR fbXV203.xFault OR fbXV220.xFault;
stStatus.xAgitatorFault := fbM200.xFault;
stStatus.xPumpFault := fbP220.xFault;
stStatus.xAllClosed := fbXV201.xClosed AND fbXV202.xClosed AND fbXV203.xClosed AND fbXV220.xClosed;
stStatus.xOutletOpen := fbXV220.xOpened;
stStatus.xPumpStopped := NOT stIn.xP220_Running;
stStatus.xSteamShut := stOut.rTV210_pct <= 0.0;
END_FUNCTION_BLOCK
