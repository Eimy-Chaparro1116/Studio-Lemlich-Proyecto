DROP DATABASE IF EXISTS StudioLemlichDB;
CREATE DATABASE IF NOT EXISTS StudioLemlichDB;
USE StudioLemlichDB;

-- ==========================================
-- 1. GESTIÓN DE USUARIOS
-- ==========================================
CREATE TABLE rol (
    id_rol INT NOT NULL AUTO_INCREMENT,
    nombre VARCHAR(45) NOT NULL,
    descripcion VARCHAR(100),
    PRIMARY KEY (id_rol)
);

CREATE TABLE usuario (
    id_usuario INT NOT NULL AUTO_INCREMENT,
    nombre VARCHAR(50) NOT NULL,
    apellido VARCHAR(50) NOT NULL,
    email VARCHAR(100) NOT NULL UNIQUE,
    contrasena VARCHAR(255) NOT NULL,
    activo VARCHAR(15) NOT NULL,
    telefono VARCHAR(20),
    id_rol INT NOT NULL,
    PRIMARY KEY (id_usuario),
    FOREIGN KEY (id_rol) REFERENCES rol (id_rol)
);

CREATE TABLE direccion (
    id_direccion INT NOT NULL AUTO_INCREMENT,
    calle VARCHAR(100) NOT NULL,
    ciudad VARCHAR(50) NOT NULL,
    barrio VARCHAR(50),
    codigo_postal VARCHAR(20),
    telefono_contacto VARCHAR(20),
    id_usuario INT NOT NULL,
    PRIMARY KEY (id_direccion),
    FOREIGN KEY (id_usuario) REFERENCES usuario (id_usuario)
);

-- ==========================================
-- 2. CATEGORÍA Y PRODUCTOS
-- ==========================================
CREATE TABLE categoria (
    id_categoria INT NOT NULL AUTO_INCREMENT,
    nombre VARCHAR(50) NOT NULL,
    descripcion VARCHAR(150),
    activo VARCHAR(10) NOT NULL,
    PRIMARY KEY (id_categoria)
);

CREATE TABLE artesana (
    id_artesana INT NOT NULL AUTO_INCREMENT,
    nombre_completo VARCHAR(100) NOT NULL,
    biografia_corta VARCHAR(255),
    PRIMARY KEY (id_artesana)
);

CREATE TABLE producto (
    id_producto INT NOT NULL AUTO_INCREMENT,
    nombre_producto VARCHAR(100) NOT NULL,
    descripcion VARCHAR(255),
    precio_base INT NOT NULL,
    activo VARCHAR(10) NOT NULL,
    id_categoria INT NOT NULL,
    id_artesana INT NOT NULL,
    PRIMARY KEY (id_producto),
    FOREIGN KEY (id_categoria) REFERENCES categoria (id_categoria),
    FOREIGN KEY (id_artesana) REFERENCES artesana (id_artesana)
);

CREATE TABLE variante_producto (
    id_variante_producto INT NOT NULL AUTO_INCREMENT,
    talla VARCHAR(10) NOT NULL,
    stock INT NOT NULL DEFAULT 0,
    id_producto INT NOT NULL,
    PRIMARY KEY (id_variante_producto),
    FOREIGN KEY (id_producto) REFERENCES producto (id_producto)
);

CREATE TABLE favoritos (
    id_favorito INT NOT NULL AUTO_INCREMENT,
    fecha_agregado DATE NOT NULL,
    id_usuario INT NOT NULL,
    id_producto INT NOT NULL,
    PRIMARY KEY (id_favorito),
    FOREIGN KEY (id_usuario) REFERENCES usuario (id_usuario),
    FOREIGN KEY (id_producto) REFERENCES producto (id_producto)
);

-- ==========================================
-- 3. SERVICIO DE CONFECCIÓN
-- ==========================================
CREATE TABLE tipo_servicio (
    id_tipo_servicio INT NOT NULL AUTO_INCREMENT,
    nombre_servicio VARCHAR(50) NOT NULL,
    descripcion VARCHAR(150),
    precio_base INT NOT NULL,
    PRIMARY KEY (id_tipo_servicio)
);

CREATE TABLE orden_servicio (
    id_orden_servicio INT NOT NULL AUTO_INCREMENT,
    descripcion_prenda VARCHAR(150) NOT NULL,
    fecha_solicitud DATE NOT NULL,
    fecha_entrega_pactada DATE NOT NULL,
    estado VARCHAR(30) NOT NULL,
    id_usuario INT NOT NULL,
    id_tipo_servicio INT NOT NULL,
    PRIMARY KEY (id_orden_servicio),
    FOREIGN KEY (id_usuario) REFERENCES usuario (id_usuario),
    FOREIGN KEY (id_tipo_servicio) REFERENCES tipo_servicio (id_tipo_servicio)
);

-- ==========================================
-- 4. PEDIDOS Y PAGOS
-- ==========================================
CREATE TABLE pedido (
    id_pedido INT NOT NULL AUTO_INCREMENT,
    fecha_pedido DATE NOT NULL,
    estado VARCHAR(30) NOT NULL,
    subtotal INT NOT NULL,
    costo_envio INT NOT NULL DEFAULT 0,
    observaciones VARCHAR(255),
    id_usuario INT NOT NULL,
    id_direccion INT NOT NULL,
    PRIMARY KEY (id_pedido),
    FOREIGN KEY (id_usuario) REFERENCES usuario (id_usuario),
    FOREIGN KEY (id_direccion) REFERENCES direccion (id_direccion)
);

CREATE TABLE detalle_pedido (
    id_detalle_pedido INT NOT NULL AUTO_INCREMENT,
    cantidad INT NOT NULL,
    precio_unitario INT NOT NULL,
    id_pedido INT NOT NULL,
    id_variante_producto INT NOT NULL,
    PRIMARY KEY (id_detalle_pedido),
    FOREIGN KEY (id_pedido) REFERENCES pedido (id_pedido),
    FOREIGN KEY (id_variante_producto) REFERENCES variante_producto (id_variante_producto)
);

CREATE TABLE pago (
    id_pago INT NOT NULL AUTO_INCREMENT,
    monto INT NOT NULL,
    fecha_pago DATE NOT NULL,
    estado VARCHAR(30) NOT NULL,
    referencia_externa VARCHAR(50),
    metodo_pago VARCHAR(30) NOT NULL,
    id_pedido INT NOT NULL,
    PRIMARY KEY (id_pago),
    FOREIGN KEY (id_pedido) REFERENCES pedido (id_pedido)
);
  