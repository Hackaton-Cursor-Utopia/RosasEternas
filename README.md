# Rosas Eternas

Sistema de ventas y cobro con **CoDi** (API de pey) para Rosas Eternas, el negocio de arreglos florales de tela de Miguel Ángel. Proyecto para el hackatón de pey y Banxico.

| Fecha límite (hora CDMX) | |
|---|---|
| Postulación | 10 de diciembre de 2026, 23:59 |
| Entrega | 12 de diciembre de 2026, 23:59 |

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
| [`DataBase/`](DataBase/) | Esquema, datos de arranque, migraciones, reportes y respaldo. Guía en [DEPLOY.md](DataBase/DEPLOY.md) y cambios en [CAMBIOS.md](DataBase/CAMBIOS.md) |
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

También hay un `docker-compose.yml` en `DataBase/`, **aún sin probar**. Si se usa, corre `flask db stamp head` en lugar de `flask db upgrade`.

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

- pey **no tiene entorno de pruebas**: todo cobro es real. Deja `PEY_MAX_AMOUNT=0.01` mientras se prueba.
- `flask pey-smoke` crea un cobro real de $0.01.
- Confirma en el portal que la API key apunta a la cuenta bancaria de Miguel. La cuenta de pruebas de la documentación es de un tercero y **no devuelve los pagos**.

### Antes de cada commit

1. Revisa `git status` y que no aparezcan archivos `.env`, `credentials/`, respaldos ni exportaciones con datos de clientes.
2. No fuerces archivos ignorados con `git add -f`.
3. Si una clave llega a subirse, **revócala y genera otra**; borrarla en un commit posterior no basta.

## Estado al 3 de diciembre de 2026

| Área | Estado |
|---|---|
| Backend | 432 pruebas pasan en local |
| Frontend | Compila, conectado al backend; aplica Modern Web Guidance y usa solo pnpm |
| API key de pey | Real, ligada a la cuenta de Miguel; `flask pey-check` responde 200 |
| Cobro CoDi | Probado solo contra un pey simulado; falta un cobro real de $0.01 |
| Sin probar | pago desde app bancaria, webhook real, subida real a R2, Docker, teléfonos físicos y Safari |
| Despliegue | Pendiente (Render y Neon) |
| Tareas en Notion | David 23/32, Ernesto 12/20, Leonardo 8/23 (al 30 de noviembre) |

## Pendientes

### Siguiente paso

- [x] Recibir de Miguel las claves y comprobar la de pey con `flask pey-check`.
- [ ] Publicar el backend en una URL pública, crear el webhook en el portal de pey y guardar `PEY_WEBHOOK_SECRET`.
- [ ] Comprobar la subida de una foto a R2 desde el panel.

### Decisiones pendientes

- [ ] **José:** redondeo e IVA (incluidos anticipos, envío y pagos en revisión) y columnas del CSV.
- [ ] **José:** revisar los bounties (fecha en Notion: 30 de noviembre).
- [ ] **Miguel:** precios (12 rosas se cobran a $348 y la pantalla anterior decía $850), stock real, precio del pliego combinado (quedó desactivado), foto de Amatista y Carbón, stock al cancelar y pago manual.
- [ ] **Despliegue:** definir cómo entra el repositorio del frontend en el `Dockerfile`. El webhook necesita una URL pública.

### Riesgos que quedan

- [ ] Un doble envío con QR o pago manual puede crear dos registros si no lo frena el botón de la pantalla.
- [ ] Cualquiera puede mandar desde la tienda hasta 3 notificaciones cada 10 minutos a un número ajeno.
- [ ] Un pedido anónimo queda ligado al cliente que ya tenga ese teléfono.
- [ ] Si llega tarde un anticipo viejo, el pago posterior del saldo puede quedar en revisión.
- [ ] Una venta de mostrador no pasa a "Listo" si se cierra la pantalla antes del pago.
- [ ] El ticket aún dice "S.A.S." aunque Miguel es persona física.

### Otros pendientes

- [ ] Prueba real de $0.01 de punta a punta, incluido el webhook y el QR imprimible.
- [ ] Avisar en Notion los cambios de base de datos (v2.3) y de endpoints, con visto bueno de Ernesto, David y Leonardo.
- [ ] David: aceptar que los cobros no se reintenten ante un error 503, para no duplicarlos.
- [ ] Frontend: clientes y saldos, historial con CSV, impresión del QR, carrito del punto de venta, venta express y PWA, entre otras.
- [ ] Actualizar el diccionario de datos y el diagrama a la v2.3.

## Reglas del equipo

- Precios y totales se recalculan siempre en el servidor.
- Dinero con `Decimal` en Python y `NUMERIC(12,2)` en la base. Nunca `float`.
- Pruebas de cobro solo con $0.01.
- Ramas: `main` (producción), `staging` y `feature/nombre`, con pull request y revisión de otra persona.
