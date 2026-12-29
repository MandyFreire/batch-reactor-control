# Test report

The tests run the real control code against the simulated reactor. They are written in
Structured Text (`src/tests`), so the same tests run in CODESYS and in Python.

| Environment | Checks | Result |
|---|---|---|
| CODESYS 3.5 SP22 Patch 6 (3.5.22.60), simulation mode, 0 errors and 0 warnings in the build | 137 | 137 passed |
| Python interpreter in `tools/` | 137 | 137 passed |

Not tested: a real PLC, real instruments, and the screen in a web browser.

| Area | What is checked |
|---|---|
| Full batch | six phases in order, 100 L of B, less than 1 % of A left, cold before discharge, everything off at the end |
| Cooling water lost while dosing | held at 75 degC, peak below 77 degC with no cooling at all, same batch finishes after the repair |
| Hold, stop, abort | what stops and what keeps working, dosed volume kept, contents cooled and pumped out |
| Faults | agitator, pump, valves, temperature probe, steam, solvent, reagent, dead reaction |
| Interlocks | I1 to I10, with signals written straight to the equipment block |
| Always, in every scenario | steam and cooling water never together, no feed with the outlet open, never above 80 degC |

`tools/mutation_check.py` puts one bug at a time in a copy of the code. **29 of 29 are caught.**
The first run caught 27: the tests did not notice a restart with an active fault, or a dosed
volume lost during a hold. Two checks were made stricter.
