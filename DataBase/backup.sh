#!/usr/bin/env bash
# Respaldo de la base Rosas Eternas con pg_dump (SQL plano).
#
# Uso:   ./backup.sh [archivo_salida]
# Base:  DATABASE_URL (Render o Neon), o bien DB_HOST, DB_PORT, DB_NAME, DB_USER
#        y PGPASSWORD (por defecto, la base local de docker-compose).
# Salida por defecto: respaldos/backup_rosas_eternas_AAAAMMDD_HHMMSS.sql
#
# El respaldo tiene datos de clientes y hashes de contraseñas: no subirlo a git
# ni compartirlo por chat.
set -euo pipefail
umask 077

DIR="$(cd "$(dirname "$0")" && pwd)"
OUT="${1:-$DIR/respaldos/backup_rosas_eternas_$(date +%Y%m%d_%H%M%S).sql}"

if [ -n "${DATABASE_URL:-}" ]; then
  # pg_dump no entiende el prefijo de SQLAlchemy (postgresql+psycopg://)
  ORIGEN="$(printf '%s' "$DATABASE_URL" | sed -E 's#^postgres(ql)?(\+[a-z0-9]+)?://#postgresql://#')"
  # La contraseña pasa por PGPASSWORD para que no se vea en la lista de procesos.
  CON_CLAVE='^postgresql://([^:@/?]*):([^@/?]*)@(.*)$'
  if [[ "$ORIGEN" =~ $CON_CLAVE ]]; then
    USUARIO="${BASH_REMATCH[1]}"; CLAVE="${BASH_REMATCH[2]}"; RESTO="${BASH_REMATCH[3]}"
    CLAVE="${CLAVE//\\/\\\\}"                          # protege barras invertidas
    export PGPASSWORD="$(printf '%b' "${CLAVE//\%/\\x}")"   # decodifica %XX
    ORIGEN="postgresql://${USUARIO}@${RESTO}"
  fi
  # Lo que va como argumento debe ser una URL con a lo más un '@', el que sigue al
  # usuario. Cualquier otra forma puede llevar un trozo de la contraseña: se detiene.
  SEGURA='^postgresql://([^:@/?]*@)?[^@]*$'
  EN_PARAMETRO='[?&]password='
  if [[ ! "$ORIGEN" =~ $SEGURA || "$ORIGEN" =~ $EN_PARAMETRO ]]; then
    echo "No se hizo el respaldo: no pude separar la contraseña de DATABASE_URL." >&2
    echo "Usa postgresql://usuario:clave@host:puerto/base y codifica en la clave" >&2
    echo "@ como %40, / como %2F, ? como %3F y % como %25 (sin ?password=)." >&2
    exit 1
  fi
  CONEXION=(-d "$ORIGEN")
  DESCRIPCION="DATABASE_URL"
else
  DB_HOST="${DB_HOST:-localhost}"
  DB_PORT="${DB_PORT:-5433}"
  DB_NAME="${DB_NAME:-rosas_eternas}"
  DB_USER="${DB_USER:-rosas}"
  export PGPASSWORD="${PGPASSWORD:-rosas}"
  CONEXION=(-h "$DB_HOST" -p "$DB_PORT" -U "$DB_USER" -d "$DB_NAME")
  DESCRIPCION="$DB_NAME en $DB_HOST:$DB_PORT"
fi

mkdir -p "$(dirname "$OUT")"
# Se escribe aparte y se renombra al final: un respaldo a medias no queda con nombre válido.
trap 'rm -f "$OUT.parcial"' EXIT
pg_dump "${CONEXION[@]}" --no-owner --no-privileges --clean --if-exists -f "$OUT.parcial"
mv "$OUT.parcial" "$OUT"

echo "Respaldo creado de $DESCRIPCION: $OUT ($(wc -c < "$OUT" | tr -d ' ') bytes)"
echo "Para comprobar que se puede restaurar: $DIR/probar_respaldo.sh \"$OUT\""
