// Acceptance tests of the whole reactor: recipe, phases, faults and recovery.
// Works on the soft PLC and in tools/run_tests.py.
PROGRAM PRG_TestsReactor
VAR
    fbControl : FB_ReactorControl;
    fbSim : FB_ReactorSim;
    fbCheck : FB_Check;
    iScansPerCycle : INT := 400;
    iScenario : INT := 1;
    iStep : INT;
    rTimer_s : REAL;            // simulated time in the current step
    rMark : REAL;
    rAged_s : REAL;
    xOk : BOOL;
    xNext : BOOL;
    xDone : BOOL;
    xSteamAndCool : BOOL;       // conditions that must never be seen
    xFeedAndOutlet : BOOL;
    xTooHot : BOOL;
    stCmd : ST_Commands;
    stNoCmd : ST_Commands;
    xCmdEmpty : BOOL;
    i : INT;
END_VAR

FOR i := 1 TO iScansPerCycle DO
    IF NOT xDone THEN
        fbSim(stOut := fbControl.stOut);
        fbControl(stCmd := stCmd, xEmpty := xCmdEmpty, stIn := fbSim.stIn);
        fbSim.xInit := FALSE;
        stCmd := stNoCmd;       // commands are one-scan pulses
        xCmdEmpty := FALSE;

        rAged_s := MAX(rAged_s, fbControl.fbReact.rAged_s);
        xSteamAndCool := xSteamAndCool
            OR (fbControl.stOut.rTV210_pct > 0.0 AND fbControl.stOut.rTV211_pct > 0.0);
        xFeedAndOutlet := xFeedAndOutlet OR (NOT fbSim.stIn.xXV220_Closed
            AND NOT (fbSim.stIn.xXV201_Closed AND fbSim.stIn.xXV202_Closed AND fbSim.stIn.xXV203_Closed));
        xTooHot := xTooHot OR fbSim.rTemp_C > 80.0;

        rTimer_s := rTimer_s + GVL_Const.rDt_s;
        xNext := FALSE;

        CASE iScenario OF
            1:  // Full batch
                CASE iStep OF
                    0:
                        stCmd.xStart := TRUE;
                        xNext := TRUE;
                    1:
                        xOk := fbControl.iPhase = 2;
                        IF xOk OR rTimer_s > 400.0 THEN
                            fbCheck(xOk := xOk, sName := 'Full batch: solvent charged');
                            xNext := TRUE;
                        END_IF
                    2:
                        xOk := fbControl.iPhase = 3;
                        IF xOk OR rTimer_s > 400.0 THEN
                            fbCheck(xOk := xOk, sName := 'Full batch: reactant A charged');
                            xNext := TRUE;
                        END_IF
                    3:
                        xOk := ABS(fbSim.stIn.rLT200_L - 500.0) < 5.0;
                        fbCheck(xOk := xOk, sName := 'Full batch: 500 L in the reactor');
                        xNext := TRUE;
                    4:
                        xOk := fbControl.iPhase = 4;
                        IF xOk OR rTimer_s > 2400.0 THEN
                            fbCheck(xOk := xOk, sName := 'Full batch: heated');
                            xNext := TRUE;
                        END_IF
                    5:
                        xOk := ABS(fbSim.rTemp_C - 70.0) <= 1.5;
                        fbCheck(xOk := xOk, sName := 'Full batch: at 70 degC before the first reagent B');
                        xNext := TRUE;
                    6:
                        xOk := fbControl.iStep = 20;
                        IF xOk OR rTimer_s > 3600.0 THEN
                            fbCheck(xOk := xOk, sName := 'Full batch: reagent B dosed');
                            xNext := TRUE;
                        END_IF
                    7:
                        xOk := ABS(fbControl.fbReact.rDosed_L - 100.0) < 1.0;
                        fbCheck(xOk := xOk, sName := 'Full batch: 100 L of reagent B');
                        xNext := TRUE;
                    8:
                        xOk := fbControl.iPhase = 5;
                        IF xOk OR rTimer_s > 3600.0 THEN
                            fbCheck(xOk := xOk, sName := 'Full batch: reaction finished');
                            xNext := TRUE;
                        END_IF
                    9:
                        xOk := fbSim.stIn.rAT200_pct < 1.0;
                        fbCheck(xOk := xOk, sName := 'Full batch: less than 1 percent of A left');
                        xNext := TRUE;
                    10:
                        xOk := rAged_s >= 600.0;
                        fbCheck(xOk := xOk, sName := 'Full batch: at least 600 valid seconds of ageing');
                        xNext := TRUE;
                    11:
                        xOk := fbControl.iPhase = 6;
                        IF xOk OR rTimer_s > 3600.0 THEN
                            fbCheck(xOk := xOk, sName := 'Full batch: cooled');
                            xNext := TRUE;
                        END_IF
                    12:
                        xOk := fbSim.rTemp_C < 37.0;
                        fbCheck(xOk := xOk, sName := 'Full batch: cold before discharge');
                        xNext := TRUE;
                    13:
                        xOk := fbControl.eState = E_PhaseState.COMPLETE;
                        IF xOk OR rTimer_s > 900.0 THEN
                            fbCheck(xOk := xOk, sName := 'Full batch: completes');
                            xNext := TRUE;
                        END_IF
                    14:
                        xOk := fbSim.stIn.rLT200_L < 10.0;
                        fbCheck(xOk := xOk, sName := 'Full batch: reactor empty');
                        xNext := TRUE;
                    15:
                        xOk := fbSim.rTempMax_C < 74.0;
                        fbCheck(xOk := xOk, sName := 'Full batch: never above 74 degC');
                        xNext := TRUE;
                    16:
                        xOk := fbControl.fbEquipment.stStatus.xAllClosed
                            AND NOT fbControl.stOut.xM200_Run AND NOT fbControl.stOut.xP220_Run
                            AND fbControl.stOut.rTV210_pct = 0.0
                            AND fbControl.stOut.rTV211_pct = 0.0;
                        fbCheck(xOk := xOk, sName := 'Full batch: ends with everything off');
                        xNext := TRUE;
                ELSE
                    IF iStep < 1000 THEN
                        iStep := 1000;
                    END_IF
                END_CASE
            2:  // Cooling water lost
                CASE iStep OF
                    0:
                        stCmd.xStart := TRUE;
                        xNext := TRUE;
                    1:
                        xNext := (fbControl.iPhase = 4 AND fbControl.iStep = 10
                            AND fbControl.fbReact.rDosed_L >= 50.0) OR rTimer_s > 6000.0;
                    2:
                        fbSim.xNoCooling := TRUE;
                        xNext := TRUE;
                    3:
                        xOk := fbControl.eState = E_PhaseState.HELD
                            AND fbControl.eFault = E_FaultCode.TEMP_HIGH;
                        IF xOk OR rTimer_s > 1200.0 THEN
                            fbCheck(xOk := xOk, sName := 'Cooling water lost: held on high temperature');
                            xNext := TRUE;
                        END_IF
                    4:
                        xOk := fbSim.stIn.xXV203_Closed;
                        fbCheck(xOk := xOk, sName := 'Cooling water lost: dosing valve closed');
                        xNext := TRUE;
                    5:
                        xOk := fbSim.stIn.xM200_Running AND fbControl.stOut.rTV211_pct = 100.0;
                        fbCheck(xOk := xOk, sName := 'Cooling water lost: agitator on and cooling valve open while held');
                        xNext := TRUE;
                    6:
                        rMark := fbControl.fbReact.rDosed_L;
                        xNext := TRUE;
                    7:
                        stCmd.xReset := TRUE;
                        xNext := TRUE;
                    8:
                        xNext := rTimer_s >= 2.0;
                    9:
                        xOk := fbControl.eState = E_PhaseState.HELD
                            AND fbControl.eFault = E_FaultCode.TEMP_HIGH;
                        fbCheck(xOk := xOk, sName := 'Cooling water lost: a reset does not clear a fault that is still there');
                        xNext := TRUE;
                    10:
                        stCmd.xRestart := TRUE;
                        xNext := TRUE;
                    11:
                        xOk := fbControl.eState = E_PhaseState.HELD;
                        fbCheck(xOk := xOk, sName := 'Cooling water lost: restart refused with an active fault');
                        xNext := TRUE;
                    12:
                        xNext := rTimer_s >= 600.0;
                    13:
                        xOk := fbSim.rTempMax_C < 77.0;
                        fbCheck(xOk := xOk, sName := 'Cooling water lost: the peak stays below 77 degC without any cooling');
                        xNext := TRUE;
                    14:
                        xOk := fbSim.rB_kmol < 0.001;
                        fbCheck(xOk := xOk, sName := 'Cooling water lost: no unreacted B piles up');
                        xNext := TRUE;
                    15:
                        fbSim.xNoCooling := FALSE;
                        xNext := TRUE;
                    16:
                        xNext := (fbSim.rTemp_C < 72.0) OR rTimer_s > 1200.0;
                    17:
                        stCmd.xReset := TRUE;
                        xNext := TRUE;
                    18:
                        xNext := rTimer_s >= 1.0;
                    19:
                        stCmd.xRestart := TRUE;
                        xNext := TRUE;
                    20:
                        xOk := fbControl.eState = E_PhaseState.RUNNING AND fbSim.stIn.xXV203_Open;
                        IF xOk OR rTimer_s > 60.0 THEN
                            fbCheck(xOk := xOk, sName := 'Cooling water lost: dosing resumes');
                            xNext := TRUE;
                        END_IF
                    21:
                        xOk := fbControl.fbReact.rDosed_L > 50.0
                            AND ABS(fbControl.fbReact.rDosed_L - rMark) < 1.0;
                        fbCheck(xOk := xOk, sName := 'Cooling water lost: dosed volume kept');
                        xNext := TRUE;
                    22:
                        xOk := fbControl.iPhase = 5;
                        IF xOk OR rTimer_s > 6000.0 THEN
                            fbCheck(xOk := xOk, sName := 'Cooling water lost: the batch still finishes');
                            xNext := TRUE;
                        END_IF
                    23:
                        xOk := fbSim.stIn.rAT200_pct < 1.0;
                        fbCheck(xOk := xOk, sName := 'Cooling water lost: less than 1 percent of A left');
                        xNext := TRUE;
                ELSE
                    IF iStep < 1000 THEN
                        iStep := 1000;
                    END_IF
                END_CASE
            3:  // Agitator trip
                CASE iStep OF
                    0:
                        stCmd.xStart := TRUE;
                        xNext := TRUE;
                    1:
                        xNext := (fbControl.iPhase = 4 AND fbControl.iStep = 10
                            AND fbControl.fbReact.rDosed_L >= 30.0) OR rTimer_s > 6000.0;
                    2:
                        fbSim.xAgitatorTrip := TRUE;
                        xNext := TRUE;
                    3:
                        xNext := rTimer_s >= 0.5;
                    4:
                        xOk := NOT fbControl.stOut.xXV203;
                        fbCheck(xOk := xOk, sName := 'Agitator trip: dosing closes at once, before the fault is declared');
                        xNext := TRUE;
                    5:
                        xOk := fbControl.eState = E_PhaseState.HELD
                            AND fbControl.eFault = E_FaultCode.AGITATOR_FAULT;
                        IF xOk OR rTimer_s > 60.0 THEN
                            fbCheck(xOk := xOk, sName := 'Agitator trip: held');
                            xNext := TRUE;
                        END_IF
                    6:
                        xOk := fbControl.stOut.rTV210_pct = 0.0;
                        fbCheck(xOk := xOk, sName := 'Agitator trip: no steam without the agitator');
                        xNext := TRUE;
                    7:
                        xNext := rTimer_s >= 300.0;
                    8:
                        xOk := fbSim.rTempMax_C < 75.0;
                        fbCheck(xOk := xOk, sName := 'Agitator trip: temperature stays under control');
                        xNext := TRUE;
                    9:
                        fbSim.xAgitatorTrip := FALSE;
                        xNext := TRUE;
                    10:
                        stCmd.xReset := TRUE;
                        xNext := TRUE;
                    11:
                        xNext := rTimer_s >= 2.0;
                    12:
                        xOk := fbSim.stIn.xM200_Running AND fbControl.eState = E_PhaseState.HELD;
                        fbCheck(xOk := xOk, sName := 'Agitator trip: agitator runs again, batch still held');
                        xNext := TRUE;
                    13:
                        stCmd.xRestart := TRUE;
                        xNext := TRUE;
                    14:
                        xOk := fbSim.stIn.xXV203_Open;
                        IF xOk OR rTimer_s > 60.0 THEN
                            fbCheck(xOk := xOk, sName := 'Agitator trip: dosing resumes');
                            xNext := TRUE;
                        END_IF
                ELSE
                    IF iStep < 1000 THEN
                        iStep := 1000;
                    END_IF
                END_CASE
            4:  // Operator hold
                CASE iStep OF
                    0:
                        stCmd.xStart := TRUE;
                        xNext := TRUE;
                    1:
                        xNext := (fbControl.iPhase = 4 AND fbControl.iStep = 10
                            AND fbControl.fbReact.rDosed_L >= 30.0) OR rTimer_s > 6000.0;
                    2:
                        stCmd.xHold := TRUE;
                        xNext := TRUE;
                    3:
                        xOk := fbControl.eState = E_PhaseState.HELD;
                        IF xOk OR rTimer_s > 30.0 THEN
                            fbCheck(xOk := xOk, sName := 'Operator hold: reaches HELD');
                            xNext := TRUE;
                        END_IF
                    4:
                        rMark := fbControl.fbReact.rDosed_L;
                        xNext := TRUE;
                    5:
                        xNext := rTimer_s >= 1800.0;
                    6:
                        xOk := fbControl.fbReact.rDosed_L = rMark AND fbSim.stIn.xXV203_Closed;
                        fbCheck(xOk := xOk, sName := 'Operator hold: no reagent B while held');
                        xNext := TRUE;
                    7:
                        xOk := fbSim.stIn.xM200_Running AND fbSim.rTemp_C > 66.0
                            AND fbSim.rTemp_C < 74.0;
                        fbCheck(xOk := xOk, sName := 'Operator hold: temperature kept for 30 minutes');
                        xNext := TRUE;
                    8:
                        stCmd.xRestart := TRUE;
                        xNext := TRUE;
                    9:
                        xOk := fbControl.eState = E_PhaseState.RUNNING AND fbSim.stIn.xXV203_Open;
                        IF xOk OR rTimer_s > 60.0 THEN
                            fbCheck(xOk := xOk, sName := 'Operator hold: dosing resumes');
                            xNext := TRUE;
                        END_IF
                    10:
                        xOk := fbControl.iPhase = 4 AND fbControl.iStep = 10;
                        fbCheck(xOk := xOk, sName := 'Operator hold: same step');
                        xNext := TRUE;
                ELSE
                    IF iStep < 1000 THEN
                        iStep := 1000;
                    END_IF
                END_CASE
            5:  // Hold during a charge
                CASE iStep OF
                    0:
                        stCmd.xStart := TRUE;
                        xNext := TRUE;
                    1:
                        xNext := (fbSim.stIn.rLT200_L > 150.0) OR rTimer_s > 6000.0;
                    2:
                        stCmd.xHold := TRUE;
                        xNext := TRUE;
                    3:
                        xOk := fbControl.eState = E_PhaseState.HELD AND fbSim.stIn.xXV201_Closed;
                        IF xOk OR rTimer_s > 30.0 THEN
                            fbCheck(xOk := xOk, sName := 'Hold during a charge: reaches HELD with the feed closed');
                            xNext := TRUE;
                        END_IF
                    4:
                        stCmd.xRestart := TRUE;
                        xNext := TRUE;
                    5:
                        xOk := fbControl.iPhase = 3;
                        IF xOk OR rTimer_s > 900.0 THEN
                            fbCheck(xOk := xOk, sName := 'Hold during a charge: the charges finish');
                            xNext := TRUE;
                        END_IF
                    6:
                        xOk := ABS(fbSim.stIn.rLT200_L - 500.0) < 5.0;
                        fbCheck(xOk := xOk, sName := 'Hold during a charge: the restart adds only what is missing');
                        xNext := TRUE;
                ELSE
                    IF iStep < 1000 THEN
                        iStep := 1000;
                    END_IF
                END_CASE
            6:  // Stop
                CASE iStep OF
                    0:
                        stCmd.xStart := TRUE;
                        xNext := TRUE;
                    1:
                        xNext := (fbControl.iPhase = 4 AND fbControl.iStep = 10
                            AND fbControl.fbReact.rDosed_L >= 30.0) OR rTimer_s > 6000.0;
                    2:
                        stCmd.xStop := TRUE;
                        xNext := TRUE;
                    3:
                        xNext := rTimer_s >= 5.0;
                    4:
                        xOk := fbControl.eState = E_PhaseState.STOPPING
                            AND fbSim.stIn.xXV203_Closed AND fbSim.stIn.xM200_Running
                            AND fbControl.stOut.rTV211_pct = 100.0;
                        fbCheck(xOk := xOk, sName := 'Stop: feeds closed, stirring and cooling');
                        xNext := TRUE;
                    5:
                        xOk := fbControl.eState = E_PhaseState.STOPPED;
                        IF xOk OR rTimer_s > 5400.0 THEN
                            fbCheck(xOk := xOk, sName := 'Stop: reaches STOPPED');
                            xNext := TRUE;
                        END_IF
                    6:
                        xOk := fbSim.rTemp_C <= 40.5 AND NOT fbSim.stIn.xM200_Running;
                        fbCheck(xOk := xOk, sName := 'Stop: cold, then agitator off');
                        xNext := TRUE;
                    7:
                        stCmd.xReset := TRUE;
                        xNext := TRUE;
                    8:
                        xNext := rTimer_s >= 1.0;
                    9:
                        xOk := fbControl.eState = E_PhaseState.IDLE AND fbControl.xNotEmpty;
                        fbCheck(xOk := xOk, sName := 'Stop: IDLE with contents');
                        xNext := TRUE;
                    10:
                        stCmd.xStart := TRUE;
                        xNext := TRUE;
                    11:
                        xNext := rTimer_s >= 2.0;
                    12:
                        xOk := fbControl.iPhase = 0;
                        fbCheck(xOk := xOk, sName := 'Stop: no new batch on top of the old one');
                        xNext := TRUE;
                    13:
                        xCmdEmpty := TRUE;
                        xNext := TRUE;
                    14:
                        xOk := NOT fbControl.xNotEmpty;
                        IF xOk OR rTimer_s > 900.0 THEN
                            fbCheck(xOk := xOk, sName := 'Stop: Empty pumps the reactor out');
                            xNext := TRUE;
                        END_IF
                    15:
                        xNext := rTimer_s >= 5.0;
                    16:
                        xOk := fbSim.stIn.xXV220_Closed AND NOT fbSim.stIn.xP220_Running;
                        fbCheck(xOk := xOk, sName := 'Stop: outlet closed after emptying');
                        xNext := TRUE;
                    17:
                        stCmd.xStart := TRUE;
                        xNext := TRUE;
                    18:
                        xNext := rTimer_s >= 2.0;
                    19:
                        xOk := fbControl.iPhase = 1;
                        fbCheck(xOk := xOk, sName := 'Stop: a new batch can start');
                        xNext := TRUE;
                ELSE
                    IF iStep < 1000 THEN
                        iStep := 1000;
                    END_IF
                END_CASE
            7:  // Abort
                CASE iStep OF
                    0:
                        stCmd.xStart := TRUE;
                        xNext := TRUE;
                    1:
                        xNext := (fbControl.iPhase = 4 AND fbControl.iStep = 10
                            AND fbControl.fbReact.rDosed_L >= 30.0) OR rTimer_s > 6000.0;
                    2:
                        stCmd.xAbort := TRUE;
                        xNext := TRUE;
                    3:
                        xNext := rTimer_s >= 0.3;
                    4:
                        xOk := NOT fbControl.stOut.xXV203 AND fbControl.stOut.rTV210_pct = 0.0
                            AND fbControl.stOut.rTV211_pct = 100.0 AND fbControl.stOut.xM200_Run;
                        fbCheck(xOk := xOk, sName := 'Abort: feeds and steam shut at once, full cooling, stirring');
                        xNext := TRUE;
                    5:
                        xOk := fbControl.eState = E_PhaseState.ABORTED;
                        IF xOk OR rTimer_s > 30.0 THEN
                            fbCheck(xOk := xOk, sName := 'Abort: reaches ABORTED');
                            xNext := TRUE;
                        END_IF
                    6:
                        stCmd.xReset := TRUE;
                        xNext := TRUE;
                    7:
                        xNext := rTimer_s >= 5.0;
                    8:
                        xOk := fbControl.eState = E_PhaseState.IDLE
                            AND fbControl.stOut.rTV211_pct = 100.0 AND fbSim.stIn.xM200_Running;
                        fbCheck(xOk := xOk, sName := 'Abort: still cooled after a reset with hot contents');
                        xNext := TRUE;
                    9:
                        xCmdEmpty := TRUE;
                        xNext := TRUE;
                    10:
                        xNext := rTimer_s >= 10.0;
                    11:
                        xOk := fbSim.stIn.xXV220_Closed AND fbSim.stIn.rLT200_L > 500.0;
                        fbCheck(xOk := xOk, sName := 'Abort: hot contents cannot be pumped out');
                        xNext := TRUE;
                    12:
                        xOk := fbControl.stOut.rTV211_pct = 0.0 AND fbSim.rTemp_C <= 40.1;
                        IF xOk OR rTimer_s > 5400.0 THEN
                            fbCheck(xOk := xOk, sName := 'Abort: cooling ends when cold');
                            xNext := TRUE;
                        END_IF
                ELSE
                    IF iStep < 1000 THEN
                        iStep := 1000;
                    END_IF
                END_CASE
            8:  // Broken probe
                CASE iStep OF
                    0:
                        stCmd.xStart := TRUE;
                        xNext := TRUE;
                    1:
                        xNext := (fbControl.iPhase = 4 AND fbControl.iStep = 10
                            AND fbControl.fbReact.rDosed_L >= 30.0) OR rTimer_s > 6000.0;
                    2:
                        fbSim.xProbeBroken := TRUE;
                        xNext := TRUE;
                    3:
                        xNext := rTimer_s >= 0.3;
                    4:
                        xOk := NOT fbControl.stOut.xXV203 AND fbControl.stOut.rTV210_pct = 0.0
                            AND fbControl.stOut.rTV211_pct = 100.0;
                        fbCheck(xOk := xOk, sName := 'Broken probe: full cooling, not full steam');
                        xNext := TRUE;
                    5:
                        xOk := fbControl.eState = E_PhaseState.HELD
                            AND fbControl.eFault = E_FaultCode.SENSOR_FAULT;
                        IF xOk OR rTimer_s > 60.0 THEN
                            fbCheck(xOk := xOk, sName := 'Broken probe: held');
                            xNext := TRUE;
                        END_IF
                ELSE
                    IF iStep < 1000 THEN
                        iStep := 1000;
                    END_IF
                END_CASE
            9:  // Broken probe before the start
                CASE iStep OF
                    0:
                        fbSim.xProbeBroken := TRUE;
                        xNext := TRUE;
                    1:
                        xNext := rTimer_s >= 1.0;
                    2:
                        stCmd.xStart := TRUE;
                        xNext := TRUE;
                    3:
                        xNext := rTimer_s >= 2.0;
                    4:
                        xOk := fbControl.iPhase = 0 AND fbControl.eFault = E_FaultCode.SENSOR_FAULT;
                        fbCheck(xOk := xOk, sName := 'Broken probe before the start: start refused, fault shown');
                        xNext := TRUE;
                ELSE
                    IF iStep < 1000 THEN
                        iStep := 1000;
                    END_IF
                END_CASE
            10:  // No steam
                CASE iStep OF
                    0:
                        stCmd.xStart := TRUE;
                        xNext := TRUE;
                    1:
                        fbSim.xNoSteam := TRUE;
                        xNext := TRUE;
                    2:
                        xOk := fbControl.eState = E_PhaseState.HELD
                            AND fbControl.eFault = E_FaultCode.HEAT_TIMEOUT;
                        IF xOk OR rTimer_s > 4000.0 THEN
                            fbCheck(xOk := xOk, sName := 'No steam: held after the heating time');
                            xNext := TRUE;
                        END_IF
                    3:
                        fbSim.xNoSteam := FALSE;
                        xNext := TRUE;
                    4:
                        stCmd.xReset := TRUE;
                        xNext := TRUE;
                    5:
                        xNext := rTimer_s >= 1.0;
                    6:
                        stCmd.xRestart := TRUE;
                        xNext := TRUE;
                    7:
                        xOk := fbControl.iPhase = 4;
                        IF xOk OR rTimer_s > 2400.0 THEN
                            fbCheck(xOk := xOk, sName := 'No steam: heats after the repair');
                            xNext := TRUE;
                        END_IF
                ELSE
                    IF iStep < 1000 THEN
                        iStep := 1000;
                    END_IF
                END_CASE
            11:  // No solvent
                CASE iStep OF
                    0:
                        stCmd.xStart := TRUE;
                        xNext := TRUE;
                    1:
                        fbSim.xNoSolvent := TRUE;
                        xNext := TRUE;
                    2:
                        xOk := fbControl.eState = E_PhaseState.HELD
                            AND fbControl.eFault = E_FaultCode.CHARGE_TIMEOUT;
                        IF xOk OR rTimer_s > 500.0 THEN
                            fbCheck(xOk := xOk, sName := 'No solvent: held after the charge time');
                            xNext := TRUE;
                        END_IF
                ELSE
                    IF iStep < 1000 THEN
                        iStep := 1000;
                    END_IF
                END_CASE
            12:  // No reagent B
                CASE iStep OF
                    0:
                        stCmd.xStart := TRUE;
                        xNext := TRUE;
                    1:
                        xNext := (fbControl.iPhase = 4 AND fbControl.iStep = 10
                            AND fbControl.fbReact.rDosed_L >= 0.0) OR rTimer_s > 6000.0;
                    2:
                        fbSim.xNoReagentB := TRUE;
                        xNext := TRUE;
                    3:
                        xOk := fbControl.eState = E_PhaseState.HELD
                            AND fbControl.eFault = E_FaultCode.DOSE_TIMEOUT;
                        IF xOk OR rTimer_s > 3800.0 THEN
                            fbCheck(xOk := xOk, sName := 'No reagent B: held after the dosing time');
                            xNext := TRUE;
                        END_IF
                ELSE
                    IF iStep < 1000 THEN
                        iStep := 1000;
                    END_IF
                END_CASE
            13:  // Dead reagent
                CASE iStep OF
                    0:
                        fbSim.xNoReaction := TRUE;
                        xNext := TRUE;
                    1:
                        stCmd.xStart := TRUE;
                        xNext := TRUE;
                    2:
                        xOk := fbControl.eState = E_PhaseState.HELD
                            AND fbControl.eFault = E_FaultCode.NOT_CONVERTED;
                        IF xOk OR rTimer_s > 12000.0 THEN
                            fbCheck(xOk := xOk, sName := 'Dead reagent: held, the clock alone does not finish it');
                            xNext := TRUE;
                        END_IF
                    3:
                        xOk := fbControl.iPhase = 4;
                        fbCheck(xOk := xOk, sName := 'Dead reagent: still in the reaction phase');
                        xNext := TRUE;
                ELSE
                    IF iStep < 1000 THEN
                        iStep := 1000;
                    END_IF
                END_CASE
            14:  // Cold reactor
                CASE iStep OF
                    0:
                        stCmd.xStart := TRUE;
                        xNext := TRUE;
                    1:
                        xNext := (fbControl.iPhase = 3) OR rTimer_s > 6000.0;
                    2:
                        fbControl.stRecipe.stReact.rTempMin_C := 74.0;
                        xNext := TRUE;
                    3:
                        xNext := (fbControl.iPhase = 4) OR rTimer_s > 2400.0;
                    4:
                        xNext := rTimer_s >= 300.0;
                    5:
                        xOk := fbControl.eState = E_PhaseState.RUNNING
                            AND fbSim.stIn.xXV203_Closed AND fbControl.fbReact.rDosed_L = 0.0;
                        fbCheck(xOk := xOk, sName := 'Cold reactor: dosing waits below the minimum temperature');
                        xNext := TRUE;
                    6:
                        fbControl.stRecipe.stReact.rTempMin_C := 66.0;
                        xNext := TRUE;
                    7:
                        xOk := fbSim.stIn.xXV203_Open;
                        IF xOk OR rTimer_s > 30.0 THEN
                            fbCheck(xOk := xOk, sName := 'Cold reactor: dosing starts when warm enough');
                            xNext := TRUE;
                        END_IF
                ELSE
                    IF iStep < 1000 THEN
                        iStep := 1000;
                    END_IF
                END_CASE
            15:  // Solvent valve jammed
                CASE iStep OF
                    0:
                        stCmd.xStart := TRUE;
                        xNext := TRUE;
                    1:
                        fbSim.xJamXV201 := TRUE;
                        xNext := TRUE;
                    2:
                        xOk := fbControl.eState = E_PhaseState.HELD
                            AND fbControl.eFault = E_FaultCode.VALVE_FAULT;
                        IF xOk OR rTimer_s > 60.0 THEN
                            fbCheck(xOk := xOk, sName := 'Solvent valve jammed: held');
                            xNext := TRUE;
                        END_IF
                ELSE
                    IF iStep < 1000 THEN
                        iStep := 1000;
                    END_IF
                END_CASE
            16:  // Dosing valve stuck open
                CASE iStep OF
                    0:
                        stCmd.xStart := TRUE;
                        xNext := TRUE;
                    1:
                        xNext := (fbControl.iPhase = 4 AND fbControl.iStep = 10
                            AND fbControl.fbReact.rDosed_L >= 30.0) OR rTimer_s > 6000.0;
                    2:
                        fbSim.xJamXV203 := TRUE;
                        xNext := TRUE;
                    3:
                        stCmd.xHold := TRUE;
                        xNext := TRUE;
                    4:
                        xOk := fbControl.eState = E_PhaseState.HELD
                            AND fbControl.eFault = E_FaultCode.VALVE_FAULT;
                        IF xOk OR rTimer_s > 60.0 THEN
                            fbCheck(xOk := xOk, sName := 'Dosing valve stuck open: held with the fault shown');
                            xNext := TRUE;
                        END_IF
                    5:
                        xNext := rTimer_s >= 900.0;
                    6:
                        xOk := fbSim.rTempMax_C < 75.0 AND fbSim.stIn.xM200_Running;
                        fbCheck(xOk := xOk, sName := 'Dosing valve stuck open: the control still removes the heat');
                        xNext := TRUE;
                ELSE
                    IF iStep < 1000 THEN
                        iStep := 1000;
                    END_IF
                END_CASE
            17:  // Pump trip in the discharge
                CASE iStep OF
                    0:
                        stCmd.xStart := TRUE;
                        xNext := TRUE;
                    1:
                        xNext := (fbControl.iPhase = 6 AND fbSim.stIn.rLT200_L < 400.0) OR rTimer_s > 9000.0;
                    2:
                        fbSim.xPumpTrip := TRUE;
                        xNext := TRUE;
                    3:
                        xOk := fbControl.eState = E_PhaseState.HELD
                            AND fbControl.eFault = E_FaultCode.PUMP_FAULT;
                        IF xOk OR rTimer_s > 60.0 THEN
                            fbCheck(xOk := xOk, sName := 'Pump trip in the discharge: held');
                            xNext := TRUE;
                        END_IF
                    4:
                        xOk := fbSim.stIn.xXV220_Closed;
                        fbCheck(xOk := xOk, sName := 'Pump trip in the discharge: outlet closed while held');
                        xNext := TRUE;
                    5:
                        fbSim.xPumpTrip := FALSE;
                        xNext := TRUE;
                    6:
                        stCmd.xReset := TRUE;
                        xNext := TRUE;
                    7:
                        xNext := rTimer_s >= 1.0;
                    8:
                        stCmd.xRestart := TRUE;
                        xNext := TRUE;
                    9:
                        xOk := fbControl.eState = E_PhaseState.COMPLETE;
                        IF xOk OR rTimer_s > 900.0 THEN
                            fbCheck(xOk := xOk, sName := 'Pump trip in the discharge: the discharge finishes');
                            xNext := TRUE;
                        END_IF
                ELSE
                    IF iStep < 1000 THEN
                        iStep := 1000;
                    END_IF
                END_CASE
            18:  // Outlet jammed closed
                CASE iStep OF
                    0:
                        stCmd.xStart := TRUE;
                        xNext := TRUE;
                    1:
                        xNext := (fbControl.iPhase = 6) OR rTimer_s > 9000.0;
                    2:
                        fbSim.xJamXV220 := TRUE;
                        xNext := TRUE;
                    3:
                        xOk := fbControl.eState = E_PhaseState.HELD
                            AND fbControl.eFault = E_FaultCode.VALVE_FAULT;
                        IF xOk OR rTimer_s > 60.0 THEN
                            fbCheck(xOk := xOk, sName := 'Outlet jammed closed: held');
                            xNext := TRUE;
                        END_IF
                    4:
                        xOk := NOT fbSim.stIn.xP220_Running;
                        fbCheck(xOk := xOk, sName := 'Outlet jammed closed: the pump never runs against it');
                        xNext := TRUE;
                ELSE
                    IF iStep < 1000 THEN
                        iStep := 1000;
                    END_IF
                END_CASE
            19:  // Slow cool-down
                CASE iStep OF
                    0:
                        stCmd.xStart := TRUE;
                        xNext := TRUE;
                    1:
                        xNext := (fbControl.iPhase = 5) OR rTimer_s > 9000.0;
                    2:
                        fbSim.xNoCooling := TRUE;
                        xNext := TRUE;
                    3:
                        xOk := fbControl.eState = E_PhaseState.HELD
                            AND fbControl.eFault = E_FaultCode.COOL_TIMEOUT;
                        IF xOk OR rTimer_s > 3000.0 THEN
                            fbCheck(xOk := xOk, sName := 'Slow cool-down: held after the cooling time');
                            xNext := TRUE;
                        END_IF
                ELSE
                    IF iStep < 1000 THEN
                        iStep := 1000;
                    END_IF
                END_CASE
            20:  // Commands
                CASE iStep OF
                    0:
                        stCmd.xStart := TRUE;
                        xNext := TRUE;
                    1:
                        stCmd.xStart := TRUE;
                        xNext := TRUE;
                    2:
                        xNext := (fbControl.iPhase = 1 AND fbSim.stIn.rLT200_L > 20.0) OR rTimer_s > 60.0;
                    3:
                        stCmd.xAbort := TRUE;
                        stCmd.xStop := TRUE;
                        stCmd.xHold := TRUE;
                        xNext := TRUE;
                    4:
                        xNext := rTimer_s >= 0.2;
                    5:
                        xOk := fbControl.eState = E_PhaseState.ABORTING OR fbControl.eState = E_PhaseState.ABORTED;
                        fbCheck(xOk := xOk, sName := 'Commands: abort wins over stop and hold');
                        xNext := TRUE;
                ELSE
                    IF iStep < 1000 THEN
                        iStep := 1000;
                    END_IF
                END_CASE
            21:  // Command between two phases
                CASE iStep OF
                    0:
                        stCmd.xStart := TRUE;
                        xNext := TRUE;
                    1:
                        xNext := (fbControl.fbSolvent.eState = E_PhaseState.COMPLETE) OR rTimer_s > 900.0;
                    2:
                        stCmd.xAbort := TRUE;
                        xNext := TRUE;
                    3:
                        xOk := fbControl.eState = E_PhaseState.ABORTED;
                        IF xOk OR rTimer_s > 30.0 THEN
                            fbCheck(xOk := xOk, sName := 'Command between two phases: an abort between two phases is not lost');
                            xNext := TRUE;
                        END_IF
                ELSE
                    IF iStep < 1000 THEN
                        iStep := 1000;
                    END_IF
                END_CASE
        ELSE
            fbCheck(xOk := NOT xSteamAndCool, sName := 'Always: steam and cooling water never together');
            fbCheck(xOk := NOT xFeedAndOutlet, sName := 'Always: no feed while the outlet is open');
            fbCheck(xOk := NOT xTooHot, sName := 'Always: never above 80 degC');
            xDone := TRUE;
        END_CASE

        // Common end of a scenario: repair everything, back to IDLE, new plant.
        IF iStep = 1000 THEN
            fbSim.xNoCooling := FALSE;
            fbSim.xNoSteam := FALSE;
            fbSim.xNoSolvent := FALSE;
            fbSim.xNoReagentB := FALSE;
            fbSim.xAgitatorTrip := FALSE;
            fbSim.xPumpTrip := FALSE;
            fbSim.xJamXV201 := FALSE;
            fbSim.xJamXV203 := FALSE;
            fbSim.xJamXV220 := FALSE;
            fbSim.xProbeBroken := FALSE;
            stCmd.xAbort := TRUE;
            iStep := 1001;
            rTimer_s := 0.0;
        ELSIF iStep = 1001 THEN
            IF rTimer_s > 20.0 THEN
                stCmd.xReset := TRUE;
                fbSim.xInit := TRUE;
                fbSim.xNoReaction := FALSE;     // only now: the old contents would react at once
                iStep := 1002;
                rTimer_s := 0.0;
            END_IF
        ELSIF iStep = 1002 THEN
            IF rTimer_s > 5.0 THEN
                fbCheck(xOk := fbControl.eState = E_PhaseState.IDLE
                    AND fbControl.eFault = E_FaultCode.NONE AND NOT fbControl.xNotEmpty,
                    sName := 'Reset returns the reactor to IDLE without faults');
                rAged_s := 0.0;
                iScenario := iScenario + 1;
                iStep := 0;
                rTimer_s := 0.0;
            END_IF
        ELSIF xNext THEN
            iStep := iStep + 1;
            rTimer_s := 0.0;
        END_IF
    END_IF
END_FOR
END_PROGRAM
