-- Deja la base "como nueva" después de las pruebas (staging o producción).
--
-- BORRA, sin vuelta atrás:
--   * todos los pedidos con sus renglones, personalización, extras, dedicatorias,
--     envíos y pagos (también los cobros CoDi reales de centavos que se hicieron);
--   * alertas, eventos de webhook y claves de idempotencia;
--   * los clientes (sujetos) que no son usuarios, empleados ni el "Cliente de mostrador";
--   * los ramos que no son del seed (DE-001 a DE-009), con sus atributos y QR imprimibles.
--
-- CONSERVA: usuarios, empleados, sucursales, catálogos, configuración del negocio,
-- los 9 ramos del seed con sus existencias actuales y el "Cliente de mostrador".
-- Las fotos en R2 de los ramos borrados no se tocan.
--
-- Uso (primero un respaldo; ver backup.sh):
--   psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f limpiar_pruebas.sql
-- Corre en una sola transacción: si algo falla, no se borra nada. Al final imprime
-- los conteos que quedan para revisarlos.

\echo '--- Antes de limpiar ---'
SELECT 'pedidos' AS tabla, count(*) FROM pedidos
UNION ALL SELECT 'pagos', count(*) FROM pagos
UNION ALL SELECT 'sujetos', count(*) FROM sujetos
UNION ALL SELECT 'productos', count(*) FROM productos
UNION ALL SELECT 'qrimprimibles', count(*) FROM qrimprimibles
UNION ALL SELECT 'alertas', count(*) FROM alertas
UNION ALL SELECT 'webhookeventos', count(*) FROM webhookeventos;

BEGIN;

-- Pedidos y todo lo que cuelga de ellos (de hojas a raíz).
DELETE FROM alertas;
DELETE FROM webhookeventos;
DELETE FROM idempotenciaclaves;
DELETE FROM detalleextras;
DELETE FROM dedicatorias;
DELETE FROM detallepersonalizacion;
DELETE FROM detallepedido;
DELETE FROM envios;
DELETE FROM pagos;
DELETE FROM pedidos;

-- Clientes de prueba: todo sujeto que no sea usuario, empleado ni el de mostrador.
DELETE FROM sujetos s
WHERE NOT EXISTS (SELECT 1 FROM usuarios u WHERE u.ridsujeto = s.ridsujeto)
  AND NOT EXISTS (SELECT 1 FROM empleados e WHERE e.ridsujeto = s.ridsujeto)
  AND s.ridsujeto::text IS DISTINCT FROM (
        SELECT valor FROM configuracionnegocio WHERE clave = 'RidSujetoMostrador');

-- Ramos creados en pruebas (todo lo que no es del seed).
DELETE FROM qrimprimibles
WHERE ridproducto IN (SELECT ridproducto FROM productos
                      WHERE sku NOT IN ('DE-001','DE-002','DE-003','DE-004','DE-005',
                                        'DE-006','DE-007','DE-008','DE-009'));
DELETE FROM productoatributos
WHERE ridproducto IN (SELECT ridproducto FROM productos
                      WHERE sku NOT IN ('DE-001','DE-002','DE-003','DE-004','DE-005',
                                        'DE-006','DE-007','DE-008','DE-009'));
DELETE FROM productos
WHERE sku NOT IN ('DE-001','DE-002','DE-003','DE-004','DE-005',
                  'DE-006','DE-007','DE-008','DE-009');

COMMIT;

\echo '--- Después de limpiar ---'
SELECT 'pedidos' AS tabla, count(*) FROM pedidos
UNION ALL SELECT 'pagos', count(*) FROM pagos
UNION ALL SELECT 'sujetos', count(*) FROM sujetos
UNION ALL SELECT 'productos', count(*) FROM productos
UNION ALL SELECT 'qrimprimibles', count(*) FROM qrimprimibles
UNION ALL SELECT 'alertas', count(*) FROM alertas
UNION ALL SELECT 'webhookeventos', count(*) FROM webhookeventos;
SELECT sku, nombreramo, stock FROM productos ORDER BY sku;
