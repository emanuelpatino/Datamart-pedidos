/*
Vista        : Transformación
Fuentes      : Ex_Pedidos, Ex_Pedidos_Detalles
Destino      : Datamart_Pedidos_EIA.dbo.TH_Pedidos_Smy
Versión      : Beta
Resp         : Enmanuel Patiño - Juan Jose Puerta
Fecha        : 20261001
*/
USE Staging_EIA
GO
CREATE OR ALTER VIEW dbo.uvw_Tr_TH_Pedidos_Smy
AS
SELECT
    /* PASO UNO. Creamos las llaves de la tabla de hechos (Cod...).
       En la carga se cambian por las Id de cada dimensión.
       - ISNULL(...,-99): si el pedido viene nulo se va al dummy.
       - CAST a texto así comparamos texto con texto.
       - CodGeografia: limpiamos los nulos (ISNULL, UPPER, TRIM) y con CHECKSUM volvemos
         ciudad + región + país un número. Es la misma fórmula de la Dim_Geografia. es decír paso uno estadarizar las llaves */
     ISNULL(P.IdPedido,-99)                              AS CodPedido
    ,CAST(P.IdCliente AS nvarchar(15))                   AS CodCliente
    ,CAST(P.IdEmpleado AS nvarchar(15))                  AS CodEmpleado
    ,CAST(P.IdDespachador AS nvarchar(15))               AS CodDespachador
    ,P.FPedido                                           AS CodTiempo
    ,CHECKSUM(
        ISNULL(UPPER(TRIM(P.EntregaCiudad)),'_Sin Ciudad'),
        ISNULL(UPPER(TRIM(P.EntregaRegion)),'_Sin Region'),
        ISNULL(UPPER(TRIM(P.EntregaPais)),'_Sin Pais')
     )                                                   AS CodGeografia

    /* PASO DOS. Organizamos los valores para que los datos no se desorganicen.
       - Flete viene del encabezado: es 1 valor por pedido, por eso NO se suma
         (si lo sumamos después del JOIN se multiplica por las líneas: el 10248 tiene 3 -> 32,38 x 3).
       - Bruto, neto y descuento se calculan por línea y se suman por pedido.
       - Los nulos de las medidas los dejamos en 0 y usamos AS money como pide el Excel.
       - PromedioCantidad: el AVG de un entero corta los decimales, por eso lo pasamos a decimal,
         redondeamos y lo dejamos entero (9 y 40 -> 25).
       - BAT_Ext y BAT_Transf: cuándo se extrajo y cuándo se transformó. */
    ,ISNULL(P.Flete,0)                                   AS Flete
    ,CAST(SUM(ISNULL(PD.PrecioUnd,0) * ISNULL(PD.Cantidad,0)) AS money)
                                                         AS VlrBruto
    ,CAST(SUM(ISNULL(PD.PrecioUnd,0) * ISNULL(PD.Cantidad,0) * (1 - ISNULL(PD.Descuento,0))) AS money)
                                                         AS VlrNeto
    ,CAST(SUM(ISNULL(PD.PrecioUnd,0) * ISNULL(PD.Cantidad,0) * ISNULL(PD.Descuento,0)) AS money)
                                                         AS VlrDscto
    ,CAST(AVG(ISNULL(PD.PrecioUnd,0) * ISNULL(PD.Cantidad,0) * (1 - ISNULL(PD.Descuento,0))) AS money)
                                                         AS PromedioVta
    ,CAST(ROUND(AVG(CAST(ISNULL(PD.Cantidad,0) AS decimal(10,2))),0) AS int)
                                                         AS PromedioCantidad
    ,P.BAT_Ext
    ,GETDATE()                                           AS BAT_Transf

-- PASO TRES. Unimos el encabezado con sus líneas. LEFT para no perder pedidos sin detalle
FROM   dbo.Ex_Pedidos P
    LEFT OUTER JOIN dbo.Ex_Pedidos_Detalles PD
        ON P.IdPedido = PD.IdPedido

-- PASO CUATRO. Le aplicamos el GROUP BY a todo lo que no está dentro del SUM o del promedio
GROUP BY
     P.IdPedido
    ,P.IdCliente
    ,P.IdEmpleado
    ,P.IdDespachador
    ,P.FPedido
    ,P.EntregaCiudad
    ,P.EntregaRegion
    ,P.EntregaPais
    ,P.Flete
    ,P.BAT_Ext
GO
