#!/usr/bin/env bash
# Restaura un respaldo en una base temporal LOCAL y la revisa. Al terminar la borra.
#
# Uso: ./probar_respaldo.sh archivo.sql [nombre_base_origen_local]
#
# Con el segundo argumento compara contra esa base del mismo servidor local:
# estructura, secuencias y contenido de cada tabla (solo es válido si la base
# no cambió desde el respaldo).
#
# Servidor local: DB_HOST (127.0.0.1), DB_PORT (5433), DB_USER (rosas), PGPASSWORD.
set -euo pipefail

ARCHIVO="${1:?Uso: ./probar_respaldo.sh archivo.sql [base_origen]}"
ORIGEN="${2:-}"
[ -f "$ARCHIVO" ] || { echo "No existe $ARCHIVO" >&2; exit 1; }

export PGHOST="${DB_HOST:-127.0.0.1}" PGPORT="${DB_PORT:-5433}" PGUSER="${DB_USER:-rosas}"
export PGPASSWORD="${PGPASSWORD:-rosas}" PGTZ=UTC
case "$PGHOST" in
  127.0.0.1|localhost|::1) ;;
  *) echo "La prueba de restauración solo corre en un servidor local." >&2; exit 1 ;;
esac

TEMP="db_restore_$(date +%Y%m%d%H%M%S)_$$"
TRABAJO="$(mktemp -d)"
createdb "$TEMP"
trap 'dropdb --if-exists "$TEMP"; rm -rf "$TRABAJO"' EXIT

psql -X -q -v ON_ERROR_STOP=1 -d "$TEMP" -f "$ARCHIVO" > /dev/null
echo "Restaurado sin errores en la base temporal $TEMP"

# tabla | filas | huella del contenido, y valor actual de cada secuencia
resumen() {
  psql -X -At -v ON_ERROR_STOP=1 -d "$1" <<'SQL'
-- \gexec ejecuta una consulta de conteo y huella por cada tabla
SELECT format(
    'SELECT %L || '' | '' || count(*) || '' filas | '' || md5(coalesce(string_agg(t::text, ''|'' ORDER BY t::text), '''')) FROM public.%I t',
    table_name, table_name)
FROM information_schema.tables
WHERE table_schema = 'public' AND table_type = 'BASE TABLE'
ORDER BY table_name
\gexec
SELECT 'secuencia ' || sequencename || ' | ' || coalesce(last_value::text, 'sin usar')
FROM pg_sequences WHERE schemaname = 'public' ORDER BY sequencename;
SQL
}

resumen "$TEMP" > "$TRABAJO/restaurada.txt"
grep -v '^secuencia ' "$TRABAJO/restaurada.txt" | awk -F' [|] ' '{print "  " $1 ": " $2}'

if [ -n "$ORIGEN" ]; then
  resumen "$ORIGEN" > "$TRABAJO/origen.txt"
  diff "$TRABAJO/origen.txt" "$TRABAJO/restaurada.txt" \
    || { echo "FALLO: los datos restaurados difieren del origen." >&2; exit 1; }
  # Al restaurar, Postgres reescribe los CHECK con otros casts y paréntesis
  # (misma regla): se quitan antes de comparar. Las líneas \restrict de pg_dump
  # llevan un token aleatorio y también se descartan.
  for base in "$ORIGEN" "$TEMP"; do
    pg_dump --schema-only --no-owner --no-privileges -d "$base" | grep -v '^\\' \
      | sed -E 's/::(character varying|text)(\[\])?//g; s/[()]//g' > "$TRABAJO/$base.schema"
  done
  diff "$TRABAJO/$ORIGEN.schema" "$TRABAJO/$TEMP.schema" \
    || { echo "FALLO: la estructura restaurada difiere del origen." >&2; exit 1; }
  echo "Igual que $ORIGEN: estructura, secuencias y contenido."
fi
echo "PRUEBA DE RESTAURACIÓN CORRECTA"
