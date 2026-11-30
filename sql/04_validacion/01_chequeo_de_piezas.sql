/*
Chequeo (SOLO LECTURA) para correr en la máquina destino ANTES de la vista y el USP.
No cambia nada. Pegar el resultado de las 3 grillas.
*/
SET NOCOUNT ON;

-- lo que hacemos: GRILLA 1. ¿Existe cada pieza que el Smy necesita? (1 = existe, 0 = falta)
-- Si falta algo, se corre SOLO el archivo de PRERREQUISITOS que lo crea (columna Si_falta_correr).
SELECT Pieza, Existe, Si_falta_correr FROM (VALUES
  (1,'Staging  Ex_Pedidos'                      , CASE WHEN OBJECT_ID('Staging_EIA.dbo.Ex_Pedidos')          IS NULL THEN 0 ELSE 1 END, 'Correr EX_Pedidos en VS')
 ,(2,'Staging  Ex_Pedidos.EntregaCiudad/Region/Pais', CASE WHEN COL_LENGTH('Staging_EIA.dbo.Ex_Pedidos','EntregaPais') IS NULL THEN 0 ELSE 1 END, 'P0 + marcar las 3 columnas en EX_Pedidos')
 ,(3,'Staging  Ex_Pedidos_Detalles'             , CASE WHEN OBJECT_ID('Staging_EIA.dbo.Ex_Pedidos_Detalles') IS NULL THEN 0 ELSE 1 END, 'Correr EX_Pedidos_Detalle en VS')
 ,(4,'Staging  usp de tiempo (2 nombres)'       , CASE WHEN OBJECT_ID('Staging_EIA.dbo.usp_TL_DimTiempo') IS NULL AND OBJECT_ID('Staging_EIA.dbo.usp_TL_Dim_Tiempo') IS NULL THEN 0 ELSE 1 END, 'P3')
 ,(5,'Datamart Dim_Tiempo'                      , CASE WHEN OBJECT_ID('Datamart_Pedidos_EIA.dbo.Dim_Tiempo')     IS NULL THEN 0 ELSE 1 END, 'P3')
 ,(6,'Datamart Dim_Geografia'                   , CASE WHEN OBJECT_ID('Datamart_Pedidos_EIA.dbo.Dim_Geografia')  IS NULL THEN 0 ELSE 1 END, 'P1 + P2')
 ,(7,'Datamart Dim_Terceros'                    , CASE WHEN OBJECT_ID('Datamart_Pedidos_EIA.dbo.Dim_Terceros')   IS NULL THEN 0 ELSE 1 END, 'Graph_Ld_Dim_Terceros en VS')
 ,(8,'Datamart Dim_Terceros.Es_Cliente'         , CASE WHEN COL_LENGTH('Datamart_Pedidos_EIA.dbo.Dim_Terceros','Es_Cliente') IS NULL THEN 0 ELSE 1 END, 'Si da 0: avisar (banderas con otro nombre)')
 ,(9,'Datamart TH_Pedidos (no la usa el Smy)'   , CASE WHEN OBJECT_ID('Datamart_Pedidos_EIA.dbo.TH_Pedidos')     IS NULL THEN 0 ELSE 1 END, 'P4 + P5 (solo si se quiere Pck TL_TH_Pedidos)')
) AS T(Orden, Pieza, Existe, Si_falta_correr)
ORDER BY Orden;

-- lo que hacemos: GRILLA 2. ¿Cómo se ve CodTercero? Debe salir 'CLI-...' (con prefijo, como la vista)
IF OBJECT_ID('Datamart_Pedidos_EIA.dbo.Dim_Terceros') IS NOT NULL
    SELECT TOP 3 CodTercero FROM Datamart_Pedidos_EIA.dbo.Dim_Terceros WHERE IdTercero > 0 ORDER BY IdTercero;

-- lo que hacemos: GRILLA 3. Conteos y si las columnas de entrega vienen llenas (esperado 830 | 830 | 2155)
IF COL_LENGTH('Staging_EIA.dbo.Ex_Pedidos','EntregaPais') IS NOT NULL
    EXEC ('SELECT (SELECT COUNT(*) FROM Staging_EIA.dbo.Ex_Pedidos) AS Ex_Pedidos
                 ,(SELECT COUNT(EntregaPais) FROM Staging_EIA.dbo.Ex_Pedidos) AS Con_Pais
                 ,(SELECT COUNT(*) FROM Staging_EIA.dbo.Ex_Pedidos_Detalles) AS Ex_Pedidos_Detalles');
