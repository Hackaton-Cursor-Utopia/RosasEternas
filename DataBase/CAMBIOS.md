# Cambios a la base de datos

Base: la v2.2 de Ernesto. El archivo sigue llamándose `schema_v2.2.sql`; las
líneas nuevas llevan `-- v2.3:` o `-- v2.4:`. Para una base que ya tenga la v2.2:
`migraciones/v2.2_a_v2.3.sql` y luego `migraciones/v2.3_a_v2.4.sql`.

**Pendiente de personas:** el usuario autorizó cambios no radicales, pero las reglas
de oro piden comentarlos en Notion y tener el visto bueno de Ernesto, David y
Leonardo. Tampoco se actualizaron el diccionario `.docx` ni el diagrama `.png`.

## v2.5 (14 dic 2026): esquema

| # | Cambio | Por qué | Quién lo pidió | Tipo |
|---|---|---|---|---|
| 13 | `detallepedido.imagenurl VARCHAR(500)` nulo | Foto opcional del ramo en la venta express (se muestra en el carrito y en el pedido) | Backend (migración `0005_foto_renglon`) | Aditivo |

## v2.4 (3 dic 2026): esquema

| # | Cambio | Por qué | Quién lo pidió | Tipo |
|---|---|---|---|---|
| 11 | Tabla `idempotenciaclaves` (clave única, huella de la petición, respuesta 2xx en JSONB) con índice por `creadaen` | `Idempotency-Key` en los POST que crean cobros: misma clave y mismo cuerpo devuelve la misma respuesta sin crear nada | Backend, BE-003 | Tabla nueva, sin tocar las existentes |
| 12 | `pedidos.entregainmediata BOOLEAN NOT NULL DEFAULT FALSE` | Venta de vitrina que el servidor pasa a `Listo` al liquidarse, sin depender de la pantalla de cobro | Backend, BE-004 | Aditivo |

SQL tal cual lo pidió el backend. La tabla de claves guarda solo respuestas 2xx y el backend
borra las de más de 24 horas. Contiene cuerpos de respuesta (nombres y teléfonos de
clientes): también va en los respaldos.

## v2.3 (30 nov 2026): esquema

Todos son no radicales: no se renombra ni elimina ninguna tabla o columna, y no
cambian llaves ni relaciones.

| # | Cambio | Por qué | Quién lo pidió | Tipo |
|---|---|---|---|---|
| 1 | `catalogodescriptivo.imageurl TEXT` nulo | Guardar las 12 imágenes por capas de la personalización (`icono` admite solo 60 caracteres) | Agente de BD (tarea de datos de arranque) | Aditivo |
| 2 | `pagos.qrstring TEXT` nulo | Volver a mostrar el QR de un cobro pendiente | Backend, BE-001 | Aditivo |
| 3 | `detallepedido.desdeinventario BOOLEAN NOT NULL DEFAULT FALSE` | Distinguir existencia de encargo o venta express | Backend, BE-001 | Aditivo |
| 4 | `detallepedido.cantidadapartada INTEGER NOT NULL DEFAULT 0`, CHECK entre 0 y `cantidad` | Regresar al cancelar exactamente lo descontado | Backend, BE-001 | Aditivo |
| 5 | `pedidos.canceladoen TIMESTAMPTZ` nulo | El backend responde la fecha de cancelación y no había dónde guardarla | Agente de BD (`Backend/app/schemas/sales.py`) | Aditivo |
| 6 | `pagos.motivorevision` admite `PagoTrasCancelar`, `SinStock`, `QRInactivo` | Casos del diseño del backend (3.3); sin ellos el registro de un pago recibido fallaría | Agente de BD (`Backend/app/services/payments.py` y diseño) | Valores nuevos en CHECK |
| 7 | Vista `vw_contabilidad_pagos` | CSV por pago recibido; el IVA se reparte sobre el acumulado para que cuadre al centavo con el pedido | Agente de BD (Notion: CSV de contabilidad) | Vista nueva |
| 8 | En esa vista, `SinStock` y `QRInactivo` cuentan salvo rechazo | Misma regla con la que se abona el pedido | Backend, BE-002 | Ajuste de vista |
| 9 | `vw_saldos_clientes` oculta al cliente de mostrador si no debe nada | Que no salga en "Liquidados" un cliente genérico | Agente de BD | Ajuste de vista, mismas columnas |
| 10 | En `vw_saldos_clientes`, `fechaultimopago` ignora pagos rechazados o en revisión que no cuentan | Mostraba como último pago uno que no abonó | Revisor de BD | Ajuste de vista, mismas columnas |

## Datos, reportes y herramientas (sin cambio de esquema)

- `seed.sql`: las claves, nombres y colores de catálogos ahora son los de las vistas
  y el backend (antes, por ejemplo, `vino-tinto-real` y `corona-perlas`; ahora
  `vino-tinto` y `perlas`). Difiere de la sección 25 del diccionario: **Ernesto debe
  confirmarlo**. `ColoresRosa` pasa a `ColoresRosas`, que es el nombre que lee la
  app. Nuevos: catálogo `CapasRamo`, cliente de mostrador y `RidSujetoMostrador`.
- `seed_data.sql`: 9 arreglos reales de `Catalogo.xlsx` con sus URLs de R2, en lugar
  de nombres y URLs inventados. Se quitó el usuario con hash de marcador.
- `seed_ventas_ejemplo.sql` (nuevo): ventas ficticias separadas. Antes, repetir el
  seed duplicaba pagos, renglones y sucursal; ahora todos se pueden repetir.
- `crear_usuario.py` (nuevo): usuario de Miguel con hash de Werkzeug.
- `reports.sql`: las ventas cuentan solo pedidos con dinero recibido; se agregan IVA
  cobrado, saldos y pagos en revisión. El CSV usa el mes en hora de CDMX (antes
  dependía de la zona horaria del servidor) y usa lo recibido (`montorecibido`).
- `backup.sh`, `probar_respaldo.sh`, `docker-compose.yml`, `requirements.txt` y
  `DEPLOY.md` puestos al día.

## Solicitud FE-001 (30 nov)

`seed.sql` agrega el extra `pliego-combinado` **desactivado**, con precio de ejemplo
30.17 sin IVA ($35.00 con IVA). **Pendiente de Miguel:** confirmar el precio y
activarlo; mientras tanto el papel bicolor no se cobra.

## Correcciones tras la revisión de BD (30 nov)

- `migraciones/convertir_seed_v2.2.sql` (nuevo) para bases con los seeds anteriores;
  `seed.sql` y `seed_data.sql` se detienen si detectan esos datos.
- `seed_ventas_ejemplo.sql` exige `rosas.permitir_datos_ficticios=si` y rechaza
  bases con pagos reales de pey.
- `Listones/morado` se llama `Morado Real`, como en el backend y las vistas.
- `crear_usuario.py` reemplaza el hash de marcador del seed anterior.
- `backup.sh` ya no pasa la contraseña como argumento.
- `DataBase/.gitignore` (nuevo): `respaldos/`, `*.sql.parcial`, `contabilidad*.csv`.
- `DEPLOY.md`: actualización desde v2.2 y cómo volver a un respaldo.

## Pendiente de José: política de IVA y CSV

Así se comporta hoy `vw_contabilidad_pagos`. No es una decisión contable; José debe
confirmarla o pedir otra regla.

1. **Pago aceptado que excede el total:** la parte que pasa del total sale con IVA 0.
2. **Aceptar tarde un pago en revisión cambia filas ya exportadas:** el IVA se
   reparte sobre el acumulado por fecha de pago. Ejemplo probado (pedido de 116 con
   IVA 16): un pago de 60 en revisión y uno posterior de 116 que cuenta con IVA 16;
   al aceptar el de 60, el posterior pasa a IVA 7.72.
3. **El CSV incluye filas `Rechazado` y `EnRevision`** (con IVA proporcional). Quien
   sume el archivo debe filtrar por `estatus`.

## No aplicado, con recomendación

- **`ux_pagos_codiqrid` sigue siendo único.** El diseño del backend pedía índice
  normal; eso cambia una llave. Para un QR pagado dos veces: la fila nueva va con
  `codiqrid` nulo (el id puede ir en `referenciapago`). Los pagos de un QR
  imprimible se ligan con `ridqrimprimible`.
- **Dos colores de rosas o de papel (bicolor)** que ofrece `PersonalizarPage`:
  `detallepersonalizacion` admite uno de cada uno. Mientras, va como texto en
  `detallepedido.descripcion`. Si se necesita estructurado, pedir dos columnas nulas
  con una solicitud `FE-...`.
