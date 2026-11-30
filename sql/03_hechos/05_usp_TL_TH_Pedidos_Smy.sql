/*
USP          : Carga
Origen       : Staging_EIA.dbo.uvw_Tr_TH_Pedidos_Smy
Destino      : Datamart_Pedidos_EIA.dbo.TH_Pedidos_Smy
Versión      : Beta
Resp         : Enmanuel Patiño - Juan Jose Puerta
Fecha        : 20261001
Pasos:
 1. Crear la tabla destino (arriba, solo la primera vez)
 2. Validar huérfanos
 3. Actualizar Dim_Tiempo
 4. Insertar los pedidos nuevos (Staging vs TH)
 5. Control de deltas
Observaciones:
-Final DWH. Es el mismo molde de usp_TL_TH_Pedidos pero sin Dim_Productos (1 fila por pedido).
-En 02_Transf_y_Carga corre después de TL_TH_Pedidos
*/
USE Staging_EIA
GO
/* PASO UNO. Ya que tenemos la vista lista, creamos la tabla que la va a recibir en el datamart.
   El IF hace que solo se cree la primera vez: si la tabla ya existe, se salta este paso.
   Cómo leerla: son las mismas columnas que entrega la vista, pero con las Id de las dimensiones.
    - 6 llaves (int): el pedido y las Id de tiempo, cliente, empleado, despachador y geografía.
    - 6 medidas: flete, bruto, neto, descuento y los 2 promedios (money; PromedioCantidad es int).
    - 3 marcas BAT: cuándo se extrajo, se transformó y se cargó.
    - La llave primaria es CodPedido, porque queda 1 fila por pedido. */
IF OBJECT_ID('Datamart_Pedidos_EIA.dbo.TH_Pedidos_Smy') IS NULL
    CREATE TABLE Datamart_Pedidos_EIA.dbo.TH_Pedidos_Smy (
         CodPedido        int      NOT NULL
        ,IdTiempo         int      NOT NULL
        ,IdCliente        int      NOT NULL
        ,IdEmpleado       int      NOT NULL
        ,IdDespachador    int      NOT NULL
        ,IdGeografia      int      NOT NULL
        ,Flete            money    NOT NULL
        ,VlrBruto         money    NOT NULL
        ,VlrNeto          money    NOT NULL
        ,VlrDscto         money    NOT NULL
        ,PromedioVta      money    NOT NULL
        ,PromedioCantidad int      NOT NULL
        ,BAT_Ext          datetime NOT NULL
        ,BAT_Transf       datetime NOT NULL
        ,BAT_Load         datetime NOT NULL
        ,CONSTRAINT PK_TH_Pedidos_Smy PRIMARY KEY CLUSTERED (CodPedido)
    );
GO

CREATE OR ALTER PROC dbo.usp_TL_TH_Pedidos_Smy
AS
BEGIN
SET NOCOUNT ON;

DECLARE
@datFechaIni as Datetime,
@datFechaFin as Datetime

/* PASO DOS. Validamos huérfanos: cada dimensión tiene su fila -99.
   Si un pedido no encuentra su pareja, en el paso cuatro el ISNULL(Id,-99) lo manda
   al dummy y así ningún pedido se pierde. */

/* PASO TRES. Actualizamos Dim_Tiempo con las fechas de la vista (la mínima y la máxima).
   El USP del profe crea las fechas que falten. */
SELECT
@datFechaIni = MIN(CodTiempo),
@datFechaFin = MAX(CodTiempo)
FROM [Staging_EIA].[dbo].[uvw_Tr_TH_Pedidos_Smy]

EXEC [dbo].[usp_TL_Dim_Tiempo] @datFechaIni, @datFechaFin

/* PASO CUATRO. Insertamos los pedidos nuevos: cambiamos cada Cod por la Id de su dimensión. */
INSERT INTO [Datamart_Pedidos_EIA].[dbo].[TH_Pedidos_Smy]
           ([CodPedido], [IdTiempo], [IdCliente], [IdEmpleado], [IdDespachador], [IdGeografia]
           ,[Flete], [VlrBruto], [VlrNeto], [VlrDscto], [PromedioVta], [PromedioCantidad]
           ,[BAT_Ext], [BAT_Transf], [BAT_Load])
SELECT   S.[CodPedido]
        ,ISNULL(T.IdTiempo,-99)          as IdTiempo        --S.[CodTiempo]
        ,ISNULL(Cli.IdTercero,-99)       as IdCliente       --S.[CodCliente]
        ,ISNULL(Emp.IdTercero,-99)       as IdEmpleado      --S.[CodEmpleado]
        ,ISNULL(Desp.IdTercero,-99)      as IdDespachador   --S.[CodDespachador]
        ,ISNULL(G.IdGeografia,-99)       as IdGeografia     --S.[CodGeografia]
        ,S.[Flete]
        ,S.[VlrBruto]
        ,S.[VlrNeto]
        ,S.[VlrDscto]
        ,S.[PromedioVta]
        ,S.[PromedioCantidad]
        ,S.[BAT_Ext]
        ,S.[BAT_Transf]
        ,GETDATE() BAT_Load
  FROM [Staging_EIA].[dbo].[uvw_Tr_TH_Pedidos_Smy] S
  LEFT JOIN [Datamart_Pedidos_EIA].[dbo].[Dim_Tiempo] T
    ON S.CodTiempo = T.Fecha
  LEFT JOIN [Datamart_Pedidos_EIA].[dbo].[Dim_Geografia] G
    ON S.CodGeografia = G.CodGeografia

  /* Terceros entra 3 veces (cliente, empleado, despachador). El 1 existe como empleado y como
     despachador, por eso cada JOIN filtra por su bandera. COLLATE para que el texto de Norte
     y el de Staging se comparen igual y el JOIN no falle. */
  LEFT JOIN [Datamart_Pedidos_EIA].[dbo].[Dim_Terceros] Cli
    ON S.CodCliente = Cli.CodTercero COLLATE DATABASE_DEFAULT
       AND Cli.Es_Cliente = 1
  LEFT JOIN [Datamart_Pedidos_EIA].[dbo].[Dim_Terceros] Emp
    ON S.CodEmpleado = Emp.CodTercero COLLATE DATABASE_DEFAULT
       AND Emp.Es_Empleado = 1
  LEFT JOIN [Datamart_Pedidos_EIA].[dbo].[Dim_Terceros] Desp
    ON S.CodDespachador = Desp.CodTercero COLLATE DATABASE_DEFAULT
       AND Desp.Es_Despachador = 1

  /* Anti-join: solo entran los pedidos que todavía no están en la tabla. Si se corre 2 veces
     sigue en 830. En el datamart nunca TRUNCATE porque es el resultado final; por eso solo
     insertamos lo nuevo. */
  LEFT JOIN [Datamart_Pedidos_EIA].[dbo].[TH_Pedidos_Smy] TH
    ON S.CodPedido = TH.CodPedido
 WHERE TH.CodPedido IS NULL

/* PASO CINCO. Deltas: el delta se controla en la extracción (ADM_Deltas guarda el último
   IdPedido y las Ex_ traen solo los nuevos). Nuestra tabla lee esas mismas Ex_ y no mueve
   el delta; el seguro para no duplicar es el anti-join del paso cuatro. */

END
GO

-- Ejecutamos (es lo mismo que hace el paquete TL_TH_Pedidos_Smy en VS) y validamos
EXEC dbo.usp_TL_TH_Pedidos_Smy;

-- Debe dar 830 filas y el Flete igual al de Norte
SELECT COUNT(*) AS Filas, SUM(Flete) AS Flete_Smy, SUM(VlrBruto) AS Bruto, SUM(VlrNeto) AS Neto
  FROM Datamart_Pedidos_EIA.dbo.TH_Pedidos_Smy;
SELECT SUM(Flete) AS Flete_Norte FROM Norte.dbo.Pedidos;

-- Huérfanos: debe dar 0
SELECT COUNT(*) AS Huerfanos FROM Datamart_Pedidos_EIA.dbo.TH_Pedidos_Smy
 WHERE -99 IN (IdTiempo, IdCliente, IdEmpleado, IdDespachador, IdGeografia);
