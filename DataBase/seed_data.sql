-- Datos de arranque del catálogo: sucursales y 9 arreglos. Ejecutar después de seed.sql.
-- Se puede ejecutar más de una vez; no pisa lo que ya se haya editado.
--
-- Nombres, descripciones, número de rosas y precios: CloudFlareR2/Prueba/Catalogo.xlsx.
--   PRECIOS A CONFIRMAR CON MIGUEL: la hoja dice solo "Precio: $X". Se interpretó
--   que ya incluye IVA (12 rosas = 12 x $25 + 16% = $348), así que
--   preciosiniva = precio / 1.16.
-- STOCK DE EJEMPLO: no viene en la hoja. Miguel debe capturar el real.
-- Imágenes: CloudFlareR2/Prueba/imagenes_r2.csv (bucket de desarrollo).
-- Falta el décimo arreglo del catálogo, "Ramo Amatista y Carbón": no hay foto real.
--
-- Las ventas ficticias están en seed_ventas_ejemplo.sql (nunca en producción).
-- El usuario de Miguel se crea con crear_usuario.py (la contraseña no va en archivos).

BEGIN;

-- Se detiene si siguen los productos ficticios del seed anterior (mismos SKU).
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM productos
               WHERE sku ~ '^DE-00[1-9]$' AND imageurl LIKE 'https://r2.example.com/%') THEN
        RAISE EXCEPTION 'La base tiene productos ficticios del seed anterior; no se cargó nada.'
            USING HINT = 'Ejecuta antes migraciones/convertir_seed_v2.2.sql (ver DEPLOY.md).';
    END IF;
END $$;

-- Sucursal para recoger: una sola. El punto exacto y el horario se confirman por WhatsApp (horario NULL).
-- Antes había "Atelier Coyoacán (Matriz)" y "Punto de Entrega Condesa"; ver DataBase/sql/2026-12-13_sucursal_upiicsa.sql.
INSERT INTO sucursales (nombre, direccion, horario)
SELECT v.nombre, v.direccion, v.horario
FROM (VALUES
    ('Local Dulce Eternidad (UPIICSA)',
     'Av. Té 950, Col. Granjas México, Iztacalco, C.P. 08400',
     NULL)
) AS v(nombre, direccion, horario)
WHERE NOT EXISTS (SELECT 1 FROM sucursales s WHERE s.nombre = v.nombre);

INSERT INTO productos (sku, nombreramo, descripcion, color, cantidadrosas, stock, imageurl, preciosiniva)
SELECT v.sku, v.nombre, v.descripcion, v.color, v.rosas, v.stock,
       'https://pub-ea21f8c5aabf4d3fadc2ae764e7a3c06.r2.dev/products/' || v.imagen || '.webp',
       ROUND(v.precioconiva / 1.16, 2)
FROM (VALUES
    ('DE-001', 'Ramo Noche y Pasión',
     'Un contraste audaz y lleno de fuerza entre rosas negras y fucsia con centros brillantes, acompañado de una mariposa holográfica y envoltura estampada. Perfecto para sorprender con personalidad.',
     'Negro y fucsia', 13, 3, '8abf6486-1251-4062-bc0d-b48373279cbc', 383.00),
    ('DE-002', 'Ramo Bosque Encantado',
     'Elegancia natural y misterio en tonos verde botella oscuro con centros de cristal y una mariposa azul metálico. Envuelto en papel coreano translúcido con bordes blancos. ¡Un detalle que roba miradas!',
     'Verde botella', 12, 4, '1d715ab8-2122-48e6-bbc2-33f1ca54ee54', 348.00),
    ('DE-003', 'Ramo Lavanda Silvestre',
     'Delicadeza y romance eterno en rosas lila pastel con centros brillantes, decorado con una mariposa tornasol y papel oscuro texturizado. Ideal para quienes aman los tonos suaves y mágicos.',
     'Lila pastel', 12, 5, '480699fb-3b09-4242-a4ec-feb8813f15b7', 348.00),
    ('DE-004', 'Ramo Océano de Ensueño',
     'Un mar de sentimientos en degradado de azul rey y azul cielo con mariposas plateadas y envoltura oscura translúcida. Incluye luces LED para hacerlo brillar aún más de noche.',
     'Azul rey y azul cielo', 18, 2, '283ebda1-cf7d-42a3-b09a-05b3fb0eb711', 464.00),
    ('DE-005', 'Ramo Dulce Cereza',
     'La mezcla perfecta de ternura y pasión en rosas rojo intenso y rosa chicle con centros brillantes, mariposas doradas y envoltura rosa translúcida. ¡Un regalo inolvidable!',
     'Rojo intenso y rosa chicle', 24, 3, 'a9280bdc-6bfe-42c9-9296-f42a4bd2b822', 696.00),
    ('DE-006', 'Ramo Café Toffee',
     'Estilo aesthetic y sofisticado en rosas color café claro con centros brillantes, dos mariposas holográficas y papel coreano con diseño de corazones negros. Ideal para decorar y enamorar con originalidad.',
     'Café claro', 12, 6, '5a6d22bc-d597-46df-8cd9-ec90d7756d50', 348.00),
    ('DE-007', 'Ramo Atardecer Rosa',
     'Calidez, dulzura y brillo en tonos rosa coral y fucsia satinado con centros de cristal, mariposas tornasol y envoltura blanca con franjas. El detalle más tierno y duradero.',
     'Rosa coral y fucsia', 24, 0, '9984c176-95da-444d-b0ad-decd400ad4e0', 696.00),
    ('DE-008', 'Ramo Sol de Oro',
     'Lleno de energía, luz y alegría con rosas amarillo dorado satinado, una mariposa roja con brillos y envoltura roja intensa. Un rayo de sol eterno para esa persona especial.',
     'Amarillo dorado', 12, 4, '17831b9e-93d0-4fc8-b406-4eef435c6698', 348.00),
    ('DE-009', 'Ramo Destello Amaranto',
     'Alegría y vitalidad que duran para siempre en un vibrante ramo de rosas amarillo neón satinado con centros de cristal. Acompañado de dos mariposas color vino brillante que resaltan el contraste y envuelto en papel coreano translúcido con bordes blancos. ¡El detalle perfecto para iluminar el día de alguien especial!',
     'Amarillo neón', 12, 8, '413b9dbb-32f3-4191-a17c-739e6f520daf', 348.00)
) AS v(sku, nombre, descripcion, color, rosas, stock, imagen, precioconiva)
ON CONFLICT (sku) DO NOTHING;

-- Ocasión de cada arreglo (la tienda filtra por ocasión). Solo si sigue en NULL
-- y si la opción existe en el catálogo; no pisa lo que Miguel edite.
UPDATE productos p
SET ridocasion = d.riddescriptivo
FROM catalogodescriptivo d
JOIN catalogomaestro m ON m.ridcatalogo = d.ridcatalogo,
     (VALUES
    ('DE-001', 'san-valentin'), ('DE-005', 'san-valentin'), ('DE-007', 'san-valentin'),
    ('DE-002', 'aniversarios'), ('DE-003', 'aniversarios'), ('DE-006', 'aniversarios'),
    ('DE-004', 'cumpleanos'), ('DE-008', 'cumpleanos'), ('DE-009', 'cumpleanos')
) AS o(sku, clave)
WHERE m.nombrecatalogo = 'Ocasiones' AND d.clave = o.clave AND p.sku = o.sku
  AND p.ridocasion IS NULL;

COMMIT;
