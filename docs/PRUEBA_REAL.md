# Prueba real de $0.01 (pey) - guía para José y Miguel

Última revisión: 6 de diciembre de 2026. **Primer cobro real hecho** en staging: un QR de
$0.01 generado desde el panel y pagado desde una app bancaria (llegó a la cuenta de Miguel).
Sin webhook configurado, la conciliación marcó la venta como pagada a los pocos minutos:
el caso "conciliación sin webhook" quedó comprobado. Faltan el webhook real, push, anticipo
y saldo, y el QR imprimible pagado dos veces. Los endpoints salen de `Backend/docs/API.md` (sección 6).

> **pey no tiene sandbox: cada cobro es dinero real.** Todo se prueba con $0.01.
> La cuenta de pruebas de la documentación de pey **es de un tercero y no devuelve
> los pagos**: hay que confirmar en el portal que la API key apunta a la cuenta
> bancaria de Miguel antes de pagar nada. Un centavo perdido no importa; el hábito
> de revisar la cuenta destino sí.

Quién hace qué: **José** corre los comandos y revisa el portal y la base;
**Miguel** paga desde la app de su banco (o desde un segundo teléfono) y confirma
que el centavo llegó a su cuenta.

## 0. Requisitos (todos, antes de empezar)

- [ ] **API key real** en `Backend/.env` (local) o en las variables del servicio, y
  `flask pey-check` responde `200 OK`. Solo consulta, no cobra.
- [ ] **URL pública con HTTPS** que llegue al backend, una de:
  - el servicio de staging en Render (preferible; ver `docs/DESPLIEGUE.md`), o
  - un túnel desde la Mac, por ejemplo `cloudflared tunnel --url http://127.0.0.1:8080`
    (da una URL `https://....trycloudflare.com`). El túnel cambia cada vez que se
    reinicia: hay que actualizar el webhook.
- [ ] **`APP_ORIGIN`** incluye esa URL (si no, todo POST del panel responde 403).
- [ ] **Webhook creado en el portal de pey** (Desarrollador > engrane de la API key):
  URL `https://<host>/api/webhooks/pey`, "Crear Webhook", y copiar el secreto
  `whsec_...` a `PEY_WEBHOOK_SECRET` (gestor de contraseñas; nunca en chat ni Notion).
  **Una API key admite un solo webhook**: staging y producción usan llaves distintas.
  Reiniciar el servicio después de guardar el secreto.
- [ ] **`PEY_MAX_AMOUNT`**: en **producción** `0.01` (con ese valor, cualquier cobro mayor
  responde 400 `PEY_MAX_AMOUNT`; sin definir también vale 0.01). En **staging** vale `5.00`
  (demo para el jurado con precios en centavos); para estas pruebas de $0.01 no estorba.
- [ ] **`SCHEDULER_ENABLED=1`** para la conciliación automática (caso 7).
- [ ] **Un producto de $0.01** con stock (por ejemplo 5): capturarlo en el panel con
  precio final con IVA de `0.01` y comprobar que la respuesta trae
  `price_final: "0.01"`. Si el redondeo lo deja en otro valor, no se puede usar para
  el QR imprimible; avisar a David. Para ventas normales basta una venta express con
  precio final `0.01`.
- [ ] Base de datos con esquema y `seed.sql` cargados, y usuario de Miguel creado.
- [ ] **Una consulta lista** para revisar resultados (`psql "$DATABASE_URL"`):

```sql
SELECT ridpedido, folio, estadopedido, estadopago, total, montopagado, saldo
  FROM pedidos ORDER BY ridpedido DESC LIMIT 5;
SELECT ridpago, ridpedido, estado, canalcobro, tipopago, monto, montorecibido,
       motivorevision, resolucionrevision, peytransactionid
  FROM pagos ORDER BY ridpago DESC LIMIT 10;
SELECT ridevento, tipoevento, resultado, ridpago, recibidoen
  FROM webhookeventos ORDER BY ridevento DESC LIMIT 10;
SELECT ridalerta, tipoalerta, titulo, leidaen FROM alertas ORDER BY ridalerta DESC LIMIT 5;
```

(No imprimir `webhookeventos.payload` en el video sin revisar: trae datos del pagador;
el backend guarda la CLABE enmascarada.)

## 1. Pase de seguridad antes de pagar

1. En el portal de pey, abrir la API key y confirmar la **cuenta CoDi vinculada**:
   debe ser la de Miguel.
2. Que Miguel confirme los últimos dígitos de esa cuenta y qué banco es.
3. Abrir en el navegador `https://<host>/api/health` (debe responder 200 con `db`).

## 2. Caso 1: QR de venta pagado -> webhook -> venta pagada y alerta

1. En el panel (`/equipo`) hacer una **venta express** de `0.01` con cobro por **QR**
   (API: `POST /api/sales` con `charge.method: "qr"`).
2. Dibujar el QR (`qr_string` tal cual) y que Miguel lo pague desde su app bancaria.
3. Esperado en menos de un minuto:
   - la pantalla de cobro (polling cada 2-3 s a `GET /api/sales/:id`) cambia a pagada;
   - la alerta "Recibiste $0.01" suena una vez (`GET /api/alerts`);
   - en la base: `pagos.estado = 'Pagado'`, `peytransactionid` lleno,
     `pedidos.estadopago = 'paid'`, un renglón en `webhookeventos` con
     `tipoevento = 'codi.qr.payment_received'` y `resultado = 'Procesado'`;
   - en la app de Miguel/portal: el centavo en su cuenta.
4. Anotar: hora de pago, folio, `peytransactionid`, `trackingkey`.
5. Revisar la forma real del aviso en `webhookeventos.payload` y compararla con
   `Backend/app/integrations/pey_client.py`; si algo difiere, avisar a David.
6. Si pasa a "Listo" automáticamente al pagarse (cambio en curso del backend),
   verificar `pedidos.estadopedido`; si no, debe seguir en `Pendiente`.

Si no llega nada: ir a "Qué revisar en Webhook Logs" (más abajo) y al caso 7.

## 3. Caso 2: push al teléfono

1. Venta express de `0.01` con `charge.method: "push"` y el teléfono de Miguel
   (10 dígitos, el de su CoDi).
2. Debe llegar la notificación al teléfono; Miguel la autoriza.
3. Esperado: evento `codi.pn.payment_received`, `pagos.canalcobro = 'Push'` pagado,
   alerta y venta pagada. Regla del servidor: máximo 3 envíos por teléfono cada 10
   minutos y 60 s de espera entre envíos (429 con `retry_after_seconds`).
4. Si el servidor responde 503 con `push_may_have_been_sent: true`, **revisar el
   celular antes de reenviar**: la notificación pudo haber llegado.

## 4. Caso 3: anticipo + saldo

1. Venta express de `0.02` con `payment_plan: "deposit"` y `deposit_amount: "0.01"`
   (el cliente es obligatorio). Cobro del anticipo por QR y pagarlo.
   Esperado: `estadopago = 'partial'`, `montopagado = 0.01`, `saldo = 0.01`, alerta
   con "Saldo: $0.01". `PEY_MAX_AMOUNT` permite el anticipo porque cada cobro es de 0.01 (en staging el tope es 5.00).
2. Cobrar el saldo con `POST /api/sales/:id/payments` y `method: "push"` (sin
   `amount` = saldo). Pagarlo.
3. Esperado: `estadopago = 'paid'`, `saldo = 0`, `liquidadoen` con fecha, dos filas
   en `pagos` (`Anticipo` y `Saldo`) y dos eventos de webhook.
4. Comprobar `GET /api/customers/balances`: el cliente sale en "Liquidados".

## 5. Caso 4: el mismo QR de una venta pagado dos veces

1. Crear una venta de `0.01` con QR y **pagarlo dos veces** (Miguel escanea y paga,
   y repite con el mismo QR antes de que venza; vigencia por omisión 15 min).
2. Esperado: el segundo pago **no suma de más**. Queda una fila de `pagos` con
   `motivorevision = 'QRPagadoDosVeces'` (o `PagoDeMas`), `pedidos.estadopago =
   'revisar'`, `needs_review = true`, y una alerta `payment_review`.
3. En el panel, decidir (`POST /api/payments/:id/review`): `reject` (y el centavo se
   devuelve fuera del sistema) o `accept`. Comprobar que el saldo y el estado se
   recalculan.
4. Nota de BD: esa segunda fila lleva `codiqrid` nulo y el id en `referenciapago`.

## 6. Caso 5: QR imprimible pagado dos veces

La documentación de pey dice que un QR **se puede pagar más de una vez** mientras
no expire. Esto **no se ha comprobado**; sin esta prueba no se debe imprimir.

1. Con el producto de `0.01`: `POST /api/printable-qrs` `{product_id}`; dibujar el
   `qr_string`. Anotar `num_ref` (empieza en 9000000).
2. Pagarlo **dos veces**, con unos minutos de diferencia.
3. Esperado: **dos ventas nuevas** (canal punto de venta, pago `QRImprimible`), cada
   una pagada, y el stock del producto baja 2. Cada una con su alerta.
4. Preguntas que esta prueba responde (anotar la respuesta): ¿pey permitió el
   segundo pago? ¿llegó un `transactionId` distinto? ¿`numRef` llegó igual?
5. Si pey **rechaza** el segundo pago o el QR queda de un solo uso, avisar al equipo:
   cambia la forma de imprimir (un QR por venta, no uno por arreglo).
6. Desactivar el QR de prueba: `POST /api/printable-qrs/:id/deactivate`. Un pago a
   un QR desactivado entra como `QRInactivo` (cuenta, pero va a revisión).

## 7. Caso 6: conciliación sin webhook

1. En el portal, **desactivar o romper temporalmente** el webhook (por ejemplo,
   cambiar la URL a una inexistente; anotar la original). Alternativa en local:
   apagar el túnel.
2. Crear una venta de `0.01` con QR y pagarla. La venta debe seguir **pendiente**.
3. Correr la conciliación: `cd Backend && flask reconcile` (o esperar a que la corra
   el programador, cada `RECONCILE_EVERY_MIN` = 3 min; o
   `POST /api/internal/reconcile` con el header `X-Internal-Token`).
4. Esperado: sale `applied: 1`, `list_ok: True`; la venta pasa a pagada, hay alerta
   y la fila de `pagos` queda `Pagado`. No debe aparecer un pago duplicado si
   después se restablece el webhook y pey reenvía (el aviso responde `duplicate`).
5. **Restablecer el webhook** con la URL y el secreto correctos.

## 8. Qué revisar en "Webhook Logs" del portal de pey

Desarrollador > engrane de la API key > "Webhook Logs".

- [ ] Hay una entrega por cada pago de los casos 1 a 5 (`codi.qr.payment_received` o
  `codi.pn.payment_received`).
- [ ] Cada entrega fue respondida con **200**. Un 401 = secreto equivocado
  (`PEY_WEBHOOK_SECRET`); un 503 = el servicio no tiene secreto; un 5xx = error en el
  servidor (pey reintenta).
- [ ] Los reintentos (si hubo) no duplicaron pagos: el backend responde 200 `duplicate`.
- [ ] En el caso 7 se ve la entrega fallida o ausente mientras el webhook estaba roto.
- [ ] Anotar el `webhook-id` de una entrega y buscarlo en `webhookeventos.webhookid`.
- [ ] No hay entregas sin pedido (`resultado = 'SinPedido'`) salvo que se hayan
  provocado.

## 9. Evidencia para el video (guardar fuera de git)

Guardar en una carpeta privada del equipo; **nada de llaves, secretos ni
`.env` a cuadro**.

- [ ] Pantalla de cobro con el QR de $0.01 y, enseguida, el cambio a "pagado".
- [ ] La alerta "Recibiste $0.01" (con sonido, si se graba audio).
- [ ] App del banco de Miguel con el pago y el movimiento en su cuenta.
- [ ] Portal de pey: la transacción y "Webhook Logs" con respuestas 200.
- [ ] Resultado de las consultas SQL (sin `payload` ni datos personales).
- [ ] El caso de anticipo + saldo hasta "Liquidado".
- [ ] El QR pagado dos veces y la pantalla de revisión.
- [ ] El QR imprimible pagado dos veces con las dos ventas.
- [ ] La conciliación sin webhook (`flask reconcile` con su resultado).
- [ ] Una tabla de resultados: caso, hora, folio, `peytransactionid`, resultado,
  quién lo hizo. (Un centavo por caso: en total unos $0.09.)

## 10. Al terminar

- [ ] Webhook restablecido y verificado; `flask pey-check` en 200.
- [ ] Cancelar o marcar las ventas de prueba (el CSV de contabilidad las incluye
  como pagos reales de $0.01) y regresar el stock del producto de prueba.
- [ ] Desactivar el QR imprimible de prueba y el producto de $0.01 si no se vende.
- [ ] En **producción** (otra API key y otro webhook): repetir al menos los casos 1,
  2 y 5 antes de abrir al público. **Solo entonces** cambiar `PEY_MAX_AMOUNT` a `0`
  en el panel de Render y reiniciar; mientras valga `0.01`, ningún cobro real pasa.
- [ ] Avisar el resultado del caso 5 al equipo antes de imprimir los QR.
