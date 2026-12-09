USE StudioLemlichDB;

-- Roles del sistema
INSERT INTO rol (nombre, descripcion) VALUES
('Admin', 'Control total del sistema y usuarios'),
('Cliente', 'Comprador registrado de la tienda'),
('Artesana', 'Gestión de productos confeccionados y taller');

-- Artesanas encargadas de la elaboración
INSERT INTO artesana (nombre_completo, biografia_corta) VALUES
('María Cifuentes', 'Tejedora en telar tradicional con 15 años de experiencia'),
('Rosa Gómez', 'Especialista en bordados ancestrales a mano'),
('Luz Tapia', 'Maestra en cestería natural y palma de iraca'),
('Carmen Díaz', 'Elaboración de ruanas en lana virgen'),
('Ana Mosquera', 'Orfebrería textil y tejidos Wayuu'),
('Teresa Vargas', 'Confección de prendas en lino y algodón orgánico'),
('Elena Rojas', 'Especialista en patronaje y alta costura'),
('Gloria Mendoza', 'Tejido en crochet y macramé artesanal'),
('Marta Castro', 'Tintorería natural con pigmentos botánicos'),
('Patricia Ortiz', 'Acabados finos y sastrería tradicional');

-- Usuarios registrados
INSERT INTO usuario (nombre, apellido, email, contrasena, activo, telefono, id_rol) VALUES
('Admin', 'Lemlich', 'admin@studiolemlich.com', '$2y$10$hash01', 'Activo', '3001234561', 1),
('Valentina', 'Ruiz', 'valentina.ruiz@mail.com', '$2y$10$hash02', 'Activo', '3109876541', 2),
('Carlos', 'Pérez', 'carlos.perez@mail.com', '$2y$10$hash03', 'Activo', '3204567891', 2),
('Sofía', 'Martínez', 'sofia.martinez@mail.com', '$2y$10$hash04', 'Activo', '3157891231', 2),
('Mateo', 'Henao', 'mateo.henao@mail.com', '$2y$10$hash05', 'Activo', '3112345671', 2),
('Lucía', 'Fernández', 'lucia.fernandez@mail.com', '$2y$10$hash06', 'Inactivo', '3189876541', 2),
('Andrés', 'Gómez', 'andres.gomez@mail.com', '$2y$10$hash07', 'Activo', '3012223344', 2),
('Camila', 'Torres', 'camila.torres@mail.com', '$2y$10$hash08', 'Activo', '3023334455', 3),
('Sebastián', 'Vargas', 'sebastian.vargas@mail.com', '$2y$10$hash09', 'Activo', '3044445566', 2),
('Natalia', 'Rojas', 'natalia.rojas@mail.com', '$2y$10$hash10', 'Activo', '3055556677', 3);

-- Categorías de productos
INSERT INTO categoria (nombre, descripcion, activo) VALUES
('Loungewear', 'Ropa cómoda y artesanal para el hogar', 'Si'),
('Hogar y Mesa', 'Caminos de mesa, individuales y textiles de hogar', 'Si'),
('Ruanas y Ponchos', 'Abrigos tejidos en lana natural', 'Si'),
('Accesorios', 'Bolsos, mochilas y carteras artesanales', 'Si'),
('Vestidos', 'Vestidos confeccionados en lino y algodón', 'Si'),
('Blusas y Camisas', 'Prendas superiores con bordados a mano', 'Si'),
('Pantalones', 'Pantalones frescos de corte artesanal', 'Si'),
('Chaquetas', 'Chaquetas y gabardinas personalizadas', 'Si'),
('Cestería', 'Canastos y piezas en palma de iraca', 'Si'),
('Chales y Bufandas', 'Tejidos ligeros para clima frío', 'Si');

-- Productos del catálogo
INSERT INTO producto (nombre_producto, descripcion, precio_base, activo, id_categoria, id_artesana) VALUES
('Kimono Artesanal', 'Kimono en algodón orgánico tejido a mano', 180000, 'Si', 1, 1),
('Camino de Mesa Ancestral', 'Camino de mesa con bordado floral a mano', 95000, 'Si', 2, 2),
('Cesta Palma Iraca', 'Cesta decorativa elaborada en palma de iraca', 120000, 'Si', 9, 3),
('Ruana Boyacense', 'Ruana tradicional en lana virgen de oveja', 250000, 'Si', 3, 4),
('Mochila Wayuu', 'Mochila tejida con diseños geométricos', 140000, 'Si', 4, 5),
('Pantalón Lino Natural', 'Pantalón fresco elaborado en lino puro', 160000, 'Si', 7, 6),
('Vestido Midi Lino', 'Vestido veraniego con botones de madera', 210000, 'Si', 5, 7),
('Blusa Bordada Flores', 'Blusa en algodón con bordado en cuello', 135000, 'Si', 6, 2),
('Chal Macramé Crudo', 'Chal tejido a mano en hilo de algodón', 110000, 'Si', 10, 8),
('Gabardina Artesanal', 'Gabardina liviana con forro en algodón', 290000, 'Si', 8, 10);

-- Variantes por talla y stock
INSERT INTO variante_producto (talla, stock, id_producto) VALUES
('S', 8, 1),
('M', 12, 1),
('Única', 15, 2),
('Única', 6, 3),
('Única', 5, 4),
('Única', 10, 5),
('M', 7, 6),
('S', 6, 7),
('S', 11, 8),
('Única', 9, 9);

-- Direcciones de envío de usuarios
INSERT INTO direccion (calle, ciudad, barrio, codigo_postal, telefono_contacto, id_usuario) VALUES
('Calle 100 # 15-20', 'Bogotá', 'Chicó', '110111', '3109876541', 2),
('Carrera 43A # 1-50', 'Medellín', 'El Poblado', '050021', '3204567891', 3),
('Calle 5 # 38-12', 'Cali', 'San Fernando', '760042', '3157891231', 4),
('Transversal 70 # 22-15', 'Bogotá', 'Modelia', '110931', '3112345671', 5),
('Calle 85 # 11-48', 'Bogotá', 'Country', '110221', '3001234561', 1),
('Av Circunvalar # 8-30', 'Pereira', 'Álamos', '660003', '3189876541', 6),
('Carrera 7 # 72-41', 'Bogotá', 'Chapinero', '110231', '3012223344', 7),
('Calle 10 # 40-18', 'Medellín', 'Laureles', '050031', '3023334455', 8),
('Carrera 54 # 75-20', 'Barranquilla', 'El Prado', '080001', '3044445566', 9),
('Calle 35 # 24-10', 'Bucaramanga', 'Cañaveral', '680003', '3055556677', 10);

-- Tipos de servicio de confección y arreglos
INSERT INTO tipo_servicio (nombre_servicio, descripcion, precio_base) VALUES
('Entallado', 'Ajuste de medidas laterales y cintura', 45000),
('Confección a Medida', 'Diseño y confección desde cero', 220000),
('Restauración Textil', 'Reparación de bordados y tejidos', 60000),
('Dobladillo', 'Ajuste de largo de prenda', 20000),
('Cambio de Cremallera', 'Sustitución completa de cierre', 25000),
('Confección Blusa', 'Patronaje y costura de blusa', 110000),
('Entallado Sastrería', 'Ajuste fino en prendas estructuradas', 55000),
('Restauración Lana', 'Recuperación de tejido artesanal', 70000),
('Ajuste de Cintura', 'Reducción o ampliación de pretina', 30000),
('Confección Alta Costura', 'Vestido ceremonial sobre medidas', 350000);

-- Órdenes de servicio de confección y arreglos
INSERT INTO orden_servicio (descripcion_prenda, fecha_solicitud, fecha_entrega_pactada, estado, id_usuario, id_tipo_servicio) VALUES
('Ajuste de vestido en lino', '2026-05-01', '2026-05-08', 'Entregada', 2, 1),
('Confección de gabardina a medida', '2026-05-02', '2026-05-18', 'En proceso', 3, 2),
('Reparación de chaqueta bordada', '2026-05-03', '2026-05-10', 'Entregada', 4, 3),
('Dobladillo pantalón de lino', '2026-05-04', '2026-05-07', 'Entregada', 5, 4),
('Cambio de cremallera abrigo', '2026-05-05', '2026-05-11', 'Entregada', 7, 5),
('Confección blusa ceremonial', '2026-05-06', '2026-05-20', 'En proceso', 8, 6),
('Entallado de blazer clásico', '2026-05-07', '2026-05-14', 'Entregada', 9, 7),
('Restauración tejido de ruana', '2026-05-08', '2026-05-19', 'En proceso', 10, 8),
('Ajuste cintura falda larga', '2026-05-09', '2026-05-13', 'Entregada', 2, 9),
('Confección vestido de grado', '2026-05-10', '2026-05-28', 'En proceso', 4, 10);

-- Pedidos realizados en la tienda
INSERT INTO pedido (fecha_pedido, estado, subtotal, costo_envio, observaciones, id_usuario, id_direccion) VALUES
('2026-05-01', 'Entregado', 180000, 10000, 'Dejar en portería', 2, 1),
('2026-05-02', 'Entregado', 250000, 15000, 'Llamar antes de entregar', 3, 2),
('2026-05-03', 'Entregado', 215000, 10000, 'Empaque para regalo', 4, 3),
('2026-05-04', 'Entregado', 140000, 10000, 'Ninguna', 5, 4),
('2026-05-05', 'Entregado', 95000, 8000, 'Horario de oficina', 2, 1),
('2026-05-06', 'Entregado', 160000, 10000, 'Entregar en la tarde', 7, 7),
('2026-05-07', 'Entregado', 210000, 12000, 'Incluir tarjeta dedicatoria', 8, 8),
('2026-05-08', 'Entregado', 135000, 15000, 'Portería torre 2', 9, 9),
('2026-05-09', 'Enviado', 110000, 12000, 'Ninguna', 10, 10),
('2026-05-10', 'Pendiente', 180000, 10000, 'Pendiente confirmación pago', 2, 1);

-- Detalle de productos por pedido
INSERT INTO detalle_pedido (cantidad, precio_unitario, id_pedido, id_variante_producto) VALUES
(1, 180000, 1, 2),
(1, 250000, 2, 5),
(1, 120000, 3, 4),
(1, 95000, 3, 3),
(1, 140000, 4, 6),
(1, 95000, 5, 3),
(1, 160000, 6, 7),
(1, 210000, 7, 8),
(1, 135000, 8, 9),
(1, 110000, 9, 10);

-- Pagos asociados a los pedidos
INSERT INTO pago (monto, fecha_pago, estado, referencia_externa, metodo_pago, id_pedido) VALUES
(190000, '2026-05-01', 'Completado', 'NEQ-839201', 'Nequi', 1),
(265000, '2026-05-02', 'Completado', 'WCC-994821', 'Visa', 2),
(225000, '2026-05-03', 'Completado', 'DAV-119283', 'Daviplata', 3),
(150000, '2026-05-04', 'Completado', 'PSE-554129', 'PSE', 4),
(103000, '2026-05-05', 'Completado', 'NEQ-773829', 'Nequi', 5),
(170000, '2026-05-06', 'Completado', 'MC-334910', 'Mastercard', 6),
(222000, '2026-05-07', 'Completado', 'PSE-667210', 'PSE', 7),
(150000, '2026-05-08', 'Completado', 'NEQ-991023', 'Nequi', 8),
(122000, '2026-05-09', 'Completado', 'DAV-445120', 'Daviplata', 9),
(190000, '2026-05-10', 'Pendiente', 'PSE-556677', 'PSE', 10);

-- Productos guardados en favoritos por usuario
INSERT INTO favoritos (fecha_agregado, id_usuario, id_producto) VALUES
('2026-05-01', 2, 1),
('2026-05-02', 2, 4),
('2026-05-03', 3, 5),
('2026-05-04', 4, 2),
('2026-05-05', 5, 3),
('2026-05-06', 7, 6),
('2026-05-07', 8, 7),
('2026-05-08', 9, 8),
('2026-05-09', 10, 9),
('2026-05-10', 2, 10);
