{attribute 'qualified_only'}
{attribute 'strict'}
// First-out cause of an automatic hold.
TYPE E_FaultCode :
(
    NONE := 0,
    VALVE_FAULT := 1,
    AGITATOR_FAULT := 2,
    PUMP_FAULT := 3,
    SENSOR_FAULT := 4,
    TEMP_HIGH := 5,
    CHARGE_TIMEOUT := 6,
    HEAT_TIMEOUT := 7,
    COOL_TIMEOUT := 8,
    DOSE_TIMEOUT := 9,
    NOT_CONVERTED := 10,
    EMPTY_TIMEOUT := 11
) INT;
END_TYPE
