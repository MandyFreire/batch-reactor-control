"""Checks the tests themselves: puts one bug at a time in a copy of the code and
expects a test to fail. Exit code 0 only if every bug is caught.
"""
import os
import shutil
import sys
import tempfile
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
import run_tests  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
EQUIP, SHELL, REACT, UNIT = "FB_Equipment", "FB_PhaseShell", "FB_PhaseReact", "FB_ReactorControl"
CORE = "FB_PhaseCore"

# what the bug does, file in src/control, original text, changed text, scenario to try first
BUGS = [
    ("I1 feeds ignore the high level", EQUIP, "stIn.rLT200_L < GVL_Const.rLevelHighHigh_L\n    AND ", "", 0),
    ("I2 dosing without the agitator", EQUIP, "AND stIn.xM200_Running AND xTempValid", "AND xTempValid", 3),
    ("I3 dosing into a cold reactor", EQUIP, "AND stIn.rTT200_C > GVL_Const.rDoseTempMin_C", "", 0),
    ("I3 dosing into a hot reactor", EQUIP, "AND stIn.rTT200_C < GVL_Const.rDoseTempMax_C", "", 0),
    ("I4 no emergency cooling", EQUIP, " OR stIn.rTT200_C >= GVL_Const.rTempHighHigh_C", "", 0),
    ("I4 broken probe is trusted", EQUIP, "xForceCool := NOT xTempValid OR", "xForceCool :=", 0),
    ("I5 steam without the agitator", EQUIP, " OR NOT stIn.xM200_Running THEN", " THEN", 0),
    ("I5 steam on an uncovered jacket", EQUIP, "stIn.rLT200_L < GVL_Const.rJacketCover_L OR", "", 0),
    ("I7 feed with the outlet open", EQUIP, "AND stIn.xXV220_Closed AND NOT fbXV220.xOut", "", 0),
    ("I7 outlet with a feed open", EQUIP, "AND stIn.xXV203_Closed\n", "\n", 0),
    ("I8 hot product can leave", EQUIP, "AND xTempValid AND stIn.rTT200_C < GVL_Const.rOutletTempMax_C", "", 0),
    ("I9 pump runs dry", EQUIP, "stIn.rLT200_L > GVL_Const.rPumpLowLow_L AND", "", 0),
    ("I10 agitator with bare blades", EQUIP, "stIn.rLT200_L > GVL_Const.rAgitatorCover_L", "TRUE", 0),
    ("abort loses to stop", CORE, "IF fbAbort.Q AND", "IF fbAbort.Q AND NOT fbStop.Q AND", 20),
    ("restart with an active fault", CORE, "IF fbRestart.Q AND NOT xFault", "IF fbRestart.Q", 2),
    ("held switches the agitator off", SHELL, "E_PhaseState.HELD:\n        ;",
     "E_PhaseState.HELD:\n        stRequest.xAgitate := eState <> E_PhaseState.HELD;", 2),
    ("held stops the temperature control", SHELL, "E_PhaseState.HELD:\n        ;",
     "E_PhaseState.HELD:\n        stRequest.xTempControl := eState <> E_PhaseState.HELD;", 2),
    ("high temperature does not hold", SHELL, "eFault := E_FaultCode.TEMP_HIGH;", ";", 2),
    ("stopped while still hot", SHELL, "xDone := (stStatus.xTempValid AND stStatus.rTemp_C <= GVL_Const.rTempSafe_C\n            AND", "xDone := (", 6),
    ("agitator fault not seen", SHELL, "eFault := E_FaultCode.AGITATOR_FAULT;", ";", 3),
    ("dosing does not wait for the temperature", REACT, "stRequest.xReagentB := xInRange;", "stRequest.xReagentB := TRUE;", 14),
    ("reaction ends on the clock", REACT, "rConverted_s >= stParams.rUnreactedHold_s", "TRUE", 13),
    ("dosed volume lost in a hold", REACT, "IF eState = E_PhaseState.IDLE THEN\n", "IF eState = E_PhaseState.HELD THEN\n    rDosed_L := 0.0;\nEND_IF\nIF eState = E_PhaseState.IDLE THEN\n", 2),
    ("batch starts on old contents", UNIT, "AND NOT xNotEmpty AND NOT xEmptying", "", 6),
    ("hot contents not cooled in idle", UNIT, "stRequest.xFullCool := stIn.rLT200_L", "stRequest.xFullCool := FALSE AND stIn.rLT200_L", 7),
    ("abort between two phases is lost", UNIT, "xAbortKept := xAbortKept OR (xBetween AND fbAbort.Q)", "xAbortKept := FALSE", 21),
    ("integral winds up", "FB_Pi", "IF (rRaw < rMax OR rError < 0.0) AND (rRaw > rMin OR rError > 0.0) THEN", "IF TRUE THEN", 0),
    ("steam and cooling swapped", "FB_TempControl", "rSteam_pct := MAX(0.0, fbJacket.rOut)", "rSteam_pct := MAX(0.0, -fbJacket.rOut)", 0),
    ("alarm cannot be acknowledged", "FB_Alarm", "ELSIF fbAck.Q THEN", "ELSIF FALSE THEN", 0),
]


def try_bug(bug):
    name, unit, old, new, first = bug
    with tempfile.TemporaryDirectory() as folder:
        src = Path(folder) / "src"
        shutil.copytree(ROOT / "src", src)
        path = src / "control" / (unit + ".st")
        text = path.read_text(encoding="utf-8")
        if text.count(old) != 1:
            return name, False, "text to change found %d times in %s" % (text.count(old), unit)
        path.write_text(text.replace(old, new), encoding="utf-8")
        run_tests.SRC = src
        for scenario in [first] + [k for k in range(22) if k != first]:
            for check, ok in run_tests.run(scenario):
                if not ok:
                    return name, True, check
    return name, False, "every test passed"


def main():
    caught = 0
    with ProcessPoolExecutor(os.cpu_count()) as pool:
        for name, ok, detail in pool.map(try_bug, BUGS):
            caught += ok
            print("CAUGHT" if ok else "MISSED", name, "->", detail)
    print(f"\n{caught} of {len(BUGS)} bugs caught")
    return 0 if caught == len(BUGS) else 1


if __name__ == "__main__":
    sys.exit(main())
