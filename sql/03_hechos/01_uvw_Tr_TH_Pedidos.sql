USE Staging_EIA
GO
CREATE OR ALTER VIEW dbo.uvw_Tr_TH_Pedidos
AS
/*
Vista        : Transformación
Fuentes      : Ex_Pedidos, Ex_Pedidos_Detalles
Grano        : 1 fila por línea de detalle (2.155)
Versión      : Beta
Resp         : Enmanuel Patiño - Juan Jose Puerta
Fecha        : 20261001
Observaciones:
-Beta: Versión del profe (clase 4, 20260926) adaptada al grupo:
 Cod de Terceros sin prefijo + banderas Es_ (como la Dim_Terceros integrada del equipo).
*/
SELECT
    -- lo que hacemos: llaves de negocio (Cod...). En la carga se cambian por Id (subrogadas)
     ISNULL(P.IdPedido,-99)                              AS CodPedido
    -- lo que hacemos: CodTercero SIN prefijo (como la Dim_Terceros integrada del equipo); el JOIN filtra por bandera
    ,CAST(P.IdCliente AS nvarchar(15))                   AS CodCliente
    ,CAST(P.IdEmpleado AS nvarchar(15))                  AS CodEmpleado
    ,CAST(P.IdDespachador AS nvarchar(15))               AS CodDespachador
    ,ISNULL(PD.IdProducto,-99)                           AS CodProducto
    ,P.FPedido                                           AS CodTiempo
    -- lo que hacemos: MISMA expresión de uvw_Tr_Dim_Geografia
    ,CHECKSUM(
        ISNULL(UPPER(TRIM(P.EntregaCiudad)),'_Sin Ciudad'),
        ISNULL(UPPER(TRIM(P.EntregaRegion)),'_Sin Region'),
        ISNULL(UPPER(TRIM(P.EntregaPais)),'_Sin Pais')
     )                                                   AS CodGeografia
    --Medidas Naturales
    ,ISNULL(PD.PrecioUnd,0)                              AS PrecioUnd
    ,ISNULL(PD.Cantidad,0)                               AS Cantidad
    ,ISNULL(PD.Descuento,0)                              AS Prc_Dscto
    --Medidas Calculadas
    ,(ISNULL(PD.PrecioUnd,0) * ISNULL(PD.Cantidad,0))                                AS _vlr_Bruto
    ,(ISNULL(PD.PrecioUnd,0) * ISNULL(PD.Cantidad,0) * ISNULL(PD.Descuento,0))       AS _vlr_Dscto
    ,((ISNULL(PD.PrecioUnd,0) * ISNULL(PD.Cantidad,0)) * (1-ISNULL(PD.Descuento,0))) AS _vlr_Neto
    -- lo que hacemos: si un pedido no tuviera detalle, toma la marca del encabezado (BAT_Ext es NOT NULL)
    ,ISNULL(PD.BAT_Ext, P.BAT_Ext)                       AS BAT_Ext
    ,GETDATE()                                           AS BAT_Transf
FROM   dbo.Ex_Pedidos P
    LEFT OUTER JOIN dbo.Ex_Pedidos_Detalles PD
        ON P.IdPedido = PD.IdPedido
GO
