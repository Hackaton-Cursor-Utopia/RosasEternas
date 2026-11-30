-- Consultas de reportes (Notion: ventas por día/semana/mes, IVA trasladado,
-- arreglos más vendidos, stock bajo y CSV de contabilidad).
-- Uso: psql "$DATABASE_URL" -f reports.sql
--
-- "Venta" = pedido no cancelado que ya recibió dinero (montopagado > 0), para
-- que un pedido abandonado de la tienda no cuente. Fechas en hora de CDMX.

\echo '== Ventas por día =='
SELECT (fechapedido AT TIME ZONE 'America/Mexico_City')::date AS dia,
       COUNT(*) AS ventas,
       SUM(total) AS total_vendido,
       SUM(montopagado) AS total_cobrado,
       SUM(iva) AS iva_de_las_ventas
FROM pedidos
WHERE estadopedido <> 'Cancelado' AND montopagado > 0
GROUP BY dia
ORDER BY dia DESC;

\echo '== Ventas por semana (inicia lunes) =='
SELECT DATE_TRUNC('week', fechapedido AT TIME ZONE 'America/Mexico_City')::date AS semana,
       COUNT(*) AS ventas,
       SUM(total) AS total_vendido,
       SUM(montopagado) AS total_cobrado,
       SUM(iva) AS iva_de_las_ventas
FROM pedidos
WHERE estadopedido <> 'Cancelado' AND montopagado > 0
GROUP BY semana
ORDER BY semana DESC;

\echo '== Ventas por mes =='
SELECT DATE_TRUNC('month', fechapedido AT TIME ZONE 'America/Mexico_City')::date AS mes,
       COUNT(*) AS ventas,
       SUM(total) AS total_vendido,
       SUM(montopagado) AS total_cobrado,
       SUM(iva) AS iva_de_las_ventas
FROM pedidos
WHERE estadopedido <> 'Cancelado' AND montopagado > 0
GROUP BY mes
ORDER BY mes DESC;

\echo '== IVA trasladado cobrado por mes (según la fecha de cada pago) =='
-- Incluye anticipos de pedidos que después se cancelaron: el dinero se recibió.
SELECT DATE_TRUNC('month', fecha)::date AS mes,
       COUNT(*) AS pagos,
       SUM(subtotal) AS base_sin_iva,
       SUM(iva) AS iva_trasladado,
       SUM(total) AS cobrado
FROM vw_contabilidad_pagos
WHERE estatus = 'Pagado'
GROUP BY mes
ORDER BY mes DESC;

\echo '== IVA por pedido =='
SELECT ridpedido, folio, total, iva, estadopago,
       (fechapedido AT TIME ZONE 'America/Mexico_City')::date AS fecha
FROM pedidos
WHERE estadopedido <> 'Cancelado' AND montopagado > 0
ORDER BY fechapedido DESC;

\echo '== Arreglos más vendidos =='
SELECT d.nombreproducto,
       SUM(d.cantidad) AS unidades,
       SUM(d.total) AS ingreso
FROM detallepedido d
JOIN pedidos p ON p.ridpedido = d.ridpedido
WHERE p.estadopedido <> 'Cancelado' AND p.montopagado > 0
GROUP BY d.nombreproducto
ORDER BY unidades DESC, ingreso DESC, d.nombreproducto;

\echo '== Stock bajo (3 unidades o menos) =='
SELECT sku, nombreramo, stock
FROM productos
WHERE activo AND stock <= 3
ORDER BY stock, nombreramo;

\echo '== Saldos por cliente =='
SELECT * FROM vw_saldos_clientes ORDER BY saldo DESC, nombrecompleto;

\echo '== Pagos en revisión sin decidir =='
SELECT p.folio, pg.ridpago, pg.monto, pg.montorecibido, pg.motivorevision, pg.pagadoen
FROM pagos pg
JOIN pedidos p ON p.ridpedido = pg.ridpedido
WHERE pg.motivorevision IS NOT NULL AND pg.resolucionrevision IS NULL
ORDER BY pg.pagadoen;

\echo '== CSV de contabilidad (mes en curso; ver contabilidad_csv.sql) =='
\ir contabilidad_csv.sql
