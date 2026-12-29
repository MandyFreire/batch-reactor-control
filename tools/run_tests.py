"""Run the tests outside CODESYS. Exit code 0 only if every check passes.

The scenarios do not depend on each other, so each one runs in its own process.
"""
import os
import re
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
from st_interpreter import Library, StError  # noqa: E402

SRC = Path(__file__).parent.parent / "src"


def run(scenario):
    """Runs one scenario and the conditions that must always hold. 0 = unit tests.
    Returns [(name, passed)]."""
    lib = Library(SRC)
    program = lib.new("PRG_TestsReactor" if scenario else "PRG_TestsUnits")
    if scenario:
        program.iScenario = scenario
        program.iScansPerCycle = 1
    check, results = program.fbCheck, []
    call = type(check).__call__

    def record(self):
        results.append((self.sName, self.xOk))
        call(self)
    type(check).__call__ = record
    scans = 0
    while not program.xDone and scans < 400_000:
        program()
        scans += 1
        if scenario and scenario < program.iScenario < 1000:
            program.iScenario = 1000  # past the last one: only the final checks are left
    if not program.xDone:
        results.append(("scenario %d did not finish" % scenario, False))
    return results


def main():
    try:
        Library(SRC)
    except StError as e:
        print("BUILD ERROR", e)
        return 2
    text = (SRC / "tests" / "PRG_TestsReactor.st").read_text(encoding="utf-8")
    count = len(re.findall(r"^            \d+:  // ", text, re.M))
    passed, failed, always = 0, [], {}
    with ProcessPoolExecutor(os.cpu_count()) as pool:
        for results in pool.map(run, range(count + 1)):
            for name, ok in results:
                if name.startswith("Always"):  # seen by every scenario, counted once
                    always[name] = always.get(name, True) and ok
                    continue
                print("PASS" if ok else "FAIL", name)
                passed += ok
                failed += [] if ok else [name]
    for name, ok in always.items():
        print("PASS" if ok else "FAIL", name)
        passed += ok
        failed += [] if ok else [name]
    print(f"\n{passed} passed, {len(failed)} failed")
    if failed:
        print("First failure:", failed[0])
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
