# Batch reactor control

**Primeira vez por aqui?** Comece pelo [COMECE_AQUI.md](COMECE_AQUI.md). Em 5 minutos, só com Python, você roda as 137 verificações no seu computador. *(First time here? This step-by-step guide is in Portuguese.)*

ISA-88 batch control of a jacketed reactor with a reaction that gives off heat, written
in Structured Text and SFC for CODESYS. A simulated process stands in for the plant, so
everything here can be run on a normal computer.

![Operator screen while reagent B is dosed](docs/images/operator-screen-dosing.png)

## What it does

The recipe has six phases: charge the solvent, charge reactant A, heat up, react, cool
down and discharge.

- **Reagent B is dosed slowly.** It reacts as it arrives, so closing one valve stops the heat.
- **Held does not mean everything off.** The feeds stop. The agitator and the temperature
  control keep working, because what is already in the reactor still reacts.
- **The reaction ends on a measurement,** not on a timer: less than 1 % of A left.
- **Temperature control is a cascade in split range.** The reactor controller sets the jacket
  temperature, and the jacket controller drives steam or cooling water, never both.
- **A temperature probe that fails means full cooling,** not full steam.

## How it is built

| Layer | Code |
|---|---|
| Recipe, SFC with one step per phase | `FB_RecipeReactor` |
| Phases | `FB_PhaseCharge` and `FB_PhaseTemper` (used twice each), `FB_PhaseReact`, `FB_PhaseDischarge` |
| Phase states and safe behaviour, shared by all phases | `FB_PhaseShell`, `FB_PhaseCore` |
| Interlocks | `FB_Equipment` |
| Temperature control | `FB_TempControl`, `FB_Pi` |
| Valves and motors | `FB_Valve`, `FB_Motor` |
| Simulated reactor | `FB_ReactorSim` |

- [Specification](docs/specification.md)
- [Test report](docs/test-report.md)

**Limits.** The reaction is generic and the process model is simplified. Setpoints are
design assumptions. Nothing has run on a real PLC, and this is not a safety system: a real
exothermic reactor also needs independent protection.

## Run it

Tests, with Python 3.10 or later and no packages: `python tools/run_tests.py`

In CODESYS, `tools/codesys_import.py` creates the project from `src/`, draws the screen and
builds it. The command line is at the top of the file.
