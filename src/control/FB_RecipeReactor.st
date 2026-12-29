// Recipe as a sequential function chart: one step per phase.
// This is the textual form of SFC in IEC 61131-3. tools/sfc_to_plcopen.py turns it
// into the graphic chart that CODESYS shows.
FUNCTION_BLOCK FB_RecipeReactor
VAR_INPUT
    SFCReset : BOOL;            // CODESYS flag: back to the initial step at once
    xStart : BOOL;
    xReset : BOOL;
    iPhaseDone : INT;           // number of the phase that has completed, 0 = none
END_VAR
VAR_OUTPUT
    iPhase : INT;               // 0 idle, 1..6 phase to run, 7 complete
END_VAR

INITIAL_STEP S_Idle: A_Idle(N); END_STEP
TRANSITION FROM S_Idle TO S_Solvent := xStart; END_TRANSITION
STEP S_Solvent: A_Solvent(N); END_STEP
TRANSITION FROM S_Solvent TO S_ReactantA := iPhaseDone = 1; END_TRANSITION
STEP S_ReactantA: A_ReactantA(N); END_STEP
TRANSITION FROM S_ReactantA TO S_Heat := iPhaseDone = 2; END_TRANSITION
STEP S_Heat: A_Heat(N); END_STEP
TRANSITION FROM S_Heat TO S_React := iPhaseDone = 3; END_TRANSITION
STEP S_React: A_React(N); END_STEP
TRANSITION FROM S_React TO S_Cool := iPhaseDone = 4; END_TRANSITION
STEP S_Cool: A_Cool(N); END_STEP
TRANSITION FROM S_Cool TO S_Discharge := iPhaseDone = 5; END_TRANSITION
STEP S_Discharge: A_Discharge(N); END_STEP
TRANSITION FROM S_Discharge TO S_Complete := iPhaseDone = 6; END_TRANSITION
STEP S_Complete: A_Complete(N); END_STEP
TRANSITION FROM S_Complete TO S_Idle := xReset; END_TRANSITION

// Each action checks its step, because SFC runs an action once more on the way out.
ACTION A_Idle:
    IF S_Idle.x THEN
        iPhase := 0;
    END_IF
END_ACTION
ACTION A_Solvent:
    IF S_Solvent.x THEN
        iPhase := 1;
    END_IF
END_ACTION
ACTION A_ReactantA:
    IF S_ReactantA.x THEN
        iPhase := 2;
    END_IF
END_ACTION
ACTION A_Heat:
    IF S_Heat.x THEN
        iPhase := 3;
    END_IF
END_ACTION
ACTION A_React:
    IF S_React.x THEN
        iPhase := 4;
    END_IF
END_ACTION
ACTION A_Cool:
    IF S_Cool.x THEN
        iPhase := 5;
    END_IF
END_ACTION
ACTION A_Discharge:
    IF S_Discharge.x THEN
        iPhase := 6;
    END_IF
END_ACTION
ACTION A_Complete:
    IF S_Complete.x THEN
        iPhase := 7;
    END_IF
END_ACTION
END_FUNCTION_BLOCK
