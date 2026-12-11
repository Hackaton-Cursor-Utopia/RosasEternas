# Rosas Eternas - imagen única de producción y staging.
# Contexto de build = la RAÍZ del repositorio RosasEternas, con los submódulos
# Backend/ y Frontend/ ya clonados (git submodule update --init):
#
#   docker build -t rosas-eternas .
#
# Etapa 1: compila Frontend/ (React + Vite) SOLO con pnpm. Corepack lee la versión
#          exacta del campo "packageManager" de Frontend/package.json (sin npm).
# Etapa 2: Flask + gunicorn (1 worker, varios hilos: ver Backend/gunicorn.conf.py),
#          que además sirve el build del front (FRONTEND_DIST_DIR).
#
# Las variables VITE_* quedan visibles en el navegador: aquí nunca van secretos.

# --- Etapa 1: frontend ---
FROM node:22-slim AS frontend-build
# Sin esto el front podría usar datos de demostración.
ARG VITE_USE_MOCKS=false
ARG VITE_WHATSAPP=
ENV CI=true
WORKDIR /build

# Falla con un mensaje claro si el submódulo Frontend/ no se clonó.
COPY Frontend/package.json Frontend/pnpm-lock.yaml ./
RUN corepack enable \
    && corepack install \
    && pnpm --version \
    && pnpm install --frozen-lockfile

COPY Frontend/ ./
RUN { [ -n "$VITE_WHATSAPP" ] || unset VITE_WHATSAPP; } \
    && VITE_USE_MOCKS="$VITE_USE_MOCKS" pnpm run build \
    && test -f dist/index.html && test -f dist/equipo.html

# --- Etapa 2: backend ---
FROM python:3.12-slim AS backend
WORKDIR /app

# DejaVu: fuente con acentos y ñ para las imágenes de vista previa al compartir.
RUN apt-get update \
    && apt-get install -y --no-install-recommends fonts-dejavu-core \
    && rm -rf /var/lib/apt/lists/*

COPY Backend/requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# Backend/ completo (app, migrations con sus .sql, wsgi.py, gunicorn.conf.py,
# .flaskenv). Lo que sobra lo filtra .dockerignore.
COPY Backend/ .
COPY --from=frontend-build /build/dist ./frontend_dist
COPY --chmod=755 deploy/arrancar.sh /usr/local/bin/arrancar

ENV FLASK_ENV=production \
    FLASK_APP=app \
    PYTHONUNBUFFERED=1 \
    FRONTEND_DIST_DIR=/app/frontend_dist

RUN useradd --system --no-create-home app
USER app

# Render define PORT (10000 por omisión); en local gunicorn.conf.py usa 8000.
EXPOSE 8000

# Migraciones: preDeployCommand en producción; MIGRATE_ON_START=1 en staging
# (ver deploy/arrancar.sh y render.yaml). No hace falta "Docker Command" en Render.
CMD ["arrancar"]
