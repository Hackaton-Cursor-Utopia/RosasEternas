-- CSV de contabilidad: una fila por pago recibido (no por venta), con tipo
-- (Anticipo, Saldo o Total) y folio. Sale de la vista vw_contabilidad_pagos.
-- El tratamiento del IVA en anticipos está pendiente de confirmar por José.
--
-- Mes en curso (hora de Ciudad de México):
--   psql "$DATABASE_URL" --csv -f contabilidad_csv.sql > contabilidad.csv
-- Otro periodo ("hasta" no se incluye):
--   psql "$DATABASE_URL" --csv -v desde=2026-11-01 -v hasta=2026-12-01 \
--        -f contabilidad_csv.sql > contabilidad.csv

\if :{?desde}
\else
  SELECT date_trunc('month', now() AT TIME ZONE 'America/Mexico_City')::date AS desde \gset
\endif
\if :{?hasta}
\else
  SELECT (date_trunc('month', now() AT TIME ZONE 'America/Mexico_City') + INTERVAL '1 month')::date AS hasta \gset
\endif

SELECT fecha, folio, tipo, concepto, subtotal, iva, total, metodo, idtransaccion, estatus,
       estadopedido
FROM vw_contabilidad_pagos
WHERE fecha >= :'desde'::date
  AND fecha < :'hasta'::date
ORDER BY fechahora, ridpago;
