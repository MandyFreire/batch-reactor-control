// Turns states, phases, steps and faults into the texts of the operator screen.
FUNCTION_BLOCK FB_OperatorTexts
VAR_INPUT
    eState : E_PhaseState := E_PhaseState.IDLE;
    eFault : E_FaultCode := E_FaultCode.NONE;
    iPhase : INT;               // as in FB_ReactorControl
    iStep : INT;                // step of the active phase
END_VAR
VAR_OUTPUT
    sState : STRING(80);
    sPhase : STRING(80);
    sStep : STRING(80);
    sFault : STRING(80);
END_VAR

CASE eState OF
    E_PhaseState.IDLE: sState := 'IDLE';
    E_PhaseState.RUNNING: sState := 'RUNNING';
    E_PhaseState.COMPLETE: sState := 'COMPLETE';
    E_PhaseState.HOLDING: sState := 'HOLDING';
    E_PhaseState.HELD: sState := 'HELD';
    E_PhaseState.RESTARTING: sState := 'RESTARTING';
    E_PhaseState.STOPPING: sState := 'STOPPING';
    E_PhaseState.STOPPED: sState := 'STOPPED';
    E_PhaseState.ABORTING: sState := 'ABORTING';
    E_PhaseState.ABORTED: sState := 'ABORTED';
ELSE
    sState := '?';
END_CASE

CASE iPhase OF
    0: sPhase := 'None';
    1: sPhase := 'Charge solvent';
    2: sPhase := 'Charge reactant A';
    3: sPhase := 'Heat up';
    4: sPhase := 'React';
    5: sPhase := 'Cool down';
    6: sPhase := 'Discharge';
    7: sPhase := 'All phases done';
ELSE
    sPhase := '?';
END_CASE

sStep := '?';
CASE iPhase OF
    0, 7:
        sStep := '-';
    1, 2:
        CASE iStep OF
            0, 10: sStep := 'Charge';
            20: sStep := 'Close the valves';
        END_CASE
    3, 5:
        CASE iStep OF
            0, 10: sStep := 'Reach the temperature';
        END_CASE
    4:
        CASE iStep OF
            0, 10: sStep := 'Dose reagent B';
            20: sStep := 'Age at temperature';
            30: sStep := 'Close the valves';
        END_CASE
    6:
        CASE iStep OF
            0, 10: sStep := 'Pump out';
            20: sStep := 'Close the valves';
        END_CASE
END_CASE

CASE eFault OF
    E_FaultCode.NONE: sFault := 'No fault';
    E_FaultCode.VALVE_FAULT: sFault := 'Valve fault';
    E_FaultCode.AGITATOR_FAULT: sFault := 'Agitator M-200 fault';
    E_FaultCode.PUMP_FAULT: sFault := 'Pump P-220 fault';
    E_FaultCode.SENSOR_FAULT: sFault := 'Temperature probe fault';
    E_FaultCode.TEMP_HIGH: sFault := 'Reactor temperature high';
    E_FaultCode.CHARGE_TIMEOUT: sFault := 'Charge took too long';
    E_FaultCode.HEAT_TIMEOUT: sFault := 'Heating took too long';
    E_FaultCode.COOL_TIMEOUT: sFault := 'Cooling took too long';
    E_FaultCode.DOSE_TIMEOUT: sFault := 'Dosing took too long';
    E_FaultCode.NOT_CONVERTED: sFault := 'Reaction not complete';
    E_FaultCode.EMPTY_TIMEOUT: sFault := 'Reactor did not empty';
ELSE
    sFault := '?';
END_CASE
END_FUNCTION_BLOCK
