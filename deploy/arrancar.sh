#!/bin/sh
# Arranque del contenedor. Con MIGRATE_ON_START=1 aplica las migraciones antes de
# levantar gunicorn (staging en el plan free, que no admite preDeployCommand).
# En producción las migraciones van en el preDeployCommand de Render.
set -e

if [ "${MIGRATE_ON_START:-0}" = "1" ]; then
    echo "Aplicando migraciones (flask db upgrade)..."
    flask db upgrade
fi

exec gunicorn -c gunicorn.conf.py wsgi:app
