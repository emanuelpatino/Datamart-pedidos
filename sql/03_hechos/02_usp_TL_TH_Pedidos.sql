USE Staging_EIA
GO
-- lo que hacemos: REQUISITO. Crear TH_Pedidos SOLO si no existe (diseño del profe, clase 4)
IF OBJECT_ID('Datamart_Pedidos_EIA.dbo.TH_Pedidos') IS NULL
CREATE TABLE Datamart_Pedidos_EIA.dbo.TH_Pedidos (
     CodPedido     int      NOT NULL
    ,IdCliente     int      NOT NULL
    ,IdEmpleado    int      NOT NULL
    ,IdDespachador int      NOT NULL
    ,IdProducto    int      NOT NULL
    ,IdTiempo      int      NOT NULL
    ,IdGeografia   int      NOT NULL
    ,PrecioUnd     money    NOT NULL
    ,Cantidad      smallint NOT NULL
    ,Prc_Dscto     real     NOT NULL
    ,_vlr_Bruto    money    NOT NULL
    ,_vlr_Dscto    real     NOT NULL
    ,_vlr_Neto     real     NOT NULL
    ,BAT_Ext       datetime NOT NULL
    ,BAT_Transf    datetime NOT NULL
    ,BAT_Load      datetime NOT NULL
    -- lo que hacemos: PK compuesta por las 7 llaves: no puede existir un registro repetido
    ,CONSTRAINT PK_TH_Pedidos PRIMARY KEY CLUSTERED
        (CodPedido, IdCliente, IdEmpleado, IdDespachador, IdProducto, IdTiempo, IdGeografia)
);
GO

CREATE OR ALTER PROC dbo.usp_TL_TH_Pedidos
AS
/*
USP          : Carga
Origen       : Staging_EIA.dbo.uvw_Tr_TH_Pedidos
Destino      : Datamart_Pedidos_EIA.dbo.TH_Pedidos
Versión      : Beta
Resp         : Enmanuel Patiño - Juan Jose Puerta
Fecha        : 20261001
Pasos:
1. Validar Huérfanos
2. Actualizar Dim_Tiempo
3. Insertar los registros nuevos (Staging vr TH)
4. Control Deltas
5. (Vista) Transformación -> uvw_Tr_TH_Pedidos
Observaciones:
-Beta: Versión del profe (clase 4) adaptada a la Dim_Terceros del VS (Es_Cliente...).
*/
BEGIN
SET NOCOUNT ON;

DECLARE
@datFechaIni as Datetime,
@datFechaFin as Datetime,
@uspTiempo   as nvarchar(200)

--1. Validar Huérfanos
-- lo que hacemos: cada dimensión tiene su dummy -99; si un Cod no encuentra pareja
-- el LEFT JOIN da NULL y lo mandamos a -99 con ISNULL (ninguna fila se pierde).

--2. Actualizar Dim_Tiempo
-- lo que hacemos: el rango sale de la vista (MIN y MAX de la fecha del pedido)
SELECT
@datFechaIni = MIN(CodTiempo),
@datFechaFin = MAX(CodTiempo)
FROM [Staging_EIA].[dbo].[uvw_Tr_TH_Pedidos]
-- lo que hacemos: buscar el USP de tiempo por sus 2 nombres posibles (script vs clase)
SET @uspTiempo =
    CASE WHEN OBJECT_ID('Staging_EIA.dbo.usp_TL_DimTiempo')  IS NOT NULL THEN N'Staging_EIA.dbo.usp_TL_DimTiempo'
         WHEN OBJECT_ID('Staging_EIA.dbo.usp_TL_Dim_Tiempo') IS NOT NULL THEN N'Staging_EIA.dbo.usp_TL_Dim_Tiempo'
    END
IF @uspTiempo IS NULL
BEGIN
    -- lo que hacemos: si no existe, parar con un mensaje claro (mejor que cargar fechas en -99)
    RAISERROR('No existe el USP de tiempo en Staging_EIA (usp_TL_DimTiempo). Correr P3_usp_TL_DimTiempo.sql', 16, 1)
    RETURN
END
EXEC @uspTiempo @datFechaIni, @datFechaFin

--3. Insertar los registros nuevos (Staging vr TH)
INSERT INTO [Datamart_Pedidos_EIA].[dbo].[TH_Pedidos]
           ([CodPedido], [IdCliente], [IdEmpleado], [IdDespachador], [IdProducto], [IdTiempo], [IdGeografia]
           ,[PrecioUnd], [Cantidad], [Prc_Dscto], [_vlr_Bruto], [_vlr_Dscto], [_vlr_Neto]
           ,[BAT_Ext], [BAT_Transf], [BAT_Load])
SELECT   S.[CodPedido]
        ,ISNULL(Cli.IdTercero,-99)  as IdCliente       --S.[CodCliente]
        ,ISNULL(Emp.IdTercero,-99)  as IdEmpleado      --S.[CodEmpleado]
        ,ISNULL(Desp.IdTercero,-99) as IdDespachador   --S.[CodDespachador]
        ,ISNULL(P.IdProducto,-99)   as IdProducto      --S.[CodProducto]
        ,ISNULL(T.IdTiempo,-99)     as IdTiempo        --S.[CodTiempo]
        ,ISNULL(G.IdGeografia,-99)  as IdGeografia     --S.[CodGeografia]
        ,S.[PrecioUnd]
        ,S.[Cantidad]
        ,S.[Prc_Dscto]
        ,S.[_vlr_Bruto]
        ,S.[_vlr_Dscto]
        ,S.[_vlr_Neto]
        ,S.[BAT_Ext]
        ,S.[BAT_Transf]
        ,GETDATE() BAT_Load
  FROM [Staging_EIA].[dbo].[uvw_Tr_TH_Pedidos] S
  --Recuperamos nuevas claves (Sustitutas)
  --Dim_Producto
  LEFT JOIN [Datamart_Pedidos_EIA].[dbo].[Dim_Productos] P
    ON S.CodProducto = P.CodProducto
  --Dim_Geografia
  LEFT JOIN [Datamart_Pedidos_EIA].[dbo].[Dim_Geografia] G
    ON S.CodGeografia = G.CodGeografia
  --Dim_Tiempo (por la Fecha: AK_Tiempo_Fecha)
  LEFT JOIN [Datamart_Pedidos_EIA].[dbo].[Dim_Tiempo] T
    ON S.CodTiempo = T.Fecha
  -- lo que hacemos: Dim_Terceros 3 veces (dimensión de rol). COLLATE evita el choque de collations
  --Clientes
  LEFT JOIN [Datamart_Pedidos_EIA].[dbo].[Dim_Terceros] Cli
    ON S.CodCliente = Cli.CodTercero COLLATE DATABASE_DEFAULT
       AND Cli.Es_Cliente = 1
  --Empleados
  LEFT JOIN [Datamart_Pedidos_EIA].[dbo].[Dim_Terceros] Emp
    ON S.CodEmpleado = Emp.CodTercero COLLATE DATABASE_DEFAULT
       AND Emp.Es_Empleado = 1
  --Despachadores
  LEFT JOIN [Datamart_Pedidos_EIA].[dbo].[Dim_Terceros] Desp
    ON S.CodDespachador = Desp.CodTercero COLLATE DATABASE_DEFAULT
       AND Desp.Es_Despachador = 1
  -- lo que hacemos: anti-join por el grano (pedido + producto): no duplica si se corre 2 veces
  LEFT JOIN [Datamart_Pedidos_EIA].[dbo].[TH_Pedidos] TH
    ON  TH.CodPedido  = S.CodPedido
    AND TH.IdProducto = ISNULL(P.IdProducto,-99)
 WHERE TH.CodPedido IS NULL

--4. Control Deltas
-- lo que hacemos: no aplica en esta versión Beta (UTL_Deltas del profe); el anti-join evita duplicados.

END
GO

-- EXEC dbo.usp_TL_TH_Pedidos;
-- SELECT COUNT(*) FROM Datamart_Pedidos_EIA.dbo.TH_Pedidos;   -- 2.155
