-- ==========================================================================
--  STUDIO LEMLICH - TRIGGERS DE USO REAL
--  Motor: MySQL 8.0+   |   Base de datos: StudioLemlichDB
--
--  Ejecutar DESPUÉS de crear e insertar los datos (y de preferencia después
--  del archivo 01_consultas). Se ejecuta completo, en una sola corrida.
--
--  RESUMEN
--    Tablas de apoyo:  auditoria_cambios, alerta_stock
--    PRODUCTO (3):     validar al crear, validar cambio de precio, auditar
--    USUARIO (2):      normalizar datos, auditar estado y rol
--    FAVORITOS (1):    evitar duplicados
--    PEDIDO (3):       validar al crear, controlar flujo de estados, auditar
--    DETALLE (4):      validar stock, descontar stock, bloquear y restituir
--    PAGO (3):         validar, confirmar pedido al pagar (insert y update)
--    ORDEN SERVICIO (3): validar, controlar estados, auditar
--    VARIANTE (1):     alerta automática de stock bajo
--
--  IMPORTANTE: con estos triggers activos, el stock se descuenta solo al
--  insertar un detalle de pedido. Si usa la Consulta 17 del archivo 01,
--  elimine su UPDATE manual de stock para no descontar dos veces.
-- ==========================================================================

USE StudioLemlichDB;

-- ==========================================================================
-- TABLAS DE APOYO
-- Contexto: Varios triggers necesitan dejar rastro de lo que ocurre. La
-- tabla auditoria_cambios guarda quién cambió qué valor y cuándo (útil en
-- auditorías internas o disputas con clientes). alerta_stock es la bandeja
-- de avisos para el área de producción cuando una talla se está agotando.
-- ==========================================================================
CREATE TABLE IF NOT EXISTS auditoria_cambios (
    id_auditoria    INT NOT NULL AUTO_INCREMENT,
    tabla           VARCHAR(50)  NOT NULL,
    id_registro     INT          NOT NULL,
    campo           VARCHAR(50)  NOT NULL,
    valor_anterior  VARCHAR(255),
    valor_nuevo     VARCHAR(255),
    usuario_bd      VARCHAR(100) NOT NULL,
    fecha_cambio    DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id_auditoria)
);

CREATE TABLE IF NOT EXISTS alerta_stock (
    id_alerta             INT NOT NULL AUTO_INCREMENT,
    id_variante_producto  INT NOT NULL,
    stock_actual          INT NOT NULL,
    fecha_alerta          DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    atendida              TINYINT(1) NOT NULL DEFAULT 0,
    PRIMARY KEY (id_alerta),
    FOREIGN KEY (id_variante_producto) REFERENCES variante_producto (id_variante_producto)
);

DELIMITER $$

-- ==========================================================================
-- TRIGGER 1: trg_producto_bi_validar  (BEFORE INSERT en producto)
-- Contexto: Quien carga productos al catálogo puede equivocarse (precio en
-- cero, nombre vacío o con espacios sobrantes). Este trigger revisa los
-- datos antes de guardarlos y rechaza el registro con un mensaje claro si
-- es inválido; si es válido, limpia los espacios del nombre. Así la base
-- de datos se protege sin depender de que cada aplicación valide por su lado.
-- ==========================================================================
DROP TRIGGER IF EXISTS trg_producto_bi_validar$$
CREATE TRIGGER trg_producto_bi_validar
BEFORE INSERT ON producto
FOR EACH ROW
BEGIN
    IF NEW.precio_base <= 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'El precio base del producto debe ser mayor a cero';
    END IF;

    IF TRIM(NEW.nombre_producto) = '' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'El nombre del producto no puede estar vacío';
    END IF;

    SET NEW.nombre_producto = TRIM(NEW.nombre_producto);
END$$


-- ==========================================================================
-- TRIGGER 2: trg_producto_bu_validar_precio  (BEFORE UPDATE en producto)
-- Contexto: Un error típico es agregar un cero de más al editar un precio
-- (de 95.000 a 950.000). Este trigger impide dejar el precio en cero o
-- negativo y bloquea aumentos superiores al 100 % en una sola edición,
-- pidiendo verificar la digitación. Si el aumento es real, se puede hacer en
-- dos pasos o con aprobación de gerencia.
-- ==========================================================================
DROP TRIGGER IF EXISTS trg_producto_bu_validar_precio$$
CREATE TRIGGER trg_producto_bu_validar_precio
BEFORE UPDATE ON producto
FOR EACH ROW
BEGIN
    IF NEW.precio_base <= 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'El precio base del producto debe ser mayor a cero';
    END IF;

    IF OLD.precio_base > 0 AND NEW.precio_base > OLD.precio_base * 2 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Aumento de precio superior al 100%: verifique la digitación';
    END IF;
END$$


-- ==========================================================================
-- TRIGGER 3: trg_producto_au_auditar  (AFTER UPDATE en producto)
-- Contexto: Cuando un cliente reclama "ayer costaba menos", la empresa
-- necesita demostrar cuándo y quién cambió el precio. Este trigger registra
-- en auditoria_cambios cada modificación de precio_base o del estado activo,
-- con el valor anterior, el nuevo y el usuario de base de datos que hizo el
-- cambio. Solo guarda si el valor realmente cambió (operador <=> null-safe).
-- ==========================================================================
DROP TRIGGER IF EXISTS trg_producto_au_auditar$$
CREATE TRIGGER trg_producto_au_auditar
AFTER UPDATE ON producto
FOR EACH ROW
BEGIN
    IF NOT (OLD.precio_base <=> NEW.precio_base) THEN
        INSERT INTO auditoria_cambios (tabla, id_registro, campo, valor_anterior, valor_nuevo, usuario_bd)
        VALUES ('producto', NEW.id_producto, 'precio_base', OLD.precio_base, NEW.precio_base, USER());
    END IF;

    IF NOT (OLD.activo <=> NEW.activo) THEN
        INSERT INTO auditoria_cambios (tabla, id_registro, campo, valor_anterior, valor_nuevo, usuario_bd)
        VALUES ('producto', NEW.id_producto, 'activo', OLD.activo, NEW.activo, USER());
    END IF;
END$$


-- ==========================================================================
-- TRIGGER 4: trg_usuario_bi_normalizar  (BEFORE INSERT en usuario)
-- Contexto: Los formularios de registro llegan con correos en mayúsculas o
-- con espacios ("  Ana@Mail.com "), lo que genera cuentas duplicadas y
-- fallos al iniciar sesión. Este trigger deja el email en minúsculas y sin
-- espacios, limpia nombre y apellido, y rechaza correos con formato
-- evidentemente inválido antes de que lleguen a la tabla.
-- ==========================================================================
DROP TRIGGER IF EXISTS trg_usuario_bi_normalizar$$
CREATE TRIGGER trg_usuario_bi_normalizar
BEFORE INSERT ON usuario
FOR EACH ROW
BEGIN
    SET NEW.email    = LOWER(TRIM(NEW.email));
    SET NEW.nombre   = TRIM(NEW.nombre);
    SET NEW.apellido = TRIM(NEW.apellido);

    IF NEW.email NOT LIKE '%_@_%._%' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'El correo electrónico no tiene un formato válido';
    END IF;
END$$


-- ==========================================================================
-- TRIGGER 5: trg_usuario_au_auditar  (AFTER UPDATE en usuario)
-- Contexto: Cambiar el rol de un usuario (por ejemplo, de Cliente a Admin) o
-- activar/desactivar una cuenta son acciones sensibles de seguridad. Este
-- trigger deja constancia de ambos cambios en auditoria_cambios para que el
-- área de seguridad pueda revisar quién otorgó permisos o bloqueó cuentas.
-- ==========================================================================
DROP TRIGGER IF EXISTS trg_usuario_au_auditar$$
CREATE TRIGGER trg_usuario_au_auditar
AFTER UPDATE ON usuario
FOR EACH ROW
BEGIN
    IF NOT (OLD.id_rol <=> NEW.id_rol) THEN
        INSERT INTO auditoria_cambios (tabla, id_registro, campo, valor_anterior, valor_nuevo, usuario_bd)
        VALUES ('usuario', NEW.id_usuario, 'id_rol', OLD.id_rol, NEW.id_rol, USER());
    END IF;

    IF NOT (OLD.activo <=> NEW.activo) THEN
        INSERT INTO auditoria_cambios (tabla, id_registro, campo, valor_anterior, valor_nuevo, usuario_bd)
        VALUES ('usuario', NEW.id_usuario, 'activo', OLD.activo, NEW.activo, USER());
    END IF;
END$$


-- ==========================================================================
-- TRIGGER 6: trg_favoritos_bi_evitar_duplicado  (BEFORE INSERT en favoritos)
-- Contexto: Si el cliente toca varias veces el corazón de un producto, o la
-- app envía la petición dos veces, el mismo producto quedaría repetido en su
-- lista y distorsionaría las estadísticas de "más deseados". El trigger
-- consulta si esa pareja usuario-producto ya existe y, de ser así, cancela
-- el insert con un mensaje que la aplicación puede mostrar o ignorar.
-- ==========================================================================
DROP TRIGGER IF EXISTS trg_favoritos_bi_evitar_duplicado$$
CREATE TRIGGER trg_favoritos_bi_evitar_duplicado
BEFORE INSERT ON favoritos
FOR EACH ROW
BEGIN
    DECLARE v_existe INT DEFAULT 0;

    SELECT COUNT(*) INTO v_existe
    FROM favoritos
    WHERE id_usuario = NEW.id_usuario
      AND id_producto = NEW.id_producto;

    IF v_existe > 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'El producto ya está en la lista de favoritos del usuario';
    END IF;
END$$


-- ==========================================================================
-- TRIGGER 7: trg_pedido_bi_validar  (BEFORE INSERT en pedido)
-- Contexto: Antes de aceptar un pedido hay que asegurar que quien compra
-- tiene la cuenta activa y que la dirección de envío realmente le
-- pertenece; de lo contrario podrían enviarse paquetes a direcciones de
-- terceros por error o por fraude. También se rechazan valores negativos en
-- subtotal o costo de envío.
-- ==========================================================================
DROP TRIGGER IF EXISTS trg_pedido_bi_validar$$
CREATE TRIGGER trg_pedido_bi_validar
BEFORE INSERT ON pedido
FOR EACH ROW
BEGIN
    DECLARE v_activo       VARCHAR(15);
    DECLARE v_dir_usuario  INT;

    SELECT activo INTO v_activo
    FROM usuario
    WHERE id_usuario = NEW.id_usuario;

    IF IFNULL(v_activo, '') <> 'Activo' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'No se puede crear un pedido para un usuario inactivo';
    END IF;

    SELECT id_usuario INTO v_dir_usuario
    FROM direccion
    WHERE id_direccion = NEW.id_direccion;

    IF IFNULL(v_dir_usuario, 0) <> NEW.id_usuario THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'La dirección seleccionada no pertenece al usuario del pedido';
    END IF;

    IF NEW.subtotal < 0 OR NEW.costo_envio < 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Subtotal y costo de envío no pueden ser negativos';
    END IF;
END$$


-- ==========================================================================
-- TRIGGER 8: trg_pedido_bu_flujo_estados  (BEFORE UPDATE en pedido)
-- Contexto: Un pedido sigue un ciclo lógico: Pendiente, En preparación,
-- Enviado y Entregado (o Cancelado antes de salir). Sin control, un error de
-- operario podría devolver a "Pendiente" un pedido ya entregado y reactivar
-- cobros o envíos. Este trigger define las transiciones permitidas y
-- bloquea las demás, dando integridad al proceso logístico.
-- ==========================================================================
DROP TRIGGER IF EXISTS trg_pedido_bu_flujo_estados$$
CREATE TRIGGER trg_pedido_bu_flujo_estados
BEFORE UPDATE ON pedido
FOR EACH ROW
BEGIN
    DECLARE v_valido TINYINT DEFAULT 0;

    IF NEW.estado <> OLD.estado THEN
        IF OLD.estado = 'Pendiente' AND NEW.estado IN ('En preparación', 'Cancelado') THEN
            SET v_valido = 1;
        ELSEIF OLD.estado = 'En preparación' AND NEW.estado IN ('Enviado', 'Cancelado') THEN
            SET v_valido = 1;
        ELSEIF OLD.estado = 'Enviado' AND NEW.estado = 'Entregado' THEN
            SET v_valido = 1;
        END IF;

        IF v_valido = 0 THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Cambio de estado de pedido no permitido para este flujo';
        END IF;
    END IF;
END$$


-- ==========================================================================
-- TRIGGER 9: trg_pedido_au_auditar_estado  (AFTER UPDATE en pedido)
-- Contexto: Atención al cliente recibe preguntas como "¿cuándo pasó mi
-- pedido a enviado?". Este trigger guarda en auditoria_cambios cada cambio de
-- estado del pedido con fecha y hora, construyendo una línea de tiempo que
-- sirve para resolver reclamos y medir los tiempos de preparación y entrega.
-- ==========================================================================
DROP TRIGGER IF EXISTS trg_pedido_au_auditar_estado$$
CREATE TRIGGER trg_pedido_au_auditar_estado
AFTER UPDATE ON pedido
FOR EACH ROW
BEGIN
    IF NOT (OLD.estado <=> NEW.estado) THEN
        INSERT INTO auditoria_cambios (tabla, id_registro, campo, valor_anterior, valor_nuevo, usuario_bd)
        VALUES ('pedido', NEW.id_pedido, 'estado', OLD.estado, NEW.estado, USER());
    END IF;
END$$


-- ==========================================================================
-- TRIGGER 10: trg_detalle_bi_validar_stock  (BEFORE INSERT en detalle_pedido)
-- Contexto: En campañas con mucho tráfico dos clientes pueden intentar
-- comprar la última unidad al mismo tiempo, causando ventas de productos que
-- no existen y cancelaciones posteriores. Antes de insertar cada línea del
-- pedido se verifica que la cantidad sea positiva, que el pedido siga
-- 'Pendiente' y que haya stock suficiente en la variante pedida.
-- ==========================================================================
DROP TRIGGER IF EXISTS trg_detalle_bi_validar_stock$$
CREATE TRIGGER trg_detalle_bi_validar_stock
BEFORE INSERT ON detalle_pedido
FOR EACH ROW
BEGIN
    DECLARE v_stock   INT;
    DECLARE v_estado  VARCHAR(30);

    IF NEW.cantidad <= 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'La cantidad debe ser mayor a cero';
    END IF;

    SELECT estado INTO v_estado
    FROM pedido
    WHERE id_pedido = NEW.id_pedido;

    IF v_estado <> 'Pendiente' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Solo se pueden agregar productos a pedidos en estado Pendiente';
    END IF;

    SELECT stock INTO v_stock
    FROM variante_producto
    WHERE id_variante_producto = NEW.id_variante_producto
    FOR UPDATE;

    IF v_stock < NEW.cantidad THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Stock insuficiente para la cantidad solicitada';
    END IF;
END$$


-- ==========================================================================
-- TRIGGER 11: trg_detalle_ai_descuenta_stock  (AFTER INSERT en detalle_pedido)
-- Contexto: El inventario debe reflejar la realidad en el momento de la
-- venta. Al agregarse una línea de pedido, este trigger descuenta las
-- unidades de la variante y recalcula el subtotal del pedido sumando todas
-- sus líneas (cantidad x precio unitario). Recalcular desde cero, en lugar
-- de sumar, evita que el subtotal quede mal si el trigger corre dos veces.
-- ==========================================================================
DROP TRIGGER IF EXISTS trg_detalle_ai_descuenta_stock$$
CREATE TRIGGER trg_detalle_ai_descuenta_stock
AFTER INSERT ON detalle_pedido
FOR EACH ROW
BEGIN
    UPDATE variante_producto
    SET stock = stock - NEW.cantidad
    WHERE id_variante_producto = NEW.id_variante_producto;

    UPDATE pedido
    SET subtotal = (SELECT IFNULL(SUM(cantidad * precio_unitario), 0)
                    FROM detalle_pedido
                    WHERE id_pedido = NEW.id_pedido)
    WHERE id_pedido = NEW.id_pedido;
END$$


-- ==========================================================================
-- TRIGGER 12: trg_detalle_bd_bloquear  (BEFORE DELETE en detalle_pedido)
-- Contexto: Borrar líneas de un pedido que ya está en preparación, enviado o
-- entregado alteraría ventas ya facturadas y descuadraría inventario y
-- contabilidad. Este trigger solo permite eliminar productos de un pedido
-- mientras siga 'Pendiente' (el cliente aún puede cambiar de opinión).
-- ==========================================================================
DROP TRIGGER IF EXISTS trg_detalle_bd_bloquear$$
CREATE TRIGGER trg_detalle_bd_bloquear
BEFORE DELETE ON detalle_pedido
FOR EACH ROW
BEGIN
    DECLARE v_estado VARCHAR(30);

    SELECT estado INTO v_estado
    FROM pedido
    WHERE id_pedido = OLD.id_pedido;

    IF v_estado <> 'Pendiente' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'No se pueden eliminar productos de un pedido que ya no está Pendiente';
    END IF;
END$$


-- ==========================================================================
-- TRIGGER 13: trg_detalle_ad_restituir_stock  (AFTER DELETE en detalle_pedido)
-- Contexto: Si el cliente quita un producto de su pedido pendiente, las
-- unidades que se habían reservado deben volver al inventario para poder
-- venderse a otra persona. Este trigger suma de nuevo la cantidad al stock
-- de la variante y recalcula el subtotal del pedido con las líneas que
-- quedan (o cero si se eliminaron todas).
-- ==========================================================================
DROP TRIGGER IF EXISTS trg_detalle_ad_restituir_stock$$
CREATE TRIGGER trg_detalle_ad_restituir_stock
AFTER DELETE ON detalle_pedido
FOR EACH ROW
BEGIN
    UPDATE variante_producto
    SET stock = stock + OLD.cantidad
    WHERE id_variante_producto = OLD.id_variante_producto;

    UPDATE pedido
    SET subtotal = (SELECT IFNULL(SUM(cantidad * precio_unitario), 0)
                    FROM detalle_pedido
                    WHERE id_pedido = OLD.id_pedido)
    WHERE id_pedido = OLD.id_pedido;
END$$


-- ==========================================================================
-- TRIGGER 14: trg_pago_bi_validar  (BEFORE INSERT en pago)
-- Contexto: Las pasarelas de pago a veces reenvían la misma notificación,
-- y errores de integración pueden registrar pagos de valor cero o sobre
-- pedidos ya cancelados. Este trigger valida que el monto sea positivo, que
-- el pedido no esté cancelado y que la referencia externa de la transacción
-- no se haya registrado antes, evitando cobros duplicados en contabilidad.
-- ==========================================================================
DROP TRIGGER IF EXISTS trg_pago_bi_validar$$
CREATE TRIGGER trg_pago_bi_validar
BEFORE INSERT ON pago
FOR EACH ROW
BEGIN
    DECLARE v_estado_pedido VARCHAR(30);
    DECLARE v_ref_existente INT DEFAULT 0;

    IF NEW.monto <= 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'El monto del pago debe ser mayor a cero';
    END IF;

    SELECT estado INTO v_estado_pedido
    FROM pedido
    WHERE id_pedido = NEW.id_pedido;

    IF v_estado_pedido = 'Cancelado' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'No se puede registrar un pago sobre un pedido cancelado';
    END IF;

    IF NEW.referencia_externa IS NOT NULL THEN
        SELECT COUNT(*) INTO v_ref_existente
        FROM pago
        WHERE referencia_externa = NEW.referencia_externa;

        IF v_ref_existente > 0 THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'La referencia externa de pago ya fue registrada';
        END IF;
    END IF;
END$$


-- ==========================================================================
-- TRIGGER 15: trg_pago_ai_confirmar_pedido  (AFTER INSERT en pago)
-- Contexto: Cuando la pasarela confirma el pago, el pedido debe avanzar solo
-- a 'En preparación' para que el taller empiece a alistarlo, sin que alguien
-- tenga que cambiarlo a mano. Este trigger cubre el caso en que el pago
-- ya se registra como 'Completado' desde el primer momento; solo actúa si el
-- pedido todavía estaba 'Pendiente'.
-- ==========================================================================
DROP TRIGGER IF EXISTS trg_pago_ai_confirmar_pedido$$
CREATE TRIGGER trg_pago_ai_confirmar_pedido
AFTER INSERT ON pago
FOR EACH ROW
BEGIN
    IF NEW.estado = 'Completado' THEN
        UPDATE pedido
        SET estado = 'En preparación'
        WHERE id_pedido = NEW.id_pedido
          AND estado = 'Pendiente';
    END IF;
END$$


-- ==========================================================================
-- TRIGGER 16: trg_pago_au_confirmar_pedido  (AFTER UPDATE en pago)
-- Contexto: Muchos pagos nacen 'Pendiente' (PSE, transferencias) y se
-- aprueban minutos u horas después mediante una actualización. Cuando el
-- estado del pago pasa a 'Completado', este trigger mueve automáticamente el
-- pedido a 'En preparación'. Así se eliminan retrasos y olvidos del equipo
-- de operaciones al confirmar manualmente cada pago.
-- ==========================================================================
DROP TRIGGER IF EXISTS trg_pago_au_confirmar_pedido$$
CREATE TRIGGER trg_pago_au_confirmar_pedido
AFTER UPDATE ON pago
FOR EACH ROW
BEGIN
    IF NEW.estado = 'Completado' AND OLD.estado <> 'Completado' THEN
        UPDATE pedido
        SET estado = 'En preparación'
        WHERE id_pedido = NEW.id_pedido
          AND estado = 'Pendiente';
    END IF;
END$$


-- ==========================================================================
-- TRIGGER 17: trg_orden_servicio_bi_validar  (BEFORE INSERT en orden_servicio)
-- Contexto: Al recibir una prenda para arreglo o confección, la recepcionista
-- registra una fecha de entrega. Un error común es poner una fecha anterior a
-- la solicitud, o escribir estados distintos ("en proceso", "terminado"),
-- que rompen los reportes. Este trigger valida las fechas y que el estado
-- sea uno de los permitidos (editable según la operación del taller).
-- ==========================================================================
DROP TRIGGER IF EXISTS trg_orden_servicio_bi_validar$$
CREATE TRIGGER trg_orden_servicio_bi_validar
BEFORE INSERT ON orden_servicio
FOR EACH ROW
BEGIN
    IF NEW.fecha_entrega_pactada < NEW.fecha_solicitud THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'La fecha de entrega no puede ser anterior a la fecha de solicitud';
    END IF;

    IF NEW.estado NOT IN ('Recibida', 'En proceso', 'Entregada', 'Cancelada') THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Estado no válido. Use: Recibida, En proceso, Entregada o Cancelada';
    END IF;
END$$


-- ==========================================================================
-- TRIGGER 18: trg_orden_servicio_bu_estados  (BEFORE UPDATE en orden_servicio)
-- Contexto: Una orden 'Entregada' o 'Cancelada' es un caso cerrado; si
-- alguien la reabre por error se alteran los indicadores del taller y las
-- liquidaciones. Este trigger bloquea cualquier cambio de estado sobre
-- órdenes cerradas y exige que los nuevos estados sean válidos. Para
-- reabrir un caso debe hacerse con autorización y un nuevo registro.
-- ==========================================================================
DROP TRIGGER IF EXISTS trg_orden_servicio_bu_estados$$
CREATE TRIGGER trg_orden_servicio_bu_estados
BEFORE UPDATE ON orden_servicio
FOR EACH ROW
BEGIN
    IF NEW.estado <> OLD.estado THEN
        IF OLD.estado IN ('Entregada', 'Cancelada') THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'No se puede modificar el estado de una orden ya cerrada';
        END IF;

        IF NEW.estado NOT IN ('Recibida', 'En proceso', 'Entregada', 'Cancelada') THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Estado no válido. Use: Recibida, En proceso, Entregada o Cancelada';
        END IF;
    END IF;
END$$


-- ==========================================================================
-- TRIGGER 19: trg_orden_servicio_au_auditar  (AFTER UPDATE en orden_servicio)
-- Contexto: Los clientes del taller suelen preguntar en qué etapa está su
-- prenda y quién la movió. Este trigger registra cada cambio de estado y de
-- fecha de entrega pactada en auditoria_cambios. Registrar los cambios de
-- fecha es clave para saber si hubo retrasos y quién los acordó.
-- ==========================================================================
DROP TRIGGER IF EXISTS trg_orden_servicio_au_auditar$$
CREATE TRIGGER trg_orden_servicio_au_auditar
AFTER UPDATE ON orden_servicio
FOR EACH ROW
BEGIN
    IF NOT (OLD.estado <=> NEW.estado) THEN
        INSERT INTO auditoria_cambios (tabla, id_registro, campo, valor_anterior, valor_nuevo, usuario_bd)
        VALUES ('orden_servicio', NEW.id_orden_servicio, 'estado', OLD.estado, NEW.estado, USER());
    END IF;

    IF NOT (OLD.fecha_entrega_pactada <=> NEW.fecha_entrega_pactada) THEN
        INSERT INTO auditoria_cambios (tabla, id_registro, campo, valor_anterior, valor_nuevo, usuario_bd)
        VALUES ('orden_servicio', NEW.id_orden_servicio, 'fecha_entrega_pactada',
                OLD.fecha_entrega_pactada, NEW.fecha_entrega_pactada, USER());
    END IF;
END$$


-- ==========================================================================
-- TRIGGER 20: trg_variante_au_alerta_stock  (AFTER UPDATE en variante_producto)
-- Contexto: Esperar a que el stock llegue a cero implica perder ventas
-- mientras las artesanas fabrican. Este trigger crea una alerta en
-- alerta_stock en el momento exacto en que una variante baja a 5 unidades o
-- menos (cruzando el umbral, no en cada venta posterior) y evita duplicar
-- alertas mientras exista una pendiente de atender para esa misma variante.
-- ==========================================================================
DROP TRIGGER IF EXISTS trg_variante_au_alerta_stock$$
CREATE TRIGGER trg_variante_au_alerta_stock
AFTER UPDATE ON variante_producto
FOR EACH ROW
BEGIN
    DECLARE v_pendientes INT DEFAULT 0;

    IF NEW.stock <= 5 AND OLD.stock > 5 THEN
        SELECT COUNT(*) INTO v_pendientes
        FROM alerta_stock
        WHERE id_variante_producto = NEW.id_variante_producto
          AND atendida = 0;

        IF v_pendientes = 0 THEN
            INSERT INTO alerta_stock (id_variante_producto, stock_actual)
            VALUES (NEW.id_variante_producto, NEW.stock);
        END IF;
    END IF;
END$$

DELIMITER ;


-- ==========================================================================
-- PRUEBAS SUGERIDAS (descomente de a una para verificar cada trigger)
-- ==========================================================================

-- Debe FALLAR (precio con aumento mayor al 100 %) -> trigger 2
-- UPDATE producto SET precio_base = 999999 WHERE id_producto = 2;

-- Debe FALLAR (pedido Entregado no puede volver a Pendiente) -> trigger 8
-- UPDATE pedido SET estado = 'Pendiente' WHERE id_pedido = 1;

-- Debe FALLAR (stock insuficiente; la ruana tiene pocas unidades) -> trigger 10
-- INSERT INTO pedido (fecha_pedido, estado, subtotal, costo_envio, observaciones, id_usuario, id_direccion)
--   VALUES (CURDATE(), 'Pendiente', 0, 10000, 'Prueba', 2, 1);
-- INSERT INTO detalle_pedido (cantidad, precio_unitario, id_pedido, id_variante_producto)
--   VALUES (500, 250000, LAST_INSERT_ID(), 5);

-- Debe FALLAR (referencia ya registrada) -> trigger 14
-- INSERT INTO pago (monto, fecha_pago, estado, referencia_externa, metodo_pago, id_pedido)
--   VALUES (10000, CURDATE(), 'Completado', 'NEQ-839201', 'Nequi', 10);

-- Debe FALLAR (favorito duplicado) -> trigger 6
-- INSERT INTO favoritos (fecha_agregado, id_usuario, id_producto) VALUES (CURDATE(), 2, 4);

-- Consultar el rastro de auditoría y las alertas generadas
-- SELECT * FROM auditoria_cambios ORDER BY id_auditoria DESC;
-- SELECT * FROM alerta_stock;

-- Ver todos los triggers creados
-- SHOW TRIGGERS FROM StudioLemlichDB;
