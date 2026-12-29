// Everything the phases have in common: states, first-out fault, and what the reactor
// does when a phase is not running. A phase adds only its RUNNING logic.
//
// Held does not mean everything off. The reaction goes on with what is already in the
// reactor, so the agitator and the temperature control keep working. Only the feeds stop.
FUNCTION_BLOCK FB_PhaseShell
VAR_INPUT
    stCmd : ST_Commands;
    stStatus : ST_ReactorStatus;
    rTempSp_C : REAL;           // temperature kept by this phase, 0 = not controlled
    rTempHigh_C : REAL := 75.0; // above this the phase is held
    eStepFault : E_FaultCode := E_FaultCode.NONE;   // found by the RUNNING logic
    xRunDone : BOOL;            // the RUNNING logic has finished
END_VAR
VAR_OUTPUT
    eState : E_PhaseState := E_PhaseState.IDLE;
    eFault : E_FaultCode := E_FaultCode.NONE;
    xRunning : BOOL;
    stRequest : ST_ReactorRequest;
END_VAR
VAR
    fbCore : FB_PhaseCore;
    fbReset : R_TRIG;
    xDone : BOOL;
    rState_s : REAL;            // time in the current state
END_VAR
VAR CONSTANT
    rCloseTimeout_s : REAL := 15.0;
    rCoolTimeout_s : REAL := 5400.0;
END_VAR

fbReset(CLK := stCmd.xReset);
IF fbReset.Q OR eState = E_PhaseState.IDLE THEN
    eFault := E_FaultCode.NONE;
END_IF

// The first cause is kept. Not in the reset scan: the equipment modules clear their
// own latch after this.
IF eFault = E_FaultCode.NONE AND NOT fbReset.Q THEN
    IF NOT stStatus.xTempValid THEN
        eFault := E_FaultCode.SENSOR_FAULT;
    ELSIF stStatus.rTemp_C > rTempHigh_C THEN
        eFault := E_FaultCode.TEMP_HIGH;
    ELSIF stStatus.xAgitatorFault THEN
        eFault := E_FaultCode.AGITATOR_FAULT;
    ELSIF stStatus.xValveFault THEN
        eFault := E_FaultCode.VALVE_FAULT;
    ELSIF stStatus.xPumpFault THEN
        eFault := E_FaultCode.PUMP_FAULT;
    ELSIF eState = E_PhaseState.RUNNING THEN
        eFault := eStepFault;
    END_IF
END_IF

IF eState = E_PhaseState.RUNNING THEN
    xDone := xRunDone;
END_IF
fbCore(
    xStart := stCmd.xStart,
    xHold := stCmd.xHold,
    xRestart := stCmd.xRestart,
    xStop := stCmd.xStop,
    xAbort := stCmd.xAbort,
    xReset := stCmd.xReset,
    xFault := eFault <> E_FaultCode.NONE,
    xStateDone := xDone);
eState := fbCore.eState;
xRunning := eState = E_PhaseState.RUNNING;

IF fbCore.xEntry THEN
    rState_s := 0.0;
ELSE
    rState_s := rState_s + GVL_Const.rDt_s;
END_IF

// Every request is rebuilt in each scan: what a state does not ask for is off.
xDone := FALSE;
stRequest.xSolvent := FALSE;
stRequest.xReactantA := FALSE;
stRequest.xReagentB := FALSE;
stRequest.xOutlet := FALSE;
stRequest.xPump := FALSE;
stRequest.xFullCool := FALSE;
stRequest.xAgitate := TRUE;
stRequest.xTempControl := rTempSp_C > 0.0;
stRequest.rTempSp_C := rTempSp_C;

CASE eState OF
    E_PhaseState.IDLE:
        stRequest.xAgitate := FALSE;
        stRequest.xTempControl := FALSE;

    E_PhaseState.HOLDING:
        stRequest.xOutlet := NOT stStatus.xPumpStopped;     // pump first, then the outlet
        // A stuck valve must not trap the phase here: it ends HELD with the fault shown.
        xDone := (stStatus.xAllClosed AND stStatus.xPumpStopped) OR rState_s > rCloseTimeout_s;

    E_PhaseState.RUNNING, E_PhaseState.COMPLETE, E_PhaseState.HELD:
        ; // agitator and temperature control stay on, feeds closed

    E_PhaseState.RESTARTING:
        xDone := TRUE;

    E_PhaseState.STOPPING:
        // Controlled end: no more feed, cool down, then switch off.
        stRequest.xTempControl := FALSE;
        stRequest.xFullCool := stStatus.rTemp_C > GVL_Const.rTempSafe_C;
        xDone := (stStatus.xTempValid AND stStatus.rTemp_C <= GVL_Const.rTempSafe_C
            AND stStatus.xAllClosed) OR rState_s > rCoolTimeout_s;

    E_PhaseState.ABORTING:
        // Feeds and steam shut at once, full cooling.
        stRequest.xTempControl := FALSE;
        stRequest.xFullCool := TRUE;
        xDone := (stStatus.xAllClosed AND stStatus.xSteamShut) OR rState_s > rCloseTimeout_s;

    E_PhaseState.STOPPED, E_PhaseState.ABORTED:
        // Off only when the contents are cold.
        stRequest.xTempControl := FALSE;
        stRequest.xFullCool := stStatus.rTemp_C > GVL_Const.rTempSafe_C;
        stRequest.xAgitate := stRequest.xFullCool;
END_CASE
END_FUNCTION_BLOCK
