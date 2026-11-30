# Dim_Terceros: qué hicimos y por qué

## El recorrido completo
```
Norte ──► Ex_Clientes (91) ┐
      ──► Ex_Empleados (11) ├─ UNION ALL ─► uvw_Tr_Dim_Terceros ─► usp_TL_Dim_Terceros ─► Dim_Terceros
      ──► Ex_Despachadores (7) ┘              (vista, 109 filas)       (USP de carga)         (110 = 109 + Dummy)
                                                                          ▲
                                                     TL_Dim_Terceros.dtsx (SSIS: EXEC del USP)
```

## Las decisiones (y por qué)
| Decisión | Por qué |
|---|---|
| **CodTercero = prefijo + Id de Norte** (`CLI-ALFKI`, `EMP-3`, `DES-3`) | Los Id 1 a 7 existen en Empleados **y** en Despachadores. Con solo el número, el Empleado 3 y el Despachador 3 serían "el mismo tercero" y el UPDATE pisaría a uno con los datos del otro. Con prefijo: 109 filas = 109 llaves distintas. |
| **CAST(... AS nvarchar(15))** en los 3 bloques | IdCliente es texto y los otros dos Id son números; el UNION necesita el mismo tipo. También funciona si la fuente tiene IdCliente como nvarchar(10). |
| **Jefe = nombre del jefe (SELF JOIN)** | `Reporta_A` es un número (el Id del jefe). Al gerente le sirve "FULLER ANDREW", no "2". Se une Empleados consigo misma: `ON J.IdEmpleado = E.Reporta_A`. LEFT JOIN para no perder a quien no tiene jefe (Fuller, Pedro Perez → '_Sin Jefe'). |
| **EsCliente / EsEmpleado / EsDespachador** (bit) | Dicen de qué tabla viene cada tercero. Como son 1/0, se pueden sumar: 91 / 11 / 7. |
| **UNION ALL** (no UNION) | Ninguna fila puede repetirse entre bloques (prefijo y banderas distintas). UNION ALL es más rápido y no borra filas "en silencio". |
| **'_Sin …'** con guion bajo | Convención del curso. Separa lo fabricado de lo real (en orden alfabético quedan juntos arriba). |
| **Tipos "subidos"** en Dim_Terceros | Regla del curso: textos a la siguiente decena (ej. Telefono 24 → 30). Nunca más pequeño que el origen. |
| **Dummy -99** con banderas **0/0/0** | La fila "desconocido" para los hechos. 0/0/0 porque no es ningún tipo conocido y así no infla los conteos. |

## El USP en 3 pasos (orden de ejecución)
1. **Dummy:** `IF NOT EXISTS (… IdTercero = -99)` → `SET IDENTITY_INSERT … ON` → INSERT del -99 → `… OFF`.
2. **UPDATE de los comunes:** `INNER JOIN` por `CodTercero` (Tipo 1: sobrescribe, no guarda historia). No toca IdTercero ni CodTercero.
3. **INSERT de los nuevos:** `LEFT JOIN … WHERE D.CodTercero IS NULL` (anti-join: solo los que no están).
- Se ejecuta con `EXEC Staging_EIA.dbo.usp_TL_Dim_Terceros;` y se puede correr varias veces: siempre queda en 110 (probado 3 veces).

## Resultados verificados
| Qué | Valor |
|---|---|
| Vista `uvw_Tr_Dim_Terceros` | 109 filas, 109 CodTercero distintos |
| `Dim_Terceros` (en `Datamart_Pedidos_EIA`) | 110 filas (109 + Dummy), PK `IdTercero` IDENTITY(1,1) |
| Banderas (SUM) | 91 clientes · 11 empleados · 7 despachadores |
| Paquete `TL_Dim_Terceros.dtsx` | Corre en verde; actualiza BAT_Transf y BAT_Load, BAT_Ext se conserva |

## Qué cambió en la versión final
En el taller usamos el prefijo (CLI-, EMP-, DES-) dentro de CodTercero. Al integrar el datamart del equipo, la Dim_Terceros final quedó con el código **sin prefijo** y con banderas Es_Cliente / Es_Empleado / Es_Despachador. Por eso las tablas de hechos buscan al tercero por código **y** por bandera: el mismo número puede ser un empleado o un despachador, y la bandera decide cuál es.
