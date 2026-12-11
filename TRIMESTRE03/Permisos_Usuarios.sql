USE StudioLemlichDB;
-- Reconocimiento del servidor
SELECT VERSION();
SELECT USER();
SELECT CURRENT_USER();
-- Consultar las cuentas existentes
SELECT User, Host, plugin
FROM mysql.user;
-- Crear usuarios para Studio Lemlich (claves temporales de prueba)
-- app_Lemlichs usuario 
CREATE USER IF NOT EXISTS 'app_lemlichs'@'localhost'
IDENTIFIED BY 'ClaveTemporal_A1!2026';
-- consultas_lemlichs usuario 
CREATE USER IF NOT EXISTS 'consulta_lemlichs'@'localhost'
IDENTIFIED BY 'ClaveTemporal_C1!2026';
-- Artesana_Lemlichs usuario 
CREATE USER IF NOT EXISTS 'artesana_lemlichs'@'localhost'
IDENTIFIED BY 'ClaveArtesana_2026!';

-- Asignar permisos al usuario de aplicación 
GRANT SELECT, INSERT, UPDATE, DELETE
ON  StudioLemlichDB. *
TO 'app_lemlichs'@'localhost';

-- Asignar permisos al usuario de consulta 
GRANT SELECT
ON StudioLemlichDB.*
TO 'consulta_lemlichs'@'localhost';

-- Asignar permisos al usuario artesana 
GRANT SELECT, INSERT, UPDATE
ON StudioLemlichDB.*
TO 'artesana_lemlichs'@'localhost';
-- Consultar los privilegios
SHOW GRANTS FOR 'app_lemlichs'@'localhost';
SHOW GRANTS FOR 'consulta_lemlichs'@'localhost';
SHOW GRANTS FOR 'artesana_lemlichs'@'localhost';
-- Retirar permiso DELETE al usuario de aplicación y cambiar clave de consulta
-- REVOKE DELETE
-- ON studio_lemlichs.*
-- FROM 'app_lemlichs'@'localhost';

-- ALTER USER 'consulta_lemlichs'@'localhost'
-- IDENTIFIED BY 'NuevaClaveTemporal_C2!2026';

-- Cuando finalicen y ya tengan todas las capturas, eliminen las cuentas temporales:
-- DROP USER IF EXISTS 'app_lemlichs'@'localhost';
-- DROP USER IF EXISTS 'consulta_lemlichs'@'localhost';
-- DROP USER IF EXISTS 'artesana_lemlichs'@'localhost';



