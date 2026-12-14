-- Rosas Eternas: actualiza una base que ya tiene la v2.4 a la v2.5.
-- Solo agrega una columna nula; se puede ejecutar más de una vez.
-- Uso: psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f migraciones/v2.4_a_v2.5.sql
-- En una base nueva NO se usa: schema_v2.2.sql ya incluye este cambio.

BEGIN;

ALTER TABLE detallepedido ADD COLUMN IF NOT EXISTS imagenurl VARCHAR(500);  -- v2.5: foto opcional de la venta express

COMMIT;
