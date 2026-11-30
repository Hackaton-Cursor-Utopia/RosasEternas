# FE-001: extra "pliego combinado" en el catálogo Extras

- Solicita: frontend (agente de Frontend)
- Fecha: 2026-11-30

## Qué se necesita

Una opción más en el catálogo `Extras` (dato en `seed.sql`, sin cambio de esquema),
para que el papel bicolor del ramo personalizado lo cobre el servidor.

SQL propuesto:

```sql
INSERT INTO catalogodescriptivo (ridcatalogo, clave, nombreitem, icono, precioextra, orden)
SELECT c.ridcatalogo, 'pliego-combinado', 'Pliego de papel combinado', 'layers', 35.00, 3
FROM catalogomaestro c
WHERE c.nombrecatalogo = 'Extras'
ON CONFLICT (ridcatalogo, clave) DO NOTHING;
```

**Precio pendiente de confirmar con Miguel.** El front mostraba "+ $35" fijo
(`Frontend/src/lib/atelier.ts`, `PRECIO_PLIEGO_COMBINADO`). `precioextra` es sin IVA,
así que con 35.00 el cliente pagaría $40.60. Si Miguel quiere que el total suba
exactamente $35 con IVA, el valor sería 30.17 (daría $35.00).

## Para qué

`Frontend/src/pages/PersonalizarPage.tsx`. El front ya manda
`extras: [{"key": "pliego-combinado"}]` solo si esa clave existe y está activa en
`GET /api/catalogos`; el monto lo toma de la respuesta del servidor. Si la clave no
existe, el segundo papel no se cobra y la pantalla no anuncia ningún cargo.

## Alternativa sin cambiar la base

Miguel puede darla de alta desde el panel (Colores, Papeles y Extras), pero el panel
genera la clave a partir del nombre: debe quedar exactamente `pliego-combinado`
(con el nombre "Pliego combinado" la clave sale así). No queda en el seed, así que se
perdería al recrear la base.

## Resolución
- Estado: aplicada (desactivada; precio pendiente de Miguel)
- Fecha: 2026-11-30
- Motivo: es un dato, sin cambio de esquema. La clave queda fija y no se pierde al
  recrear la base, pero no se cobra un precio que el negocio no ha confirmado.
- Cambio aplicado: en `seed.sql`, `Extras` / `pliego-combinado` ("Pliego de papel
  combinado", ícono `layers`, orden 3), `activo = FALSE`, `precioextra = 30.17` sin
  IVA como **ejemplo**: $35.00 con IVA, lo que anunciaba la pantalla. Para $35 más
  IVA sería 35.00.
- Para activarlo: Miguel confirma el precio, lo ajusta si hace falta y lo activa
  desde el panel (no crear otro: la clave saldría distinta). En una base que ya
  existe basta correr `seed.sql` otra vez.
- Verificación (Postgres 16.2): `seed.sql` dos veces deja una sola fila; sin sesión
  `GET /api/catalogos` no la muestra y el backend no la encuentra; activada en una
  transacción que se deshizo, el backend la resuelve y 30.17 da $35.00 con IVA.
