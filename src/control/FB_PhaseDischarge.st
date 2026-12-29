// Pump the product out through the bottom outlet.
FUNCTION_BLOCK FB_PhaseDischarge
VAR_INPUT
    stCmd : ST_Commands;
    stParams : ST_DischargeParams;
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
    rStep_s : REAL;
END_VAR

fbShell(stCmd := stCmd, stStatus := stStatus, eStepFault := eStepFault, xRunDone := xDone);
eState := fbShell.eState;
eFault := fbShell.eFault;
stRequest := fbShell.stRequest;
eStepFault := E_FaultCode.NONE;
xDone := FALSE;

IF eState = E_PhaseState.IDLE THEN
    iStep := 0;
    rStep_s := 0.0;
ELSIF fbShell.xRunning THEN
    rStep_s := rStep_s + GVL_Const.rDt_s;
    CASE iStep OF
        0:
            iStep := 10;
        10: // the pump waits for the open outlet, by interlock
            stRequest.xOutlet := TRUE;
            stRequest.xPump := stStatus.xOutletOpen;
            IF stStatus.rLevel_L < GVL_Const.rLevelEmpty_L THEN
                stRequest.xPump := FALSE;
                iStep := 20;
            ELSIF rStep_s > stParams.rTimeout_s THEN
                eStepFault := E_FaultCode.EMPTY_TIMEOUT;
                rStep_s := 0.0;
            END_IF
        20: // complete only with every valve confirmed closed
            xDone := stStatus.xAllClosed;
    END_CASE
END_IF
END_FUNCTION_BLOCK
