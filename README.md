# Dulce Eternidad · sistema de ventas con CoDi

> **Rama `produccion`: el sistema en uso por el negocio, en <https://dulce-eternidad.onrender.com/tienda>.** Aquí solo llega lo que ya se probó en `staging`. Para trabajar en el código, usa la rama `staging` (pruebas con el sistema desplegado) o `Dev-Jose` (desarrollo); ahí está la documentación técnica completa.

**Tienda:** <https://dulce-eternidad.onrender.com/tienda>

## Qué es

**Dulce Eternidad** (Rosas Eternas) es el negocio de Miguel Ángel en la Ciudad de México: arreglos florales hechos de tela, por temporada y por encargo. Antes recibía unos 3 pedidos por semana por WhatsApp y Facebook y cobraba a mano.

Este sistema le permite **vender y cobrar con CoDi**, el cobro digital de Banxico, a través de la API de **pey**: el cliente paga desde la app de su banco, sin comisión, y el dinero llega en segundos a la cuenta de Miguel. El sistema se entera solo del pago y le avisa.

Proyecto para el hackatón de pey y Banxico (postulación y entrega: 15 de diciembre de 2026, 23:59).

## Cómo se cobra

1. Miguel registra la venta en el panel: arreglos del inventario o una venta express por nombre y precio. El sistema calcula el IVA y el total.
2. Se genera un **QR de CoDi** en pantalla, o una **notificación push** al celular del cliente.
3. El cliente paga desde la app de su banco.
4. pey avisa al sistema (webhook) y, como respaldo, el sistema consulta a pey cada pocos minutos (conciliación).
5. La venta pasa sola a **pagada**, suena la alerta "Recibiste $X" y el pago queda en el historial para la contabilidad.

El sistema nunca da por pagado un cobro sin la confirmación de pey, y si un QR se paga dos veces o con un monto distinto, lo manda a revisión en lugar de sumarlo.

## Qué hace

**Para Miguel (panel)**

- **Vender:** punto de venta con buscador y carrito, venta express, encargos personalizados (color, papel, moño, extras y dedicatoria), pedidos con estado de taller y entrega, y cobro de saldos.
- **Anticipos y saldos:** cobro del 30 %, 50 % u otro monto para empezar el arreglo, y el resto después con otro QR o una notificación push. Lista de clientes con saldo pendiente y liquidados.
- **QR imprimible:** un QR sin vencimiento por arreglo, en ticket o media hoja, para cobrar sin internet.
- **Resumen:** ventas de hoy, la semana y el mes, lo que falta por cobrar, IVA trasladado del mes, pagos en revisión, pedidos en marcha, inventario bajo y más vendidos.
- **Administración:** inventario con fotos, catálogos de colores, papeles y extras, historial con filtros y exportación a CSV para contabilidad (RESICO).

**Para los clientes (tienda en línea)**

- Catálogo con los arreglos disponibles, carrito, entrega a domicilio en CDMX o recoger en sucursal, y pago con QR o notificación CoDi.
- **Taller:** diseña tu ramo eligiendo número de rosas, colores, papel, moño y extras, con vista previa.
- Página para ver el estado del pedido.
- Se puede instalar en el celular como app (PWA).

## Con qué está hecho

| Parte | Tecnología |
|---|---|
| Tienda y panel | React + Vite (TypeScript), Tailwind, PWA |
| Lógica y cobros | Flask (Python), API de pey (CoDi) |
| Datos | PostgreSQL |
| Fotos | Cloudflare R2 |
| Hospedaje | Render |

El código está en tres repositorios de la organización `Hackaton-Cursor-Utopia`: este (`RosasEternas`, con la base de datos y la documentación) y los submódulos `Backend/` (`RosasEternasBackend`) y `Frontend/` (`RosasEternasVistas`).

## Equipo

| Persona | Responsabilidad |
|---|---|
| Miguel Ángel | Dueño del negocio e integrador ante pey |
| José | Despliegue, fotos, contabilidad y coordinación |
| David | Lógica y cobros (backend) |
| Leonardo | Tienda y panel (frontend) |
| Ernesto | Base de datos |

## Ramas

| Rama | Para qué |
|---|---|
| `produccion` | Sistema en producción en <https://dulce-eternidad.onrender.com/tienda> (esta rama) |
| `staging` | Pruebas con el sistema desplegado en <https://rosas-eternas-staging.onrender.com> |
| `Dev-Jose` | Desarrollo; se sube a `staging` para probar |
| `main` | Solo la estructura inicial del repositorio |

Al pasar cambios de `staging` a `produccion`, conserva este README: cada rama tiene el suyo.
