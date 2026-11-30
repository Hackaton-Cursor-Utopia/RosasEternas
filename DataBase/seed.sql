-- Datos base: se cargan en TODOS los entornos, después de schema_v2.2.sql.
-- Se puede ejecutar más de una vez; no pisa lo que ya se haya editado.
-- Claves, nombres y colores de las opciones: los mismos que usan hoy las vistas
-- y el backend (CATALOGOS_BASE en Backend/app/blueprints/catalogos.py).
-- TarifasPorRosa: Miguel, 18 nov 2026. Precios sin IVA; al total se suma 16%.
-- Precios de Extras: de ejemplo, falta confirmarlos con Miguel.

BEGIN;

-- Se detiene si la base todavía tiene opciones del seed anterior (se duplicarían).
DO $$
BEGIN
    IF (EXISTS (SELECT 1 FROM catalogomaestro WHERE nombrecatalogo = 'ColoresRosa')
        AND NOT EXISTS (SELECT 1 FROM catalogomaestro WHERE nombrecatalogo = 'ColoresRosas'))
       OR EXISTS (
        SELECT 1 FROM catalogodescriptivo d
        JOIN catalogomaestro m ON m.ridcatalogo = d.ridcatalogo
        WHERE d.activo AND (m.nombrecatalogo, d.clave) IN (
            ('Colecciones', 'clasicos-eternos'), ('Colecciones', 'ramos-gigantes'),
            ('Colecciones', 'cajas-acrilicas'), ('Colecciones', 'toques-coreanos'),
            ('Listones', 'vino-tinto-real'), ('Papeles', 'marfil-mate'),
            ('Papeles', 'negro-imperial'), ('Papeles', 'traslucido-borde-dorado'),
            ('Extras', 'corona-perlas'), ('Extras', 'mariposas-3d'), ('Extras', 'micro-led')))
    THEN
        RAISE EXCEPTION 'La base tiene datos del seed anterior; no se cargó nada.'
            USING HINT = 'Ejecuta antes migraciones/convertir_seed_v2.2.sql (ver DEPLOY.md).';
    END IF;
END $$;

INSERT INTO configuracionnegocio (clave, valor) VALUES
    ('CostoEnvioCDMX', '120.00'),
    ('PorcentajeAnticipo', '50'),
    ('NombreComercial', 'Rosas Eternas')
ON CONFLICT (clave) DO NOTHING;

-- v2.3: cliente genérico para ventas sin datos del cliente (pedidos.ridsujeto
-- es obligatorio). Su id queda en configuracionnegocio 'RidSujetoMostrador'.
WITH nuevo AS (
    INSERT INTO sujetos (nombrecompleto, notas)
    SELECT 'Cliente de mostrador',
           'Cliente genérico para ventas sin nombre ni teléfono. No usar en anticipos.'
    WHERE NOT EXISTS (SELECT 1 FROM configuracionnegocio WHERE clave = 'RidSujetoMostrador')
    RETURNING ridsujeto
)
INSERT INTO configuracionnegocio (clave, valor)
SELECT 'RidSujetoMostrador', ridsujeto::text FROM nuevo;

INSERT INTO catalogomaestro (nombrecatalogo, descripcion) VALUES
    ('Ocasiones', 'Ocasión o temporada del producto'),
    ('Colecciones', 'Colección del producto'),
    ('ColoresRosas', 'Color de las rosas'),
    ('Listones', 'Listones y colores de satín'),
    ('Papeles', 'Papeles y envolturas'),
    ('Extras', 'Extras agregados a un ramo'),
    ('TarifasPorRosa', 'Tarifa por rosa según cantidad'),
    ('CapasRamo', 'Imágenes por capas para personalizar el ramo (valornumerico = rosas)')
ON CONFLICT (nombrecatalogo) DO NOTHING;

INSERT INTO catalogodescriptivo (ridcatalogo, clave, nombreitem, valorhex, icono, precioextra, orden)
SELECT c.ridcatalogo, v.clave, v.nombreitem, v.valorhex, v.icono, v.precio, v.orden
FROM catalogomaestro c
JOIN (VALUES
    ('Ocasiones', 'todas', 'Todas', NULL, 'arrow_back_ios_new', 0.00, 0),
    ('Ocasiones', 'san-valentin', 'San Valentín', NULL, 'favorite', 0.00, 1),
    ('Ocasiones', 'navidad', 'Navidad', NULL, 'forest', 0.00, 2),
    ('Ocasiones', 'aniversarios', 'Aniversarios', NULL, 'celebration', 0.00, 3),
    ('Ocasiones', 'cumpleanos', 'Cumpleaños', NULL, 'cake', 0.00, 4),

    ('Colecciones', 'clasicos', 'Clásicos Eternos', NULL, NULL, 0.00, 0),
    ('Colecciones', 'gigantes', 'Ramos Gigantes', NULL, NULL, 0.00, 1),
    ('Colecciones', 'cajas', 'Cajas Acrílicas', NULL, NULL, 0.00, 2),
    ('Colecciones', 'coreanos', 'Toques Coreanos', NULL, NULL, 0.00, 3),

    ('ColoresRosas', 'vino-tinto', 'Vino Tinto Real', '#6b1d2f', NULL, 0.00, 0),
    ('ColoresRosas', 'rojo-carmin', 'Rojo Carmín', '#c81d25', NULL, 0.00, 1),
    ('ColoresRosas', 'azul-rey', 'Azul Rey', '#1d4ed8', NULL, 0.00, 2),
    ('ColoresRosas', 'rosa-pastel', 'Rosa Pastel', '#f4a6b8', NULL, 0.00, 3),
    ('ColoresRosas', 'negro-satinado', 'Negro Satinado', '#1f1f1f', NULL, 0.00, 4),
    ('ColoresRosas', 'morado-real', 'Morado Real', '#6d28d9', NULL, 0.00, 5),
    ('ColoresRosas', 'blanco-perla', 'Blanco Puro', '#ffffff', NULL, 0.00, 6),
    ('ColoresRosas', 'dorado-champan', 'Dorado Champán', '#d4af37', NULL, 0.00, 7),

    ('Listones', 'vino-tinto', 'Vino Tinto', '#6b1d2f', NULL, 0.00, 0),
    ('Listones', 'rojo-carmin', 'Rojo Carmín', '#c81d25', NULL, 0.00, 1),
    ('Listones', 'azul-rey', 'Azul Rey', '#1d4ed8', NULL, 0.00, 2),
    ('Listones', 'rosa-pastel', 'Rosa Pastel', '#f4a6b8', NULL, 0.00, 3),
    ('Listones', 'negro-satinado', 'Negro Satinado', '#1f1f1f', NULL, 0.00, 4),
    ('Listones', 'morado', 'Morado Real', '#6d28d9', NULL, 0.00, 5),
    ('Listones', 'blanco-perla', 'Blanco Puro', '#ffffff', NULL, 0.00, 6),
    ('Listones', 'dorado-champan', 'Dorado Champán', '#d4af37', NULL, 0.00, 7),

    ('Papeles', 'marfil', 'Traslúcido Marfil', '#f5efe6', NULL, 0.00, 0),
    ('Papeles', 'negro', 'Negro Imperial', '#18181b', NULL, 0.00, 1),
    ('Papeles', 'rosa', 'Rosa Blush', '#fbcfe8', NULL, 0.00, 2),
    ('Papeles', 'morado', 'Morado Imperial', '#581c87', NULL, 0.00, 3),
    ('Papeles', 'dorado', 'Dorado Champán', '#d4af37', NULL, 0.00, 4),

    ('Extras', 'perlas', 'Corona de Perlas Artesanal', NULL, 'flare', 150.00, 0),
    ('Extras', 'mariposas', 'Mariposas Doradas 3D', NULL, 'auto_awesome', 90.00, 1),
    ('Extras', 'led', 'Guía de Micro LED Cálida', NULL, 'lightbulb', 120.00, 2)
) AS v(cat, clave, nombreitem, valorhex, icono, precio, orden) ON v.cat = c.nombrecatalogo
ON CONFLICT (ridcatalogo, clave) DO NOTHING;

INSERT INTO catalogodescriptivo (ridcatalogo, clave, nombreitem, valornumerico, precioextra, orden)
SELECT c.ridcatalogo, v.clave, v.nombreitem, v.valornumerico, v.precio, v.orden
FROM catalogomaestro c
JOIN (VALUES
    ('TarifasPorRosa', 'desde-1', 'Desde 1 rosa', 1, 30.00, 1),
    ('TarifasPorRosa', 'desde-12', 'Desde 12 rosas', 12, 25.00, 2)
) AS v(cat, clave, nombreitem, valornumerico, precio, orden) ON v.cat = c.nombrecatalogo
ON CONFLICT (ridcatalogo, clave) DO NOTHING;

-- Cargo por papel bicolor (FE-001). DESACTIVADO: no se cobra hasta que Miguel
-- confirme el precio y lo active desde el panel. PRECIO DE EJEMPLO: 30.17 sin IVA
-- = $35.00 con IVA, lo que anunciaba la pantalla. Para $35 más IVA sería 35.00.
INSERT INTO catalogodescriptivo (ridcatalogo, clave, nombreitem, icono, precioextra, orden, activo)
SELECT c.ridcatalogo, 'pliego-combinado', 'Pliego de papel combinado', 'layers', 30.17, 3, FALSE
FROM catalogomaestro c
WHERE c.nombrecatalogo = 'Extras'
ON CONFLICT (ridcatalogo, clave) DO NOTHING;

-- v2.3: capas de personalización (CloudFlareR2/Prueba/imagenes_ramo_r2.csv).
-- URLs del bucket de desarrollo; para producción se cambian por las de su bucket.
INSERT INTO catalogodescriptivo (ridcatalogo, clave, nombreitem, valornumerico, orden, imageurl)
SELECT c.ridcatalogo, v.clave, v.nombreitem, v.rosas, v.orden,
       'https://pub-ea21f8c5aabf4d3fadc2ae764e7a3c06.r2.dev/ramo/' || v.clave || '.png'
FROM catalogomaestro c
CROSS JOIN (VALUES
    ('06_papel', 'Papel, 6 rosas', 6, 1),
    ('06_rosas', 'Rosas, 6 rosas', 6, 2),
    ('06_mono', 'Moño, 6 rosas', 6, 3),
    ('12_papel', 'Papel, 12 rosas', 12, 4),
    ('12_rosas', 'Rosas, 12 rosas', 12, 5),
    ('12_mono', 'Moño, 12 rosas', 12, 6),
    ('24_papel', 'Papel, 24 rosas', 24, 7),
    ('24_rosas', 'Rosas, 24 rosas', 24, 8),
    ('24_mono', 'Moño, 24 rosas', 24, 9),
    ('50_papel', 'Papel, 50 rosas', 50, 10),
    ('50_rosas', 'Rosas, 50 rosas', 50, 11),
    ('50_mono', 'Moño, 50 rosas', 50, 12)
) AS v(clave, nombreitem, rosas, orden)
WHERE c.nombrecatalogo = 'CapasRamo'
ON CONFLICT (ridcatalogo, clave) DO NOTHING;

COMMIT;
