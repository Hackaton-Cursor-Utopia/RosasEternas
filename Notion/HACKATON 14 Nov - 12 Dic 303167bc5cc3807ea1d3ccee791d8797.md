# HACKATON 14 Nov - 12 Dic

# OBJETIVO DEL HACKATON 🏆

No hay reto temático. Lo que piden es: ”**construyan algo real (app, negocio, arte, juego, hardware) donde cobrar con CoDi sea una parte natural y bien resuelta de la experiencia.”**

**Pey y Banxico quieren casos de uso reales que muestren que CoDi sirve en la vida diaria**: es instantáneo, no cobra comisión y funciona con QR, notificación push o enlace. El tema es libre, pero el cobro CoDi tiene que ser el corazón del proyecto.

# Criterios de evaluación

| Criterio | Peso |
| --- | --- |
| Uso de CoDi y del API de pey | **30%** |
| Impacto y relevancia | **25%** |
| Ejecución técnica | 15% |
| Experiencia y diseño (incluye el momento de pagar) | 15% |
| Originalidad | 15% |

# Lluvia de ideas 🌧️

## Propuesta by José

### aiContable.com

Bueno pues hace algunos meses compré el dominio [aiContable.com](http://aiContable.com) q x ahora solo tiene una landing page vibecodeada jaja (lo usé de prueba para aprender un poco como usar claude y esas cosas, pero es solo una landing). Estoy dispuesto a compartir el dominio para el hackatón.

**La idea es q…**

Crear punto de venta web para negocios pequeños que cobran con CoDi (API de pey):

- El vendedor captura total y concepto, y confirma la venta.
- Se genera el QR de CoDi y aparece en una pantalla para el cliente (otro celular o tablet).
- El cliente escanea y paga con su app del banco.
- Al vendedor le llega la alerta ("Recibiste $150", con voz o sonido).
- El pago entra al libro de ingresos, con un estimado de ISR e IVA para RESICO xq es el régimen más simple q existe y fácil de implementar.
- Ticket automático y, si nos alcanza el tiempo, factura (en modo de pruebas).
- Para ventas en línea: push de CoDi o enlace de pago.

### Tecnologías

- Despliegue de B.D NoSQL en fireStore de google ya q nos saldría gratis vs una B.D SQL ( Lo sé :,c a mi tambn me gusta sql, pero creanme q nos ofrece mucho esta herramienta y es gratis, perfecta para el hackaton)
- De Front-end podemos trabajar con cualquier framework web como Astro, React, HTML-CSS-JS (vanilla).
- Y de backend Python con Flask o Django. Podemos desplegarlo en googleCloud en cloud run.
- Para desplegar el front-end puede ser vercel, netlify, etc.

### Ilustración de como funcionaria…

![Gemini_Generated_Image_ru89woru89woru89.jpg](HACKATON%2014%20Nov%20-%2012%20Dic/1f0897ff-648f-4dcb-9909-dcf41ed45258.png)

(Ojo igual aqui es una venta fisica, pero igual propongo hacer la venta online y mandar el ticket por whats).

*esta imagen fue generada con ia XD

# PROYECTO:

<aside>
🌹

**Rosas Eternas**: sistema de ventas y cobro con CoDi para un negocio real de arreglos florales hechos de tela.

</aside>

**¿En qué consiste?** Rosas Eternas es el pequeño negocio de Miguel Ángel (y su tía) que hace arreglos florales de tela, por temporada y por encargo. Hoy recibe en promedio 3 pedidos por semana por WhatsApp y Facebook. Vamos a construir una aplicación web con la que Miguel registre su inventario, venda en físico o por encargo y cobre generando un QR de CoDi con el API de pey, enterándose en automático cuando el dinero entra a su cuenta. También habrá una tienda en línea sencilla donde el cliente elige sus arreglos, arma su carrito y paga con CoDi.

**Fases**

- **Fase 1 (esta página):** inventario, punto de venta, cobro con QR CoDi (incluido QR imprimible), alerta de pago, anticipos y control de saldos por cliente, registro de ventas con IVA automático y tienda en línea sencilla, todo funcionando en producción.
- **Fase 2 (solo si terminamos antes):** agente de WhatsApp y Messenger con IA, envío a domicilio y facturación.

**Datos clave**

| Dato | Valor |
| --- | --- |
| Equipo | José, David, Leonardo, Ernesto y Miguel (dueño del negocio e Integrador ante pey) |
| Stack Fase 1 | React + Vite (PWA), Flask, PostgreSQL, Cloudflare R2 (fotos) y Render (producción y staging) |
| Cierre de Postulación | 10 de diciembre de 2026, 23:59 (hora CDMX) |
| Cierre de Entregas | 12 de diciembre de 2026, 23:59 (hora CDMX) |
| Resultados | 14 de diciembre de 2026 al 31 de enero 2027 |
| Cómo nos evalúan | CoDi y API 30%, impacto 25%, ejecución técnica 15%, experiencia y diseño 15%, originalidad 15% |

<aside>
💡

Lo que pesa más es que el cobro CoDi sea el corazón del proyecto y que funcione de verdad en producción. Priorizamos eso sobre cualquier extra.

</aside>

# FASE 1:

**Objetivo:** que Miguel pueda registrar su inventario, vender (en físico, por encargo o desde la tienda en línea) y cobrar con un QR CoDi real, y que el sistema registre la venta y le avise en cuanto el pago llegue. También puede cobrar anticipos y ver qué clientes todavía le deben y cuáles ya liquidaron. Esta fase ya no incluye agente de IA, facturación automática ni envíos a domicilio (eso queda para Fase 2).

## Qué se va a hacer

1. **Acceso:** login para Miguel (un solo usuario vendedor).
2. **Inventario:** alta, edición y desactivación de arreglos. Campos: nombre, descripción, imagen, costo sin IVA, stock, si es solo de temporada (y cuál). El IVA (16%) y el precio final se calculan solos.
3. **Venta express:** para registrar una venta por encargo (WhatsApp o Facebook) con lo mínimo: nombre del arreglo y precio. Lo demás es opcional y hay un interruptor para decidir si se guarda o no en el inventario.
4. **Punto de venta:** buscador rápido de arreglos, carrito con cantidades (por ejemplo, 2 del mismo), total con IVA y botón para cobrar.
5. **Cobro con CoDi:** se crea el QR con el API de pey y se muestra grande en pantalla para que el cliente lo escanee con su app del banco.
6. **QR imprimible:** Miguel puede imprimir el QR de un arreglo (sin vencimiento) para cobrar sin internet. Cuando tenga conexión verá la venta registrada.
7. **Alerta de pago:** cuando el dinero cae, el sistema se entera por webhook, marca la venta como pagada y avisa a Miguel con sonido y mensaje.
8. **Anticipos y saldos:** al vender, Miguel elige cobrar el pago completo o un anticipo (por ejemplo 30% o 50%, o el monto que quiera) para empezar a trabajar el arreglo. El sistema guarda al cliente (nombre y teléfono) y lleva su saldo. El resto se cobra después con un nuevo QR CoDi o con una notificación push al teléfono del cliente. En las vistas del vendedor hay una pantalla de clientes con dos listas: **Con saldo pendiente** (los que todavía le deben) y **Liquidados** (los que ya pagaron todo).
9. **Registro de ventas:** historial con filtros, totales, IVA trasladado y exportación a CSV para su contabilidad.
10. **Tienda en línea sencilla** (se hace al final de la fase, cuando el punto de venta ya esté estable): catálogo público, carrito y pago con QR o notificación push de CoDi, con página de estado del pedido. Usa el mismo inventario y el mismo cobro.
11. **Despliegue:** producción y staging en Render, fotos en Cloudflare R2, cuentas a nombre de Miguel.
12. **En paralelo:** contabilidad e IVA de Miguel (José) y marketing en redes (Miguel).

## Diagramas

#### Deployment:

![arquitectura_rosas_eternas_produccion.png](HACKATON%2014%20Nov%20-%2012%20Dic/arquitectura_rosas_eternas_produccion.png)

#### Cómo funcionara nuestra aplicación:

![mermaid-diagram-2026-11-21-225003.png](HACKATON%2014%20Nov%20-%2012%20Dic/mermaid-diagram-2026-11-21-225003.png)

## Reglas de oro del equipo

- Los precios y totales **siempre se recalculan en el servidor**; el navegador nunca decide cuánto se cobra.
- Dinero con `Decimal` en Python y `NUMERIC(12,2)` en la base. Nunca `float`.
- La API key de pey y los secretos **solo viven en variables de entorno de Render**. Nunca en GitHub, Notion ni WhatsApp.
- Pruebas de cobro **solo con $0.01**.
- Un cambio en la base de datos o en un endpoint se avisa en esta página (comentario) y necesita el visto bueno de Ernesto, David y Leonardo antes de implementarse.
- Ramas de git: `main` (producción), `staging` (pruebas) y `feature/nombre` con pull request y revisión de otra persona.

## Hitos (propuesta, ajustable)

| Semana | Fechas | Meta |
| --- | --- | --- |
| 1 | 16 al 22 nov | Cuentas listas (pey, R2, Render), contrato de endpoints y diagrama ER aprobados, esqueleto desplegado en staging y primera prueba de cobro de $0.01 |
| 2 | 23 al 29 nov | Login e inventario completos (alta con imagen e IVA automático) y pantallas del punto de venta con datos de prueba |
| 3 | 30 nov al 6 dic | Venta, cobro CoDi, anticipos y saldos de clientes, webhook, alerta, historial y QR imprimible funcionando en producción con ventas reales |
| 4 | 7 al 12 dic | Tienda en línea, pulido, video, Postulación (límite 10 dic) y Entrega (límite 12 dic) |

## Tareas por persona

### 👩‍💻 José Manuel: R2, despliegue, contabilidad y coordinación

**Cloudflare R2 (fotos)**

- [x]  Crear la cuenta de Cloudflare a nombre de Miguel (su correo y su tarjeta) y activar R2.
- [x]  Crear el bucket `rosas-eternas-media` y habilitar lectura pública (para la demo basta el subdominio `r2.dev`).
- [x]  Crear un token de API de R2 limitado a ese bucket (Object Read & Write). Guardar Account ID, Access Key ID, Secret Access Key y endpoint en un gestor de contraseñas compartido, no en Notion ni en WhatsApp.
- [x]  Probar una subida con `boto3`: R2 es compatible con S3, endpoint `https://ACCOUNT_ID.r2.cloudflarestorage.com` y región `auto`.
- [x]  Escribir `storage.py` con `upload_image(file)`: valida tipo (jpg, png o webp) y tamaño máximo de 5 MB, reduce con Pillow a un máximo de 1200 px, convierte a WebP, la guarda como `products/UUID.webp` con `ContentType` y `CacheControl` (`public, max-age=31536000`) y devuelve la URL pública. Agregar también `delete_image(url)`.
- [x]  Resolver cómo se ven las imágenes en el front: la base de datos solo guarda la **URL pública** en `image_url`; Leonardo la usa directo en `img src` con `loading="lazy"`. La subida pasa por Flask (no desde el navegador), así que no se necesita CORS en el bucket. Dejar esto escrito en una nota para el equipo.
- [x]  Hacer el script `upload_existing_images.py`: sube todas las fotos de Miguel desde una carpeta y genera un CSV `archivo,url` para que Ernesto y David lo usen en los datos de arranque.
- [x]  Entregar `storage.py` a David y avisarle en esta página.

**Render (despliegue)**

- [ ]  Crear la cuenta de Render a nombre de Miguel (plan Hobby). El equipo no necesita asientos: el código se despliega desde GitHub.
- [ ]  Crear el repositorio en GitHub de forma que la cuenta de Miguel pueda conectarlo, y proteger `main` (solo cambios por pull request).
- [ ]  Preparar con David el `Dockerfile` en dos etapas: compila React y luego arma la imagen de Flask con `gunicorn` (1 worker y varios hilos).
- [ ]  Crear el servicio de **staging** (plan Free) desde la rama `staging` y el de **producción** (plan Starter, siempre encendido) desde `main`. Configurar el health check en `/api/health`.
- [ ]  Crear la base de producción en Render Postgres (Basic-256mb) y la de staging en Neon Free. Pasar las `DATABASE_URL` a Ernesto y David.
- [ ]  Cargar en Render las variables de entorno: `DATABASE_URL`, `SECRET_KEY`, `PEY_API_KEY`, `PEY_WEBHOOK_SECRET`, `R2_ACCOUNT_ID`, `R2_ACCESS_KEY_ID`, `R2_SECRET_ACCESS_KEY`, `R2_BUCKET` y `R2_PUBLIC_URL`.
- [ ]  Con la API key de Miguel, dar de alta el webhook en el portal de pey apuntando a `/api/webhooks/pey` de cada servicio. Son dos API keys distintas (staging y producción) porque cada key admite un solo webhook. Guardar cada secreto en su variable.
- [ ]  Prueba de punta a punta con David: crear QR, pagar $0.01, recibir webhook y ver la venta como pagada.
- [ ]  Verificar HTTPS, que los logs se vean y que producción no se duerma.

**Contabilidad (apoyo a Miguel)**

- [x]  Confirmar con Miguel que el cambio a RESICO como persona física quedó aplicado y tener su constancia de situación fiscal actualizada.
- [ ]  Confirmar la tasa de IVA de los arreglos y la regla de redondeo (por renglón o por venta) y comunicarla a David y Ernesto antes de programar el cálculo.
- [ ]  Definir con Ernesto las columnas del reporte para contabilidad: fecha, folio, concepto, subtotal, IVA, total, método (CoDi), ID de transacción y estatus.
- [ ]  Definir el tratamiento contable y fiscal de los anticipos: cuándo se registra el ingreso y se causa el IVA de cada pago, y qué se anota en cada cobro. Avisar a Ernesto y a David. El reporte para contabilidad debe salir por pago recibido (fecha, monto, tipo anticipo o saldo, y folio de la venta), no solo por venta.
- [ ]  Ayudar a Miguel a ordenar sus ingresos, costos de materiales, gastos y facturas recibidas en una plantilla compartida.

**Coordinación y entrega**

- [x]  Ser la Representante del Proyecto (propuesto): hacer la Postulación en el Portal antes del 10 de diciembre, 23:59. Nombre sin "CoDi" ni "pey", descripción, vincular a los 5 integrantes y declarar que no hay giros sensibles.
- [ ]  Revisar el 30 de noviembre los bounties publicados y decidir si nos inscribimos.
- [ ]  Redactar la descripción (máximo 500 palabras), las instrucciones de prueba (máximo 1000 palabras) y la declaración de componentes previos o de terceros.
- [ ]  Coordinar la grabación del video de máximo 3 minutos con un cobro real.

### 🌹 Miguel Angel: negocio, cuentas pey, contabilidad y marketing

**Cuenta de pey (urgente, tiene tiempos de espera)**

- [x]  Confirmar en el SAT su cambio a RESICO como persona física y pasarle la constancia actualizada a José.
- [x]  Crear su perfil en [portal.mipey.mx](http://portal.mipey.mx). En Finanzas, registrar su cuenta bancaria CoDi (la CLABE debe estar a su nombre; el registro con Banxico tarda hasta 5 días hábiles). Mientras tanto, vincular la cuenta de pruebas que indica la documentación.
- [x]  En la sección Desarrollador crear **dos API keys**, una para pruebas (staging) y otra para producción. Pasárselas a José por el gestor de contraseñas, nunca por WhatsApp ni por Notion.

**Contabilidad con José**

- [ ]  Compartir con José sus ventas de los últimos meses, costos de telas y materiales, gastos y facturas recibidas, y cómo cobra hoy a sus clientes.
- [ ]  Mantener al día un registro sencillo de cada venta y gasto mientras el sistema no esté listo.

**Anticipos y clientes**

- [ ]  Definir con José su política de anticipos: porcentaje por defecto (por ejemplo 30% o 50%), plazo para liquidar y qué pasa si el cliente cancela (si se devuelve o no el anticipo). La documentación del API que revisamos no incluye devoluciones, así que se harían desde su banco y se anotarían en la venta.
- [ ]  Pasar a José la lista de clientes que hoy le deben: nombre, teléfono, arreglo, total y cuánto ha abonado, para cargarla como datos reales y probar las pantallas de saldos.

**Catálogo (datos para el sistema)**

- [ ]  Llenar la plantilla con cada arreglo: nombre, descripción, **precio sin IVA**, stock, si es de temporada y de cuál.
- [ ]  Tomar fotos reales de cada arreglo: luz natural, fondo liso y 2 o 3 ángulos, en formato cuadrado y de al menos 1200 px. El nombre del archivo debe ser el nombre del arreglo.

**Marketing y credibilidad**

- [x]  Usar Grok (mes gratis) para investigar tendencias: formatos que funcionan para arreglos y regalos en México en Instagram, TikTok y Facebook, hashtags, mejores horas y fechas clave de diciembre (12 de diciembre y Navidad).
- [ ]  Armar un calendario de contenido: 3 publicaciones por semana y historias diarias. Mostrar el proceso hecho a mano, antes y después, arreglos de temporada y testimonios.
- [ ]  Guardar capturas de mensajes de clientes satisfechos (con su permiso) y reportar cada semana cuántos pedidos y vistas tuvo.
- [ ]  Dejar visible en sus perfiles que se paga con CoDi.
- [ ]  Guardar los mensajes que más repite a sus clientes (precios, tiempos de entrega, formas de pago) para la Fase 2.

**Pruebas**

- [ ]  Probar cada versión desplegada en su celular y mandar capturas de lo que no entienda.
- [ ]  Hacer al menos 5 ventas reales con CoDi antes del 10 de diciembre para tener métricas reales.
- [ ]  Participar en la grabación del video demo.

### 🎨 Leonardo Martinez: vistas (React + Vite)

**Arranque**

- [x]  Crear el proyecto Vite con React y la estructura `src/pages`, `components`, `api` y `hooks`. Acordar con David si usamos TypeScript o JavaScript.
- [ ]  Crear `api/client.js` con base `/api`, manejo de errores y redirección al login cuando el servidor responda 401.
- [x]  Preparar datos de prueba (MSW o archivos JSON) con base en el contrato de endpoints, para no depender de que el backend esté listo.
- [x]  Definir un estilo simple con los colores del negocio y botones grandes. Miguel va a usar esto en el celular.

**Pantallas**

- [x]  **Login:** correo y contraseña, con mensajes de error claros.
- [x]  **Inicio:** ventas de hoy (total y cantidad), total por cobrar a clientes con saldo, últimas 5 ventas y un botón grande "Nueva venta".
- [x]  **Inventario:** lista con foto, nombre, precio con IVA, stock y etiqueta de temporada. Buscador y filtros (temporada, sin stock).
- [x]  **Formulario de arreglo:** nombre, descripción, imagen con vista previa y barra de carga (`POST /api/uploads/image`), precio sin IVA, stock y temporada. Mostrar en vivo el IVA y el total (solo lectura; el servidor valida). Validar campos obligatorios.
- [x]  **Nueva venta (punto de venta):** buscador rápido con resultados al escribir, tarjetas de arreglos, carrito con más y menos, quitar y nota. Resumen con subtotal, IVA y total.
- [x]  **Venta express:** interruptor que cambia el formulario a nombre del arreglo y precio (lo demás opcional) y un segundo interruptor "Guardar en inventario", apagado por defecto.
- [x]  **Cómo paga el cliente:** en Nueva venta agregar el paso "Pago completo" o "Anticipo". Para anticipo mostrar botones de 30% y 50% y un campo para otro monto, con el saldo que quedaría. Pedir nombre y teléfono de 10 dígitos del cliente (el teléfono permite cobrar el saldo con notificación push), con autocompletar si ya existe. La pantalla de cobro debe indicar si el QR es de un anticipo, del saldo o del total, con el monto y lo que falta.
- [ ]  **Pantalla de cobro:** QR grande con `qrcode.react` usando el `qrString` que devuelve la API (nivel de corrección M, al menos 280 px y borde blanco), monto, folio y cuenta regresiva si hay vencimiento. Estados: esperando pago, pagado (verde, sonido y vibración) y vencido. Botones: imprimir QR, cancelar y nueva venta. Consultar el estado cada 2 o 3 segundos, o usar eventos del servidor si David lo implementa.
- [ ]  **Impresión del QR:** vista con `@media print` que incluya QR, nombre del arreglo, monto y logo, en tamaño de ticket o media hoja.
- [ ]  **Clientes y saldos:** pantalla con dos pestañas: **Con saldo pendiente** (clientes que todavía le deben) y **Liquidados** (los que ya pagaron todo). Cada cliente se muestra con nombre, teléfono, arreglo, total, lo pagado, lo que falta, fecha del último pago y una etiqueta de estado (Anticipo pagado o Liquidado). Buscador por nombre o teléfono y, arriba, el total por cobrar.
- [ ]  **Detalle del cliente:** lista de sus pagos (fecha, monto, anticipo o saldo) y botones "Cobrar saldo" (QR o notificación push al teléfono del cliente) y "Cobrar otro monto". Al pagarse, la fila pasa sola a Liquidados con la alerta de pago.
- [ ]  **Historial de ventas:** lista con filtros (hoy, semana, mes, estatus, canal), detalle por venta, totales y botón "Exportar CSV".
- [ ]  **Alerta de pago:** aviso global "Recibiste $X" con sonido. Incluir un botón "Activar sonido", porque los navegadores solo reproducen audio tras un toque del usuario.
- [ ]  **Tienda pública (`/tienda`)**, al final de la fase: catálogo solo con arreglos activos y con stock, detalle, carrito, datos del cliente (nombre, whatsapp o messenjer, entrega o recoger, notas), pantalla de pago con QR y página para ver el estado del pedido.
- [ ]  **PWA (si hay tiempo):** manifest, íconos y service worker con `vite-plugin-pwa`; guardar catálogo e imágenes y mostrar aviso sin conexión.

**Calidad**

- [x]  Diseñar primero para celular y revisar en Chrome de Android y Safari de iPhone.
- [ ]  Cada pantalla debe tener estados de carga, vacío y error, textos claros en español y buen contraste.
- [ ]  Nunca calcular el precio final como verdad: se muestra lo que responde el servidor.
- [x]  Pedir a David cualquier endpoint que falte y a Ernesto cualquier campo nuevo, siguiendo la regla de cambios.

**Mockups (David y Leo) →** **Son libres** de cambiar el diseño solo para que sen den una idea💡

![Screenshot 2026-11-16 at 12.53.53 p.m..png](HACKATON%2014%20Nov%20-%2012%20Dic/e2a76cfe-c213-4b51-9e56-726a330b40c2.png)

![Screenshot 2026-11-16 at 12.53.48 p.m..png](HACKATON%2014%20Nov%20-%2012%20Dic/9abdaa36-1493-4bef-8298-5cda7dea74c8.png)

### ⚙️ David Manzano: lógica (backend Flask) y apoyo en vistas

**Base del backend**

- [ ]  Estructurar Flask con application factory, blueprints (`auth`, `products`, `sales`, `shop`, `webhooks`), configuración por variables de entorno y un `.env.example` sin secretos.
- [ ]  Conectar SQLAlchemy y Alembic con los modelos de Ernesto, usando `DATABASE_URL`.
- [ ]  Login de Miguel con contraseña con hash y sesión o JWT en cookie HttpOnly. Crear el usuario inicial y limitar intentos de login.
- [ ]  CRUD de productos. Función `calc_totals(items)` con `Decimal` y `ROUND_HALF_UP`, usando la regla que defina José, con pruebas unitarias.
- [ ]  Endpoint `POST /api/uploads/image` que use el `storage.py` de José.

**Ventas y cobro**

- [ ]  `POST /api/sales`: validar la entrada, recalcular precios desde la base (nunca confiar en el cliente), crear la venta en estado `pending` con sus renglones y, si es venta express con "guardar en inventario" activo, crear también el producto.
- [ ]  Generar el `numRef` como el id numérico de la venta (máximo 7 dígitos).
- [ ]  Crear `pey_client.py` con `create_qr`, `create_push` y `list_transactions`: `requests` con timeout de 10 segundos, cabecera `Authorization: Bearer`, manejo de errores 400, 500 y 503 (reintentar 503 un par de veces) y sin escribir nunca la API key en los logs.
- [ ]  Al crear la venta, llamar `POST /codi/qr` con `amount`, `concept` (por ejemplo "Rosas Eternas #123"), `expiration` y `numRef`, y `metadata` con el id de la venta. Guardar el `codi_qr_id` y devolver `qrString` y vencimiento.
- [ ]  Endpoint para el QR imprimible: mismo cobro con `expiration` en 0 (sin vencimiento) para un arreglo. Probar con $0.01 si un mismo QR admite varios pagos antes de imprimir nada y avisar al equipo el resultado.
- [ ]  `GET /api/sales/:id` para el estado, `GET /api/sales` con filtros por fecha, estatus y canal, `POST /api/sales/:id/cancel` y exportación CSV con las columnas que defina José.

**Anticipos y saldos**

- [ ]  Ampliar `POST /api/sales` con `payment_plan`: modo `full` o `deposit` y, para anticipo, `deposit_amount` (mayor que 0 y menor que el total). El anticipo exige cliente (nombre y teléfono de 10 dígitos): crearlo o reutilizarlo por teléfono.
- [ ]  Cada cobro (anticipo, saldo o pago total) es una fila en `payments` con tipo, monto, estado (`pending`, `paid`, `expired`), `codi_qr_id` y método. El `numRef` sigue siendo el id numérico de la venta; el cobro se identifica con `metadata` (`saleId` y `paymentId`) y con el `codi_qr_id`.
- [ ]  `POST /api/sales/:id/payments`: crea un nuevo cobro por el saldo (o por un monto menor), con QR o con notificación push (`POST /codi/pn` usando el teléfono del cliente). Rechazar montos mayores al saldo.
- [ ]  Estado de pago de la venta calculado con la suma de los pagos recibidos: `pending` (nada pagado), `partial` (anticipo pagado, falta saldo) y `paid` (liquidada). Devolver siempre `total`, `amount_paid` y `balance`.
- [ ]  Si llega un pago que rebasa el saldo (por ejemplo, el mismo QR pagado dos veces), marcar la venta como `revisar` y no sumar de más.
- [ ]  `GET /api/customers/balances?status=pending` y `?status=settled`: clientes con saldo pendiente y clientes liquidados, con total vendido, abonado, saldo, fecha del último pago y fecha de liquidación. `GET /api/customers/:id` con sus ventas y pagos. Agregar el filtro `payment_status` a `GET /api/sales`.
- [ ]  Regla de stock: descontarlo cuando llega el primer pago (anticipo o total), para apartar el arreglo. Definir con Miguel si el stock se regresa cuando una venta con anticipo se cancela.
- [ ]  Cancelar una venta con anticipo: marcarla `cancelled` con una nota. La devolución del dinero se hace fuera del sistema.
- [ ]  Opcional, a confirmar con Miguel y José: registrar un pago manual (efectivo o transferencia) con monto y nota, marcado como manual y no CoDi.
- [ ]  Pruebas: anticipo más saldo que suman el total, pago de más, dos pagos parciales, webhook duplicado y cancelación.

**Webhook y alertas**

- [ ]  `POST /api/webhooks/pey`: leer el cuerpo crudo (`request.get_data(as_text=True)`), validar la firma con la librería `standardwebhooks` y responder 200 rápido.
- [ ]  Idempotencia: guardar el header `webhook-id` en una tabla con valor único para ignorar reintentos.
- [ ]  Al recibir `codi.qr.payment_received`: buscar la venta por `metadata` o por `numRef`, validar que el monto coincida con el del cobro que se generó (anticipo, saldo o pago total), marcar ese cobro como pagado, actualizar lo abonado de la venta (parcial si falta saldo, pagada si ya se cubrió el total), guardar la transacción (`transactionId`, `trackingKey`, `datePaid`) y, si es el primer pago de la venta, descontar el stock dentro de una transacción con bloqueo de filas. Si el monto no coincide, marcarla como `revisar`.
- [ ]  Conciliación: una tarea con APScheduler dentro del mismo servicio (con 1 solo worker) que cada 2 o 3 minutos consulte `GET /transaction/api-key`, marque como pagados los cobros pendientes que aparezcan y venza los expirados. Así no se pierde un cobro si falla un webhook.
- [ ]  Alerta en vivo: endpoint de eventos del servidor (SSE) o de consulta rápida para que la pantalla de Miguel se entere del pago. Coordinar con Leonardo cuál usar.

**Tienda en línea (al final de la fase)**

- [ ]  `GET /api/shop/products` público (solo activos y con stock) y `POST /api/shop/orders` que cree el pedido y el QR, con opción de notificación push de CoDi (`POST /codi/pn`) usando el teléfono del cliente.
- [ ]  Estado del pedido con un token imposible de adivinar. Limitar peticiones, validar teléfono y no exponer datos de otros clientes.

**Seguridad y calidad**

- [ ]  Validar todas las entradas, límites de tamaño, sin SQL crudo, CORS cerrado si es el mismo origen y cabeceras de seguridad.
- [ ]  Pruebas con `pytest`: IVA, creación de venta, webhook firmado de prueba, idempotencia y venta con monto distinto. Después, una prueba real de $0.01.
- [ ]  Mantener documentados los endpoints (tabla u OpenAPI) para Leonardo.
- [ ]  Apoyo en vistas: sesiones de trabajo en pareja con Leonardo en la pantalla de cobro y en la tienda.

### 🗄️ Ernesto Bautista: base de datos, diagrama y puente entre vistas y lógica

**Diseño**

- [x]  Reunirse con David y Leonardo para listar entidades y campos de cada módulo de la sección "Qué se va a hacer".
- [x]  Hacer el **diagrama entidad-relación** ([dbdiagram.io](http://dbdiagram.io), [draw.io](http://draw.io) o directamente con IA) con `users`, `products`, `sales`, `sale_items`, `payments` y `webhook_events`, con relaciones y cardinalidades. Subir la imagen a esta página.
    
    ![Diagrama_v2.2.png](HACKATON%2014%20Nov%20-%2012%20Dic/Diagrama_v2.2.png)
    
- [x]  Escribir el diccionario de datos: tipo, si admite nulos, valor por defecto, índices y descripción de cada campo.
    
    [Diccionario_de_Datos_Dulce_Eternidad_v2.2.docx](HACKATON%2014%20Nov%20-%2012%20Dic/Diccionario_de_Datos_Dulce_Eternidad_v2.2.docx)
    
- [x]  Aplicar las reglas: dinero en `NUMERIC(12,2)`, tasa de IVA guardada por renglón, copia del nombre y precio dentro de `sale_items` (para no alterar ventas pasadas si cambia el producto), estados como valores fijos (`pending`, `paid`, `cancelled`, `expired`, `revisar`), fechas en UTC y productos desactivados sin borrarlos (`is_active`).
- [x]  Definir el identificador de venta como número entero de máximo 7 dígitos, porque el API de pey lo usa como `numRef`.
- [x]  Agregar la tabla `customers` (nombre, teléfono de 10 dígitos único y notas) y `sales.customer_id`, obligatorio cuando hay anticipo, para reutilizar clientes.
- [x]  Modelar pagos parciales: una venta puede tener varios `payments`. Cada fila lleva `kind` (`deposit`, `balance` o `full`), `amount`, `status` (`pending`, `paid` o `expired`), `codi_qr_id`, `pey_transaction_id` (solo al pagarse), `paid_at` y `method` (`codi` o `manual`).
- [x]  En `sales`, agregar `amount_paid`, `balance` (total menos abonado), `payment_status` (`pending`, `partial` o `paid`) y `settled_at` (fecha de liquidación). Decidir con David si se guardan o se calculan con una vista; lo que se guarde se actualiza en la misma transacción que registra el pago.
- [x]  Crear la vista SQL de saldos por cliente: total vendido, abonado y saldo, con estado Con saldo o Liquidado y fecha del último pago. La usan las vistas del vendedor.
- [x]  La consulta del CSV de contabilidad debe salir por pago recibido, con el tipo (anticipo, saldo o total) y el folio de la venta.
- [x]  Crear los índices: `sales(status, created_at)`, `payments(pey_transaction_id)` único, `webhook_events(webhook_id)` único y `products(is_active, name)`.

**Implementación**

- [ ]  Escribir con David los modelos SQLAlchemy y la migración inicial de Alembic. Revisar cada migración antes de que se despliegue.
- [x]  Dejar un Postgres local con Docker Compose para que todo el equipo trabaje con la misma base.
- [ ]  Con Miguel, preparar Postgres de producción (Render) y de staging (Neon).
- [ ]  Preparar datos de arranque: el usuario de Miguel, 9 arreglos de ejemplo (con las URLs del CSV de José) y ventas de ejemplo para probar el historial.
- [x]  Escribir las consultas de reportes: ventas por día, semana y mes, IVA trasladado, arreglos más vendidos y stock bajo, y la consulta del CSV de contabilidad.
- [ ]  Crear un script de respaldo con `pg_dump`, ejecutarlo antes de la Entrega y probar que se puede restaurar.

**Puente entre áreas**

- [ ]  Escribir el **contrato de endpoints** con David y Leonardo: ruta, método, parámetros y ejemplo de respuesta en JSON. Revisarlo juntos antes de empezar a programar y mantenerlo actualizado.
- [ ]  Hacer una reunión corta de 15 minutos los lunes, miércoles y viernes con David y Leonardo para revisar cambios de base de datos y de endpoints.
- [ ]  Cuidar que ningún cambio de campos o rutas se haga sin comentarlo en esta página.

## Checklist de Entrega (10 de diciembre, 23:59)

- [ ]  Proyecto postulado en el Portal con los 5 integrantes vinculados (límite 10 de diciembre).
- [ ]  Descripción de máximo 500 palabras que explique cómo usamos el API de pey.
- [ ]  Demo pública accesible sin invitación, con credenciales de prueba si pide login.
- [ ]  Video de máximo 3 minutos con el flujo completo: se genera el cobro CoDi y la app reacciona al pago.
- [ ]  Instrucciones de prueba de máximo 1000 palabras.
- [ ]  Declaración de componentes previos o de terceros (o mención de que no hay).
- [ ]  Lista final de integrantes igual a la del Portal.
- [ ]  Producción funcionando con la cuenta bancaria CoDi de Miguel activa.

## Para la Fase 2 (no se hace ahora)

- Agente de WhatsApp y Messenger con IA, envío a domicilio, facturación (PAC), dominio propio y los costos de cada uno, que hay que investigar cuando lleguemos ahí.

**¿Por qué?** no la fase 2 todavía, si Miguel empieza a tener mucho éxito y muchos pedidos ya avanzamos al siguiente paso para que el agente responda cuando Miguel esté ocupado, o si son muchos pedidos ya contratar un servicio de mensajería e ir por nuestro mercado Objetivo que es CDMX (lo veo lejano)