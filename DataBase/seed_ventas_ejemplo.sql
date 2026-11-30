-- VENTAS FICTICIAS para probar historial, saldos, reportes y CSV.
-- SOLO desarrollo y demostración: NUNCA ejecutar en producción.
-- Tiene candado: hay que pedirlo explícitamente y la base no puede tener pagos
-- reales de pey.
--   PGOPTIONS='-c rosas.permitir_datos_ficticios=si' \
--       psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f seed_ventas_ejemplo.sql
-- Requiere schema_v2.2.sql, seed.sql y seed_data.sql.
-- Se puede ejecutar más de una vez: los folios que ya existen no se repiten.
-- Clientes, teléfonos, montos de pago y transacciones son inventados.
-- Las fechas son relativas a hoy. No cambia productos.stock: el stock de ejemplo
-- se considera ya descontado.

BEGIN;

-- Candado: al fallar aquí la transacción queda abortada y no se inserta nada.
DO $$
BEGIN
    IF current_setting('rosas.permitir_datos_ficticios', true) IS DISTINCT FROM 'si' THEN
        RAISE EXCEPTION 'Datos ficticios bloqueados; no se cargó nada.'
            USING HINT = 'Solo en desarrollo: PGOPTIONS=''-c rosas.permitir_datos_ficticios=si''';
    END IF;
    IF EXISTS (SELECT 1 FROM pagos
               WHERE peytransactionid IS NOT NULL AND peytransactionid NOT LIKE 'EJEMPLO-%') THEN
        RAISE EXCEPTION 'La base tiene pagos reales de pey; no se cargan datos ficticios.';
    END IF;
END $$;

INSERT INTO sujetos (nombrecompleto, telefono) VALUES
    ('Ana Ejemplo', '5500000001'),
    ('Bruno Ejemplo', '5500000002'),
    ('Carla Ejemplo', '5500000003'),
    ('Daniel Ejemplo', '5500000004')
ON CONFLICT (telefono) DO NOTHING;

-- tel NULL = cliente de mostrador. sku NULL = venta express (nombre y precio sin IVA).
CREATE TEMP TABLE ej_ventas ON COMMIT DROP AS
SELECT * FROM (VALUES
    ('DE-EJEMPLO-001', '5500000001', 'DE-003', NULL, NULL::numeric, 1, 'PuntoVenta', 'Presencial', 'Entregado', 'Completo', 40),
    ('DE-EJEMPLO-002', '5500000002', 'DE-005', NULL, NULL, 1, 'Express', 'WhatsApp', 'Entregado', 'Anticipo', 12),
    ('DE-EJEMPLO-003', '5500000003', 'DE-004', NULL, NULL, 1, 'Express', 'Facebook', 'Taller', 'Anticipo', 3),
    ('DE-EJEMPLO-004', NULL, 'DE-002', NULL, NULL, 2, 'PuntoVenta', 'Presencial', 'Entregado', 'Completo', 0),
    ('DE-EJEMPLO-005', '5500000004', NULL, 'Ramo personalizado 11 rosas', 330.00, 1, 'Express', 'WhatsApp', 'Listo', 'Anticipo', 5),
    ('DE-EJEMPLO-006', '5500000001', 'DE-006', NULL, NULL, 1, 'TiendaWeb', 'Web', 'Pendiente', 'Completo', 1),
    ('DE-EJEMPLO-007', '5500000002', 'DE-008', NULL, NULL, 1, 'Express', 'WhatsApp', 'Cancelado', 'Anticipo', 20),
    ('DE-EJEMPLO-008', '5500000003', 'DE-009', NULL, NULL, 1, 'PuntoVenta', 'Presencial', 'Pendiente', 'Completo', 2)
) AS v(folio, tel, sku, nombreexpress, precioexpress, cantidad, canal, origen, estadopedido, modalidad, dias);

-- fraccion = parte del total que cobra ese pago; el pago 'Saldo' es el resto.
-- faltante = pesos de menos que reportó pey (caso de monto distinto).
CREATE TEMP TABLE ej_pagos ON COMMIT DROP AS
SELECT * FROM (VALUES
    ('DE-EJEMPLO-001', 1, 'Total', 1.00, 'CoDi', 'QR', 'Pagado', 40, NULL, 0.00),
    ('DE-EJEMPLO-002', 1, 'Anticipo', 0.50, 'CoDi', 'QR', 'Pagado', 12, NULL, 0.00),
    ('DE-EJEMPLO-002', 2, 'Saldo', 0.50, 'CoDi', 'Push', 'Pagado', 8, NULL, 0.00),
    ('DE-EJEMPLO-003', 1, 'Anticipo', 0.50, 'CoDi', 'QR', 'Pagado', 3, NULL, 0.00),
    ('DE-EJEMPLO-003', 2, 'Saldo', 0.50, 'CoDi', 'Push', 'Vencido', 2, NULL, 0.00),
    ('DE-EJEMPLO-004', 1, 'Total', 1.00, 'CoDi', 'QR', 'Pagado', 0, NULL, 0.00),
    ('DE-EJEMPLO-005', 1, 'Anticipo', 0.30, 'Efectivo', 'Manual', 'Pagado', 5, NULL, 0.00),
    ('DE-EJEMPLO-006', 1, 'Total', 1.00, 'CoDi', 'QR', 'Pendiente', 1, NULL, 0.00),
    ('DE-EJEMPLO-007', 1, 'Anticipo', 0.50, 'CoDi', 'QR', 'Pagado', 20, NULL, 0.00),
    ('DE-EJEMPLO-008', 1, 'Total', 1.00, 'CoDi', 'QR', 'Pagado', 2, 'MontoDistinto', 10.00)
) AS v(folio, n, tipopago, fraccion, metodo, canalcobro, estado, dias, motivo, faltante);

CREATE TEMP TABLE ej_nuevos (ridpedido INTEGER, folio VARCHAR(20)) ON COMMIT DROP;

WITH montos AS (
    SELECT v.*,
           COALESCE(v.cantidad * COALESCE(pr.preciosiniva, v.precioexpress), 0) AS sub,
           COALESCE(pr.tasaiva, 0.1600) AS tasa
    FROM ej_ventas v
    LEFT JOIN productos pr ON pr.sku = v.sku
), ins AS (
    INSERT INTO pedidos (folio, tokenseguimiento, ridsujeto, canal, origencontacto, tipoentrega,
                         ridsucursalrecoger, estadopedido, modalidadpago, subtotal, iva, total,
                         saldo, canceladoen, motivocancelacion, notainterna, fechapedido)
    SELECT m.folio,
           md5(random()::text || clock_timestamp()::text),
           s.ridsujeto, m.canal, m.origen, 'Recoger',
           (SELECT MIN(ridsucursal) FROM sucursales),
           m.estadopedido, m.modalidad,
           m.sub, ROUND(m.sub * m.tasa, 2), m.sub + ROUND(m.sub * m.tasa, 2),
           m.sub + ROUND(m.sub * m.tasa, 2),
           CASE WHEN m.estadopedido = 'Cancelado'
                THEN CURRENT_TIMESTAMP - (m.dias - 2) * INTERVAL '1 day' END,
           CASE WHEN m.estadopedido = 'Cancelado' THEN 'Ejemplo: el cliente canceló' END,
           'Venta ficticia de ejemplo',
           CURRENT_TIMESTAMP - m.dias * INTERVAL '1 day' - INTERVAL '2 hours'
    FROM montos m
    JOIN sujetos s
      ON s.telefono = m.tel
      OR (m.tel IS NULL AND s.ridsujeto::text =
          (SELECT valor FROM configuracionnegocio WHERE clave = 'RidSujetoMostrador'))
    ON CONFLICT (folio) DO NOTHING
    RETURNING ridpedido, folio
)
INSERT INTO ej_nuevos SELECT ridpedido, folio FROM ins;

-- desdeinventario: solo arreglos vendidos de existencia (no encargos ni express).
INSERT INTO detallepedido (ridpedido, ridproducto, nombreproducto, cantidad, preciounitario,
                           tasaiva, iva, subtotal, total, desdeinventario)
SELECT n.ridpedido, pr.ridproducto, COALESCE(pr.nombreramo, v.nombreexpress), v.cantidad,
       COALESCE(pr.preciosiniva, v.precioexpress), COALESCE(pr.tasaiva, 0.1600),
       p.iva, p.subtotal, p.total, pr.ridproducto IS NOT NULL AND v.canal <> 'Express'
FROM ej_nuevos n
JOIN ej_ventas v ON v.folio = n.folio
JOIN pedidos p ON p.ridpedido = n.ridpedido
LEFT JOIN productos pr ON pr.sku = v.sku;

INSERT INTO pagos (ridpedido, monto, montorecibido, tipopago, metodopago, canalcobro, concepto,
                   codiqrid, venceen, peytransactionid, estado, pagadoen, motivorevision, fechapago)
SELECT n.ridpedido,
       m.monto,
       CASE WHEN e.estado = 'Pagado' THEN m.monto - e.faltante END,
       e.tipopago, e.metodo, e.canalcobro,
       'Rosas Eternas #' || n.ridpedido,
       CASE WHEN e.metodo = 'CoDi' THEN 'EJEMPLO-QR-' || n.folio || '-' || e.n END,
       CASE e.estado
            WHEN 'Pendiente' THEN CURRENT_TIMESTAMP + INTERVAL '15 minutes'
            WHEN 'Vencido' THEN CURRENT_TIMESTAMP - e.dias * INTERVAL '1 day' + INTERVAL '15 minutes'
       END,
       CASE WHEN e.metodo = 'CoDi' AND e.estado = 'Pagado'
            THEN 'EJEMPLO-TX-' || n.folio || '-' || e.n END,
       e.estado,
       CASE WHEN e.estado = 'Pagado'
            THEN CURRENT_TIMESTAMP - e.dias * INTERVAL '1 day' - INTERVAL '1 hour' END,
       e.motivo,
       CURRENT_TIMESTAMP - e.dias * INTERVAL '1 day' - INTERVAL '1 hour'
FROM ej_nuevos n
JOIN ej_pagos e ON e.folio = n.folio
JOIN pedidos p ON p.ridpedido = n.ridpedido
CROSS JOIN LATERAL (
    SELECT CASE WHEN e.tipopago = 'Saldo'
                THEN p.total - ROUND(p.total * (1 - e.fraccion), 2)
                ELSE ROUND(p.total * e.fraccion, 2) END AS monto
) m;

-- Totales del pedido a partir de sus pagos (los que están en revisión no cuentan)
WITH abonos AS (
    SELECT n.ridpedido,
           COALESCE(SUM(pg.montorecibido) FILTER (WHERE pg.motivorevision IS NULL), 0) AS abonado,
           MIN(pg.pagadoen) FILTER (WHERE pg.motivorevision IS NULL) AS primero,
           MAX(pg.pagadoen) FILTER (WHERE pg.motivorevision IS NULL) AS ultimo,
           COALESCE(BOOL_OR(pg.motivorevision IS NOT NULL), FALSE) AS revisar
    FROM ej_nuevos n
    LEFT JOIN pagos pg ON pg.ridpedido = n.ridpedido AND pg.estado = 'Pagado'
    GROUP BY n.ridpedido
)
UPDATE pedidos p
SET montopagado = LEAST(a.abonado, p.total),
    saldo = p.total - LEAST(a.abonado, p.total),
    estadopago = CASE WHEN a.revisar THEN 'revisar'
                      WHEN a.abonado >= p.total THEN 'paid'
                      WHEN a.abonado > 0 THEN 'partial'
                      ELSE 'pending' END,
    liquidadoen = CASE WHEN a.abonado >= p.total THEN a.ultimo END,
    stockapartadoen = a.primero
FROM abonos a
WHERE a.ridpedido = p.ridpedido;

-- Los renglones de existencia ya pagados quedan marcados como apartados
UPDATE detallepedido d
SET cantidadapartada = d.cantidad
FROM ej_nuevos n
JOIN pedidos p ON p.ridpedido = n.ridpedido
WHERE d.ridpedido = n.ridpedido
  AND d.desdeinventario
  AND p.stockapartadoen IS NOT NULL;

-- Una alerta sin leer para el pago en revisión
INSERT INTO alertas (tipoalerta, ridpedido, ridpago, monto, titulo, mensaje)
SELECT 'PagoEnRevision', pg.ridpedido, pg.ridpago, pg.montorecibido, 'Pago por revisar',
       'Ejemplo: llegó un monto distinto al del cobro.'
FROM ej_nuevos n
JOIN pagos pg ON pg.ridpedido = n.ridpedido AND pg.motivorevision IS NOT NULL;

COMMIT;
