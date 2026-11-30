/*
Prueba de empalme (SOLO LECTURA) en la máquina destino.
Hace los MISMOS JOIN que el USP del Smy, pero sin insertar nada.
Si todo da 830, la carga queda con 0 huérfanos.
*/
SET NOCOUNT ON;

-- lo que hacemos: GRILLA 1. Cómo se ve CodTercero en cada rol (para confirmar el formato sin prefijo)
SELECT 'Cliente' Rol, MIN(CodTercero) Ejemplo_1, MAX(CodTercero) Ejemplo_2, COUNT(*) Filas
  FROM Datamart_Pedidos_EIA.dbo.Dim_Terceros WHERE Es_Cliente = 1
UNION ALL
SELECT 'Empleado', MIN(CodTercero), MAX(CodTercero), COUNT(*)
  FROM Datamart_Pedidos_EIA.dbo.Dim_Terceros WHERE Es_Empleado = 1
UNION ALL
SELECT 'Despachador', MIN(CodTercero), MAX(CodTercero), COUNT(*)
  FROM Datamart_Pedidos_EIA.dbo.Dim_Terceros WHERE Es_Despachador = 1
UNION ALL
SELECT 'Dummy -99', MIN(CodTercero), MAX(CodTercero), COUNT(*)
  FROM Datamart_Pedidos_EIA.dbo.Dim_Terceros WHERE IdTercero = -99;

-- lo que hacemos: GRILLA 2. ¿Cuántos de los 830 pedidos encuentran su pareja en cada dimensión?
-- TODAS las columnas deben dar 830. Si alguna da menos, esos pedidos caerían en -99.
-- Si sale error 'collation conflict' o 'Invalid column name Flete': revisar la intercalación o la columna (es 1 línea).
SELECT
     COUNT(*)                     AS Pedidos
    ,COUNT(Cli.IdTercero)         AS Con_Cliente
    ,COUNT(Emp.IdTercero)         AS Con_Empleado
    ,COUNT(Desp.IdTercero)        AS Con_Despachador
    ,COUNT(T.IdTiempo)            AS Con_Tiempo
    ,COUNT(G.IdGeografia)         AS Con_Geografia
    ,COUNT(P.Flete)               AS Con_Flete
FROM Staging_EIA.dbo.Ex_Pedidos P
  LEFT JOIN Datamart_Pedidos_EIA.dbo.Dim_Terceros Cli
    ON CAST(P.IdCliente AS nvarchar(15)) = Cli.CodTercero AND Cli.Es_Cliente = 1
  LEFT JOIN Datamart_Pedidos_EIA.dbo.Dim_Terceros Emp
    ON CAST(P.IdEmpleado AS nvarchar(15)) = Emp.CodTercero AND Emp.Es_Empleado = 1
  LEFT JOIN Datamart_Pedidos_EIA.dbo.Dim_Terceros Desp
    ON CAST(P.IdDespachador AS nvarchar(15)) = Desp.CodTercero AND Desp.Es_Despachador = 1
  LEFT JOIN Datamart_Pedidos_EIA.dbo.Dim_Tiempo T
    ON P.FPedido = T.Fecha
  LEFT JOIN Datamart_Pedidos_EIA.dbo.Dim_Geografia G
    ON CHECKSUM(ISNULL(UPPER(TRIM(P.EntregaCiudad)),'_Sin Ciudad'),
                ISNULL(UPPER(TRIM(P.EntregaRegion)),'_Sin Region'),
                ISNULL(UPPER(TRIM(P.EntregaPais)),'_Sin Pais')) = G.CodGeografia;

-- lo que hacemos: GRILLA 3. Datos de apoyo
SELECT
     (SELECT MIN(name) FROM Staging_EIA.sys.procedures WHERE name LIKE '%Tiempo%') AS Usp_Tiempo
    ,(SELECT COUNT(*) FROM Datamart_Pedidos_EIA.dbo.Dim_Geografia WHERE IdGeografia = -99)               AS Geo_Dummy
    ,(SELECT COUNT(*) FROM Datamart_Pedidos_EIA.dbo.Dim_Geografia)                                       AS Geo_Filas
    ,(SELECT COUNT(*) FROM Datamart_Pedidos_EIA.dbo.Dim_Tiempo)                                          AS Tiempo_Filas
    ,(SELECT COUNT(*) FROM Datamart_Pedidos_EIA.dbo.TH_Pedidos)                                          AS TH_Pedidos_Filas
    ,OBJECT_ID('Datamart_Pedidos_EIA.dbo.TH_Pedidos_Smy')                                                AS Smy_Ya_Existe;   -- NULL = aún no
