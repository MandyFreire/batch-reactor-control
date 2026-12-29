// Runs the controller against the simulated reactor.
// Call it from a cyclic task of 100 ms. iSpeedUp runs several complete scans
// per task cycle, so the plant goes faster while each scan still means 0.1 s.
PROGRAM PRG_Main
VAR
    fbControl : FB_ReactorControl;
    fbSim : FB_ReactorSim;
    fbAlarms : FB_ReactorAlarms;
    fbTexts : FB_OperatorTexts;
    iSpeedUp : INT := 10;
    i : INT;
    stCmd : ST_Commands;        // operator commands
    xCmdEmpty : BOOL;
    xCmdAck : BOOL;             // acknowledge alarms
END_VAR

FOR i := 1 TO LIMIT(1, iSpeedUp, 100) DO
    fbSim(stOut := fbControl.stOut);
    fbControl(stCmd := stCmd, xEmpty := xCmdEmpty, stIn := fbSim.stIn);
    fbAlarms(
        eFault := fbControl.eFault,
        rTemp_C := fbSim.stIn.rTT200_C,
        rLevel_L := fbSim.stIn.rLT200_L,
        xAck := xCmdAck);
END_FOR
fbTexts(
    eState := fbControl.eState,
    eFault := fbControl.eFault,
    iPhase := fbControl.iPhase,
    iStep := fbControl.iStep);
END_PROGRAM
