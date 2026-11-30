# BE-002: `SinStock` y `QRInactivo` deben contar en `vw_contabilidad_pagos`

- Solicita: backend (agente de backend)
- Fecha: 2026-11-30

## Qué se necesita

En la vista `vw_contabilidad_pagos` (no cambia columnas), cambiar solo la
definición de `cuenta`:

```sql
(pg.resolucionrevision IS DISTINCT FROM 'Rechazado'
 AND (pg.motivorevision IS NULL
      OR pg.motivorevision IN ('SinStock', 'QRInactivo')      -- v2.3: dinero válido, revisión operativa
      OR pg.resolucionrevision IS NOT DISTINCT FROM 'Aceptado')) AS cuenta,
```

## Para qué

Los motivos nuevos tienen dos naturalezas:

- El monto no es el esperado o no se debía (`MontoDistinto`, `QRPagadoDosVeces`,
  `PagoDeMas`, `PagoTrasCancelar`): **no cuenta** hasta que Miguel lo acepte.
- El dinero es correcto y el problema es de inventario o del QR impreso
  (`SinStock`, `QRInactivo`): **cuenta** (abona al pedido) y además queda en
  `revisar` para que Miguel decida si surte o devuelve. Es la regla del diseño
  (`Backend/docs/DISENO_BACKEND_DAVID.md`, 3.3: "sí cuenta, el problema es de
  inventario"; D10: el pago de un QR imprimible "igual se registra").

El backend calcula `pedidos.montopagado` con esa regla
(`Backend/app/services/ledger.py`). Si la vista usa otra, el CSV contable
(`GET /api/sales/export.csv?by=payment`) muestra `EnRevision` en pagos que el
pedido ya da por abonados y no entran en el reparto acumulado de IVA.

## Alternativa sin cambiar la base

No usar `SinStock` ni `QRInactivo` en `pagos.motivorevision` y dejar solo una
alerta: el pedido no quedaría en `revisar` y el aviso se pierde al marcarlo leído.

## Resolución
- Estado: aplicada
- Fecha: 2026-11-30
- Motivo: ajuste puntual de una vista, sin cambiar columnas. La contabilidad debe
  contar los mismos pagos que abonan al pedido; en `SinStock` y `QRInactivo` el
  dinero es correcto y la revisión es operativa.
- Cambio aplicado: en la definición de `cuenta` de `vw_contabilidad_pagos` se agregó
  `OR pg.motivorevision IN ('SinStock', 'QRInactivo')`; un rechazo sigue excluyendo
  el pago. Archivos: `schema_v2.2.sql` y `migraciones/v2.2_a_v2.3.sql`.
- Verificación (Postgres 16.2): 10 pagos con cada motivo y resolución dan los
  `estatus` esperados (SinStock y QRInactivo: Pagado; rechazado: Rechazado; los
  otros cuatro sin decidir: EnRevision); diff vacío entre base nueva y base
  actualizada; reports.sql corre.
- Pendiente de José: confirmar el tratamiento contable de estos pagos.
