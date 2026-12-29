// The whole recipe. Setpoints are design assumptions, not validated values.
TYPE ST_ReactorRecipe :
STRUCT
    stSolvent : ST_ChargeParams;
    stReactantA : ST_ChargeParams := (xReactantA := TRUE, rVolume_L := 200.0);
    stHeat : ST_TemperParams;
    stReact : ST_ReactParams;
    stCool : ST_TemperParams := (xCooling := TRUE, rTarget_C := 35.0);
    stDischarge : ST_DischargeParams;
END_STRUCT
END_TYPE
