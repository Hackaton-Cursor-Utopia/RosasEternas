# Despliegue en Render (staging y producción)

Estado al 6 de diciembre de 2026: **staging desplegado** en Render
(`https://rosas-eternas-staging.onrender.com`, rama `staging`, base en Neon), creado a
mano como Web Service Docker sin Docker Command y con `MIGRATE_ON_START=1`. La imagen
construye y el primer cobro real de $0.01 funcionó. Producción en `https://dulce-eternidad.onrender.com` (rama `produccion`).
Los datos de arranque se cargan con `python DataBase/cargar_seeds.py` (el `psql` portátil no trae SSL).

| Archivo | Para qué |
|---|---|
| [`Dockerfile`](../Dockerfile) | Imagen única en dos etapas, construida desde la raíz del repositorio |
| [`.dockerignore`](../.dockerignore) | Qué no entra al contexto (secretos, `.git`, respaldos, `CloudFlareR2/`, `Notion/`, `DataBase/`, pruebas, documentos) |
| [`render.yaml`](../render.yaml) | Blueprint con dos servicios web Docker |

## Qué hace la imagen

1. **Etapa `frontend-build`** (`node:22-slim`): `corepack enable` y `corepack install`
   leen `"packageManager": "pnpm@11.10.0"` de `Frontend/package.json`; luego
   `pnpm install --frozen-lockfile` y `pnpm run build` con `VITE_USE_MOCKS=false`.
   No hay `npm` en ningún paso. Falla si el build no deja `dist/index.html` y
   `dist/equipo.html`.
2. **Etapa `backend`** (`python:3.12-slim`): instala `Backend/requirements.txt`,
   copia `Backend/`, deja el build del front en `/app/frontend_dist`
   (`FRONTEND_DIST_DIR`), corre como usuario sin privilegios y arranca
   `gunicorn -c gunicorn.conf.py wsgi:app` (1 worker, 8 hilos; escucha en `$PORT`).
   `FLASK_ENV=production` y `FLASK_APP=app` vienen en la imagen.

## Lo que se validó (solo en estático) y lo que no

Validado leyendo archivos: cada `COPY` apunta a rutas que existen
(`Frontend/package.json`, `pnpm-lock.yaml`, `Frontend/`, `Backend/requirements.txt`,
`Backend/`); `packageManager` está en `Frontend/package.json` y el lockfile existe;
`Backend/wsgi.py` define `app` y `Backend/gunicorn.conf.py` existe; `render.yaml`
es YAML válido (con Ruby); `.dockerignore` no excluye nada de lo copiado
(`Backend/migrations/sql/*.sql` y `.flaskenv` sí entran).

**No validado:** que `docker build` termine (no hay Docker aquí), que corepack baje
pnpm 11.10.0 dentro de la imagen, que `pnpm install` y `tsc -b` pasen en Linux, el
tamaño de la imagen, que Render acepte `render.yaml` tal cual ni que clone los
submódulos privados. Primer paso real: construirla en una máquina con Docker, o dejar
que Render la construya en staging.

## Submódulos (Backend es privado)

`Backend/` y `Frontend/` son submódulos de la organización `Hackaton-Cursor-Utopia`
(URLs relativas en `.gitmodules`). Según la documentación de Render, lee `.gitmodules`
en la raíz y clona los submódulos con las credenciales de GitHub conectadas, así que:

- La app de GitHub de Render debe tener acceso a los **tres** repositorios
  (`RosasEternas`, `RosasEternasBackend`, `RosasEternasVistas`) en la misma organización.
- Las ramas `staging` y `produccion` del repositorio **raíz** deben apuntar a los commits
  correctos de Backend y Frontend (hacer `git add Backend Frontend` y commit allí);
  Render usa el commit registrado, no la rama `Dev-Jose`.
- Por esto el primer despliegue de staging también prueba los submódulos. Si falla el
  clonado, ver los logs de build; el plan B es una llave de despliegue (deploy key)
  de solo lectura por repositorio.
- No verificado: que Render resuelva las URLs relativas (`../RosasEternasBackend.git`);
  si no, cambiarlas a `https://github.com/Hackaton-Cursor-Utopia/...` en `.gitmodules`.

## Servicios y bases de datos

| | Staging | Producción |
|---|---|---|
| Plan | free (se duerme tras ~15 min sin tráfico) | starter (siempre encendido) |
| Rama | `staging` | `produccion` |
| Base de datos (Notion) | Neon Free | Render Postgres Basic-256mb |
| Migraciones | al arrancar (`MIGRATE_ON_START=1`, ver `deploy/arrancar.sh`) | `preDeployCommand: flask db upgrade` |
| `PEY_MAX_AMOUNT` | `5.00` fijo (demo con precios en centavos) | se captura al crear (`0.01`); ver abajo |
| API key de pey | la de staging | la de producción (una por ambiente) |

El plan free no admite `preDeployCommand` (la documentación de Render lo limita a
planes de pago), por eso staging migra al arrancar. En staging, el sueño del plan
free retrasa webhooks y la conciliación: para la prueba real, abrir antes la URL
y esperar a que responda `/api/health`.

**Las bases no están en `render.yaml`** porque crear Render Postgres genera un costo
y no es decisión del equipo todavía. Se crean a mano y su URL va en `DATABASE_URL`
(`postgresql://...`; el backend la normaliza a `postgresql+psycopg://`). Alternativa:
agregar un bloque `databases:` al Blueprint y usar `fromDatabase` en `DATABASE_URL`
(producción), y dejar solo staging en Neon. Con Neon, usar la cadena **directa**
(sin `-pooler`) para las migraciones.

## Variables

Todas las que llevan `sync: false` en `render.yaml` se capturan en Render al crear el
Blueprint: `DATABASE_URL`, `SECRET_KEY` (32+ aleatorios), `APP_ORIGIN`, `PEY_API_KEY`,
`PEY_WEBHOOK_SECRET`, `INTERNAL_TOKEN`, `ADMIN_USERNAME`, `ADMIN_PASSWORD` (10+) y
`R2_ACCOUNT_ID`, `R2_ACCESS_KEY_ID`, `R2_SECRET_ACCESS_KEY`, `R2_BUCKET`,
`R2_PUBLIC_URL` (y `PEY_MAX_AMOUNT` en producción). Ninguna va en git, Notion ni chat.
Con valor fijo en el archivo: `FLASK_ENV`, `SCHEDULER_ENABLED=1` (un solo servicio
con conciliación), `RESTOCK_ON_CANCEL=1`, `ALLOW_MANUAL_PAYMENTS=1` y
`SHOP_ALLOW_DEPOSIT=1`.

`APP_ORIGIN` es la URL pública del servicio (`https://<servicio>.onrender.com` o el
dominio propio); sin ella, o con otra, todo POST del navegador responde 403, y el
servicio no arranca en producción.

### `PEY_MAX_AMOUNT`: cuándo quitarlo

pey no tiene sandbox; el tope evita cobros reales por error. En staging se queda
siempre en `5.00`: es la demo para el jurado, con los precios reducidos a centavos
(`DataBase/sql/2026-12-13_demo_staging_centavos.sql`, solo para la base de staging) y la
tienda muestra un aviso. Basta para comprar cualquier ramo, con envío o recogiendo. En producción: empieza en `0.01`, y se cambia a `0` **solo cuando**
(1) se completó [`PRUEBA_REAL.md`](PRUEBA_REAL.md) en esa llave, incluido el QR
imprimible; (2) Miguel confirmó que su cuenta recibe el dinero, y (3) José y Miguel
acordaron abrir la venta. Se hace en el panel de Render (Environment) y reinicia el
servicio. Con `0` los cobros ya son por el monto real.

## Cargar `DataBase/seed.sql` una sola vez

El esquema lo crea Alembic (`flask db upgrade`, migraciones `0001` y `0002`). Los
datos de arranque (configuración, cliente de mostrador, catálogos y capas del ramo)
**no** los carga la migración. La imagen no lleva `DataBase/` ni `psql`, así que se
carga **desde la Mac**, después del primer despliegue (cuando las tablas ya existen):

```bash
source ~/.rosas-tools/env.sh
cd DataBase
# URL externa de la base (Render: "External Database URL"; Neon: cadena directa)
read -rs DATABASE_URL && export DATABASE_URL
psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f seed.sql
unset DATABASE_URL
```

- Hacerlo **una vez por base** (staging y producción). El script usa
  `ON CONFLICT DO NOTHING` y se detiene si detecta datos de seeds viejos, pero no
  hay razón para repetirlo.
- `seed_data.sql` (arreglos de ejemplo, precios por confirmar) **no** se carga en
  producción hasta que Miguel confirme precios y stock. Las URLs de imagen de los
  seeds apuntan al bucket R2 de desarrollo; para producción hay que cambiarlas.
- `seed_ventas_ejemplo.sql`: nunca.
- Si la base de Render requiere lista de IPs permitidas, agregar la de la Mac o usar
  el Shell del servicio de base de datos desde el panel de Render.
- Usuario de Miguel: con `ADMIN_USERNAME` y `ADMIN_PASSWORD` el backend lo crea al
  arrancar si la tabla está vacía. Después se puede quitar `ADMIN_PASSWORD`.

## Después del primer despliegue

1. `https://<servicio>/api/health` responde 200 con `db` en orden.
2. Crear el webhook en el portal de pey (`/api/webhooks/pey`) con la llave del ambiente,
   guardar `PEY_WEBHOOK_SECRET` y reiniciar.
3. Entrar a `/equipo`, probar el login y subir una foto (R2).
4. Seguir [`PRUEBA_REAL.md`](PRUEBA_REAL.md).
