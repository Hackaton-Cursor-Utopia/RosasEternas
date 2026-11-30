-- SOLO Docker local (lo monta docker-compose.yml).
-- Base vacía para las pruebas del backend (TEST_DATABASE_URL).
CREATE DATABASE rosas_eternas_test;
-- Permite cargar las ventas ficticias en esta base de desarrollo.
ALTER DATABASE rosas_eternas SET rosas.permitir_datos_ficticios = 'si';
