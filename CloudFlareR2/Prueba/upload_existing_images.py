"""Sube a R2 todas las fotos de una carpeta y genera un CSV archivo,url.

Cada foto pasa por storage.upload_image (valida, reduce a 1200 px, convierte a
WebP y la guarda como products/<UUID>.webp). El CSV sirve para los datos de
arranque: la columna `url` es lo que va en `image_url` de la base de datos.

Uso:
    python upload_existing_images.py images/                 # -> imagenes_r2.csv
    python upload_existing_images.py images/ -o seed.csv
    python upload_existing_images.py images/ --dry-run       # solo valida, no sube

Es re-ejecutable: si el CSV de salida ya existe, se saltan los archivos que ya
tienen URL (no se duplican objetos en R2). Usa --force para subir todo de nuevo.
Fotos idénticas (mismo contenido) se suben una sola vez y se avisa.
Solo lee archivos de la carpeta indicada (no entra a subcarpetas).
"""

from __future__ import annotations

import argparse
import csv
import hashlib
import io
import os
import sys

import storage

EXTENSIONS = {".jpg", ".jpeg", ".png", ".webp"}


def _read_existing(csv_path: str) -> dict[str, str]:
    if not os.path.exists(csv_path):
        return {}
    with open(csv_path, newline="", encoding="utf-8") as fh:
        return {row["archivo"]: row["url"] for row in csv.DictReader(fh) if row.get("url")}


def main(argv=None) -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("carpeta", help="Carpeta con las fotos (jpg, png o webp)")
    parser.add_argument("-o", "--output", default="imagenes_r2.csv", help="CSV de salida (default: imagenes_r2.csv)")
    parser.add_argument("--dry-run", action="store_true", help="Valida y convierte, pero no sube nada")
    parser.add_argument("--force", action="store_true", help="Ignora el CSV existente y sube todo de nuevo")
    args = parser.parse_args(argv)

    storage.load_dotenv()
    if args.dry_run:
        if not os.environ.get("R2_PUBLIC_URL"):
            os.environ["R2_PUBLIC_URL"] = "https://dry-run.invalid"
    elif not os.environ.get("R2_PUBLIC_URL"):
        print("Falta R2_PUBLIC_URL (URL pública del bucket) en el entorno o en .env", file=sys.stderr)
        return 2

    files = sorted(
        f for f in os.listdir(args.carpeta)
        if os.path.isfile(os.path.join(args.carpeta, f))
        and not f.startswith(".")
        and os.path.splitext(f)[1].lower() in EXTENSIONS
    )
    if not files:
        print(f"No hay imágenes jpg/png/webp en {args.carpeta}", file=sys.stderr)
        return 1

    done = {} if args.force else _read_existing(args.output)
    rows: list[tuple[str, str]] = []
    by_hash: dict[str, str] = {}  # contenido -> archivo, para detectar duplicados
    errors = 0

    for name in files:
        path = os.path.join(args.carpeta, name)
        with open(path, "rb") as fh:
            data = fh.read()
        digest = hashlib.sha256(data).hexdigest()
        if digest in by_hash:
            print(f"⚠️  {name}: es idéntica a {by_hash[digest]} (revísala con quien tomó las fotos)")
        by_hash.setdefault(digest, name)

        if name in done:
            print(f"↷  {name}: ya estaba subida")
            rows.append((name, done[name]))
            continue

        try:
            if args.dry_run:
                original = storage.get_client
                storage.get_client = lambda: _NoUpload()  # type: ignore[assignment]
                try:
                    storage.upload_image(io.BytesIO(data))
                finally:
                    storage.get_client = original  # type: ignore[assignment]
                print(f"✓  {name}: válida (dry-run, no se subió)")
                continue
            url = storage.upload_image(io.BytesIO(data))
        except storage.ImageValidationError as exc:
            errors += 1
            print(f"✗  {name}: {exc}", file=sys.stderr)
            continue
        rows.append((name, url))
        print(f"✓  {name} -> {url}")

    if not args.dry_run:
        with open(args.output, "w", newline="", encoding="utf-8") as fh:
            writer = csv.writer(fh, lineterminator="\n")
            writer.writerow(["archivo", "url"])
            writer.writerows(rows)
        print(f"\nCSV escrito: {args.output} ({len(rows)} filas, {errors} errores)")
    return 1 if errors else 0


class _NoUpload:
    def put_object(self, **_kw):
        pass


if __name__ == "__main__":
    sys.exit(main())
