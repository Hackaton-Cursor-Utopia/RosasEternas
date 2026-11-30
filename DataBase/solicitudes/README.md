# Solicitudes de cambios de base de datos

El agente de base de datos es el único que escribe en `DataBase/` y el único que
aprueba y aplica cambios al esquema. Backend y frontend piden los cambios aquí,
**creando solo su archivo de solicitud** (es la única excepción a "solo lectura").

## Cómo pedir un cambio

1. Un archivo por petición: `BE-001-titulo-corto.md` (backend) o
   `FE-001-titulo-corto.md` (frontend). Numeración consecutiva por área.
2. Avisar al agente de base de datos con un mensaje que incluya el nombre del archivo.
3. Contenido:

```markdown
# BE-001: título corto

- Solicita: backend | frontend (nombre del agente o persona)
- Fecha: AAAA-MM-DD

## Qué se necesita
Tabla, columna, tipo, nulo/default, índice, valor de CHECK o vista.

## Para qué
Pantalla, endpoint o prueba que lo necesita (con ruta de archivo).

## Alternativa sin cambiar la base
Si existe, cuál es y por qué no basta.
```

## Cómo se resuelve

El agente de base de datos agrega al **final del mismo archivo**:

```markdown
## Resolución
- Estado: aprobada | aplicada | rechazada
- Fecha:
- Motivo:
- Cambio aplicado: (SQL y archivo, si procede)
- Verificación: (comando y resultado)
```

## Criterio

- **Se aplica (no radical):** columna nullable o con default, índice, valor nuevo
  en un `CHECK`, vista, longitud mayor de un campo.
- **No se aplica (radical):** renombrar o eliminar tablas o columnas, rehacer
  relaciones, cambiar llaves. Se rechaza con una recomendación para el equipo.

Todo cambio aplicado queda en [`../CAMBIOS.md`](../CAMBIOS.md). El esquema vigente
es `../schema_v2.2.sql` (las líneas nuevas llevan el comentario `-- v2.3:`).

Las reglas de oro del equipo (Notion) piden además comentar el cambio en la página
y obtener el visto bueno de Ernesto, David y Leonardo; eso lo hace una persona.
