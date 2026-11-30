/*
Entregable #2: Archivo 2 de 2: USP de carga (usp_TL_Dim_Terceros)
Equipo       : Enmanuel Patiño - Juan Jose Puerta
Fecha        : 2026- 09 -23
Observaciones:

- Pasos: 1. Crea el Dummy (-99) si no existe  2. Actualiza los terceros en común  3. Inserta los terceros nuevos.
- Se ejecuta con: EXEC Staging_EIA.dbo.usp_TL_Dim_Terceros;  Resultado: 110 filas (109 + Dummy). Se puede correr varias veces sin duplicar.
- Requisito: debe existir Datamart_Pedidos_EIA.dbo.Dim_Terceros. Si no existe, ejecutar UNA vez el script de abajo.

USE [Datamart_Pedidos_EIA]
GO

SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

CREATE TABLE [dbo].[Dim_Terceros](
	[IdTercero] [int] IDENTITY(1,1) NOT NULL,
	[CodTercero] [nvarchar](30) NOT NULL,
	[Nombre_Tercero] [nvarchar](50) NOT NULL,
	[Direccion] [nvarchar](80) NOT NULL,
	[Telefono] [nvarchar](30) NOT NULL,
	[Ciudad] [nvarchar](25) NOT NULL,
	[Region] [nvarchar](20) NOT NULL,
	[Pais] [nvarchar](20) NOT NULL,
	[Jefe] [nvarchar](40) NOT NULL,
	[EsCliente] [bit] NOT NULL,
	[EsEmpleado] [bit] NOT NULL,
	[EsDespachador] [bit] NOT NULL,
	[BAT_Ext] [datetime] NOT NULL,
	[BAT_Transf] [datetime] NOT NULL,
	[BAT_Load] [datetime] NOT NULL,
 CONSTRAINT [PK_Dim_Terceros] PRIMARY KEY CLUSTERED 
(
	[IdTercero] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
*/

USE [Staging_EIA]
GO
CREATE OR ALTER PROC dbo.usp_TL_Dim_Terceros
AS                                               
--1. Crear o administrar registro Dummy
IF NOT EXISTS (SELECT IdTercero FROM [Datamart_Pedidos_EIA].[dbo].[Dim_Terceros]
               WHERE IdTercero = -99)
BEGIN
    --Apago Identity
    SET IDENTITY_INSERT [Datamart_Pedidos_EIA].[dbo].[Dim_Terceros] ON
    INSERT INTO [Datamart_Pedidos_EIA].[dbo].[Dim_Terceros]
               ([IdTercero], 
                [CodTercero],
                [Nombre_Tercero], 
                [Direccion], 
                [Telefono],
                [Ciudad],
                [Region],
                [Pais],
                [Jefe],
                [EsCliente], 
                [EsEmpleado],
                [EsDespachador],
                [BAT_Ext], 
                [BAT_Transf], 
                [BAT_Load])
         VALUES
               (-99, 
               '-99',
               '_Sin Nombre Tercero',
               '_Sin Direccion',
               '_Sin Telefono',
               '_Sin Ciudad', 
               '_Sin Region', 
               '_Sin Pais',
               '_Sin Jefe',
                0,
                0,
                0,
                GETDATE(), GETDATE(), GETDATE())
    --Enciendo Identity
    SET IDENTITY_INSERT [Datamart_Pedidos_EIA].[dbo].[Dim_Terceros] OFF
END

--2. Actualizar los datos en COMÚN (Staging vr Dim_Terceros)
UPDATE D
SET
     D.[Nombre_Tercero] = S.[Nombre_Tercero]
    ,D.[Direccion]  = S.[Direccion]
    ,D.[Telefono] = S.[Telefono]
    ,D.[Ciudad] =S.[Ciudad]
    ,D.[Region] = S.[Region]
    ,D.[Pais]= S.[Pais]
    ,D.[Jefe]          = S.[Jefe]
    ,D.[BAT_Ext]       = S.[BAT_Ext]       
    ,D.[BAT_Transf]    = S.[BAT_Transf]    
    ,D.[BAT_Load]      = GETDATE()
  FROM [Staging_EIA].[dbo].[uvw_Tr_Dim_Terceros] AS S
    INNER JOIN [Datamart_Pedidos_EIA].[dbo].[Dim_Terceros] AS D
        ON S.CodTercero =D.CodTercero

----3. Insertar los registros NUEVOS (Staging vr Dim_Terceros)
INSERT INTO [Datamart_Pedidos_EIA].[dbo].[Dim_Terceros]
           ([CodTercero]
           ,[Nombre_Tercero]
           ,[Direccion]
           ,[Telefono]
           ,[Ciudad]
           ,[Region]
           ,[Pais]
           ,[Jefe]
           ,[EsCliente]
           ,[EsEmpleado]
           ,[EsDespachador]
           ,[BAT_Ext]
           ,[BAT_Transf]
           ,[BAT_Load])
    (SELECT S.[CodTercero]
          ,S.[Nombre_Tercero]
          ,S.[Direccion]
          ,S.[Telefono]
          ,S.[Ciudad]
          ,S.[Region]
          ,S.[Pais]
          ,S.[Jefe]
          ,S.[EsCliente]
          ,S.[EsEmpleado]
          ,S.[EsDespachador]
          ,S.[BAT_Ext]
          ,S.[BAT_Transf]
          ,GETDATE() AS BAT_Load
   FROM [Staging_EIA].[dbo].[uvw_Tr_Dim_Terceros] AS S
     LEFT JOIN [Datamart_Pedidos_EIA].[dbo].[Dim_Terceros] AS D
         ON S.CodTercero = D.CodTercero
   WHERE D.CodTercero IS NULL)
GO
