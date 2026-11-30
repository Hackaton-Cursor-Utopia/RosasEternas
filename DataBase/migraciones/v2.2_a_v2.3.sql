-- Rosas Eternas: actualiza una base que ya tiene la v2.2 a la v2.3.
-- Solo cambios aditivos; se puede ejecutar más de una vez.
-- Uso: psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f migraciones/v2.2_a_v2.3.sql
-- En una base nueva NO se usa: schema_v2.2.sql ya incluye estos cambios.

BEGIN;

ALTER TABLE catalogodescriptivo ADD COLUMN IF NOT EXISTS imageurl TEXT;
ALTER TABLE pedidos ADD COLUMN IF NOT EXISTS canceladoen TIMESTAMPTZ;
ALTER TABLE detallepedido ADD COLUMN IF NOT EXISTS desdeinventario BOOLEAN NOT NULL DEFAULT FALSE;
ALTER TABLE detallepedido ADD COLUMN IF NOT EXISTS cantidadapartada INTEGER NOT NULL DEFAULT 0;
ALTER TABLE detallepedido DROP CONSTRAINT IF EXISTS ck_detallepedido_cantidadapartada;
ALTER TABLE detallepedido ADD CONSTRAINT ck_detallepedido_cantidadapartada
    CHECK (cantidadapartada >= 0 AND cantidadapartada <= cantidad);
ALTER TABLE pagos ADD COLUMN IF NOT EXISTS qrstring TEXT;

ALTER TABLE pagos DROP CONSTRAINT IF EXISTS pagos_motivorevision_check;
ALTER TABLE pagos ADD CONSTRAINT pagos_motivorevision_check
    CHECK (motivorevision IN ('MontoDistinto', 'QRPagadoDosVeces', 'PagoDeMas',
                              'PagoTrasCancelar', 'SinStock', 'QRInactivo'));

CREATE OR REPLACE VIEW vw_saldos_clientes AS
SELECT s.ridsujeto,
       s.nombrecompleto,
       s.telefono,
       COUNT(p.ridpedido)              AS pedidos,
       SUM(p.total)                    AS totalvendido,
       SUM(p.montopagado)              AS totalabonado,
       SUM(p.saldo)                    AS saldo,
       CASE WHEN SUM(p.saldo) > 0 THEN 'Con saldo'
            ELSE 'Liquidado' END       AS estado,
       MAX(ult.pagadoen)               AS fechaultimopago,
       CASE WHEN SUM(p.saldo) = 0
            THEN MAX(p.liquidadoen) END AS fechaliquidacion
FROM sujetos s
JOIN pedidos p
  ON p.ridsujeto = s.ridsujeto
 AND p.estadopedido <> 'Cancelado'
 AND p.estadopago IN ('partial', 'paid', 'revisar')
LEFT JOIN (SELECT ridpedido, MAX(pagadoen) AS pagadoen
           FROM pagos
           WHERE estado = 'Pagado'
             -- v2.3: solo pagos que cuentan (misma regla que vw_contabilidad_pagos)
             AND resolucionrevision IS DISTINCT FROM 'Rechazado'
             AND (motivorevision IS NULL
                  OR motivorevision IN ('SinStock', 'QRInactivo')
                  OR resolucionrevision IS NOT DISTINCT FROM 'Aceptado')
           GROUP BY ridpedido) ult
  ON ult.ridpedido = p.ridpedido
GROUP BY s.ridsujeto, s.nombrecompleto, s.telefono
-- v2.3: el cliente genérico de mostrador no aparece si no debe nada
HAVING NOT (s.ridsujeto::text = COALESCE((SELECT valor FROM configuracionnegocio
                                          WHERE clave = 'RidSujetoMostrador'), '')
            AND SUM(p.saldo) = 0);

-- ---------------------------------------------------------------
-- v2.3: contabilidad por pago recibido (base del CSV)
-- ---------------------------------------------------------------
-- Una fila por pago con estado Pagado. total = lo que reportó pey
-- (montorecibido) o, si no hay dato, el monto del cobro. El IVA se reparte en
-- proporción al IVA del pedido y se redondea sobre el acumulado, para que los
-- pagos de un pedido liquidado sumen exactamente su IVA. Los pagos rechazados,
-- y los que siguen en revisión por monto o cobro indebido, salen marcados en
-- estatus y no entran en ese acumulado. SinStock y QRInactivo sí cuentan salvo
-- que se rechacen.
-- Tratamiento de anticipos pendiente de confirmar por José.
CREATE OR REPLACE VIEW vw_contabilidad_pagos AS
WITH base AS (
    SELECT pg.ridpago, pg.ridpedido, pg.tipopago, pg.concepto, pg.metodopago,
           pg.canalcobro, pg.peytransactionid, pg.trackingkey, pg.resolucionrevision,
           COALESCE(pg.pagadoen, pg.fechapago)    AS pagado,
           pg.monto                               AS montoesperado,
           COALESCE(pg.montorecibido, pg.monto)   AS recibido,
           (pg.resolucionrevision IS DISTINCT FROM 'Rechazado'
            AND (pg.motivorevision IS NULL
                 OR pg.motivorevision IN ('SinStock', 'QRInactivo')  -- v2.3: dinero válido, revisión operativa
                 OR pg.resolucionrevision IS NOT DISTINCT FROM 'Aceptado')) AS cuenta,
           p.folio, p.total AS totalpedido, p.iva AS ivapedido, p.estadopedido,
           s.nombrecompleto AS cliente
    FROM pagos pg
    JOIN pedidos p ON p.ridpedido = pg.ridpedido
    JOIN sujetos s ON s.ridsujeto = p.ridsujeto
    WHERE pg.estado = 'Pagado'
), acumulado AS (
    SELECT base.*,
           SUM(CASE WHEN cuenta THEN recibido ELSE 0 END)
               OVER (PARTITION BY ridpedido ORDER BY pagado, ridpago) AS acumulado
    FROM base
), calculo AS (
    SELECT acumulado.*,
           CASE
               WHEN totalpedido = 0 THEN 0
               WHEN cuenta THEN
                   ROUND(LEAST(acumulado, totalpedido) * ivapedido / totalpedido, 2)
                   - ROUND(LEAST(acumulado - recibido, totalpedido) * ivapedido / totalpedido, 2)
               ELSE ROUND(recibido * ivapedido / totalpedido, 2)
           END::NUMERIC(12,2) AS ivapago
    FROM acumulado
)
SELECT (pagado AT TIME ZONE 'America/Mexico_City')::date        AS fecha,
       pagado                                                   AS fechahora,
       folio,
       ridpedido,
       ridpago,
       tipopago                                                 AS tipo,
       COALESCE(concepto, 'Rosas Eternas #' || ridpedido)       AS concepto,
       (recibido - ivapago)::NUMERIC(12,2)                      AS subtotal,
       ivapago                                                  AS iva,
       recibido                                                 AS total,
       montoesperado,
       metodopago                                               AS metodo,
       canalcobro,
       peytransactionid                                         AS idtransaccion,
       trackingkey                                              AS claverastreo,
       CASE WHEN resolucionrevision = 'Rechazado' THEN 'Rechazado'
            WHEN cuenta THEN 'Pagado'
            ELSE 'EnRevision' END                               AS estatus,
       estadopedido,
       cliente
FROM calculo;

COMMIT;
