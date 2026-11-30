-- Convierte los datos que cargaron los seeds ANTERIORES (v2.2) a los actuales.
-- Solo hace falta en una base donde se corrió el seed.sql o seed_data.sql viejo.
--
-- Orden: respaldo, v2.2_a_v2.3.sql, ESTE archivo, seed.sql, seed_data.sql.
--   psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f migraciones/convertir_seed_v2.2.sql
--
-- No borra filas con datos: renombra o desactiva, así que los pedidos y productos
-- que apunten a ellas siguen igual. Lo único que borra es el catálogo vacío
-- 'ColoresRosa' si ya existe 'ColoresRosas'. Solo toca valores que siguen
-- idénticos a los del seed viejo. Se puede ejecutar más de una vez.

BEGIN;

-- 1) Nombre del catálogo de colores
UPDATE catalogomaestro
SET nombrecatalogo = 'ColoresRosas', descripcion = 'Color de las rosas'
WHERE nombrecatalogo = 'ColoresRosa'
  AND NOT EXISTS (SELECT 1 FROM catalogomaestro WHERE nombrecatalogo = 'ColoresRosas');

DELETE FROM catalogomaestro m
WHERE m.nombrecatalogo = 'ColoresRosa'
  AND NOT EXISTS (SELECT 1 FROM catalogodescriptivo d WHERE d.ridcatalogo = m.ridcatalogo);

-- 2) Opciones con clave vieja. clave_nueva NULL = no tiene equivalente.
CREATE TEMP TABLE conv (
    catalogo TEXT, clave_vieja TEXT, clave_nueva TEXT,
    nombre_viejo TEXT, nombre_nuevo TEXT, hex_viejo TEXT, hex_nuevo TEXT
) ON COMMIT DROP;

INSERT INTO conv VALUES
    ('Colecciones', 'clasicos-eternos', 'clasicos', NULL, NULL, NULL, NULL),
    ('Colecciones', 'ramos-gigantes', 'gigantes', NULL, NULL, NULL, NULL),
    ('Colecciones', 'cajas-acrilicas', 'cajas', NULL, NULL, NULL, NULL),
    ('Colecciones', 'toques-coreanos', 'coreanos', NULL, NULL, NULL, NULL),
    ('Listones', 'vino-tinto-real', 'vino-tinto', 'Vino Tinto Real', 'Vino Tinto', '#7C2343', '#6b1d2f'),
    ('Papeles', 'marfil-mate', 'marfil', 'Marfil Mate Texturizado', 'Traslúcido Marfil', NULL, '#f5efe6'),
    ('Papeles', 'negro-imperial', 'negro', 'Negro Imperial con Filo Plata', 'Negro Imperial', NULL, '#18181b'),
    ('Papeles', 'traslucido-borde-dorado', NULL, NULL, NULL, NULL, NULL),
    ('Extras', 'corona-perlas', 'perlas', NULL, NULL, NULL, NULL),
    ('Extras', 'mariposas-3d', 'mariposas', NULL, NULL, NULL, NULL),
    ('Extras', 'micro-led', 'led', NULL, NULL, NULL, NULL);

-- Si la clave nueva todavía no existe, la fila vieja se renombra (conserva su id)
UPDATE catalogodescriptivo d
SET clave = c.clave_nueva,
    nombreitem = CASE WHEN d.nombreitem = c.nombre_viejo THEN c.nombre_nuevo ELSE d.nombreitem END,
    valorhex = CASE WHEN d.valorhex IS NOT DISTINCT FROM c.hex_viejo
                    THEN COALESCE(c.hex_nuevo, d.valorhex) ELSE d.valorhex END
FROM conv c
JOIN catalogomaestro m ON m.nombrecatalogo = c.catalogo
WHERE d.ridcatalogo = m.ridcatalogo
  AND d.clave = c.clave_vieja
  AND c.clave_nueva IS NOT NULL
  AND NOT EXISTS (SELECT 1 FROM catalogodescriptivo n
                  WHERE n.ridcatalogo = m.ridcatalogo AND n.clave = c.clave_nueva);

-- Las que quedaron con clave vieja (duplicadas o sin equivalente) se desactivan
UPDATE catalogodescriptivo d
SET activo = FALSE
FROM conv c
JOIN catalogomaestro m ON m.nombrecatalogo = c.catalogo
WHERE d.ridcatalogo = m.ridcatalogo
  AND d.clave = c.clave_vieja
  AND d.activo;

-- 3) Colores e íconos viejos en claves que no cambiaron
UPDATE catalogodescriptivo d
SET valorhex = v.nuevo
FROM catalogomaestro m,
     (VALUES ('rosa-pastel', '#F4A7B9', '#f4a6b8'),
             ('rojo-carmin', '#BA1A1A', '#c81d25'),
             ('negro-satinado', '#1A1C1B', '#1f1f1f')) AS v(clave, viejo, nuevo)
WHERE m.ridcatalogo = d.ridcatalogo AND m.nombrecatalogo = 'Listones'
  AND d.clave = v.clave AND d.valorhex = v.viejo;

UPDATE catalogodescriptivo d
SET icono = v.nuevo
FROM catalogomaestro m,
     (VALUES ('san-valentin', 'heart', 'favorite'),
             ('navidad', 'tree', 'forest'),
             ('aniversarios', 'rings', 'celebration')) AS v(clave, viejo, nuevo)
WHERE m.ridcatalogo = d.ridcatalogo AND m.nombrecatalogo = 'Ocasiones'
  AND d.clave = v.clave AND d.icono = v.viejo;

-- El seed viejo no ponía ícono a los extras
UPDATE catalogodescriptivo d
SET icono = v.icono
FROM catalogomaestro m,
     (VALUES ('perlas', 'flare'), ('mariposas', 'auto_awesome'), ('led', 'lightbulb')) AS v(clave, icono)
WHERE m.ridcatalogo = d.ridcatalogo AND m.nombrecatalogo = 'Extras'
  AND d.clave = v.clave AND d.icono IS NULL;

-- 4) Productos ficticios (imagen r2.example.com): se desactivan y liberan el SKU
UPDATE productos
SET sku = 'ANT-' || sku, activo = FALSE
WHERE sku ~ '^DE-00[1-9]$'
  AND imageurl = 'https://r2.example.com/products/' || sku || '.webp';

-- 5) Ventas ficticias DE-EJEMPLO-1 y 2: se cancelan junto con sus pagos para que
--    no cuenten en saldos, reportes ni contabilidad. Si alguna ya tiene un cobro
--    con datos de pey, no se toca.
CREATE TEMP TABLE conv_ventas ON COMMIT DROP AS
SELECT p.ridpedido
FROM pedidos p
WHERE (p.folio, p.tokenseguimiento) IN (('DE-EJEMPLO-1', 'tok-ejemplo-1'),
                                        ('DE-EJEMPLO-2', 'tok-ejemplo-2'))
  AND NOT EXISTS (SELECT 1 FROM pagos g
                  WHERE g.ridpedido = p.ridpedido
                    AND (g.peytransactionid IS NOT NULL OR g.codiqrid IS NOT NULL));

UPDATE pagos
SET estado = 'Cancelado',
    nota = COALESCE(nota || ' | ', '') || 'Pago ficticio del seed anterior'
WHERE ridpedido IN (SELECT ridpedido FROM conv_ventas) AND estado <> 'Cancelado';

UPDATE pedidos
SET estadopedido = 'Cancelado',
    canceladoen = CURRENT_TIMESTAMP,
    motivocancelacion = 'Venta ficticia del seed anterior',
    montopagado = 0, saldo = total, estadopago = 'pending', liquidadoen = NULL
WHERE ridpedido IN (SELECT ridpedido FROM conv_ventas) AND estadopedido <> 'Cancelado';

-- 6) Sucursal de ejemplo repetida y sin dirección
UPDATE sucursales s
SET direccion = 'Av. Francisco Sosa #124'
WHERE s.nombre = 'Atelier Coyoacán (Matriz)' AND s.direccion = 'CDMX'
  AND s.ridsucursal = (SELECT MIN(ridsucursal) FROM sucursales
                       WHERE nombre = 'Atelier Coyoacán (Matriz)');

UPDATE sucursales
SET activo = FALSE, puntorecoleccion = FALSE
WHERE nombre = 'Atelier Coyoacán (Matriz)' AND direccion = 'CDMX';

-- 7) Teléfono y correo inventados de Miguel. El usuario 'miguel' con hash de
--    marcador lo arregla crear_usuario.py.
UPDATE sujetos
SET telefono = NULL, email = NULL
WHERE telefono = '5512345678' AND email = 'miguel@rosaseternas.local';

COMMIT;

-- Pendientes que una persona debe revisar (lo normal es que salga vacío o 'miguel')
SELECT 'venta ficticia con datos de pey' AS revisar, folio AS dato
FROM pedidos
WHERE tokenseguimiento IN ('tok-ejemplo-1', 'tok-ejemplo-2') AND estadopedido <> 'Cancelado'
UNION ALL
SELECT 'producto con imagen de ejemplo activo', sku
FROM productos WHERE activo AND imageurl LIKE 'https://r2.example.com/%'
UNION ALL
SELECT 'usuario sin contraseña: correr crear_usuario.py', username
FROM usuarios WHERE passwordhash = 'CAMBIAR_HASH_EN_PRODUCCION';
