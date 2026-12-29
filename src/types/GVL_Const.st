{attribute 'qualified_only'}
VAR_GLOBAL CONSTANT
    rDt_s : REAL := 0.1;                    // duration of one control scan [s]
    rLevelHighHigh_L : REAL := 900.0;       // overfill protection
    rLevelEmpty_L : REAL := 10.0;           // the reactor counts as empty below this
    rPumpLowLow_L : REAL := 5.0;            // transfer pump dry-run protection
    rAgitatorCover_L : REAL := 80.0;        // blades covered above this
    rJacketCover_L : REAL := 100.0;         // steam needs this much liquid
    rTempHighHigh_C : REAL := 85.0;         // forces full cooling
    rDoseTempMin_C : REAL := 60.0;          // reagent B window: below, B piles up unreacted
    rDoseTempMax_C : REAL := 80.0;
    rTempSafe_C : REAL := 40.0;             // contents can be left alone below this
    rOutletTempMax_C : REAL := 45.0;        // product may leave below this
    rTempValidMin_C : REAL := -10.0;        // outside these the probe is broken
    rTempValidMax_C : REAL := 150.0;
    rValveTravelTimeout_s : REAL := 5.0;
    rMotorFeedbackTimeout_s : REAL := 3.0;
END_VAR
