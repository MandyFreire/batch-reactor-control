// PI controller. The integral stops while the output is at a limit.
FUNCTION_BLOCK FB_Pi
VAR_INPUT
    xEnable : BOOL;
    rSp : REAL;
    rPv : REAL;
    rBias : REAL;               // output when there is no error
    rGain : REAL := 1.0;
    rTi_s : REAL := 100.0;
    rMin : REAL;
    rMax : REAL := 100.0;
END_VAR
VAR_OUTPUT
    rOut : REAL;
END_VAR
VAR
    rError : REAL;
    rIntegral : REAL;
    rRaw : REAL;
END_VAR

IF NOT xEnable THEN
    rIntegral := 0.0;
    rOut := 0.0;
ELSE
    rError := rSp - rPv;
    rRaw := rBias + rGain * rError + rIntegral;
    IF (rRaw < rMax OR rError < 0.0) AND (rRaw > rMin OR rError > 0.0) THEN
        rIntegral := rIntegral + rGain * rError * GVL_Const.rDt_s / rTi_s;
    END_IF
    rOut := LIMIT(rMin, rBias + rGain * rError + rIntegral, rMax);
END_IF
END_FUNCTION_BLOCK
