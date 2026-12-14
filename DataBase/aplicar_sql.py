"""Aplica un archivo SQL de DataBase/ en una base remota (Neon) sin psql.

El psql portátil de ~/.rosas-tools no trae SSL; psycopg sí. La URL se pide sin
mostrarla y no se guarda. Antes de aplicar enseña el host para revisarlo.

    source ~/.rosas-tools/env.sh
    python DataBase/aplicar_sql.py sql/2026-12-13_sucursal_upiicsa.sql
    python DataBase/aplicar_sql.py --solo-staging sql/2026-12-13_demo_staging_centavos.sql

Con --solo-staging hay que escribir SOLO_STAGING; el SQL lo comprueba y, sin eso,
se cancela sin cambiar nada.
"""

import getpass
import sys
from pathlib import Path
from urllib.parse import urlsplit

import psycopg

AQUI = Path(__file__).resolve().parent


def main() -> int:
    args = sys.argv[1:]
    solo_staging = "--solo-staging" in args
    archivos = [a for a in args if a != "--solo-staging"]
    if len(archivos) != 1:
        print(__doc__)
        return 1
    ruta = (AQUI / archivos[0]).resolve()
    if not ruta.is_file():
        print(f"No existe {ruta}")
        return 1

    url = getpass.getpass("URL de la base (no se muestra): ").strip()
    url = url.replace("postgresql+psycopg://", "postgresql://", 1)
    if not url.startswith(("postgresql://", "postgres://")):
        print("Eso no parece una URL de PostgreSQL.")
        return 1
    partes = urlsplit(url)
    print(f"Host: {partes.hostname}   Base: {partes.path.lstrip('/')}")
    if solo_staging:
        if input("Escribe SOLO_STAGING si esta es la base de staging: ").strip() != "SOLO_STAGING":
            print("Cancelado; no se cambió nada.")
            return 1
    elif input(f"¿Aplicar {ruta.name} en esa base? (si/no): ").strip().lower() not in {"si", "sí"}:
        print("Cancelado; no se cambió nada.")
        return 1

    with psycopg.connect(url, autocommit=True) as conn:
        if solo_staging:
            conn.execute("SET dulce.confirmo_staging = 'SOLO_STAGING'")
        cur = conn.execute(ruta.read_text(encoding="utf-8"))
        while True:
            if cur.description:
                print(" | ".join(c.name for c in cur.description))
                for fila in cur.fetchall():
                    print(" | ".join("" if v is None else str(v) for v in fila))
            if not cur.nextset():
                break
    print(f"Listo: {ruta.name}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
