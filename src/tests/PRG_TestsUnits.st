// Interlock and unit tests: signals are written straight to the blocks, no phase and no
// simulator. Each interlock is shown to allow, then to refuse.
PROGRAM PRG_TestsUnits
VAR
    fbEquipment : FB_Equipment;
    fbPi : FB_Pi;
    fbAlarms : FB_ReactorAlarms;
    fbTexts : FB_OperatorTexts;
    fbCheck : FB_Check;
    stReady : ST_ReactorInputs := (rLT200_L := 500.0, rTT200_C := 70.0, rTT210_C := 60.0,
        xM200_Running := TRUE, xXV201_Closed := TRUE, xXV202_Closed := TRUE,
        xXV203_Closed := TRUE, xXV220_Closed := TRUE);
    stIn : ST_ReactorInputs;
    stRequest : ST_ReactorRequest;
    stNoRequest : ST_ReactorRequest;
    iStep : INT;
    i : INT;
    xDone : BOOL;
END_VAR

IF NOT xDone THEN
    stIn := stReady;
    stRequest := stNoRequest;
    stRequest.xAgitate := TRUE;
    CASE iStep OF
        0:
            stRequest.xSolvent := TRUE;
            fbEquipment(stRequest := stRequest, stIn := stIn);
            fbCheck(xOk := fbEquipment.stOut.xXV201,
                sName := 'I1: solvent allowed');
        1:
            stRequest.xSolvent := TRUE;
            stIn.rLT200_L := 900.0;
            fbEquipment(stRequest := stRequest, stIn := stIn);
            fbCheck(xOk := NOT fbEquipment.stOut.xXV201,
                sName := 'I1: solvent refused at 900 L');
        2:
            stRequest.xReactantA := TRUE;
            stIn.rLT200_L := 900.0;
            fbEquipment(stRequest := stRequest, stIn := stIn);
            fbCheck(xOk := NOT fbEquipment.stOut.xXV202,
                sName := 'I1: reactant A refused at 900 L');
        3:
            stRequest.xReagentB := TRUE;
            fbEquipment(stRequest := stRequest, stIn := stIn);
            fbCheck(xOk := fbEquipment.stOut.xXV203,
                sName := 'I2, I3: reagent B allowed');
        4:
            stRequest.xReagentB := TRUE;
            stIn.rLT200_L := 900.0;
            fbEquipment(stRequest := stRequest, stIn := stIn);
            fbCheck(xOk := NOT fbEquipment.stOut.xXV203,
                sName := 'I1: reagent B refused at 900 L');
        5:
            stRequest.xReagentB := TRUE;
            stIn.xM200_Running := FALSE;
            fbEquipment(stRequest := stRequest, stIn := stIn);
            fbCheck(xOk := NOT fbEquipment.stOut.xXV203,
                sName := 'I2: reagent B refused without the agitator');
        6:
            stRequest.xReagentB := TRUE;
            stIn.rTT200_C := 59.0;
            fbEquipment(stRequest := stRequest, stIn := stIn);
            fbCheck(xOk := NOT fbEquipment.stOut.xXV203,
                sName := 'I3: reagent B refused when cold');
        7:
            stRequest.xReagentB := TRUE;
            stIn.rTT200_C := 81.0;
            fbEquipment(stRequest := stRequest, stIn := stIn);
            fbCheck(xOk := NOT fbEquipment.stOut.xXV203,
                sName := 'I3: reagent B refused when hot');
        8:
            stRequest.xTempControl := TRUE;
            stRequest.rTempSp_C := 100.0;
            fbEquipment(stRequest := stRequest, stIn := stIn);
            fbCheck(xOk := fbEquipment.stOut.rTV210_pct > 0.0
                AND fbEquipment.stOut.rTV211_pct = 0.0,
                sName := 'I4: steam allowed below 85 degC');
        9:
            stRequest.xTempControl := TRUE;
            stRequest.rTempSp_C := 100.0;
            stIn.rTT200_C := 85.0;
            fbEquipment(stRequest := stRequest, stIn := stIn);
            fbCheck(xOk := fbEquipment.stOut.rTV210_pct = 0.0
                AND fbEquipment.stOut.rTV211_pct = 100.0,
                sName := 'I4: full cooling at 85 degC, whatever is asked');
        10:
            stRequest.xTempControl := TRUE;
            stRequest.rTempSp_C := 70.0;
            stIn.rTT200_C := -50.0;
            fbEquipment(stRequest := stRequest, stIn := stIn);
            fbCheck(xOk := fbEquipment.stOut.rTV210_pct = 0.0
                AND fbEquipment.stOut.rTV211_pct = 100.0,
                sName := 'I4: full cooling with a broken probe');
        11:
            stRequest.xTempControl := TRUE;
            stRequest.rTempSp_C := 100.0;
            stIn.xM200_Running := FALSE;
            fbEquipment(stRequest := stRequest, stIn := stIn);
            fbCheck(xOk := fbEquipment.stOut.rTV210_pct = 0.0,
                sName := 'I5: no steam without the agitator');
        12:
            stRequest.xTempControl := TRUE;
            stRequest.rTempSp_C := 100.0;
            stIn.rLT200_L := 90.0;
            fbEquipment(stRequest := stRequest, stIn := stIn);
            fbCheck(xOk := fbEquipment.stOut.rTV210_pct = 0.0,
                sName := 'I5: no steam on an uncovered jacket');
        13:
            stRequest.xTempControl := TRUE;
            stRequest.rTempSp_C := 100.0;
            stRequest.xFullCool := TRUE;
            fbEquipment(stRequest := stRequest, stIn := stIn);
            fbCheck(xOk := fbEquipment.stOut.rTV210_pct = 0.0
                AND fbEquipment.stOut.rTV211_pct = 100.0,
                sName := 'I6: cooling wins over steam');
        14:
            stRequest.xOutlet := TRUE;
            stIn.rTT200_C := 35.0;
            fbEquipment(stRequest := stRequest, stIn := stIn);
            fbCheck(xOk := fbEquipment.stOut.xXV220,
                sName := 'I7, I8: outlet allowed when cold');
        15:
            stRequest.xOutlet := TRUE;
            stRequest.xSolvent := TRUE;
            stIn.rTT200_C := 35.0;
            fbEquipment(stRequest := stRequest, stIn := stIn);
            fbCheck(xOk := fbEquipment.stOut.xXV220 AND NOT fbEquipment.stOut.xXV201,
                sName := 'I7: no feed after the outlet has opened');
        16:
            fbEquipment(stRequest := stRequest, stIn := stIn);
            fbCheck(xOk := NOT fbEquipment.stOut.xXV220,
                sName := 'I7: all closed again');
        17:
            stRequest.xOutlet := TRUE;
            stRequest.xSolvent := TRUE;
            stIn.rTT200_C := 35.0;
            fbEquipment(stRequest := stRequest, stIn := stIn);
            fbCheck(xOk := fbEquipment.stOut.xXV201 AND NOT fbEquipment.stOut.xXV220,
                sName := 'I7: outlet refused with a feed in the same scan');
        18:
            fbEquipment(stRequest := stRequest, stIn := stIn);
            fbCheck(xOk := NOT fbEquipment.stOut.xXV201,
                sName := 'I7: feed closed again');
        19:
            stRequest.xOutlet := TRUE;
            stIn.rTT200_C := 35.0;
            stIn.xXV203_Closed := FALSE;
            fbEquipment(stRequest := stRequest, stIn := stIn);
            fbCheck(xOk := NOT fbEquipment.stOut.xXV220,
                sName := 'I7: outlet refused with a feed not closed');
        20:
            stRequest.xReactantA := TRUE;
            stIn.xXV220_Closed := FALSE;
            fbEquipment(stRequest := stRequest, stIn := stIn);
            fbCheck(xOk := NOT fbEquipment.stOut.xXV202,
                sName := 'I7: feed refused with the outlet not closed');
        21:
            stRequest.xOutlet := TRUE;
            stIn.rTT200_C := 46.0;
            fbEquipment(stRequest := stRequest, stIn := stIn);
            fbCheck(xOk := NOT fbEquipment.stOut.xXV220,
                sName := 'I8: outlet refused when hot');
        22:
            stRequest.xPump := TRUE;
            stIn.xXV220_Open := TRUE;
            stIn.xXV220_Closed := FALSE;
            fbEquipment(stRequest := stRequest, stIn := stIn);
            fbCheck(xOk := fbEquipment.stOut.xP220_Run,
                sName := 'I9: pump allowed');
        23:
            stRequest.xPump := TRUE;
            fbEquipment(stRequest := stRequest, stIn := stIn);
            fbCheck(xOk := NOT fbEquipment.stOut.xP220_Run,
                sName := 'I9: pump refused with the outlet closed');
        24:
            stRequest.xPump := TRUE;
            stIn.xXV220_Open := TRUE;
            stIn.xXV220_Closed := FALSE;
            stIn.rLT200_L := 4.0;
            fbEquipment(stRequest := stRequest, stIn := stIn);
            fbCheck(xOk := NOT fbEquipment.stOut.xP220_Run,
                sName := 'I9: pump refused when the reactor is empty');
        25:
            stIn.rLT200_L := 81.0;
            fbEquipment(stRequest := stRequest, stIn := stIn);
            fbCheck(xOk := fbEquipment.stOut.xM200_Run,
                sName := 'I10: agitator allowed');
        26:
            stIn.rLT200_L := 80.0;
            fbEquipment(stRequest := stRequest, stIn := stIn);
            fbCheck(xOk := NOT fbEquipment.stOut.xM200_Run,
                sName := 'I10: agitator refused with bare blades');
        27:
            FOR i := 1 TO 1000 DO
                fbPi(xEnable := TRUE, rSp := 50.0, rPv := 0.0, rGain := 10.0, rTi_s := 10.0);
            END_FOR
            fbCheck(xOk := fbPi.rOut = 100.0,
                sName := 'PI: stays inside its limits');
        28:
            fbPi(xEnable := TRUE, rSp := 50.0, rPv := 51.0, rGain := 10.0, rTi_s := 10.0);
            fbCheck(xOk := fbPi.rOut < 1.0,
                sName := 'PI: no windup, leaves the limit at once');
        29:
            FOR i := 1 TO 1000 DO
                fbPi(xEnable := FALSE, rSp := 50.0, rPv := 0.0);
            END_FOR
            fbCheck(xOk := fbPi.rOut = 0.0,
                sName := 'PI: output is zero when disabled');
        30:
            fbAlarms(eFault := E_FaultCode.TEMP_HIGH, rTemp_C := 76.0, xAck := FALSE);
            fbCheck(xOk := fbAlarms.xHorn AND fbAlarms.fbTempHigh.xActive
                AND NOT fbAlarms.fbTempHighHigh.xActive,
                sName := 'Alarms: high temperature sounds');
        31:
            fbAlarms(eFault := E_FaultCode.TEMP_HIGH, rTemp_C := 76.0, xAck := TRUE);
            fbCheck(xOk := NOT fbAlarms.xHorn AND fbAlarms.xAnyActive,
                sName := 'Alarms: acknowledged but still active');
        32:
            fbAlarms(eFault := E_FaultCode.TEMP_HIGH, rTemp_C := 85.0, xAck := FALSE);
            fbCheck(xOk := fbAlarms.xHorn AND fbAlarms.fbTempHighHigh.xActive,
                sName := 'Alarms: high high is a new alarm');
        33:
            fbAlarms(eFault := E_FaultCode.NONE, rTemp_C := 70.0, xAck := FALSE);
            fbCheck(xOk := fbAlarms.xHorn AND NOT fbAlarms.xAnyActive,
                sName := 'Alarms: cleared but not acknowledged stays');
        34:
            fbAlarms(eFault := E_FaultCode.NONE, rTemp_C := 70.0, xAck := TRUE);
            fbCheck(xOk := NOT fbAlarms.xHorn,
                sName := 'Alarms: gone after the acknowledge');
        35:
            fbTexts(eState := E_PhaseState.HELD, eFault := E_FaultCode.TEMP_HIGH,
                iPhase := 4, iStep := 10);
            fbCheck(xOk := fbTexts.sState = 'HELD' AND fbTexts.sPhase = 'React'
                AND fbTexts.sStep = 'Dose reagent B'
                AND fbTexts.sFault = 'Reactor temperature high',
                sName := 'Texts: held while dosing');
        36:
            fbTexts(eState := E_PhaseState.IDLE, eFault := E_FaultCode.NONE,
                iPhase := 9, iStep := 99);
            fbCheck(xOk := fbTexts.sPhase = '?' AND fbTexts.sStep = '?',
                sName := 'Texts: an unknown value shows a question mark');
    ELSE
        xDone := TRUE;
    END_CASE
    iStep := iStep + 1;
END_IF
END_PROGRAM
