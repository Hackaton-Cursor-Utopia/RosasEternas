# Rosas Eternas · rama `staging`

> **Esta es la rama de pruebas.** Lo que está aquí se despliega solo en Render, en <https://rosas-eternas-staging.onrender.com>, para probar el sistema funcionando antes de pasarlo a producción. Es una **demo para el jurado**: los cobros son reales, pero los precios van reducidos a centavos (`DataBase/sql/2026-12-13_demo_staging_centavos.sql`) y el tope por cobro es de $5.00 (`PEY_MAX_AMOUNT`). Los precios reales están en <https://dulce-eternidad.onrender.com>.
>
> | Rama | Para qué |
> |---|---|
> | `produccion` | Sistema en producción (el negocio real) en <https://dulce-eternidad.onrender.com/tienda> |
> | `staging` | Pruebas con el sistema desplegado (esta rama) |
> | `Dev-Jose` | Desarrollo; se sube a `staging` para probar |
> | `main` | Solo la estructura inicial del repositorio |

Sistema de ventas y cobro con **CoDi** (API de pey) para Rosas Eternas, el negocio de arreglos florales de tela de Miguel Ángel. Proyecto para el hackatón de pey y Banxico.

| Fecha límite (hora CDMX) | |
|---|---|
| Postulación | 15 de diciembre de 2026, 23:59 |
| Entrega | 15 de diciembre de 2026, 23:59 |

**Stack:** React + Vite (TypeScript), Flask, PostgreSQL 16, Cloudflare R2 (fotos) y Render (despliegue).

## Equipo

| Persona | Responsabilidad |
|---|---|
| José | R2, despliegue, contabilidad y coordinación |
| Miguel | Negocio, cuentas de pey y catálogo |
| David | Backend (Flask) |
| Leonardo | Frontend (React) |
| Ernesto | Base de datos y contrato entre vistas y lógica |

## Repositorios

El proyecto está dividido en tres repositorios de la organización `Hackaton-Cursor-Utopia`. `Backend/` y `Frontend/` son **submódulos** de este: aquí solo se guarda a qué commit apunta cada uno, y su código vive en su propio repositorio.

| Carpeta | Repositorio | Visibilidad al 3-dic | Contenido |
|---|---|---|---|
| `.` | `RosasEternas` | Privado | Base de datos, scripts de R2 y documentos |
| `Backend/` | `RosasEternasBackend` | Privado | API Flask |
| `Frontend/` | `RosasEternasVistas` | **Público** | App React |

> **El código vigente está en la rama `Dev-Jose`** de los tres repositorios. Los submódulos siguen esa rama; `main` de Backend y Frontend todavía no tiene estos cambios.

```bash
git clone --recurse-submodules -b Dev-Jose git@github.com:Hackaton-Cursor-Utopia/RosasEternas.git
cd RosasEternas
git -C Backend switch Dev-Jose
git -C Frontend switch Dev-Jose
```

Si ya tenías el repositorio raíz clonado:

```bash
git switch Dev-Jose && git pull
git submodule update --init
```

`--recurse-submodules` y `submodule update` dejan cada submódulo en el commit guardado aquí, sin rama activa; el `switch` de arriba lo pone en `Dev-Jose` para trabajar.

**Cómo se actualizan:** cada cambio se hace, se confirma y se sube dentro de `Backend/` o `Frontend/` (en su repositorio). Después, desde la raíz, se registra el nuevo commit del submódulo:

```bash
git add Backend Frontend
git commit -m "chore: actualiza submódulos"
git push
```

En `Backend`, los archivos pasaron de `backend/` a la raíz del repositorio; al juntar ramas anteriores puede haber conflictos.

### Contenido de este repositorio

| Ruta | Qué hay |
|---|---|
| [`DataBase/`](DataBase/) | Esquema, datos de arranque, migraciones, reportes y respaldo. Guía en [DEPLOY.md](DataBase/DEPLOY.md) y cambios en [CAMBIOS.md](DataBase/CAMBIOS.md). Diccionario de datos vigente: `Diccionario_de_Datos_Dulce_Eternidad_v2.3.docx` (la v2.2 se conserva; el diagrama `.png` sigue en v2.2) |
| [`docs/`](docs/) | [DESPLIEGUE.md](docs/DESPLIEGUE.md) (Render, submódulos, variables, carga del seed) y [PRUEBA_REAL.md](docs/PRUEBA_REAL.md) (guía de la prueba de $0.01) |
| `Dockerfile`, `.dockerignore`, `render.yaml` | Imagen única (front con pnpm + Flask) y Blueprint de Render con staging y producción. **Sin probar:** no se ha construido ni desplegado |
| [`CloudFlareR2/`](CloudFlareR2/) | Scripts de subida de imágenes, fotos y CSV con las URLs públicas |
| [`Notion/`](Notion/) | Exportación de la página del proyecto (foto fija; lo vigente está en Notion) |

`DataBase/schema_v2.2.sql` es el esquema vigente: conserva el nombre e incluye los cambios marcados `-- v2.3:`.

## Levantar en local

Requisitos: Python 3.12, Node 22.13 o superior, pnpm 11 y PostgreSQL 16 en el puerto 5433 (usuario y contraseña de desarrollo `rosas`, base `rosas_eternas`; para las pruebas, `rosas_eternas_test`).

**Backend** (puerto 8080):

```bash
cd Backend
python -m venv .venv && source .venv/bin/activate
pip install -r requirements-dev.txt
cp -n .env.example .env
```

En `.env` deja `FLASK_ENV=development` y llena `SECRET_KEY`, `DATABASE_URL` (`postgresql+psycopg://rosas:rosas@127.0.0.1:5433/rosas_eternas`) y `APP_ORIGIN=http://localhost:5173`. Después:

```bash
flask db upgrade
psql "postgresql://rosas:rosas@127.0.0.1:5433/rosas_eternas" -f ../DataBase/seed.sql -f ../DataBase/seed_data.sql
flask create-user miguel
python wsgi.py
```

**Frontend** (en otra terminal, desde la raíz):

```bash
cd Frontend
pnpm install --frozen-lockfile
pnpm dev
```

- Tienda: <http://localhost:5173>
- Panel del vendedor: <http://localhost:5173/equipo>
- Pruebas: `python -m pytest` en `Backend/` (borra la base de pruebas en cada corrida); `pnpm build` y `pnpm lint` en `Frontend/`.
- Detalle de la API: `Backend/docs/API.md`.

También hay un `docker-compose.yml` en `DataBase/`, **aún sin probar**. La imagen de despliegue (`Dockerfile` en la raíz) se construye con `docker build -t rosas-eternas .` desde la raíz con los submódulos clonados; tampoco se ha probado. Si se usa, corre `flask db stamp head` en lugar de `flask db upgrade`.

## Claves y secretos

**Ninguna clave va en git, Notion, WhatsApp ni en un chat.** Se comparten por un gestor de contraseñas u otro medio seguro, y viven solo en `Backend/.env` (local) o en las variables de entorno de Render.

| Variable | De dónde sale |
|---|---|
| `PEY_API_KEY` | Portal de pey, sección Desarrollador (una para staging y otra para producción) |
| `PEY_WEBHOOK_SECRET` | Portal de pey, al crear el webhook de cada API key (necesita una URL pública) |
| `R2_ACCOUNT_ID`, `R2_ACCESS_KEY_ID`, `R2_SECRET_ACCESS_KEY`, `R2_BUCKET`, `R2_PUBLIC_URL` | Cuenta de Cloudflare R2 |
| `ADMIN_PASSWORD` | La elige el equipo (10 caracteres o más) |

Al recibir la llave de pey, pégala en `Backend/.env` y compruébala. El comando solo consulta, no cobra:

```bash
cd Backend && flask pey-check
```

### Antes de cobrar

- pey **no tiene entorno de pruebas**: todo cobro es real. Staging (demo con precios en centavos) usa `PEY_MAX_AMOUNT=5.00`; producción empieza en `0.01` mientras se prueba.
- `flask pey-smoke` crea un cobro real de $0.01.
- Confirma en el portal que la API key apunta a la cuenta bancaria de Miguel. La cuenta de pruebas de la documentación es de un tercero y **no devuelve los pagos**.

### Antes de cada commit

1. Revisa `git status` y que no aparezcan archivos `.env`, `credentials/`, respaldos ni exportaciones con datos de clientes.
2. No fuerces archivos ignorados con `git add -f`.
3. Si una clave llega a subirse, **revócala y genera otra**; borrarla en un commit posterior no basta.

## Estado al 6 de diciembre de 2026

| Área | Estado |
|---|---|
| Backend | 484 pruebas pasan en local |
| Frontend | Compila, conectado al backend; aplica Modern Web Guidance y usa solo pnpm. Ya tiene punto de venta con carrito, venta express, clientes y saldos, historial con CSV e impresión de QR |
| API key de pey | Real, ligada a la cuenta de Miguel; `flask pey-check` responde 200 |
| Cobro CoDi | Cobro real de $0.01 con QR en staging: llegó a la cuenta de Miguel y la conciliación marcó la venta pagada. Falta crear el webhook y los demás casos de `docs/PRUEBA_REAL.md` |
| Sin probar | push real, QR imprimible pagado dos veces, subida real a R2 en staging, teléfonos físicos y Safari |
| Despliegue | Staging en Render (`rosas-eternas-staging.onrender.com`, rama `staging`) con base en Neon. Producción en <https://dulce-eternidad.onrender.com> (rama `produccion`) |
| Tareas en Notion | Ver la página del proyecto; el revisor las actualiza tras cada entrega |
