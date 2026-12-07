"""Carga seed.sql y seed_data.sql en una base remota (Neon o Render) sin psql.

El psql portátil de ~/.rosas-tools no trae SSL; psycopg sí. La URL se pide
sin mostrarla en pantalla y no se guarda en ningún lado.

    source ~/.rosas-tools/env.sh
    python DataBase/cargar_seeds.py            # seed.sql y seed_data.sql
    python DataBase/cargar_seeds.py seed.sql   # solo los que indiques

Nunca cargues seed_ventas_ejemplo.sql en una base compartida.
"""

import getpass
import sys
from pathlib import Path

import psycopg

AQUI = Path(__file__).resolve().parent
PROHIBIDOS = {"seed_ventas_ejemplo.sql"}


def main() -> int:
    archivos = sys.argv[1:] or ["seed.sql", "seed_data.sql"]
    for nombre in archivos:
        if Path(nombre).name in PROHIBIDOS:
            print(f"{nombre} no se carga en bases compartidas.")
            return 1
    url = getpass.getpass("URL de la base (no se muestra): ").strip()
    url = url.replace("postgresql+psycopg://", "postgresql://", 1)
    if not url.startswith(("postgresql://", "postgres://")):
        print("Eso no parece una URL de PostgreSQL.")
        return 1
    with psycopg.connect(url, autocommit=False) as conn:
        for nombre in archivos:
            sql = (AQUI / nombre).read_text(encoding="utf-8")
            print(f"Cargando {nombre}...")
            conn.execute(sql)
        conn.commit()
        activos = conn.execute(
            "SELECT count(*) FROM productos WHERE activo AND stock > 0"
        ).fetchone()[0]
    print(f"Listo. Arreglos activos con stock: {activos}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
