-- 2026-12-13: una sola sucursal para recoger, "Local Dulce Eternidad (UPIICSA)".
-- Ejecutar a mano en staging y en produccion (NO es una migracion Alembic):
--   psql "$URL_STAGING"    -f DataBase/sql/2026-12-13_sucursal_upiicsa.sql
--   psql "$URL_PRODUCCION" -f DataBase/sql/2026-12-13_sucursal_upiicsa.sql
--
-- Pedidos y ventas apuntan a sucursales (pedidos.ridsucursalrecoger, etc.), asi que NO se
-- borra nada: la primera fila se renombra, y las demas se desactivan (activo = FALSE).
-- El punto exacto y el horario se confirman por WhatsApp: horario queda NULL.
-- Idempotente: se puede correr varias veces con el mismo resultado.

BEGIN;

-- 1. Si ya existe la sucursal nueva (por ejemplo, de una corrida anterior), se reactiva y se
--    corrigen sus datos. Si no existe, se renombra la sucursal activa mas antigua; si no hay
--    ninguna, se inserta.
DO $$
DECLARE
    v_id INTEGER;
BEGIN
    SELECT ridsucursal INTO v_id
    FROM sucursales
    WHERE nombre = 'Local Dulce Eternidad (UPIICSA)'
    ORDER BY ridsucursal
    LIMIT 1;

    IF v_id IS NULL THEN
        SELECT ridsucursal INTO v_id
        FROM sucursales
        ORDER BY activo DESC, puntorecoleccion DESC, ridsucursal
        LIMIT 1;
    END IF;

    IF v_id IS NULL THEN
        INSERT INTO sucursales (nombre, direccion, horario, puntorecoleccion, activo)
        VALUES ('Local Dulce Eternidad (UPIICSA)',
                'Av. Té 950, Col. Granjas México, Iztacalco, C.P. 08400',
                NULL, TRUE, TRUE);
    ELSE
        UPDATE sucursales
        SET nombre = 'Local Dulce Eternidad (UPIICSA)',
            direccion = 'Av. Té 950, Col. Granjas México, Iztacalco, C.P. 08400',
            horario = NULL,
            puntorecoleccion = TRUE,
            activo = TRUE
        WHERE ridsucursal = v_id;

        -- 2. Cualquier otra sucursal (Atelier Coyoacán, Condesa...) se desactiva, no se borra.
        UPDATE sucursales
        SET activo = FALSE,
            puntorecoleccion = FALSE
        WHERE ridsucursal <> v_id
          AND (activo OR puntorecoleccion);
    END IF;
END $$;

-- 3. Verificacion: debe haber exactamente una fila activa.
SELECT ridsucursal, nombre, direccion, horario, puntorecoleccion, activo
FROM sucursales
ORDER BY activo DESC, ridsucursal;

COMMIT;
