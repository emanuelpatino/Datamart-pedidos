USE Datamart_Pedidos_EIA
GO
/*
Script       : Requisito (se corre UNA sola vez, después de 01_CREATE_TABLE y de la primera carga)
Objeto       : Llaves foráneas de dbo.TH_Pedidos_Smy
Versión      : Beta
Resp         : Enmanuel Patiño - Juan Jose Puerta
Fecha        : 20261001
Observaciones:
-Beta: Final DWH. Integra la TH sumarizada al modelo del Datamart.
*/

-- lo que hacemos: TH_Pedidos_Smy NO es una tabla aislada. Usa las MISMAS dimensiones
-- que TH_Pedidos (dimensiones conformadas). Con estas FK queda amarrada al modelo:
-- 2 tablas de hechos que comparten dimensiones = modelo CONSTELACIÓN.
-- (Es lo mismo que el profe hizo con clics en el Diagrama de base de datos.)

ALTER TABLE dbo.TH_Pedidos_Smy ADD
     CONSTRAINT FK_TH_Pedidos_Smy_Dim_Tiempo
        FOREIGN KEY (IdTiempo)      REFERENCES dbo.Dim_Tiempo (IdTiempo)
    ,CONSTRAINT FK_TH_Pedidos_Smy_Dim_Geografia
        FOREIGN KEY (IdGeografia)   REFERENCES dbo.Dim_Geografia (IdGeografia)
    -- lo que hacemos: Dim_Terceros 3 veces, una FK por rol
    ,CONSTRAINT FK_TH_Pedidos_Smy_Dim_Terceros_Cliente
        FOREIGN KEY (IdCliente)     REFERENCES dbo.Dim_Terceros (IdTercero)
    ,CONSTRAINT FK_TH_Pedidos_Smy_Dim_Terceros_Empleado
        FOREIGN KEY (IdEmpleado)    REFERENCES dbo.Dim_Terceros (IdTercero)
    ,CONSTRAINT FK_TH_Pedidos_Smy_Dim_Terceros_Despachador
        FOREIGN KEY (IdDespachador) REFERENCES dbo.Dim_Terceros (IdTercero)
GO

-- lo que hacemos: OJO con el dummy. Si un pedido cae en -99 (huérfano), la dimensión
-- debe tener su fila -99 o la FK rechaza el INSERT. Revisar:
-- SELECT * FROM dbo.Dim_Tiempo    WHERE IdTiempo    = -99;
-- SELECT * FROM dbo.Dim_Geografia WHERE IdGeografia = -99;
-- SELECT * FROM dbo.Dim_Terceros  WHERE IdTercero   = -99;
