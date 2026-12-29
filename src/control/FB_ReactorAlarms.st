// Alarm list of the reactor.
FUNCTION_BLOCK FB_ReactorAlarms
VAR_INPUT
    eFault : E_FaultCode := E_FaultCode.NONE;
    rTemp_C : REAL;
    rLevel_L : REAL;
    xAck : BOOL;                // acknowledges every alarm
END_VAR
VAR_OUTPUT
    xAnyActive : BOOL;
    xHorn : BOOL;               // something has not been acknowledged
END_VAR
VAR
    fbValve : FB_Alarm;
    fbAgitator : FB_Alarm;
    fbPump : FB_Alarm;
    fbSensor : FB_Alarm;
    fbTempHigh : FB_Alarm;
    fbTempHighHigh : FB_Alarm;
    fbLevelHigh : FB_Alarm;
    fbStep : FB_Alarm;
END_VAR

fbValve(xCondition := eFault = E_FaultCode.VALVE_FAULT, xAck := xAck);
fbAgitator(xCondition := eFault = E_FaultCode.AGITATOR_FAULT, xAck := xAck);
fbPump(xCondition := eFault = E_FaultCode.PUMP_FAULT, xAck := xAck);
fbSensor(xCondition := eFault = E_FaultCode.SENSOR_FAULT, xAck := xAck);
fbTempHigh(xCondition := eFault = E_FaultCode.TEMP_HIGH, xAck := xAck);
fbTempHighHigh(xCondition := rTemp_C >= GVL_Const.rTempHighHigh_C, xAck := xAck);
fbLevelHigh(xCondition := rLevel_L >= GVL_Const.rLevelHighHigh_L, xAck := xAck);
fbStep(xCondition := eFault = E_FaultCode.NOT_CONVERTED
    OR eFault = E_FaultCode.CHARGE_TIMEOUT
    OR eFault = E_FaultCode.HEAT_TIMEOUT
    OR eFault = E_FaultCode.COOL_TIMEOUT
    OR eFault = E_FaultCode.DOSE_TIMEOUT
    OR eFault = E_FaultCode.EMPTY_TIMEOUT, xAck := xAck);
xAnyActive := fbValve.xActive
    OR fbAgitator.xActive
    OR fbPump.xActive
    OR fbSensor.xActive
    OR fbTempHigh.xActive
    OR fbTempHighHigh.xActive
    OR fbLevelHigh.xActive
    OR fbStep.xActive;
xHorn := fbValve.xUnacked
    OR fbAgitator.xUnacked
    OR fbPump.xUnacked
    OR fbSensor.xUnacked
    OR fbTempHigh.xUnacked
    OR fbTempHighHigh.xUnacked
    OR fbLevelHigh.xUnacked
    OR fbStep.xUnacked;
END_FUNCTION_BLOCK
