@David — ya está listo `storage.py` para las imágenes de productos 🌹

**Qué es:** el módulo que sube las fotos a Cloudflare R2. Probado contra el bucket real (`rosas-eternas-media`): sube, guarda con `Content-Type: image/webp` y `Cache-Control: public, max-age=31536000`, y borra. 17 pruebas locales pasan.

**Cómo usarlo (la API es JSON, el front es React):** crea el endpoint que Leonardo llama desde el formulario de arreglo (`POST /api/uploads/image`):
```python
import storage

@app.post("/api/uploads/image")
@login_required                      # solo Miguel puede subir
def subir_imagen():
    archivo = request.files.get("imagen")
    if not archivo:
        return jsonify(error="Selecciona una imagen."), 400
    try:
        url = storage.upload_image(archivo)   # acepta el FileStorage de Flask directo
    except storage.ImageValidationError as e:
        return jsonify(error=str(e)), 400
    return jsonify(url=url), 201              # el front guarda esta URL en image_url al crear/editar el arreglo
```
Y cuando se cambia o se borra la foto de un arreglo: `storage.delete_image(url_vieja)` **después** del commit.
- Si la imagen no sirve (no es JPG/PNG/WebP, pesa más de 5 MB, está dañada) lanza `storage.ImageValidationError` con un mensaje en español; devuélvelo como 400 y el front lo muestra.
- Ella sola reduce a 1200 px, convierte a WebP y le pone nombre `products/<UUID>.webp`.
- Pon también `app.config["MAX_CONTENT_LENGTH"] = 6 * 1024 * 1024`.

**Para correrlo:**
1. `pip install -r requirements.txt` (boto3 + Pillow)
2. Copia `.env.example` a `.env` y llena las llaves (te las paso por privado, no por aquí). La URL pública se llama `R2_PUBLIC_URL` (en Render igual).
3. Prueba rápida: `python probar_r2.py`

**Archivos:** `storage.py`, `requirements.txt`, `.env.example`, `test_storage_local.py`, `probar_r2.py`, y `NOTA_IMAGENES.md` (explica el flujo completo y trae un ejemplo de ruta de Flask).

**Fotos de arranque:** `imagenes_r2.csv` (`archivo,url`) con las fotos de Miguel ya subidas, para el seed con Ernesto. Falta la foto real del Ramo Amatista y Carbón (la que teníamos era una copia de Lavanda Silvestre).
