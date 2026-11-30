# BE-001: guardar el qrString del cobro y el stock apartado por renglón

- Solicita: backend (agente de backend)
- Fecha: 2026-11-30

## Qué se necesita

Tres columnas nuevas, todas nulas o con default (cambio no radical):

```sql
ALTER TABLE pagos
    ADD COLUMN qrstring TEXT;                                   -- v2.3: qrString de pey, para volver a dibujar el QR

ALTER TABLE detallepedido
    ADD COLUMN desdeinventario BOOLEAN NOT NULL DEFAULT FALSE,  -- v2.3: el renglón sale del inventario
    ADD COLUMN cantidadapartada INTEGER NOT NULL DEFAULT 0      -- v2.3: unidades realmente descontadas
        CONSTRAINT ck_detallepedido_cantidadapartada
        CHECK (cantidadapartada >= 0 AND cantidadapartada <= cantidad);
```

## Para qué

1. `pagos.qrstring`: `POST /codi/qr` de pey devuelve `qrString` una sola vez
   (no hay endpoint para volver a pedirlo). Sin guardarlo, si Miguel o el cliente
   recargan la pantalla de cobro, `GET /api/sales/:id` y
   `GET /api/shop/orders/:token` (en `Backend/app/services/sales.py` y
   `Backend/app/services/shop.py`) no pueden mostrar el QR y habría que crear
   otro cobro. `qrimprimibles` ya tiene `qrstring`; `pagos` no. `referenciapago`
   (150) no alcanza y usar `nota` mezclaría datos.
2. `detallepedido.desdeinventario`: un renglón con `ridproducto` puede ser un
   arreglo del inventario (descuenta stock) o un encargo / venta express guardada
   en inventario (no descuenta). Hoy no se puede distinguir
   (`Backend/app/services/stock.py`).
3. `detallepedido.cantidadapartada`: si al llegar el primer pago hay menos stock
   que la cantidad, el stock baja solo hasta 0. Al cancelar con devolución de
   stock hay que regresar exactamente lo que se descontó, no `cantidad`; si no,
   el inventario se infla.

## Alternativa sin cambiar la base

- QR: responder el `qrString` solo al crear el cobro y obligar a generar uno nuevo
  al recargar. Genera cobros duplicados en pey y no sirve para la página de estado
  de la tienda.
- Stock: asumir que todo renglón con `ridproducto` sale del inventario y regresar
  `cantidad` al cancelar. Corrompe el inventario en encargos y sobreventas.

## Resolución
- Estado: aplicada
- Fecha: 2026-11-30
- Motivo: cambio aditivo (columnas nulas o con default y un CHECK sobre una columna
  nueva). Sin ellas no se puede volver a mostrar el QR ni regresar el stock exacto.
- Cambio aplicado, con los nombres y defaults pedidos:
  - `pagos.qrstring TEXT`
  - `detallepedido.desdeinventario BOOLEAN NOT NULL DEFAULT FALSE`
  - `detallepedido.cantidadapartada INTEGER NOT NULL DEFAULT 0`, con
    `ck_detallepedido_cantidadapartada CHECK (cantidadapartada >= 0 AND cantidadapartada <= cantidad)`
  - Archivos: `schema_v2.2.sql` (líneas `-- v2.3:`) y `migraciones/v2.2_a_v2.3.sql`.
- Verificación (Postgres 16.2): `schema_v2.2.sql` aplica en una base vacía; la v2.2
  original más `v2.2_a_v2.3.sql` (dos veces) da el mismo `pg_dump --schema-only`
  (diff vacío); los CHECK rechazan `cantidadapartada` negativa y mayor que `cantidad`.
- Nota: como el default de `desdeinventario` es FALSE, el servidor debe mandar TRUE
  en los renglones de existencia.
