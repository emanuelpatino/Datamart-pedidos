USE Staging_EIA
GO
CREATE OR ALTER VIEW dbo.uvw_Tr_Dim_Geografia
AS
/*
Vista        : Transformación
Fuentes      : Ex_Pedidos
Versión      : Beta
Resp         : Enmanuel Patiño - Juan Jose Puerta
Fecha        : 20261001
Observaciones:
-Beta: Código del profe (clase 3, 20260923). La geografía es el lugar de ENTREGA del pedido.
*/
SELECT
DISTINCT
    -- lo que hacemos: llave de negocio de la fila = CHECKSUM de ciudad + región + país.
    -- Debe ser IDÉNTICA en uvw_Tr_TH_Pedidos y uvw_Tr_TH_Pedidos_Smy
     CHECKSUM(ISNULL(UPPER(TRIM(P.EntregaCiudad)),'_Sin Ciudad'),
              ISNULL(UPPER(TRIM(P.EntregaRegion)),'_Sin Region'),
              ISNULL(UPPER(TRIM(P.EntregaPais)),'_Sin Pais'))  AS CodGeografia
    ,CHECKSUM(ISNULL(UPPER(TRIM(P.EntregaCiudad)),'_Sin Ciudad')) AS CodCiudad
    ,ISNULL(UPPER(TRIM(P.EntregaCiudad)),'_Sin Ciudad')           AS Ciudad_Nombre
    ,CHECKSUM(ISNULL(UPPER(TRIM(P.EntregaRegion)),'_Sin Region')) AS CodRegion
    ,ISNULL(UPPER(TRIM(P.EntregaRegion)),'_Sin Region')           AS Region_Nombre
    ,CHECKSUM(ISNULL(UPPER(TRIM(P.EntregaPais)),'_Sin Pais'))     AS CodPais
    ,ISNULL(UPPER(TRIM(P.EntregaPais)),'_Sin Pais')               AS Pais_Nombre
    ,P.BAT_Ext
    ,GETDATE() AS BAT_Transf
FROM [Staging_EIA].[dbo].[Ex_Pedidos] P
GO
