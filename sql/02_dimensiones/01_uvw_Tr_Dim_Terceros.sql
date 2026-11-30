/*
Entregable #2: Archivo 1 de 2: Vista de transformación (uvw_Tr_Dim_Terceros)
Equipo       : Enmanuel Patiño - Juan Jose Puerta
Fecha        : 2026- 09 -23
Observaciones:

- CodTercero = prefijo (CLI- para clientes /  EMP- para empleados / DES-para despachadores) + Id de Norte. Evita choques: los Id 1 a 7
  existen en Empleados y en Despachadores.
- Jefe = nombre del jefe con SELF JOIN para que aparezca con nombre y no con el ID 
- EsCliente / EsEmpleado / EsDespachador marcan de qué tabla viene cada tercero.
- Columnas que no existen en una tabla se fabrican con '_Sin ...' (ej. '_Sin Ciudad')
*/

USE Staging_EIA
GO
CREATE OR ALTER VIEW dbo.uvw_Tr_Dim_Terceros
AS 

-- Bloque 1: CLIENTES (91)
SELECT 'CLI-' + CAST(C.IdCliente AS nvarchar(15)) AS CodTercero
      ,ISNULL(UPPER(TRIM(C.Compania)),'_Sin Nombre Tercero') AS Nombre_Tercero
      ,ISNULL(UPPER(TRIM(C.Direccion)),'_Sin Direccion') AS Direccion
      ,ISNULL(UPPER(TRIM(C.Telefono)),'_Sin Telefono') AS Telefono
      ,ISNULL(UPPER(TRIM(C.Ciudad)),'_Sin Ciudad') AS Ciudad
      ,ISNULL(UPPER(TRIM(C.Region)),'_Sin Region') AS Region
      ,ISNULL(UPPER(TRIM(C.Pais)),'_Sin Pais') AS Pais
      ,'_Sin Jefe' AS Jefe
      ,CAST(1 AS bit) AS EsCliente
      ,CAST(0 AS bit) AS EsEmpleado
      ,CAST(0 AS bit) AS EsDespachador
      ,C.BAT_Ext
      ,GETDATE() AS BAT_Transf
FROM Staging_EIA.dbo.Ex_Clientes AS C

UNION ALL

-- Bloque 2: EMPLEADOS (11) con SELF JOIN para el nombre del jefe
SELECT 'EMP-' + CAST(E.IdEmpleado AS nvarchar(15)) AS CodTercero
      ,ISNULL(UPPER(TRIM(E.Apellidos + ' ' + E.Nombres)),'_Sin Nombre Tercero') AS Nombre_Tercero
      ,ISNULL(UPPER(TRIM(E.Direccion)),'_Sin Direccion') AS Direccion
      ,ISNULL(UPPER(TRIM(E.TelCasa)),'_Sin Telefono') AS Telefono
      ,ISNULL(UPPER(TRIM(E.Ciudad)),'_Sin Ciudad') AS Ciudad
      ,ISNULL(UPPER(TRIM(E.Region)),'_Sin Region') AS Region
      ,ISNULL(UPPER(TRIM(E.Pais)),'_Sin Pais') AS Pais
      ,ISNULL(UPPER(TRIM(J.Apellidos + ' ' + J.Nombres)),'_Sin Jefe') AS Jefe
      ,CAST(0 AS bit) AS EsCliente
      ,CAST(1 AS bit) AS EsEmpleado
      ,CAST(0 AS bit) AS EsDespachador
      ,E.BAT_Ext
      ,GETDATE() AS BAT_Transf
FROM Staging_EIA.dbo.Ex_Empleados AS E
  LEFT JOIN Staging_EIA.dbo.Ex_Empleados AS J
         ON J.IdEmpleado = E.Reporta_A

UNION ALL

-- Bloque 3: DESPACHADORES (7)
SELECT 'DES-' + CAST(D.IdDespachador AS nvarchar(15)) AS CodTercero
      ,ISNULL(UPPER(TRIM(D.Compania)),'_Sin Nombre Tercero') AS Nombre_Tercero
      ,'_Sin Direccion' AS Direccion
      ,ISNULL(UPPER(TRIM(D.Telefono)),'_Sin Telefono') AS Telefono
      ,'_Sin Ciudad' AS Ciudad
      ,'_Sin Region' AS Region
      ,'_Sin Pais' AS Pais
      ,'_Sin Jefe' AS Jefe
      ,CAST(0 AS bit) AS EsCliente
      ,CAST(0 AS bit) AS EsEmpleado
      ,CAST(1 AS bit) AS EsDespachador
      ,D.BAT_Ext
      ,GETDATE() AS BAT_Transf
FROM Staging_EIA.dbo.Ex_Despachadores AS D;
GO