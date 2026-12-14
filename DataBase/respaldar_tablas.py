"""Respaldo en CSV de todas las tablas de una base remota (Neon/Render) sin pg_dump.

El pg_dump portátil de ~/.rosas-tools no trae SSL; psycopg sí. La URL se pide sin
mostrarla y no se guarda. Crea DataBase/respaldos/<base>_<fecha>/<tabla>.csv
(la carpeta respaldos/ no se sube a git).

    source ~/.rosas-tools/env.sh
    python DataBase/respaldar_tablas.py

Para restaurar una tabla: COPY <tabla> FROM STDIN WITH (FORMAT csv, HEADER true).
"""

import getpass
import sys
from datetime import datetime
from pathlib import Path
from urllib.parse import urlsplit

import psycopg

AQUI = Path(__file__).resolve().parent


def main() -> int:
    url = getpass.getpass("URL de la base (no se muestra): ").strip()
    url = url.replace("postgresql+psycopg://", "postgresql://", 1)
    if not url.startswith(("postgresql://", "postgres://")):
        print("Eso no parece una URL de PostgreSQL.")
        return 1
    partes = urlsplit(url)
    base = partes.path.lstrip("/") or "base"
    print(f"Host: {partes.hostname}   Base: {base}")
    destino = AQUI / "respaldos" / f"{partes.hostname.split('.')[0]}_{base}_{datetime.now():%Y%m%d-%H%M%S}"
    destino.mkdir(parents=True)

    with psycopg.connect(url) as conn:
        tablas = [r[0] for r in conn.execute(
            "SELECT table_name FROM information_schema.tables "
            "WHERE table_schema = 'public' AND table_type = 'BASE TABLE' ORDER BY 1"
        )]
        for tabla in tablas:
            archivo = destino / f"{tabla}.csv"
            with archivo.open("wb") as f, conn.cursor().copy(
                f'COPY "{tabla}" TO STDOUT WITH (FORMAT csv, HEADER true)'
            ) as copia:
                for bloque in copia:
                    f.write(bloque)
            filas = conn.execute(f'SELECT count(*) FROM "{tabla}"').fetchone()[0]
            print(f"  {tabla}: {filas} filas")
    print(f"Respaldo listo en {destino}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
