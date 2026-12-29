// Runs every test program and adds up the results. Finished when xDone is TRUE.
PROGRAM PRG_Tests
VAR
    iPassed : INT;
    iFailed : INT;
    sFirstFailed : STRING(80);
    xDone : BOOL;
END_VAR

PRG_TestsUnits();
PRG_TestsReactor();
iPassed := PRG_TestsUnits.fbCheck.iPassed + PRG_TestsReactor.fbCheck.iPassed;
iFailed := PRG_TestsUnits.fbCheck.iFailed + PRG_TestsReactor.fbCheck.iFailed;
sFirstFailed := PRG_TestsUnits.fbCheck.sFirstFailed;
IF PRG_TestsUnits.fbCheck.iFailed = 0 THEN
    sFirstFailed := PRG_TestsReactor.fbCheck.sFirstFailed;
END_IF
xDone := PRG_TestsUnits.xDone AND PRG_TestsReactor.xDone;
END_PROGRAM
