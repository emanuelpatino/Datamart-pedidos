USE Datamart_Pedidos_EIA
GO
/*
Script       : Requisito (se corre UNA sola vez)
Objeto       : dbo.TH_Pedidos_Smy  (TH = Tabla de Hechos, Smy = Sumarizada)
Grano        : 1 fila por PEDIDO (no por línea de detalle) -> por eso NO hay IdProducto
Versión      : Beta
Resp         : Enmanuel Patiño - Juan Jose Puerta
Fecha        : 20261001
Observaciones:
-Beta: Final DWH. Diseño según el Excel (FACT_PEDIDOS_RESUMEN).
*/

-- lo que hacemos: crear la tabla de hechos sumarizada en el Datamart.
-- Las Id... son las subrogadas de cada dimensión; CodPedido es la llave de negocio
-- del pedido (no hay Dim_Pedidos, igual que en TH_Pedidos).
CREATE TABLE dbo.TH_Pedidos_Smy (
     CodPedido        int      NOT NULL   -- Pedidos.IdPedido
    ,IdTiempo         int      NOT NULL   -- Pedidos.FPedido      -> Dim_Tiempo
    ,IdCliente        int      NOT NULL   -- Pedidos.IdCliente    -> Dim_Terceros (rol cliente)
    ,IdEmpleado       int      NOT NULL   -- Pedidos.IdEmpleado   -> Dim_Terceros (rol empleado)
    ,IdDespachador    int      NOT NULL   -- Pedidos.IdDespachador-> Dim_Terceros (rol despachador)
    ,IdGeografia      int      NOT NULL   -- CHECKSUM(ciudad, región, país) -> Dim_Geografia
    -- lo que hacemos: medidas (todas NOT NULL; un nulo en una medida se vuelve 0)
    ,Flete            money    NOT NULL   -- campo NUEVO: viene del encabezado (Pedidos)
    ,VlrBruto         money    NOT NULL   -- SUM(PrecioUnd * Cantidad)
    ,VlrNeto          money    NOT NULL   -- SUM(PrecioUnd * Cantidad * (1 - Descuento))
    ,VlrDscto         money    NOT NULL   -- SUM(PrecioUnd * Cantidad * Descuento)
    ,PromedioVta      money    NOT NULL   -- AVG(VlrNeto de cada línea) del pedido
    ,PromedioCantidad int      NOT NULL   -- AVG(Cantidad) del pedido (Integer según el Excel)
    -- lo que hacemos: marcas de trazabilidad (Fecha_Carga del Excel = BAT_Load)
    ,BAT_Ext          datetime NOT NULL
    ,BAT_Transf       datetime NOT NULL
    ,BAT_Load         datetime NOT NULL
    -- lo que hacemos: como el grano es 1 fila por pedido, CodPedido solo ya no se puede repetir
    ,CONSTRAINT PK_TH_Pedidos_Smy PRIMARY KEY CLUSTERED (CodPedido)
)
GO
