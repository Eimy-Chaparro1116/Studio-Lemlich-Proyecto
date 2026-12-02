-- ==========================================================================
-- STUDIO LEMLICH - Seguridad (versión básica)
-- Base de datos: StudioLemlichDB
--
-- CÓMO USARLO:
--   1) Ejecute primero sus scripts de creación, inserción y triggers.
--   2) Abra ESTE archivo en MySQL Workbench con su usuario root.
--   3) Ejecute una parte a la vez (selecciónela y use el rayo) y tome una
--      captura del resultado de cada parte.
-- ==========================================================================

USE StudioLemlichDB;


-- ==========================================================================
-- PARTE 1: CONTRASEÑAS
-- Problema: las contraseñas de prueba eran falsas (por ejemplo '$2y$10$hash01').
-- Solución: guardar contraseñas "hasheadas" (revueltas con bcrypt). Un hash no
-- se puede devolver a la contraseña original, así que si alguien ve la tabla
-- no puede leer las contraseñas.
-- ==========================================================================

-- ANTES: se ven las contraseñas falsas (tome captura)
SELECT id_usuario, email, contrasena FROM usuario;

-- Cambiamos cada contraseña por un hash bcrypt real
UPDATE usuario SET contrasena = '$2b$10$MwcbL9WUBUkeNp/rolGgferrP4v9yJRKIZ0GPwihtLaxSDE7K4vTW' WHERE id_usuario = 1;  -- Admin
UPDATE usuario SET contrasena = '$2b$10$jmBAu8H3vREwupNm2rA4WOtxBdOsX8kPRuvxPFPI5T0PwgR0JoSjC' WHERE id_usuario = 2;  -- Valentina
UPDATE usuario SET contrasena = '$2b$10$MoegdHqBKZuFCV3VG7M2xeZCwSBcPSTHKuzEGjd1JzyRv6lmkqILK' WHERE id_usuario = 3;  -- Carlos
UPDATE usuario SET contrasena = '$2b$10$5FBdarXynHYu380NHvu4.uSYlz8XWex41AbnZzvSPGFvhrKp6Du12' WHERE id_usuario = 4;  -- Sofia
UPDATE usuario SET contrasena = '$2b$10$4KSYKck0Djwu3EnrUPLgQe29506qsW9bjUI/T8amWCtrxYdhv/ysi' WHERE id_usuario = 5;  -- Mateo
UPDATE usuario SET contrasena = '$2b$10$FbDXnGz7w3lgYciSQxRaN.Ptdf/btUKa1528cOsZrU6wlUBxe0e/e' WHERE id_usuario = 6;  -- Lucia
UPDATE usuario SET contrasena = '$2b$10$Iq6yGoQA0rr8Br/.WdwpeO9zHqQu9CkspuUE22nu5/3JLIo9WAfw2' WHERE id_usuario = 7;  -- Andres
UPDATE usuario SET contrasena = '$2b$10$GOUOiOibRloe.QqPVWiBsebSivKA./9sRy7mMVjLOb9Y3XCLZL2Cq' WHERE id_usuario = 8;  -- Camila
UPDATE usuario SET contrasena = '$2b$10$8o/tfTZ2Hp1lJZkozfshSO2EX7FaKWcx8v.RZatGjWgxyb8kLigHm' WHERE id_usuario = 9;  -- Sebastian
UPDATE usuario SET contrasena = '$2b$10$PyCRt7DenePlG55jnGgBy.EVRkgUhZd3TMkLgJ6LlGUq/Iby80wVu' WHERE id_usuario = 10;  -- Natalia

-- Regla: la base de datos solo acepta contraseñas con formato bcrypt
-- (empiezan por $2a$, $2b$ o $2y$ y miden 60 caracteres)
ALTER TABLE usuario
ADD CONSTRAINT chk_contrasena_bcrypt
CHECK (LEFT(contrasena, 4) IN ('$2a$', '$2b$', '$2y$') AND CHAR_LENGTH(contrasena) = 60);

-- DESPUÉS: ahora hay hashes reales y todos distintos 
SELECT id_usuario, email, contrasena FROM usuario;

-- PRUEBA: este INSERT debe dar ERROR porque 'clave123' no es un hash
-- (quite los -- del inicio de las 2 líneas para probarlo)
INSERT INTO usuario (nombre, apellido, email, contrasena, activo, telefono, id_rol)
VALUES ('Prueba', 'Texto', 'prueba@mail.com', 'clave123', 'Activo', '3000000000', 2);


-- ==========================================================================
-- PARTE 2: INYECCIÓN SQL
-- Problema: si una consulta se arma pegando (concatenando) lo que escribe el
-- usuario, un atacante puede escribir ' OR '1'='1 y ver TODOS los usuarios.
-- Solución: consultas preparadas. Se usa un signo ? en lugar del dato, y el
-- dato se envía aparte. Así MySQL lo trata como texto y no como código.
-- ==========================================================================

-- Esto simula lo que escribiría un atacante en un formulario
SET @correo = "' OR '1'='1";

-- ANTES (inseguro): pegamos el texto dentro de la consulta -> muestra los 10 usuarios
SET @consulta_insegura = CONCAT("SELECT id_usuario, email FROM usuario WHERE email = '", @correo, "'");
PREPARE consulta1 FROM @consulta_insegura;
EXECUTE consulta1;
DEALLOCATE PREPARE consulta1;

-- DESPUÉS (seguro): usamos ? -> no muestra ninguna fila
PREPARE consulta2 FROM 'SELECT id_usuario, email FROM usuario WHERE email = ?';
EXECUTE consulta2 USING @correo;
DEALLOCATE PREPARE consulta2;


-- ==========================================================================
-- PARTE 3: INFORMACIÓN SENSIBLE
-- Problema: correo, teléfono y dirección se ven en texto normal.
-- Solución A: una VISTA (una "ventana" de la tabla) que muestra solo lo
--             necesario y esconde correo, teléfono y calle.
-- Solución B: ejemplo de cifrado de un teléfono con una clave secreta.
-- ==========================================================================

-- Solución A: vista para reportes
CREATE OR REPLACE VIEW v_pedidos_seguro AS
SELECT ped.id_pedido,
       ped.fecha_pedido,
       ped.estado,
       ped.subtotal + ped.costo_envio AS total,
       CONCAT(u.nombre, ' ', LEFT(u.apellido, 1), '.') AS cliente,
       d.ciudad
FROM pedido ped
INNER JOIN usuario u ON u.id_usuario = ped.id_usuario
INNER JOIN direccion d ON d.id_direccion = ped.id_direccion;

SELECT * FROM v_pedidos_seguro;   -- no aparecen correos ni teléfonos

-- Solución B: el teléfono sin cifrar, cifrado (ilegible) y descifrado con la clave
SELECT telefono AS telefono_normal,
       HEX(AES_ENCRYPT(telefono, 'clave_secreta_lemlich')) AS telefono_cifrado,
       CAST(AES_DECRYPT(AES_ENCRYPT(telefono, 'clave_secreta_lemlich'), 'clave_secreta_lemlich') AS CHAR) AS telefono_descifrado
FROM usuario
LIMIT 3;


-- ==========================================================================
-- PARTE 4: PRIVILEGIOS DE MYSQL
-- Problema: la aplicación se conectaría como root, que puede hacer TODO
-- (incluso borrar toda la base de datos).
-- Solución: crear un usuario para la aplicación con permisos limitados:
-- puede leer, agregar y modificar datos, pero NO borrar ni borrar tablas.
-- Las claves de abajo son de ejemplo: cámbielas por otras suyas.
-- ==========================================================================

CREATE USER 'lemlich_app'@'localhost' IDENTIFIED BY 'Cambiar_App_2026!';
CREATE USER 'lemlich_reportes'@'localhost' IDENTIFIED BY 'Cambiar_Rep_2026!';

-- La aplicación: leer (SELECT), agregar (INSERT) y modificar (UPDATE)
GRANT SELECT, INSERT, UPDATE ON StudioLemlichDB.* TO 'lemlich_app'@'localhost';

-- Reportes: solo puede mirar la vista segura de la parte 3
GRANT SELECT ON StudioLemlichDB.v_pedidos_seguro TO 'lemlich_reportes'@'localhost';

FLUSH PRIVILEGES;

-- Evidencia: muestra qué puede hacer cada usuario (tome captura)
SHOW GRANTS FOR 'lemlich_app'@'localhost';
SHOW GRANTS FOR 'lemlich_reportes'@'localhost';

-- PRUEBA: cree una conexión nueva en Workbench con el usuario lemlich_app
-- e intente ejecutar:   DROP TABLE pago;
-- Debe dar el error "command denied" (tome captura).

-- CREDENCIALES DE CONEXIÓN:
-- Cuando conecte su aplicación, use el usuario lemlich_app (nunca root) y
-- guarde la clave en un archivo llamado .env, no dentro del código.
-- Ese archivo no se sube a GitHub (se escribe .env dentro de .gitignore).


-- ==========================================================================
-- PARTE 5: PROTECCIÓN DE DATOS (reposo, tránsito y respaldos)
-- ==========================================================================

-- EN REPOSO (datos guardados): ya quedó con las contraseñas hasheadas
-- (parte 1) y el ejemplo de cifrado de teléfonos (parte 3).

-- EN TRÁNSITO (datos viajando): revisar si la conexión tiene SSL
SHOW VARIABLES LIKE 'have_ssl';
SHOW SESSION STATUS LIKE 'Ssl_cipher';
-- Si sale vacío es normal: en su computador (local) no se usa SSL.
-- En un servidor real se activaría.

-- RESPALDOS (copia de seguridad): se hace desde la terminal o CMD de Windows,
-- NO desde Workbench. Escriba este comando (le pedirá la clave de root):
--   mysqldump -u root -p StudioLemlichDB > respaldo_StudioLemlich.sql
-- Eso crea un archivo respaldo_StudioLemlich.sql con toda la base de datos.
-- Guarde ese archivo como evidencia (y una copia en otro lugar, como su correo
-- o un USB).