USE Staging_EIA
GO
/*
Script       : Ajuste de Staging (se puede correr varias veces)
Objeto       : dbo.Ex_Pedidos
Versión      : Beta
Resp         : Enmanuel Patiño - Juan Jose Puerta
Fecha        : 20261001
Observaciones:
-Beta: Final DWH. El paquete EX_Pedidos.dtsx del VS solo extrae 7 columnas
 (IdPedido, IdCliente, IdEmpleado, IdDespachador, FPedido, Flete, BAT_Ext).
 Sin EntregaCiudad / EntregaRegion / EntregaPais no se puede calcular CodGeografia
 (Dim_Geografia, TH_Pedidos y TH_Pedidos_Smy dependen de eso).
*/

-- lo que hacemos: agregar las 3 columnas de entrega SOLO si no existen (mismo tipo que Norte)
IF COL_LENGTH('dbo.Ex_Pedidos','EntregaCiudad') IS NULL
    ALTER TABLE dbo.Ex_Pedidos ADD EntregaCiudad nvarchar(15) NULL;
IF COL_LENGTH('dbo.Ex_Pedidos','EntregaRegion') IS NULL
    ALTER TABLE dbo.Ex_Pedidos ADD EntregaRegion nvarchar(15) NULL;
IF COL_LENGTH('dbo.Ex_Pedidos','EntregaPais') IS NULL
    ALTER TABLE dbo.Ex_Pedidos ADD EntregaPais nvarchar(15) NULL;
GO

/*
-- lo que hacemos: DESPUÉS, en VS, paquete EX_Pedidos.dtsx:
--   1. OR SQL Norte Pedidos -> Columnas -> marcar EntregaCiudad, EntregaRegion, EntregaPais
--   2. DE SQL Staging Ex_Pedidos -> Asignaciones -> unir las 3 columnas con las nuevas
--   3. Ejecutar EX_Pedidos (o 01_Extracciones)
-- lo que hacemos: validar (debe dar 830 | 830 | 830). Si EntregaPais da 0, el VS no las está llenando.
SELECT COUNT(*) Filas, COUNT(EntregaCiudad) Con_Ciudad, COUNT(EntregaPais) Con_Pais FROM dbo.Ex_Pedidos;
*/
