// Reactor controller: recipe -> phases -> interlocks -> equipment modules.
FUNCTION_BLOCK FB_ReactorControl
VAR_INPUT
    stCmd : ST_Commands;        // operator commands, rising edge
    xEmpty : BOOL;              // pump out what a stopped batch left, only in IDLE
    stRecipe : ST_ReactorRecipe;
    stIn : ST_ReactorInputs;
END_VAR
VAR_OUTPUT
    stOut : ST_ReactorOutputs;
    eState : E_PhaseState := E_PhaseState.IDLE;     // state of the unit, ISA-88 names
    eFault : E_FaultCode := E_FaultCode.NONE;
    iPhase : INT;               // 0 idle, 1..6 running phase, 7 complete
    iStep : INT;                // step of the active phase
    xNotEmpty : BOOL;           // a start would be refused
END_VAR
VAR
    fbRecipe : FB_RecipeReactor;
    fbSolvent : FB_PhaseCharge;
    fbReactantA : FB_PhaseCharge;
    fbHeat : FB_PhaseTemper;
    fbReact : FB_PhaseReact;
    fbCool : FB_PhaseTemper;
    fbDischarge : FB_PhaseDischarge;
    fbEquipment : FB_Equipment;
    fbStart : R_TRIG;
    fbHold : R_TRIG;
    fbStop : R_TRIG;
    fbAbort : R_TRIG;
    fbReset : R_TRIG;
    fbEmpty : R_TRIG;
    ePhase : E_PhaseState := E_PhaseState.IDLE;     // state of the active phase
    iPhaseDone : INT;
    xEnded : BOOL;              // stopped or aborted, waiting for a reset
    xBetween : BOOL;            // one phase is over and the next has not started
    xEquipmentOk : BOOL;
    xEmptying : BOOL;
    xHoldKept : BOOL;           // commands given between two phases
    xStopKept : BOOL;
    xAbortKept : BOOL;
    stPhaseCmd : ST_Commands;
    stRequest : ST_ReactorRequest;
    stNoRequest : ST_ReactorRequest;
END_VAR

fbStart(CLK := stCmd.xStart);
fbHold(CLK := stCmd.xHold);
fbStop(CLK := stCmd.xStop);
fbAbort(CLK := stCmd.xAbort);
fbReset(CLK := stCmd.xReset);
fbEmpty(CLK := xEmpty);

CASE iPhase OF
    1: ePhase := fbSolvent.eState;
    2: ePhase := fbReactantA.eState;
    3: ePhase := fbHeat.eState;
    4: ePhase := fbReact.eState;
    5: ePhase := fbCool.eState;
    6: ePhase := fbDischarge.eState;
ELSE
    ePhase := E_PhaseState.IDLE;
END_CASE
xEnded := ePhase = E_PhaseState.STOPPED OR ePhase = E_PhaseState.ABORTED;
iPhaseDone := 0;
IF ePhase = E_PhaseState.COMPLETE THEN
    iPhaseDone := iPhase;
END_IF

// A command that arrives between two phases is kept for the next one.
xBetween := iPhase >= 1 AND iPhase <= 6
    AND (ePhase = E_PhaseState.IDLE OR ePhase = E_PhaseState.COMPLETE);
xHoldKept := xHoldKept OR (xBetween AND fbHold.Q);
xStopKept := xStopKept OR (xBetween AND fbStop.Q);
xAbortKept := xAbortKept OR (xBetween AND fbAbort.Q);
stPhaseCmd.xHold := NOT xBetween AND (fbHold.Q OR xHoldKept);
stPhaseCmd.xStop := NOT xBetween AND (fbStop.Q OR xStopKept);
stPhaseCmd.xAbort := NOT xBetween AND (fbAbort.Q OR xAbortKept);
stPhaseCmd.xRestart := stCmd.xRestart;
IF NOT xBetween THEN
    xHoldKept := FALSE;
    xStopKept := FALSE;
    xAbortKept := FALSE;
END_IF

// A batch starts only in an empty reactor with healthy equipment.
xEquipmentOk := fbEquipment.stStatus.xTempValid AND NOT fbEquipment.stStatus.xValveFault
    AND NOT fbEquipment.stStatus.xAgitatorFault AND NOT fbEquipment.stStatus.xPumpFault;
xNotEmpty := iPhase = 0 AND stIn.rLT200_L >= GVL_Const.rLevelEmpty_L;
fbRecipe(
    SFCReset := xEnded AND fbReset.Q,
    xStart := fbStart.Q AND xEquipmentOk AND NOT xNotEmpty AND NOT xEmptying,
    xReset := fbReset.Q,
    iPhaseDone := iPhaseDone);
iPhase := fbRecipe.iPhase;

// A phase that is not selected is kept in reset.
stPhaseCmd.xStart := iPhase = 1 AND xEquipmentOk;
stPhaseCmd.xReset := fbReset.Q OR iPhase <> 1;
fbSolvent(stCmd := stPhaseCmd, stParams := stRecipe.stSolvent, stStatus := fbEquipment.stStatus);
stPhaseCmd.xStart := iPhase = 2 AND xEquipmentOk;
stPhaseCmd.xReset := fbReset.Q OR iPhase <> 2;
fbReactantA(stCmd := stPhaseCmd, stParams := stRecipe.stReactantA, stStatus := fbEquipment.stStatus);
stPhaseCmd.xStart := iPhase = 3 AND xEquipmentOk;
stPhaseCmd.xReset := fbReset.Q OR iPhase <> 3;
fbHeat(stCmd := stPhaseCmd, stParams := stRecipe.stHeat, stStatus := fbEquipment.stStatus);
stPhaseCmd.xStart := iPhase = 4 AND xEquipmentOk;
stPhaseCmd.xReset := fbReset.Q OR iPhase <> 4;
fbReact(stCmd := stPhaseCmd, stParams := stRecipe.stReact, stStatus := fbEquipment.stStatus);
stPhaseCmd.xStart := iPhase = 5 AND xEquipmentOk;
stPhaseCmd.xReset := fbReset.Q OR iPhase <> 5;
fbCool(stCmd := stPhaseCmd, stParams := stRecipe.stCool, stStatus := fbEquipment.stStatus);
stPhaseCmd.xStart := iPhase = 6 AND xEquipmentOk;
stPhaseCmd.xReset := fbReset.Q OR iPhase <> 6;
fbDischarge(stCmd := stPhaseCmd, stParams := stRecipe.stDischarge, stStatus := fbEquipment.stStatus);

iStep := 0;
CASE iPhase OF
    1:
        eState := fbSolvent.eState;
        eFault := fbSolvent.eFault;
        stRequest := fbSolvent.stRequest;
        iStep := fbSolvent.iStep;
    2:
        eState := fbReactantA.eState;
        eFault := fbReactantA.eFault;
        stRequest := fbReactantA.stRequest;
        iStep := fbReactantA.iStep;
    3:
        eState := fbHeat.eState;
        eFault := fbHeat.eFault;
        stRequest := fbHeat.stRequest;
        iStep := fbHeat.iStep;
    4:
        eState := fbReact.eState;
        eFault := fbReact.eFault;
        stRequest := fbReact.stRequest;
        iStep := fbReact.iStep;
    5:
        eState := fbCool.eState;
        eFault := fbCool.eFault;
        stRequest := fbCool.stRequest;
        iStep := fbCool.iStep;
    6:
        eState := fbDischarge.eState;
        eFault := fbDischarge.eFault;
        stRequest := fbDischarge.stRequest;
        iStep := fbDischarge.iStep;
ELSE
    eState := E_PhaseState.IDLE;
    IF iPhase = 7 THEN
        eState := E_PhaseState.COMPLETE;
    END_IF
    eFault := E_FaultCode.NONE;
    IF NOT fbEquipment.stStatus.xTempValid THEN
        eFault := E_FaultCode.SENSOR_FAULT;
    ELSIF fbEquipment.stStatus.xAgitatorFault THEN
        eFault := E_FaultCode.AGITATOR_FAULT;
    ELSIF fbEquipment.stStatus.xValveFault THEN
        eFault := E_FaultCode.VALVE_FAULT;
    ELSIF fbEquipment.stStatus.xPumpFault THEN
        eFault := E_FaultCode.PUMP_FAULT;
    END_IF
    // What a stopped batch left is kept cold, and can be pumped out.
    stRequest := stNoRequest;
    stRequest.xFullCool := stIn.rLT200_L > GVL_Const.rAgitatorCover_L
        AND stIn.rTT200_C > GVL_Const.rTempSafe_C;
    stRequest.xAgitate := stRequest.xFullCool;
    IF fbEmpty.Q AND eFault = E_FaultCode.NONE THEN
        xEmptying := TRUE;
    END_IF
    xEmptying := xEmptying AND xNotEmpty AND eFault = E_FaultCode.NONE AND NOT fbStop.Q
        AND NOT fbAbort.Q;
    stRequest.xOutlet := xEmptying;
    stRequest.xPump := xEmptying AND fbEquipment.stStatus.xOutletOpen;
END_CASE
IF iPhase >= 1 AND iPhase <= 6
    AND (eState = E_PhaseState.IDLE OR eState = E_PhaseState.COMPLETE) THEN
    eState := E_PhaseState.RUNNING;     // between two phases the batch is still running
END_IF

fbEquipment(stRequest := stRequest, stIn := stIn, xReset := fbReset.Q);
stOut := fbEquipment.stOut;
END_FUNCTION_BLOCK
