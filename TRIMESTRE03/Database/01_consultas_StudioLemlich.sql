-- ==========================================================================
--  STUDIO LEMLICH - 20 CONSULTAS DE USO REAL (DQL, DML, TCL y DDL)
--  Motor: MySQL 8.0+   |   Base de datos: StudioLemlichDB
--
--  ORDEN RECOMENDADO DE EJECUCIÓN:
--    1) Creacion_datos_Stulio_Lemlich11.sql
--    2) Insercion_datos_Studio_Lemlich-111.sql
--    3) ESTE archivo (01_consultas_StudioLemlich.sql)
--    4) 02_triggers_StudioLemlich.sql
--
--  ÍNDICE
--    DQL (consultas):   1 a 12
--    DML (modificación): 13 a 15 y 18
--    TCL (transacciones): 16 y 17
--    DDL (estructura):   19 y 20
--
--  Ejecute cada consulta por separado (no todo el archivo de una vez),
--  porque algunas modifican datos.
-- ==========================================================================

USE StudioLemlichDB;

-- Muchas actualizaciones de este archivo filtran por columnas que no son la
-- llave primaria; se desactiva el "safe update mode" de MySQL Workbench.
SET SQL_SAFE_UPDATES = 0;


-- ==========================================================================
-- CONSULTA 1 [DQL - INNER JOIN]: Catálogo comercial completo
-- Contexto: El equipo de e-commerce necesita exportar el catálogo vigente
-- para publicarlo en la tienda web y en redes sociales. Cada producto debe
-- mostrarse junto con su categoría y la artesana que lo elabora. Se usan
-- INNER JOIN porque todo producto tiene obligatoriamente categoría y
-- artesana, y se filtran los registros inactivos para no publicar piezas
-- descontinuadas.
-- ==========================================================================
SELECT  p.id_producto,
        p.nombre_producto,
        c.nombre          AS categoria,
        a.nombre_completo AS artesana,
        p.precio_base
FROM producto p
INNER JOIN categoria c ON c.id_categoria = p.id_categoria
INNER JOIN artesana  a ON a.id_artesana  = p.id_artesana
WHERE p.activo = 'Si'
  AND c.activo = 'Si'
ORDER BY c.nombre, p.nombre_producto;


-- ==========================================================================
-- CONSULTA 2 [DQL - LEFT JOIN + GROUP BY + HAVING]: Productos con stock crítico
-- Contexto: Cada lunes el área de producción revisa qué productos tienen
-- poco inventario para pedirle a las artesanas que fabriquen más unidades.
-- Se suma el stock de todas las tallas de cada producto y se dejan solo los
-- que tengan 8 unidades o menos. Se usa LEFT JOIN para que también aparezcan
-- productos que aún no tienen variantes cargadas (stock = 0), como la
-- Gabardina Artesanal, que de otro modo quedarían ocultos.
-- ==========================================================================
SELECT  p.id_producto,
        p.nombre_producto,
        COUNT(v.id_variante_producto)  AS num_variantes,
        IFNULL(SUM(v.stock), 0)        AS stock_total
FROM producto p
LEFT JOIN variante_producto v ON v.id_producto = p.id_producto
WHERE p.activo = 'Si'
GROUP BY p.id_producto, p.nombre_producto
HAVING IFNULL(SUM(v.stock), 0) <= 8
ORDER BY stock_total ASC;


-- ==========================================================================
-- CONSULTA 3 [DQL - JOIN de 3 tablas]: Pedidos en tránsito para logística
-- Contexto: El coordinador de despachos necesita la lista de pedidos que
-- aún no han llegado al cliente (Pendiente o Enviado) con la dirección de
-- destino y el valor total a cobrar. El total se calcula sumando el subtotal
-- y el costo de envío. Se ordena por fecha para atender primero los pedidos
-- más antiguos y evitar reclamos por demora.
-- ==========================================================================
SELECT  ped.id_pedido,
        ped.fecha_pedido,
        CONCAT(u.nombre, ' ', u.apellido)  AS cliente,
        d.calle,
        d.ciudad,
        d.barrio,
        d.telefono_contacto,
        ped.estado,
        ped.subtotal + ped.costo_envio     AS total_pedido,
        ped.observaciones
FROM pedido ped
INNER JOIN usuario   u ON u.id_usuario   = ped.id_usuario
INNER JOIN direccion d ON d.id_direccion = ped.id_direccion
WHERE ped.estado IN ('Pendiente', 'Enviado')
ORDER BY ped.fecha_pedido ASC;


-- ==========================================================================
-- CONSULTA 4 [DQL - JOIN de 5 tablas + agregación]: Ventas por categoría
-- Contexto: Gerencia revisa mensualmente qué líneas de producto generan más
-- ingresos para decidir en cuáles invertir. Se recorre toda la cadena
-- detalle_pedido -> variante -> producto -> categoría y se multiplica
-- cantidad por precio unitario (el precio al que realmente se vendió, no el
-- precio actual). Se excluyen pedidos pendientes porque aún no son ventas
-- confirmadas.
-- ==========================================================================
SELECT  c.nombre                                   AS categoria,
        SUM(dp.cantidad)                           AS unidades_vendidas,
        SUM(dp.cantidad * dp.precio_unitario)      AS ingresos_por_productos
FROM detalle_pedido dp
INNER JOIN pedido            ped ON ped.id_pedido            = dp.id_pedido
INNER JOIN variante_producto vp  ON vp.id_variante_producto  = dp.id_variante_producto
INNER JOIN producto          p   ON p.id_producto            = vp.id_producto
INNER JOIN categoria         c   ON c.id_categoria           = p.id_categoria
WHERE ped.estado <> 'Pendiente'
GROUP BY c.id_categoria, c.nombre
ORDER BY ingresos_por_productos DESC;


-- ==========================================================================
-- CONSULTA 5 [DQL - LEFT JOIN ... IS NULL]: Clientes registrados que nunca compraron
-- Contexto: Marketing quiere lanzar una campaña de primera compra con
-- cupón de descuento. Para ello necesita los clientes (rol 'Cliente') que
-- se registraron pero no tienen ningún pedido. El patrón LEFT JOIN seguido
-- de "IS NULL" devuelve solo los usuarios sin coincidencia en la tabla
-- pedido. Se incluye el estado para no contactar a cuentas inactivas.
-- ==========================================================================
SELECT  u.id_usuario,
        CONCAT(u.nombre, ' ', u.apellido) AS cliente,
        u.email,
        u.telefono,
        u.activo
FROM usuario u
INNER JOIN rol r ON r.id_rol = u.id_rol
LEFT  JOIN pedido ped ON ped.id_usuario = u.id_usuario
WHERE r.nombre = 'Cliente'
  AND ped.id_pedido IS NULL;


-- ==========================================================================
-- CONSULTA 6 [DQL - Subconsulta NOT EXISTS]: Productos que nunca se han vendido
-- Contexto: Compras y comercial analizan qué productos del catálogo no han
-- generado ninguna venta, para decidir si se rebajan, se promocionan o se
-- retiran. La subconsulta correlacionada revisa si existe al menos un
-- detalle de pedido asociado a alguna variante del producto; NOT EXISTS es
-- más eficiente y seguro que NOT IN cuando pueden aparecer valores nulos.
-- ==========================================================================
SELECT  p.id_producto,
        p.nombre_producto,
        p.precio_base,
        a.nombre_completo AS artesana
FROM producto p
INNER JOIN artesana a ON a.id_artesana = p.id_artesana
WHERE p.activo = 'Si'
  AND NOT EXISTS (
        SELECT 1
        FROM variante_producto vp
        INNER JOIN detalle_pedido dp ON dp.id_variante_producto = vp.id_variante_producto
        WHERE vp.id_producto = p.id_producto
  );


-- ==========================================================================
-- CONSULTA 7 [DQL - Conciliación]: Pagos pendientes o con diferencias
-- Contexto: Tesorería concilia diariamente los pagos recibidos contra el
-- valor real de cada pedido (subtotal + envío). La consulta lista los
-- pedidos que no tienen pago, cuyo pago no está 'Completado' o cuyo monto
-- no coincide con el total, mostrando la diferencia. Con LEFT JOIN se
-- detectan incluso los pedidos que no tienen ningún registro de pago.
-- ==========================================================================
SELECT  ped.id_pedido,
        CONCAT(u.nombre, ' ', u.apellido)              AS cliente,
        ped.subtotal + ped.costo_envio                 AS total_pedido,
        pg.monto                                       AS monto_pagado,
        pg.monto - (ped.subtotal + ped.costo_envio)    AS diferencia,
        pg.estado                                      AS estado_pago,
        pg.metodo_pago,
        pg.referencia_externa
FROM pedido ped
INNER JOIN usuario u ON u.id_usuario = ped.id_usuario
LEFT  JOIN pago   pg ON pg.id_pedido = ped.id_pedido
WHERE pg.id_pago IS NULL
   OR pg.estado <> 'Completado'
   OR pg.monto  <> ped.subtotal + ped.costo_envio;


-- ==========================================================================
-- CONSULTA 8 [DQL - CTE + función de ventana RANK]: Ranking y segmentación de clientes
-- Contexto: El área comercial segmenta a los clientes según cuánto han
-- comprado para dar beneficios (VIP, Frecuente, Regular). La CTE calcula
-- primero el gasto acumulado por cliente y la consulta principal le asigna
-- una posición con RANK() OVER y un segmento con CASE. Los umbrales de
-- 400.000 y 200.000 COP son un ejemplo y se ajustan según la política
-- de fidelización de la empresa.
-- ==========================================================================
WITH gasto_cliente AS (
    SELECT  u.id_usuario,
            CONCAT(u.nombre, ' ', u.apellido)      AS cliente,
            COUNT(*)                               AS num_pedidos,
            SUM(ped.subtotal + ped.costo_envio)    AS total_comprado
    FROM usuario u
    INNER JOIN pedido ped ON ped.id_usuario = u.id_usuario
    WHERE ped.estado <> 'Cancelado'
    GROUP BY u.id_usuario, u.nombre, u.apellido
)
SELECT  cliente,
        num_pedidos,
        total_comprado,
        RANK() OVER (ORDER BY total_comprado DESC) AS posicion,
        CASE
            WHEN total_comprado >= 400000 THEN 'VIP'
            WHEN total_comprado >= 200000 THEN 'Frecuente'
            ELSE 'Regular'
        END AS segmento
FROM gasto_cliente
ORDER BY posicion;


-- ==========================================================================
-- CONSULTA 9 [DQL - Fechas con DATEDIFF]: Órdenes de confección con entrega vencida
-- Contexto: La jefa del taller revisa cada mañana las órdenes de servicio
-- que siguen 'En proceso' para saber cuáles ya pasaron su fecha de entrega
-- pactada y llamar al cliente antes de que reclame. DATEDIFF calcula los
-- días de diferencia contra la fecha actual (CURDATE): un número positivo
-- significa atraso y uno negativo, días que faltan para entregar.
-- ==========================================================================
SELECT  os.id_orden_servicio,
        CONCAT(u.nombre, ' ', u.apellido)               AS cliente,
        u.telefono,
        ts.nombre_servicio,
        os.descripcion_prenda,
        os.fecha_entrega_pactada,
        DATEDIFF(CURDATE(), os.fecha_entrega_pactada)   AS dias_diferencia,
        IF(CURDATE() > os.fecha_entrega_pactada, 'ATRASADA', 'A TIEMPO') AS situacion
FROM orden_servicio os
INNER JOIN usuario       u  ON u.id_usuario        = os.id_usuario
INNER JOIN tipo_servicio ts ON ts.id_tipo_servicio = os.id_tipo_servicio
WHERE os.estado = 'En proceso'
ORDER BY dias_diferencia DESC;


-- ==========================================================================
-- CONSULTA 10 [DQL - GROUP BY con varias agregaciones]: Recaudo por método de pago
-- Contexto: Finanzas necesita saber cuánto dinero entra por cada medio de
-- pago (Nequi, PSE, tarjetas, Daviplata) para negociar comisiones con las
-- pasarelas y decidir cuáles promover. Solo se cuentan pagos 'Completado'.
-- Además del total se calcula el ticket promedio y la fecha del último
-- pago recibido por cada método.
-- ==========================================================================
SELECT  metodo_pago,
        COUNT(*)            AS transacciones,
        SUM(monto)          AS total_recaudado,
        ROUND(AVG(monto))   AS ticket_promedio,
        MAX(fecha_pago)     AS ultimo_pago
FROM pago
WHERE estado = 'Completado'
GROUP BY metodo_pago
ORDER BY total_recaudado DESC;


-- ==========================================================================
-- CONSULTA 11 [DQL - NOT EXISTS correlacionado]: Favoritos que el cliente aún no compra
-- Contexto: Marketing arma correos de recordatorio del tipo "ese producto
-- que guardaste sigue disponible". Se listan los productos en favoritos de
-- clientes activos que todavía no han comprado ese producto en ningún
-- pedido. Así no se le insiste a alguien con algo que ya adquirió y se
-- priorizan las ventas con mayor probabilidad de cierre.
-- ==========================================================================
SELECT  u.id_usuario,
        u.nombre,
        u.email,
        p.nombre_producto,
        p.precio_base,
        f.fecha_agregado
FROM favoritos f
INNER JOIN usuario  u ON u.id_usuario  = f.id_usuario
INNER JOIN producto p ON p.id_producto = f.id_producto
WHERE u.activo = 'Activo'
  AND p.activo = 'Si'
  AND NOT EXISTS (
        SELECT 1
        FROM pedido ped
        INNER JOIN detalle_pedido    dp ON dp.id_pedido = ped.id_pedido
        INNER JOIN variante_producto vp ON vp.id_variante_producto = dp.id_variante_producto
        WHERE ped.id_usuario = f.id_usuario
          AND vp.id_producto = f.id_producto
  )
ORDER BY f.fecha_agregado;


-- ==========================================================================
-- CONSULTA 12 [DQL - JOIN de 5 tablas + variable de usuario]: Liquidación a artesanas
-- Contexto: Al cierre de mes administración calcula cuánto le corresponde a
-- cada artesana según lo vendido de sus productos. El porcentaje que se
-- reconoce a la artesana (60 % aquí) es un SUPUESTO guardado en una variable
-- para cambiarlo fácilmente sin tocar la consulta. Solo cuentan pedidos
-- Enviados o Entregados, es decir, ventas realmente concretadas.
-- ==========================================================================
SET @porcentaje_artesana = 0.60;

SELECT  a.nombre_completo                                   AS artesana,
        SUM(dp.cantidad)                                    AS unidades_vendidas,
        SUM(dp.cantidad * dp.precio_unitario)               AS ventas_brutas,
        ROUND(SUM(dp.cantidad * dp.precio_unitario) * @porcentaje_artesana) AS valor_a_pagar
FROM artesana a
INNER JOIN producto          p   ON p.id_artesana           = a.id_artesana
INNER JOIN variante_producto vp  ON vp.id_producto          = p.id_producto
INNER JOIN detalle_pedido    dp  ON dp.id_variante_producto = vp.id_variante_producto
INNER JOIN pedido            ped ON ped.id_pedido           = dp.id_pedido
WHERE ped.estado IN ('Enviado', 'Entregado')
GROUP BY a.id_artesana, a.nombre_completo
ORDER BY ventas_brutas DESC;


-- ==========================================================================
-- CONSULTA 13 [DML - INSERT con LAST_INSERT_ID]: Lanzamiento de un producto nuevo
-- Contexto: Carmen Díaz terminó una nueva línea de ponchos y el equipo debe
-- cargarlos al sistema. Primero se inserta el producto y se captura el id
-- autogenerado con LAST_INSERT_ID(); luego se crean sus variantes por talla
-- con el stock inicial entregado por la artesana, todas ligadas al producto
-- recién creado sin tener que consultar su id manualmente.
-- ==========================================================================
INSERT INTO producto (nombre_producto, descripcion, precio_base, activo, id_categoria, id_artesana)
VALUES ('Poncho Tejido Andino', 'Poncho en lana de oveja con diseño andino', 230000, 'Si', 3, 4);

SET @id_nuevo_producto = LAST_INSERT_ID();

INSERT INTO variante_producto (talla, stock, id_producto) VALUES
('S', 5, @id_nuevo_producto),
('M', 8, @id_nuevo_producto),
('L', 4, @id_nuevo_producto);


-- ==========================================================================
-- CONSULTA 14 [DML - UPDATE con JOIN]: Reposición de inventario de taller
-- Contexto: Las artesanas entregaron un lote nuevo y el almacenista debe
-- sumar 20 unidades a todas las variantes con stock bajo (6 o menos) que
-- pertenezcan a productos activos. El UPDATE con JOIN permite filtrar por
-- una columna de otra tabla (activo en producto) en una sola instrucción,
-- y "stock = stock + 20" suma al valor actual en lugar de sobrescribirlo.
-- ==========================================================================
UPDATE variante_producto vp
INNER JOIN producto p ON p.id_producto = vp.id_producto
SET vp.stock = vp.stock + 20
WHERE vp.stock <= 6
  AND p.activo = 'Si';


-- ==========================================================================
-- CONSULTA 15 [DML - UPDATE con subconsulta]: Reajuste de precios por categoría
-- Contexto: Por el alza en el precio de la lana virgen, gerencia aprueba un
-- aumento del 5 % en todos los productos activos de 'Ruanas y Ponchos'. La
-- subconsulta obtiene el id de la categoría por su nombre (más legible y
-- seguro que escribir el número a mano) y ROUND evita decimales, ya que
-- precio_base es un entero. Los pedidos ya hechos no cambian porque guardan
-- su propio precio_unitario.
-- ==========================================================================
UPDATE producto
SET precio_base = ROUND(precio_base * 1.05)
WHERE activo = 'Si'
  AND id_categoria = (SELECT id_categoria
                      FROM categoria
                      WHERE nombre = 'Ruanas y Ponchos');


-- ==========================================================================
-- CONSULTA 16 [TCL - START TRANSACTION / COMMIT]: Confirmación de un pago
-- Contexto: La pasarela PSE notifica que el pago del pedido 10 fue
-- aprobado. Se deben hacer DOS cambios que dependen uno del otro: marcar el
-- pago como 'Completado' y pasar el pedido a 'En preparación'. Si solo se
-- hiciera uno, el sistema quedaría inconsistente, por eso se agrupan en una
-- transacción y solo se confirma (COMMIT) cuando ambos funcionan.
-- ==========================================================================
START TRANSACTION;

UPDATE pago
SET estado = 'Completado',
    fecha_pago = CURDATE()
WHERE id_pago = 10
  AND estado = 'Pendiente';

UPDATE pedido
SET estado = 'En preparación',
    observaciones = CONCAT(IFNULL(observaciones, ''), ' | Pago confirmado por PSE')
WHERE id_pedido = 10
  AND estado = 'Pendiente';

-- Verificación antes de confirmar
SELECT ped.id_pedido, ped.estado AS estado_pedido, pg.estado AS estado_pago
FROM pedido ped
INNER JOIN pago pg ON pg.id_pedido = ped.id_pedido
WHERE ped.id_pedido = 10;

COMMIT;   -- Si algo se ve mal en la verificación, ejecute ROLLBACK; en lugar de COMMIT;


-- ==========================================================================
-- CONSULTA 17 [TCL - SAVEPOINT / ROLLBACK TO]: Registro de un pedido completo
-- Contexto: Carlos Pérez compra 2 kimonos talla M desde la tienda web. El
-- proceso crea el pedido, agrega su detalle y descuenta inventario; todo
-- debe ocurrir completo o no ocurrir. Se bloquea la fila de stock con FOR
-- UPDATE para que nadie más compre las mismas unidades al mismo tiempo, y
-- se usa un SAVEPOINT para deshacer solo el detalle si falla el descuento.
-- NOTA: si ya instaló los triggers del archivo 2, el UPDATE de stock se hace
-- automáticamente y debe quitarse de este bloque para no descontar doble.
-- ==========================================================================
START TRANSACTION;

SELECT stock FROM variante_producto WHERE id_variante_producto = 2 FOR UPDATE;

INSERT INTO pedido (fecha_pedido, estado, subtotal, costo_envio, observaciones, id_usuario, id_direccion)
VALUES (CURDATE(), 'Pendiente', 360000, 10000, 'Pedido realizado desde la tienda web', 3, 2);

SET @id_pedido_nuevo = LAST_INSERT_ID();

SAVEPOINT sp_pedido_creado;

INSERT INTO detalle_pedido (cantidad, precio_unitario, id_pedido, id_variante_producto)
VALUES (2, 180000, @id_pedido_nuevo, 2);

UPDATE variante_producto
SET stock = stock - 2
WHERE id_variante_producto = 2
  AND stock >= 2;

-- Si el UPDATE anterior no afectó filas (ROW_COUNT() = 0) no había stock:
-- en ese caso ejecute  ROLLBACK TO sp_pedido_creado;  o  ROLLBACK;
SELECT ROW_COUNT() AS filas_stock_descontadas;

COMMIT;


-- ==========================================================================
-- CONSULTA 18 [DML - DELETE con EXISTS]: Limpieza de favoritos ya comprados
-- Contexto: La tienda mantiene la lista de favoritos como "lista de deseos".
-- Cuando el cliente ya compró el producto, seguir mostrándolo ahí genera
-- ruido y correos innecesarios. Este DELETE elimina solo los favoritos cuyo
-- producto ya aparece en algún pedido no cancelado del mismo usuario. Es
-- buena práctica ejecutar antes un SELECT con el mismo WHERE para ver qué
-- filas se van a borrar.
-- ==========================================================================
DELETE f
FROM favoritos f
WHERE EXISTS (
        SELECT 1
        FROM pedido ped
        INNER JOIN detalle_pedido    dp ON dp.id_pedido = ped.id_pedido
        INNER JOIN variante_producto vp ON vp.id_variante_producto = dp.id_variante_producto
        WHERE ped.id_usuario = f.id_usuario
          AND vp.id_producto = f.id_producto
          AND ped.estado <> 'Cancelado'
);


-- ==========================================================================
-- CONSULTA 19 [DDL - CREATE VIEW]: Vista de resumen de pedidos para reportes
-- Contexto: Atención al cliente y contabilidad consultan todo el tiempo el
-- mismo cruce de pedido, cliente, ciudad y pagos. En lugar de reescribir el
-- JOIN cada vez, se crea una vista que ya entrega el total del pedido, lo
-- efectivamente pagado y el saldo pendiente. Las herramientas de reportes
-- (Excel, Power BI) solo tienen que hacer SELECT sobre la vista.
-- ==========================================================================
CREATE OR REPLACE VIEW v_resumen_pedidos AS
SELECT  ped.id_pedido,
        ped.fecha_pedido,
        CONCAT(u.nombre, ' ', u.apellido)                                AS cliente,
        d.ciudad,
        ped.estado                                                       AS estado_pedido,
        ped.subtotal + ped.costo_envio                                   AS total_pedido,
        IFNULL(SUM(CASE WHEN pg.estado = 'Completado' THEN pg.monto END), 0) AS total_pagado,
        (ped.subtotal + ped.costo_envio)
          - IFNULL(SUM(CASE WHEN pg.estado = 'Completado' THEN pg.monto END), 0) AS saldo_pendiente
FROM pedido ped
INNER JOIN usuario   u  ON u.id_usuario   = ped.id_usuario
INNER JOIN direccion d  ON d.id_direccion = ped.id_direccion
LEFT  JOIN pago      pg ON pg.id_pedido   = ped.id_pedido
GROUP BY ped.id_pedido, ped.fecha_pedido, u.nombre, u.apellido, d.ciudad,
         ped.estado, ped.subtotal, ped.costo_envio;

-- Uso de la vista: pedidos con saldo por cobrar
SELECT * FROM v_resumen_pedidos WHERE saldo_pendiente > 0;


-- ==========================================================================
-- CONSULTA 20 [DDL - ALTER TABLE / CREATE INDEX]: Restricciones e índices de rendimiento
-- Contexto: Tras detectar que el reporte de ventas por fecha se vuelve lento
-- y que alguien podría cargar stock negativo o precios en cero por error, el
-- DBA endurece la estructura: agrega CHECK para impedir esos datos
-- inválidos, crea un índice compuesto para acelerar las búsquedas por fecha
-- y estado de pedido, y añade la fecha de registro del usuario.
-- (CHECK se aplica desde MySQL 8.0.16; en versiones anteriores se ignora.)
-- ==========================================================================
ALTER TABLE variante_producto
    ADD CONSTRAINT chk_stock_no_negativo CHECK (stock >= 0);

ALTER TABLE producto
    ADD CONSTRAINT chk_precio_positivo CHECK (precio_base > 0);

CREATE INDEX idx_pedido_fecha_estado ON pedido (fecha_pedido, estado);

ALTER TABLE usuario
    ADD COLUMN fecha_registro DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP;

-- Restaura el modo seguro de actualizaciones
SET SQL_SAFE_UPDATES = 1;
