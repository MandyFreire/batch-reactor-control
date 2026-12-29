// Bring the reactor to a temperature and wait until it is stable.
// Used to heat up before the reaction and to cool down after it.
FUNCTION_BLOCK FB_PhaseTemper
VAR_INPUT
    stCmd : ST_Commands;
    stParams : ST_TemperParams;
    stStatus : ST_ReactorStatus;
END_VAR
VAR_OUTPUT
    eState : E_PhaseState := E_PhaseState.IDLE;
    eFault : E_FaultCode := E_FaultCode.NONE;
    stRequest : ST_ReactorRequest;
    iStep : INT;                // step inside RUNNING, kept during a hold
END_VAR
VAR
    fbShell : FB_PhaseShell;
    eStepFault : E_FaultCode := E_FaultCode.NONE;
    xDone : BOOL;
    rStable_s : REAL;
    rStep_s : REAL;
END_VAR

fbShell(stCmd := stCmd, stStatus := stStatus, rTempSp_C := stParams.rTarget_C,
    eStepFault := eStepFault, xRunDone := xDone);
eState := fbShell.eState;
eFault := fbShell.eFault;
stRequest := fbShell.stRequest;
eStepFault := E_FaultCode.NONE;
xDone := FALSE;

IF eState = E_PhaseState.IDLE THEN
    iStep := 0;
    rStep_s := 0.0;
    rStable_s := 0.0;
ELSIF fbShell.xRunning THEN
    iStep := 10;
    rStep_s := rStep_s + GVL_Const.rDt_s;
    IF ABS(stStatus.rTemp_C - stParams.rTarget_C) <= stParams.rTolerance_C THEN
        rStable_s := rStable_s + GVL_Const.rDt_s;
    ELSE
        rStable_s := 0.0;
    END_IF
    IF rStable_s >= stParams.rStable_s THEN
        xDone := TRUE;
    ELSIF rStep_s > stParams.rTimeout_s THEN
        rStep_s := 0.0;
        IF stParams.xCooling THEN
            eStepFault := E_FaultCode.COOL_TIMEOUT;
        ELSE
            eStepFault := E_FaultCode.HEAT_TIMEOUT;
        END_IF
    END_IF
END_IF
END_FUNCTION_BLOCK
