# Componentes previos y de terceros

**No existía código ni productos previos al 14 de noviembre de 2026.** Todo el código de Dulce Eternidad (antes "Rosas Eternas"), su base de datos, interfaz y documentación se escribieron durante el hackatón. Lo único anterior son las librerías, fuentes, iconos, imágenes de Docker y servicios de terceros de esta lista, que se usan tal como los publica su autor.

Las licencias son las que conocemos de cada proyecto. Donde no estamos seguros dice "ver proyecto": hay que revisarla en su repositorio.

## Backend (`Backend/requirements.txt`, Python 3.12)

| Librería | Versión | Para qué | Licencia |
|---|---|---|---|
| Flask | 3.1.3 | Servidor web y API | BSD-3-Clause |
| Flask-SQLAlchemy | 3.1.1 | Integración de SQLAlchemy con Flask | BSD-3-Clause |
| Flask-Migrate | 4.1.0 | Migraciones desde Flask | MIT |
| Flask-Limiter | 4.1.1 | Límite de peticiones | MIT |
| SQLAlchemy | 2.1.9 | ORM | MIT |
| alembic | 1.20.1 | Migraciones de la base | MIT |
| psycopg (binary) | 3.3.9 | Conexión a PostgreSQL | LGPL-3.0 |
| pydantic | 2.14.4 | Validación de entradas | MIT |
| gunicorn | 27.0.1 | Servidor de producción | MIT |
| python-dotenv | 1.2.4 | Lectura de `.env` en local | BSD-3-Clause |
| requests | 2.34.2 | Llamadas HTTP | Apache-2.0 |
| standardwebhooks | 1.3.0 | Verificar la firma de los webhooks de pey | MIT |
| APScheduler | 3.11.3 | Tareas programadas (conciliación) | MIT |
| boto3 | 1.44.9 | Cliente S3 para Cloudflare R2 | Apache-2.0 |
| Pillow | 13.0.0 | Imágenes de vista previa al compartir | MIT-CMU (HPND) |
| tzdata | 2026.6 | Zonas horarias | Apache-2.0 |

Solo para pruebas (`Backend/requirements-dev.txt`): pytest 9.2.0 (MIT) y pytest-env 1.8.7 (MIT).
Utilidades de `DataBase/requirements.txt`: psycopg (arriba) y Werkzeug (BSD-3-Clause).

## Frontend (`Frontend/package.json`, solo pnpm)

| Paquete | Versión | Para qué | Licencia |
|---|---|---|---|
| react / react-dom | ^19.3.1 | Interfaz | MIT |
| react-router-dom | ^7.18.6 | Rutas | MIT |
| qrcode.react | ^4.2.0 | Dibujar los QR | ISC |
| tailwindcss y @tailwindcss/vite | ^4.3.5 | Estilos | MIT |
| vite | ^8.3.6 | Compilador y servidor de desarrollo | MIT |
| @vitejs/plugin-react | ^6.1.2 | React en Vite | MIT |
| vite-plugin-pwa | ^2.0.0 | App instalable y service worker | MIT |
| workbox-window | ^7.4.1 | Registro del service worker | MIT |
| typescript | ~7.0.2 | Tipos | Apache-2.0 |
| oxlint | ^1.90.0 | Revisión de código | MIT |
| @types/node, @types/react, @types/react-dom | ver `package.json` | Tipos de TypeScript | MIT |

Sus dependencias indirectas quedan fijadas en `Frontend/pnpm-lock.yaml`; cada una conserva su propia licencia (ver proyecto).

## Fuentes e iconos

| Recurso | Dónde se usa | Licencia |
|---|---|---|
| Playfair Display (Google Fonts) | Títulos de la tienda y del panel (`Frontend/index.html`, `equipo.html`) | SIL Open Font License 1.1 |
| Plus Jakarta Sans (Google Fonts) | Texto de la tienda y del panel | SIL Open Font License 1.1 |
| Material Symbols Outlined (Google) | Iconos de toda la interfaz | Apache-2.0 |
| DejaVu Sans (paquete `fonts-dejavu-core` de Debian) | Texto de las imágenes de vista previa al compartir (`Dockerfile`) | Licencia libre de DejaVu y Bitstream Vera (ver proyecto) |
| Logo de pey \| CoDi (`Frontend/public/brand/pey-codi.svg`) | Pantalla de pago de la tienda, para indicar el medio de cobro | Marcas de pey y de CoDi (Banco de México); se usan solo para identificar el medio de pago |

Las fuentes de Google se cargan desde `fonts.googleapis.com` al abrir la página; no se copian al repositorio.

## Imágenes base de Docker

| Imagen | Dónde | Licencia |
|---|---|---|
| `node:22-slim` | Compilar el frontend (`Dockerfile`) | Node.js: MIT; la imagen incluye Debian (licencias de cada paquete) |
| `python:3.12-slim` | Servir el backend (`Dockerfile`, `Backend/Dockerfile`) | Python: PSF License; la imagen incluye Debian |
| `node:22-alpine` | Compilar el frontend (`Backend/Dockerfile`) | Node.js: MIT; la imagen incluye Alpine Linux (ver proyecto) |
| `postgres:16` | Base de datos local (`DataBase/docker-compose.yml`, `Backend/docker-compose.yml`) | PostgreSQL License |
| `dpage/pgadmin4` | Administrador de la base en local (`DataBase/docker-compose.yml`) | PostgreSQL License (ver proyecto) |

## Servicios externos

| Servicio | Para qué | Condiciones |
|---|---|---|
| pey (api.pey.mx) | Cobros CoDi: QR, solicitudes de pago y webhooks. No tiene entorno de pruebas | Servicio comercial; términos de pey |
| Render | Alojamiento de staging y producción | Servicio comercial; términos de Render |
| Neon | Base PostgreSQL de staging | Servicio comercial (plan gratuito); términos de Neon |
| Cloudflare R2 | Fotos de productos y capas del Taller 3D | Servicio comercial; términos de Cloudflare |
| GitHub | Repositorios y submódulos | Servicio comercial; términos de GitHub |
| Google Fonts | Entrega de las fuentes de arriba | Ver términos de Google Fonts |

Las fotos de los ramos y las capas del Taller viven en Cloudflare R2 (scripts y CSV en `CloudFlareR2/`); su autoría no está registrada en este repositorio: confirmarla con el equipo antes de la entrega.
