# Data mart de pedidos (SQL Server + SSIS)

> **In English:** a sales-orders data mart built in SQL Server and SSIS for the Data Warehouse & ETL course of my Data Analytics specialization (Universidad EIA, 2026). Two fact tables share conformed dimensions (a constellation schema). My main piece is the order-level summary fact table, built to report freight without double counting it. Every load was validated against the source system.

Proyecto en equipo del curso **Data Warehouse y ETL** de la Especialización en Analítica de Datos (Universidad EIA, septiembre y octubre de 2026). Tomamos la base transaccional **Norte** (una versión en español de Northwind: clientes, empleados, despachadores, productos y pedidos) y la llevamos a un data mart listo para análisis, con extracción, transformación y carga automatizadas.

## El problema

La base Norte está hecha para registrar pedidos, no para analizarlos. Preguntas como *"¿cuánto vendimos por país y por mes?"* o *"¿cuánto pagamos de flete por pedido?"* obligan a unir muchas tablas y es fácil equivocarse al sumar.

El error más claro es el **flete**. El flete se registra una vez por pedido (en el encabezado), pero las ventas se registran por línea de producto. Si unes las dos tablas y sumas, el flete se repite en cada línea:

| Pedido 10248 | Líneas | Flete real | Flete si sumas después del JOIN |
|---|---|---|---|
| | 3 | 32,38 | 97,14 (el triple) |

Ese error no salta a la vista: el número se ve razonable y está mal.

## El modelo: una constelación

Dos tablas de hechos que comparten las mismas dimensiones (dimensiones conformadas):

```mermaid
erDiagram
    Dim_Tiempo     ||--o{ TH_Pedidos     : IdTiempo
    Dim_Geografia  ||--o{ TH_Pedidos     : IdGeografia
    Dim_Terceros   ||--o{ TH_Pedidos     : "cliente, empleado, despachador"
    Dim_Productos  ||--o{ TH_Pedidos     : IdProducto
    Dim_Tiempo     ||--o{ TH_Pedidos_Smy : IdTiempo
    Dim_Geografia  ||--o{ TH_Pedidos_Smy : IdGeografia
    Dim_Terceros   ||--o{ TH_Pedidos_Smy : "cliente, empleado, despachador"

    TH_Pedidos {
        int CodPedido
        money PrecioUnd
        smallint Cantidad
        money _vlr_Bruto
        real _vlr_Neto
    }
    TH_Pedidos_Smy {
        int CodPedido PK
        money Flete
        money VlrBruto
        money VlrNeto
        money VlrDscto
        money PromedioVta
        int PromedioCantidad
    }
```

| Tabla | Grano | Filas |
|---|---|---|
| `TH_Pedidos` | 1 fila por línea de pedido | 2.155 |
| `TH_Pedidos_Smy` | 1 fila por pedido | 830 |
| `Dim_Terceros` | clientes, empleados y despachadores en una sola dimensión | 110 (109 + fila desconocida) |
| `Dim_Geografia` | ciudad, región y país de entrega | |
| `Dim_Tiempo` | un día | |

El modelo conceptual (StarNet) que hicimos antes de escribir código está en [`docs/modelo_starnet.png`](docs/modelo_starnet.png).

## Mi parte

1. **La tabla de hechos sumarizada `TH_Pedidos_Smy`**: diseño del grano, vista de transformación, procedimiento de carga, llaves foráneas, paquete SSIS y validación contra Norte.
2. **La dimensión `Dim_Terceros`** del taller 2: tres tablas de origen en una sola dimensión, con sus decisiones documentadas en [`docs/decisiones_dim_terceros.md`](docs/decisiones_dim_terceros.md).
3. **Los scripts de validación** para integrar mi parte en la máquina del equipo sin romper nada (solo lectura, antes de grabar).

## Decisiones clave

| Decisión | Por qué |
|---|---|
| Una segunda tabla de hechos al grano de pedido | Es el único grano donde el flete cabe sin duplicarse. Esa es su razón de existir. |
| El flete va en el `GROUP BY`, no en el `SUM` | Ya es un valor por pedido; sumarlo después del JOIN lo multiplica por las líneas. |
| Sin `IdProducto` en la tabla sumarizada | Un pedido tiene varios productos: al resumir por pedido, el producto desaparece. |
| `LEFT JOIN` del encabezado con sus líneas | Para no perder pedidos sin detalle. |
| Fila desconocida (-99) en cada dimensión | Un hecho sin dimensión no se pierde: cae en -99 y se puede auditar. |
| Carga con anti-join (`LEFT JOIN ... IS NULL`) | El proceso se puede correr varias veces sin duplicar filas. |
| Una sola `Dim_Terceros` con banderas de rol | Clientes, empleados y despachadores comparten atributos; la tabla de hechos la usa tres veces, una por rol. |

## Cómo fluyen los datos

```
Norte (transaccional)
   │  SSIS: paquetes Ex_ (extracción)
   ▼
Staging_EIA: tablas Ex_ + vistas uvw_Tr_ (transformación)
   │  SSIS: paquetes TL_ que ejecutan los procedimientos usp_TL_ (carga)
   ▼
Datamart_Pedidos_EIA: dimensiones + TH_Pedidos + TH_Pedidos_Smy
```

Cada fila guarda tres marcas de trazabilidad: `BAT_Ext` (cuándo se extrajo), `BAT_Transf` (cuándo se transformó) y `BAT_Load` (cuándo se cargó).

## Validación

Probado en mi máquina con `ROLLBACK` (sin dejar cambios) antes de entregar la parte al equipo:

| Prueba | Resultado |
|---|---|
| Filas de la vista y de la tabla | 830 y 830, igual a los pedidos de Norte |
| Correr la carga dos veces | sigue en 830 (no duplica) |
| Suma del flete | 64.942,69, igual a Norte |
| Valor bruto y valor neto | 1.354.458,59 y 1.265.793,04, iguales a Norte |
| Huérfanos (-99) | 0 |
| Pedido 10248 | flete 32,38, bruto 440, 3 líneas |

## Estructura

```
sql/01_staging/       ajuste de la tabla de extracción de pedidos
sql/02_dimensiones/   Dim_Terceros y Dim_Geografia (vista + procedimiento de carga)
sql/03_hechos/        TH_Pedidos y TH_Pedidos_Smy (tabla, vista, carga y llaves foráneas)
sql/04_validacion/    chequeos de solo lectura antes de cargar
ssis/                 paquetes de SSIS (extracción y carga)
docs/                 modelo StarNet y decisiones de diseño
```

## Cómo correrlo

Necesitas SQL Server, SQL Server Management Studio y Visual Studio con SSIS. La base Norte es material del curso y **no está en este repositorio**, así que el código sirve para leer el diseño o adaptarlo a una copia de Northwind.

1. Crear las bases `Staging_EIA` y `Datamart_Pedidos_EIA`.
2. Extraer las tablas de Norte a Staging con los paquetes `Ex_` y correr `sql/01_staging`.
3. Cargar `Dim_Tiempo` (con el procedimiento del curso, que no se incluye porque es del profesor) y las dimensiones de `sql/02_dimensiones`.
4. Correr `sql/03_hechos` en orden y validar con `sql/04_validacion`.

## Qué mejoraría

- **`CHECKSUM` como llave de geografía** puede chocar: dos combinaciones distintas de ciudad, región y país pueden dar el mismo número. `HASHBYTES` o una llave natural compuesta serían más seguras.
- **Las dimensiones son tipo 1**: se sobrescriben y no guardan historia. Si un cliente cambia de ciudad, sus pedidos viejos "se mudan" con él.
- **La carga compara todo Staging contra el data mart** para encontrar lo nuevo. Con más volumen haría falta una carga por deltas: solo lo que cambió desde la última extracción.
- Del script del curso para `Dim_Tiempo` identificamos un error: el día hábil siempre queda en "NA".

## Equipo

Enmanuel Patiño y Juan Jose Puerta. Parte del código de las dimensiones y de `TH_Pedidos` parte de los ejemplos del profesor del curso y está marcado así en cada archivo.
