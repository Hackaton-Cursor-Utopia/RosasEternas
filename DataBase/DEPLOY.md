# Base de datos de Rosas Eternas: local y en la nube

## Archivos

| Archivo | Para qué | ¿Producción? |
|---|---|---|
| `schema_v2.2.sql` | Esquema completo (v2.2 más los cambios `-- v2.3:` y `-- v2.4:`) para una base vacía | Sí |
| `migraciones/v2.2_a_v2.3.sql`, `v2.3_a_v2.4.sql` | Actualizan una base que ya tenga la v2.2 o la v2.3 (en ese orden) | Solo en ese caso |
| `migraciones/convertir_seed_v2.2.sql` | Convierte los datos de los seeds anteriores | Solo si se cargaron |
| `seed.sql` | Configuración, cliente de mostrador, catálogos y capas del ramo | Sí |
| `seed_data.sql` | Sucursales y 9 arreglos (**precios por confirmar, stock de ejemplo**) | Solo tras confirmarlos con Miguel |
| `seed_ventas_ejemplo.sql` | Ventas ficticias | **Nunca** |
| `crear_usuario.py` | Usuario de Miguel; la contraseña sale de `ADMIN_PASSWORD` | Sí |
| `reports.sql`, `contabilidad_csv.sql` | Reportes y CSV de contabilidad | Solo lectura |
| `backup.sh`, `probar_respaldo.sh` | Respaldo y prueba de restauración | Sí |

Los comandos de abajo se corren desde `DataBase/`.

## Local con Docker

```bash
docker compose up -d
```

Queda en `postgresql://rosas:rosas@127.0.0.1:5433/rosas_eternas`, con esquema y
datos de ejemplo, más la base vacía `rosas_eternas_test` para las pruebas.

## Local sin Docker

Con un Postgres 16 corriendo y una base vacía en `DATABASE_URL`
(formato `postgresql://...`, que es el que entiende `psql`):

```bash
for f in schema_v2.2.sql seed.sql seed_data.sql; do
  psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f "$f" || break
done
# Ventas ficticias (solo desarrollo): hay que pedirlo explícitamente
PGOPTIONS='-c rosas.permitir_datos_ficticios=si' \
  psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f seed_ventas_ejemplo.sql
```

El candado también rechaza la carga si la base ya tiene pagos reales de pey. En
Docker lo habilita `initdb/00-base-de-pruebas.sql`.

## Actualizar una base que ya tiene la v2.2

En este orden, con un respaldo recién hecho y probado:

```bash
./backup.sh
psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f migraciones/v2.2_a_v2.3.sql
psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f migraciones/v2.3_a_v2.4.sql
# Solo si en esa base se cargaron los seed.sql / seed_data.sql anteriores:
psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f migraciones/convertir_seed_v2.2.sql
psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f seed.sql
```

**Con datos del seed anterior no basta con cargar el nuevo:** duplicaría catálogos
y dejaría los productos ficticios y un usuario que no puede entrar. Por eso
`seed.sql` y `seed_data.sql` se detienen sin cargar nada hasta correr la
conversión. Esta no borra filas con datos:

- renombra las opciones viejas (conservan su id) o las desactiva; las inactivas
  siguen visibles en el panel, no al público;
- desactiva los productos ficticios y les cambia el SKU a `ANT-DE-00x`;
- cancela las ventas `DE-EJEMPLO-1` y `DE-EJEMPLO-2` y sus pagos, salvo las que ya
  tengan datos de pey (las lista al final para revisarlas a mano);
- desactiva la sucursal repetida y quita el teléfono y correo inventados de Miguel.

Al terminar, correr `crear_usuario.py` (reemplaza el hash de marcador) y, si se
quiere el catálogo, `seed_data.sql`. Si la base no estaba marcada para Alembic,
desde `Backend/`: `flask --app wsgi db stamp head`.

## Usuario de Miguel

```bash
pip install -r requirements.txt
export DATABASE_URL='postgresql://...'
read -rs ADMIN_PASSWORD && export ADMIN_PASSWORD    # no queda en el historial
python crear_usuario.py                             # --cambiar-password si ya existe
                                                    # (el hash de marcador se reemplaza solo)
unset ADMIN_PASSWORD
```

El backend también crea un usuario al arrancar si la tabla está vacía y existen
`ADMIN_USERNAME` y `ADMIN_PASSWORD`. Usar un solo camino.

## Producción (Render) y staging (Neon)

Falta que una persona cree las cuentas a nombre de Miguel:
Render Postgres (Basic-256mb) para producción y Neon (Free) para staging.

**Crear las tablas: elegir un solo camino por base.**

- **A. Con Alembic** (recomendado). Desde `Backend/`, con `DATABASE_URL` en el
  entorno: `flask --app wsgi db upgrade`; `flask --app wsgi db current` debe mostrar
  `0001_v2_3 (head)`. Luego, desde `DataBase/`, `seed.sql`. La migración se revisó
  el 30 nov 2026: sube, baja y vuelve a subir, y deja la misma estructura que
  `schema_v2.2.sql`. Cualquier cambio posterior al esquema necesita una migración
  nueva en el backend.
- **B. Con SQL:** `psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f schema_v2.2.sql`,
  luego `seed.sql`, y marcar la base para Alembic desde `Backend/`:
  `flask --app wsgi db stamp head`.

Después: crear el usuario y, si Miguel confirmó precios y stock, `seed_data.sql`
(o capturar los arreglos desde la app). Sus sucursales son de ejemplo.

Las URLs de imagen de los seeds apuntan al bucket R2 de **desarrollo**. Para
producción hay que subir las fotos a su bucket y reemplazar el dominio
(`productos.imageurl` y `catalogodescriptivo.imageurl`).

## Variables de entorno en Render

Solo en Render, nunca en GitHub, Notion ni WhatsApp: `DATABASE_URL`, `SECRET_KEY`,
`PEY_API_KEY`, `PEY_WEBHOOK_SECRET`, `R2_ACCOUNT_ID`, `R2_ACCESS_KEY_ID`,
`R2_SECRET_ACCESS_KEY`, `R2_BUCKET`, `R2_PUBLIC_URL` y las demás de
`Backend/.env.example`. Son dos API keys de pey distintas (staging y producción)
porque cada key admite un solo webhook.

## Verificar

```bash
psql "$DATABASE_URL" -c "SELECT count(*) FROM information_schema.tables WHERE table_schema='public' AND table_type='BASE TABLE' AND table_name <> 'alembic_version';"   # 20
psql "$DATABASE_URL" -c "SELECT table_name FROM information_schema.views WHERE table_schema='public';"   # vw_saldos_clientes, vw_contabilidad_pagos
psql "$DATABASE_URL" -c "SELECT nombrecatalogo FROM catalogomaestro ORDER BY 1;"                       # 8 catálogos
```

## Respaldo y restauración

```bash
DATABASE_URL='postgresql://...' ./backup.sh               # deja respaldos/backup_*.sql
./probar_respaldo.sh respaldos/backup_....sql             # restaura en una base temporal local
```

`pg_dump` debe ser de la misma versión que el servidor o más nueva. El respaldo
tiene datos personales y hashes: guardarlo fuera de git y en un lugar privado.
Hacer uno antes de cada cambio de esquema y antes de la Entrega.

`backup.sh` pasa la contraseña de `DATABASE_URL` por `PGPASSWORD`, no como
argumento (los caracteres especiales van codificados como `%XX`).

### Volver a un respaldo

**Opción recomendada: restaurar en una base nueva y vacía** y apuntar
`DATABASE_URL` a ella. No destruye nada y se puede revisar antes de cambiar.

```bash
psql "$URL_BASE_NUEVA" -v ON_ERROR_STOP=1 --single-transaction -f respaldo.sql
```

**Sobre la misma base** (borra y reemplaza sus tablas; se pierde lo posterior al
respaldo). Detener antes el servicio web y hacer otro respaldo del estado actual.

```bash
psql "$DATABASE_URL" -v ON_ERROR_STOP=1 --single-transaction \
  -c 'DROP VIEW IF EXISTS vw_contabilidad_pagos' \
  -c 'DROP TABLE IF EXISTS alembic_version' \
  -f respaldo.sql
```

Los dos `-c` hacen falta: un respaldo v2.2 no sabe de la vista nueva y sin quitarla
falla con `cannot drop table ... other objects depend on it` (con
`--single-transaction` la base queda como estaba). `alembic_version` vuelve si el
respaldo la traía. Si se restauró un respaldo **v2.2**, la base queda en v2.2: la
app no funciona hasta aplicar otra vez `v2.2_a_v2.3.sql` y `v2.3_a_v2.4.sql`, y
después `flask --app wsgi db stamp head`. La tabla `idempotenciaclaves` (v2.4) no
está en un respaldo viejo y queda sin tocar. Si una migración futura agrega objetos
con dependencias, usar la opción de la base nueva.

Pruebas hechas el 30 nov 2026 con datos de ejemplo en Postgres 16.2 local:
restauración en base nueva y los dos casos sobre la misma base (respaldo v2.2 sobre
una base actualizada y respaldo v2.3), con la misma estructura y contenido que el
respaldo. Falta repetirlo con un respaldo de producción.
