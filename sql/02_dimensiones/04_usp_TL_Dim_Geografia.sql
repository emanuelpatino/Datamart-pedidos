USE Staging_EIA
GO
-- lo que hacemos: REQUISITO. Crear Dim_Geografia SOLO si no existe (se puede correr varias veces)
IF OBJECT_ID('Datamart_Pedidos_EIA.dbo.Dim_Geografia') IS NULL
CREATE TABLE Datamart_Pedidos_EIA.dbo.Dim_Geografia (
     IdGeografia   int IDENTITY(1,1) NOT NULL   -- subrogada
    ,CodGeografia  int          NOT NULL        -- llave de negocio (CHECKSUM)
    ,CodCiudad     int          NOT NULL
    ,Ciudad_Nombre nvarchar(20) NOT NULL
    ,CodRegion     int          NOT NULL
    ,Region_Nombre nvarchar(20) NOT NULL
    ,CodPais       int          NOT NULL
    ,Pais_Nombre   nvarchar(20) NOT NULL
    ,BAT_Ext       datetime     NOT NULL
    ,BAT_Transf    datetime     NOT NULL
    ,BAT_Load      datetime     NOT NULL
    ,CONSTRAINT PK_Dim_Geografia PRIMARY KEY CLUSTERED (IdGeografia)
);
GO

CREATE OR ALTER PROC dbo.usp_TL_Dim_Geografia
AS
/*
USP          : Carga
Origen       : uvw_Tr_Dim_Geografia
Destino      : Datamart_Pedidos_EIA.dbo.Dim_Geografia
Versión      : Beta
Resp         : Enmanuel Patiño - Juan Jose Puerta
Fecha        : 20261001
Pasos: 1. Dummy  2. Actualizar (no aplica)  3. Insertar nuevos
Observaciones:
-Beta: Código del profe (clase 3).
*/
BEGIN
SET NOCOUNT ON;

--1. Crear o administrar registro Dummy
-- lo que hacemos: fila -99 para los pedidos huérfanos (se crea una sola vez)
IF NOT EXISTS (SELECT IdGeografia FROM [Datamart_Pedidos_EIA].[dbo].[Dim_Geografia]
               WHERE IdGeografia = -99)
BEGIN
    SET IDENTITY_INSERT [Datamart_Pedidos_EIA].[dbo].[Dim_Geografia] ON
    INSERT INTO [Datamart_Pedidos_EIA].[dbo].[Dim_Geografia]
               ([IdGeografia], [CodGeografia], [CodCiudad], [Ciudad_Nombre], [CodRegion], [Region_Nombre],
                [CodPais], [Pais_Nombre], [BAT_Ext], [BAT_Transf], [BAT_Load])
         VALUES (-99, -99, -99, '_Sin Ciudad', -99, '_Sin Region',
                 -99, '_Sin Pais', GETDATE(), GETDATE(), GETDATE())
    SET IDENTITY_INSERT [Datamart_Pedidos_EIA].[dbo].[Dim_Geografia] OFF
END

--2. Actualizar los registros comunes
-- lo que hacemos: NO aplica. La llave se fabrica con los nombres (CHECKSUM):
-- si cambia un nombre, cambia el código y entra como fila nueva.

--3. Insertar los registros NUEVOS (Staging vr Dim_Geografia)
-- lo que hacemos: anti-join por la llave de negocio (CodGeografia)
INSERT INTO [Datamart_Pedidos_EIA].[dbo].[Dim_Geografia]
           ([CodGeografia], [CodCiudad], [Ciudad_Nombre], [CodRegion], [Region_Nombre],
            [CodPais], [Pais_Nombre], [BAT_Ext], [BAT_Transf], [BAT_Load])
SELECT S.[CodGeografia]
      ,S.[CodCiudad]
      ,S.[Ciudad_Nombre]
      ,S.[CodRegion]
      ,S.[Region_Nombre]
      ,S.[CodPais]
      ,S.[Pais_Nombre]
      ,S.[BAT_Ext]
      ,S.[BAT_Transf]
      ,GETDATE() AS BAT_Load
  FROM [Staging_EIA].[dbo].[uvw_Tr_Dim_Geografia] AS S
    LEFT JOIN [Datamart_Pedidos_EIA].[dbo].[Dim_Geografia] D
        ON S.CodGeografia = D.CodGeografia
 WHERE D.CodGeografia IS NULL

END
GO

-- EXEC dbo.usp_TL_Dim_Geografia;
-- SELECT COUNT(*) FROM Datamart_Pedidos_EIA.dbo.Dim_Geografia;   -- 71 = 70 + dummy
