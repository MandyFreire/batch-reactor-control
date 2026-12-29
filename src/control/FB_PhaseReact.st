// The reaction: dose reagent B slowly, then keep the temperature until A is consumed.
// Slow dosing means that B reacts as it arrives. Closing one valve stops the heat.
FUNCTION_BLOCK FB_PhaseReact
VAR_INPUT
    stCmd : ST_Commands;
    stParams : ST_ReactParams;
    stStatus : ST_ReactorStatus;
END_VAR
VAR_OUTPUT
    eState : E_PhaseState := E_PhaseState.IDLE;
    eFault : E_FaultCode := E_FaultCode.NONE;
    stRequest : ST_ReactorRequest;
    iStep : INT;                // step inside RUNNING, kept during a hold
    rDosed_L : REAL;            // reagent B so far, from FT-203
    rAged_s : REAL;             // valid time at temperature after dosing
END_VAR
VAR
    fbShell : FB_PhaseShell;
    eStepFault : E_FaultCode := E_FaultCode.NONE;
    xDone : BOOL;
    xInRange : BOOL;
    rConverted_s : REAL;        // time with unreacted A below the limit
    rStep_s : REAL;
END_VAR

fbShell(stCmd := stCmd, stStatus := stStatus, rTempSp_C := stParams.rTemp_C,
    rTempHigh_C := stParams.rTempHigh_C, eStepFault := eStepFault, xRunDone := xDone);
eState := fbShell.eState;
eFault := fbShell.eFault;
stRequest := fbShell.stRequest;
eStepFault := E_FaultCode.NONE;
xDone := FALSE;

xInRange := stStatus.rTemp_C >= stParams.rTempMin_C AND stStatus.rTemp_C <= stParams.rTempHigh_C;

// Counted in every state: some reagent still arrives while the valve closes for a hold.
rDosed_L := rDosed_L + stStatus.rDoseFlow_Lmin / 60.0 * GVL_Const.rDt_s;

IF eState = E_PhaseState.IDLE THEN
    iStep := 0;
    rStep_s := 0.0;
    rDosed_L := 0.0;
    rAged_s := 0.0;
    rConverted_s := 0.0;
ELSIF fbShell.xRunning THEN
    rStep_s := rStep_s + GVL_Const.rDt_s;
    CASE iStep OF
        0:
            iStep := 10;
        10: // dose. In a cold reactor B would pile up, so dosing waits
            stRequest.xReagentB := xInRange;
            IF rDosed_L >= stParams.rDose_L THEN
                stRequest.xReagentB := FALSE;
                iStep := 20;
                rStep_s := 0.0;
            ELSIF rStep_s > stParams.rDoseTimeout_s THEN
                eStepFault := E_FaultCode.DOSE_TIMEOUT;
                rStep_s := 0.0;
            END_IF
        20: // age: ends on the analyser, not on the clock
            IF xInRange THEN
                rAged_s := rAged_s + GVL_Const.rDt_s;
            END_IF
            IF stStatus.rUnreacted_pct < stParams.rUnreactedMax_pct THEN
                rConverted_s := rConverted_s + GVL_Const.rDt_s;
            ELSE
                rConverted_s := 0.0;
            END_IF
            IF rAged_s >= stParams.rAge_s AND rConverted_s >= stParams.rUnreactedHold_s THEN
                iStep := 30;
            ELSIF rStep_s > stParams.rAgeMax_s THEN
                eStepFault := E_FaultCode.NOT_CONVERTED;
                rStep_s := 0.0;     // a restart allows one more maximum time
            END_IF
        30: // complete only with every valve confirmed closed
            xDone := stStatus.xAllClosed;
    END_CASE
END_IF
END_FUNCTION_BLOCK
