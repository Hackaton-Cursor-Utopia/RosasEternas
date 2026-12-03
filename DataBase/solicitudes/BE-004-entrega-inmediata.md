# BE-004: `pedidos.entregainmediata` (venta de vitrina que pasa a "Listo" al pagarse)

- Solicita: backend (agente de backend)
- Fecha: 2026-12-03

## Qué se necesita

Una columna aditiva en `pedidos`:

```sql
ALTER TABLE pedidos ADD COLUMN IF NOT EXISTS entregainmediata BOOLEAN NOT NULL DEFAULT FALSE;  -- v2.4: el taller no interviene, pasa a Listo al liquidarse
```

En `schema_v2.2.sql`, dentro de `CREATE TABLE pedidos` (por ejemplo junto a `canceladoen`,
con comentario `-- v2.4:`), y en `migraciones/v2.3_a_v2.4.sql` con `IF NOT EXISTS`.
La migración Alembic del backend (`0003_entrega_inmediata`) ejecuta solo el `ALTER`.

## Para qué

`POST /api/sales` recibe `immediate_delivery: true` cuando el front marca una venta de mostrador
como entrega inmediata de vitrina. Hoy el front la pasa a "Listo" solo si la pantalla de cobro
sigue abierta. Con la columna, el servidor la pasa a `Listo` cuando el pedido se liquida
(webhook, conciliación o pago manual), aunque se cierre la pantalla.
Código: `Backend/app/services/ledger.py` (`_set_totals`) y `Backend/app/services/sales.py`.

## Alternativa sin cambiar la base

Deducirlo del canal y de `desdeinventario`: no distingue una venta de vitrina que se entrega
al momento de una de existencia que se prepara después, y el front pidió una marca explícita.

## Resolución
- Estado: aplicada
- Fecha: 2026-12-03
- Motivo: columna aditiva con default; los pedidos existentes quedan en FALSE.
- Cambio aplicado, con el SQL pedido:
  - `schema_v2.2.sql`: `entregainmediata` dentro de `CREATE TABLE pedidos`, después de
    `canceladoen`, con `-- v2.4:`.
  - `migraciones/v2.3_a_v2.4.sql`: el `ALTER ... ADD COLUMN IF NOT EXISTS`, repetible.
  - `CAMBIOS.md`, cambio 12.
- Verificación (Postgres 16.2): `schema_v2.2.sql` aplica en base vacía; la v2.3 más
  `v2.3_a_v2.4.sql` (dos veces), la cadena desde la v2.2 original y la cadena del
  backend (`0001_schema_v2_3.sql` + `0002_idempotencia.sql` + el `ALTER`) dan el mismo
  `pg_dump --schema-only` que la base nueva (diff vacío); seeds, reportes y la prueba
  de respaldo y restauración siguen pasando.
