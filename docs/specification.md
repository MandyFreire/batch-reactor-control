# Batch reactor: control specification

Setpoints are design assumptions for a simulation, not validated values.

## 1. Equipment

| Tag | Description | Simulated size |
|---|---|---|
| R-200 | Jacketed reactor | 1,000 L |
| M-200 | Agitator | on / off |
| XV-201, XV-202 | Solvent, reactant A | 100 L/min |
| XV-203, FT-203 | Reagent B dosing and its flow | 3.5 L/min |
| TV-210, TV-211 | Steam and cooling water to the jacket | 0 to 100 % |
| XV-220, P-220 | Bottom outlet and transfer pump | 100 L/min |
| LT-200, TT-200, TT-210 | Volume, reactor and jacket temperature | |
| AT-200 | Unreacted A, percent | |

The on/off valves and the steam valve fail closed. The cooling valve fails open.

Reaction: A + B gives P, second order, 100 MJ/kmol, activation energy 60 kJ/mol. With 1 kmol
of A in 600 L, all the heat at once would raise the contents by about 48 degC.

## 2. Recipe

| # | Phase | Main parameters | Ends when |
|---|---|---|---|
| 1 | Charge solvent | 300 L | volume reached, valves closed |
| 2 | Charge reactant A | 200 L | volume reached, valves closed |
| 3 | Heat up | 70 degC | within 1.5 degC for 60 s |
| 4 | React | 100 L of B at 70 degC | dosed, 600 s at temperature, A below 1 % for 60 s |
| 5 | Cool down | 35 degC | within 1.5 degC for 60 s |
| 6 | Discharge | | below 10 L, valves closed |

A batch takes about 82 simulated minutes. Dosing waits while the reactor is below 66 degC:
in a cold reactor B would collect without reacting and release its heat later. Above 75 degC
the batch is held.

## 3. Phase states

The unit and the phases use the ISA-88 example states. What each one does here:

| State | Feeds | Agitator | Temperature |
|---|---|---|---|
| RUNNING | as the step asks | on | phase setpoint |
| HOLDING, HELD | closed | **on** | **phase setpoint** |
| STOPPING | closed | on | cools to 40 degC |
| ABORTING | closed at once | on | steam shut at once, full cooling |
| STOPPED, ABORTED | closed | on while above 40 degC | cooled while above 40 degC |

Priority is abort, stop, hold. Commands act on the rising edge. After a stop or an abort the
contents stay in the reactor. A new batch is refused until the Empty command has pumped them out.

## 4. Interlocks

They act on the equipment whatever the phase asks for.

| # | Protects against | Action |
|---|---|---|
| I1 | Overfill | feeds closed at 900 L |
| I2 | Unmixed reagent | XV-203 closed unless M-200 is confirmed running |
| I3 | Reagent collecting cold, or feeding a hot reactor | XV-203 closed outside 60 to 80 degC |
| I4 | Overheating | at 85 degC, or with an invalid probe: steam shut, cooling 100 % |
| I5 | Steam on a bare jacket or unstirred contents | TV-210 shut below 100 L or without M-200 |
| I6 | Steam against cooling water | TV-210 shut while TV-211 is commanded open |
| I7 | Feeding straight to the outlet | feeds and XV-220 never open together |
| I8 | Hot product leaving | XV-220 closed above 45 degC |
| I9 | Pump running dry | P-220 off below 5 L or with XV-220 not open |
| I10 | Agitator with bare blades | M-200 off below 80 L |

Known limits: XV-203 is a single valve. If it sticks open, the control can only remove the
heat. A real plant would use two block valves and a separate safety system.

## 5. Temperature control

TIC-200 (reactor, PI) gives the setpoint of TIC-210 (jacket, PI), limited to 15 to 110 degC.
The output of TIC-210 goes from -100 to 100 %: above zero it opens steam, below zero cooling
water. The integral of each controller stops while its output is at a limit.

## 6. Time

Every scan stands for 0.1 s. To go faster, the program runs several complete scans in one task
cycle, so an accelerated run gives the same result as a slow one.
