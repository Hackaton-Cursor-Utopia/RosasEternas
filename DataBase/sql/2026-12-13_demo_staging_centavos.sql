-- =====================================================================
--  DEMO PARA EL JURADO: PRECIOS EN CENTAVOS  (13 dic 2026)
-- =====================================================================
--  !!!  SOLO PARA LA BASE DE STAGING (Neon de rosas-eternas-staging).  !!!
--  !!!  NUNCA EN PRODUCCIÓN: dejaría la tienda real cobrando centavos. !!!
--
--  Qué hace: divide entre 1,000 los precios para que el jurado pueda comprar
--  cualquier ramo pagando menos de un peso (el cobro es real, el tope del
--  staging es PEY_MAX_AMOUNT=5.00 en render.yaml). El código del Backend no
--  cambia: el IVA sale igual que siempre (pricing.py, por renglón, ROUND_HALF_UP):
--      precio final = quantize2(precio sin IVA * 1.16)
--  Por eso pantalla, banco y panel muestran el mismo monto.
--
--  Cambia:
--    * productos.preciosiniva            -> /1000, mínimo 0.01 (300.00 -> 0.30, final $0.35)
--    * productos.montoanticiposugerido   -> /1000, mínimo 0.01 (solo si tiene valor)
--    * catalogodescriptivo 'Extras'      -> precioextra /1000, mínimo 0.01 (150 -> 0.15)
--    * catalogodescriptivo 'TarifasPorRosa' -> 30.00 pasa a 0.03 y 25.00 a 0.02
--                                          (/1000 truncado, mínimo 0.01)
--    * configuracionnegocio 'CostoEnvioCDMX' -> 0.12 (el envío se cobra tal cual, sin IVA)
--  No toca pedidos, pagos ni detalle: el historial queda como estaba. Los QR
--  imprimibles ya creados (qrimprimibles.monto) conservan su monto viejo y el
--  tope los rechazará; hay que generarlos de nuevo si se necesitan.
--
--  Protecciones:
--    1. Hay que confirmar a propósito que la base es la de staging.
--    2. No se puede aplicar dos veces (fila marcador 'ModoDemoCentavos' en
--       configuracionnegocio y comprobación de CostoEnvioCDMX = 120.00).
--    3. Todo corre en una sola transacción: si algo falla, no cambia nada.
--
--  Cómo se aplica (una persona, contra la base de STAGING; revisa la URL dos veces):
--      psql "$DATABASE_URL_STAGING" -v confirmo_staging=SOLO_STAGING \
--           -f DataBase/sql/2026-12-13_demo_staging_centavos.sql
--
--  Cómo se revierte: no hay reversa automática. Para volver a los precios reales
--  hay que cargar de nuevo los precios (DataBase/seed.sql o el panel) y borrar la
--  fila marcador:  DELETE FROM configuracionnegocio WHERE clave = 'ModoDemoCentavos';
-- =====================================================================

\set ON_ERROR_STOP on

-- Sin la confirmación, no se hace nada.
\if :{?confirmo_staging}
\else
  \echo 'ABORTADO: este script es SOLO para la base de STAGING.'
  \echo 'Para aplicarlo agrega:  -v confirmo_staging=SOLO_STAGING'
  \quit
\endif
SELECT (:'confirmo_staging' = 'SOLO_STAGING') AS confirmado \gset
\if :confirmado
\else
  \echo 'ABORTADO: confirmo_staging debe valer exactamente SOLO_STAGING.'
  \quit
\endif

BEGIN;

-- Debe poder aplicarse una sola vez.
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM configuracionnegocio WHERE clave = 'ModoDemoCentavos') THEN
        RAISE EXCEPTION 'Ya se aplicó 2026-12-13_demo_staging_centavos.sql (existe ModoDemoCentavos en configuracionnegocio).';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM configuracionnegocio WHERE clave = 'CostoEnvioCDMX' AND valor::numeric = 120) THEN
        RAISE EXCEPTION 'CostoEnvioCDMX no vale 120.00: esta base no tiene los precios reales o ya se redujeron. No se cambia nada.';
    END IF;
END
$$;

UPDATE productos
   SET preciosiniva = GREATEST(0.01, round(preciosiniva / 1000, 2)),
       montoanticiposugerido = CASE WHEN montoanticiposugerido IS NULL THEN NULL
                                    ELSE GREATEST(0.01, round(montoanticiposugerido / 1000, 2)) END,
       actualizadoen = CURRENT_TIMESTAMP;

UPDATE catalogodescriptivo d
   SET precioextra = GREATEST(0.01, round(d.precioextra / 1000, 2))
  FROM catalogomaestro c
 WHERE c.ridcatalogo = d.ridcatalogo
   AND c.nombrecatalogo = 'Extras'
   AND d.precioextra > 0;

-- Tarifas por rosa: 30.00 -> 0.03 y 25.00 -> 0.02 (truncado, no redondeado).
UPDATE catalogodescriptivo d
   SET precioextra = GREATEST(0.01, trunc(d.precioextra / 1000, 2))
  FROM catalogomaestro c
 WHERE c.ridcatalogo = d.ridcatalogo
   AND c.nombrecatalogo = 'TarifasPorRosa'
   AND d.precioextra > 0;

UPDATE configuracionnegocio
   SET valor = '0.12', actualizadoen = CURRENT_TIMESTAMP
 WHERE clave = 'CostoEnvioCDMX';

-- Marcador: impide una segunda aplicación.
INSERT INTO configuracionnegocio (clave, valor)
VALUES ('ModoDemoCentavos', 'aplicado 2026-12-13: precios /1000 (solo staging)');

COMMIT;
