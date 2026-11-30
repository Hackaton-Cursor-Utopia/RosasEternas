#!/usr/bin/env python3
"""Crea el usuario de Miguel (rol Admin) en una base con el esquema v2.3.

La contraseña se lee de la variable de entorno ADMIN_PASSWORD: no se escribe en
archivos, no se pasa como argumento y no se imprime. El hash es de Werkzeug, el
mismo que verifica el backend con check_password_hash.

Uso (la contraseña no queda en el historial de la terminal):

    export DATABASE_URL='postgresql://usuario:clave@host:puerto/base'
    read -rs ADMIN_PASSWORD && export ADMIN_PASSWORD
    python crear_usuario.py
    unset ADMIN_PASSWORD

Variables: DATABASE_URL y ADMIN_PASSWORD (obligatorias); ADMIN_USERNAME
(por defecto "miguel"), ADMIN_NOMBRE (por defecto "Miguel Ángel"),
ADMIN_TELEFONO (10 dígitos) y ADMIN_EMAIL (opcionales).

Si el usuario ya existe no cambia nada, salvo con --cambiar-password o si tiene
el hash de marcador que dejaba el seed anterior (con él no se puede entrar).
"""

from __future__ import annotations

import argparse
import os
import re
import sys

import psycopg
from werkzeug.security import generate_password_hash

MIN_PASSWORD = 10
HASH_MARCADOR = "CAMBIAR_HASH_EN_PRODUCCION"  # lo ponía el seed_data.sql anterior


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument(
        "--cambiar-password",
        action="store_true",
        help="si el usuario ya existe, reemplaza su contraseña y lo desbloquea",
    )
    args = parser.parse_args(argv)

    url = os.environ.get("DATABASE_URL", "").strip()
    password = os.environ.get("ADMIN_PASSWORD", "")
    username = os.environ.get("ADMIN_USERNAME", "").strip() or "miguel"
    nombre = os.environ.get("ADMIN_NOMBRE", "").strip() or "Miguel Ángel"
    telefono = os.environ.get("ADMIN_TELEFONO", "").strip() or None
    email = os.environ.get("ADMIN_EMAIL", "").strip() or None

    if not url:
        return _error("Falta la variable de entorno DATABASE_URL.")
    if len(password) < MIN_PASSWORD:
        return _error(f"ADMIN_PASSWORD debe existir y tener al menos {MIN_PASSWORD} caracteres.")
    if len(username) > 60 or len(nombre) > 150:
        return _error("ADMIN_USERNAME admite 60 caracteres y ADMIN_NOMBRE 150.")
    if telefono and not re.fullmatch(r"[0-9]{10}", telefono):
        return _error("ADMIN_TELEFONO debe tener exactamente 10 dígitos.")

    # psycopg no entiende el prefijo de SQLAlchemy.
    url = re.sub(r"^postgresql\+\w+://", "postgresql://", url)

    with psycopg.connect(url) as conn, conn.cursor() as cur:
        cur.execute("SELECT ridusuario, passwordhash FROM usuarios WHERE username = %s", (username,))
        fila = cur.fetchone()
        if fila:
            if not args.cambiar_password and fila[1] != HASH_MARCADOR:
                print(f"El usuario '{username}' ya existe; no se cambió nada (ver --cambiar-password).")
                return 0
            cur.execute(
                "UPDATE usuarios SET passwordhash = %s, intentosfallidos = 0, bloqueadohasta = NULL"
                " WHERE ridusuario = %s",
                (generate_password_hash(password), fila[0]),
            )
            print(f"Contraseña actualizada para '{username}'.")
            return 0

        ridsujeto = None
        if telefono:
            cur.execute("SELECT ridsujeto FROM sujetos WHERE telefono = %s", (telefono,))
        else:
            # Reutiliza una persona con ese nombre que todavía no tenga usuario.
            cur.execute(
                "SELECT s.ridsujeto FROM sujetos s"
                " LEFT JOIN usuarios u ON u.ridsujeto = s.ridsujeto"
                " WHERE s.nombrecompleto = %s AND u.ridusuario IS NULL"
                " ORDER BY s.ridsujeto LIMIT 1",
                (nombre,),
            )
        encontrado = cur.fetchone()
        if encontrado:
            ridsujeto = encontrado[0]
            cur.execute("SELECT 1 FROM usuarios WHERE ridsujeto = %s", (ridsujeto,))
            if cur.fetchone():
                return _error("La persona con ese teléfono ya tiene otro usuario.")
        else:
            cur.execute(
                "INSERT INTO sujetos (nombrecompleto, telefono, email) VALUES (%s, %s, %s)"
                " RETURNING ridsujeto",
                (nombre, telefono, email),
            )
            ridsujeto = cur.fetchone()[0]

        cur.execute(
            "INSERT INTO usuarios (ridsujeto, username, passwordhash, rol)"
            " VALUES (%s, %s, %s, 'Admin')",
            (ridsujeto, username, generate_password_hash(password)),
        )
        print(f"Usuario '{username}' creado con rol Admin.")
    return 0


def _error(mensaje: str) -> int:
    print(mensaje, file=sys.stderr)
    return 1


if __name__ == "__main__":
    sys.exit(main())
