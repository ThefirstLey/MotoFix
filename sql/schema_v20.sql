-- ============================================================================
-- MotoFix · Script SQL Oficial alineado a P05 (LosRobocop_P05_DICCIONARIO_v0.1)
-- Motor: PostgreSQL 16
-- ============================================================================

BEGIN;

-- 1. USUARIO
CREATE TABLE usuario (
    id_usuario SERIAL PRIMARY KEY,
    nombre VARCHAR(100) NOT NULL,
    nombre_usuario VARCHAR(30) NOT NULL UNIQUE,
    contrasena VARCHAR(255) NOT NULL,
    rol VARCHAR(15) NOT NULL CHECK (rol IN ('Administrador', 'Mecánico')),
    estado VARCHAR(8) NOT NULL DEFAULT 'activo' CHECK (estado IN ('activo', 'inactivo'))
);

-- 2. CLIENTE
CREATE TABLE cliente (
    id_cliente SERIAL PRIMARY KEY,
    nombre_completo VARCHAR(120) NOT NULL,
    telefono VARCHAR(15) NOT NULL UNIQUE,
    fecha_registro DATE NOT NULL DEFAULT CURRENT_DATE
);

-- 3. MOTO
CREATE TABLE moto (
    id_moto SERIAL PRIMARY KEY,
    id_cliente INTEGER NOT NULL,
    numero_serie VARCHAR(17) NOT NULL UNIQUE,
    placa VARCHAR(10) NULL UNIQUE,
    marca VARCHAR(40) NOT NULL,
    modelo VARCHAR(40) NOT NULL,
    anio SMALLINT NOT NULL CHECK (anio BETWEEN 1950 AND 2100),
    color VARCHAR(30) NOT NULL,
    cilindraje SMALLINT NOT NULL CHECK (cilindraje > 0),
    CONSTRAINT fk_moto_cliente
        FOREIGN KEY (id_cliente) REFERENCES cliente (id_cliente)
);

-- 4. REFACCION
CREATE TABLE refaccion (
    id_refaccion SERIAL PRIMARY KEY,
    codigo VARCHAR(20) NOT NULL UNIQUE,
    nombre VARCHAR(100) NOT NULL,
    costo NUMERIC(10, 2) NOT NULL CHECK (costo >= 0),
    precio_venta NUMERIC(10, 2) NOT NULL CHECK (precio_venta >= costo),
    cantidad_stock INTEGER NOT NULL DEFAULT 0 CHECK (cantidad_stock >= 0),
    stock_minimo INTEGER NOT NULL DEFAULT 0 CHECK (stock_minimo >= 0)
);

-- 5. TICKET_REPARACION
CREATE TABLE ticket_reparacion (
    id_ticket SERIAL PRIMARY KEY,
    id_moto INTEGER NOT NULL,
    id_mecanico INTEGER NOT NULL,
    fecha_hora_ingreso TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    kilometraje INTEGER NOT NULL CHECK (kilometraje >= 0),
    nivel_combustible VARCHAR(5) NOT NULL CHECK (nivel_combustible IN ('Vacío', '1/4', '1/2', '3/4', 'Lleno')),
    descripcion_falla TEXT NOT NULL,
    trabajos_efectuados TEXT NULL,
    observaciones TEXT NULL,
    costo_mano_obra NUMERIC(10, 2) NOT NULL DEFAULT 0 CHECK (costo_mano_obra >= 0),
    estado VARCHAR(15) NOT NULL DEFAULT 'Recibida' CHECK (estado IN ('Recibida', 'En reparación', 'Terminada', 'Entregada')),
    fecha_hora_entrega TIMESTAMP NULL CHECK (fecha_hora_entrega >= fecha_hora_ingreso),
    CONSTRAINT fk_ticket_moto
        FOREIGN KEY (id_moto) REFERENCES moto (id_moto),
    CONSTRAINT fk_ticket_mecanico
        FOREIGN KEY (id_mecanico) REFERENCES usuario (id_usuario)
);

-- 6. TICKET_REFACCION (Tabla puente N:M entre ticket y refacción)
CREATE TABLE ticket_refaccion (
    id_ticket INTEGER NOT NULL,
    id_refaccion INTEGER NOT NULL,
    cantidad INTEGER NOT NULL CHECK (cantidad > 0),
    precio_unitario NUMERIC(10, 2) NOT NULL CHECK (precio_unitario >= 0),
    PRIMARY KEY (id_ticket, id_refaccion),
    CONSTRAINT fk_ticket_refaccion_ticket
        FOREIGN KEY (id_ticket) REFERENCES ticket_reparacion (id_ticket) ON DELETE CASCADE,
    CONSTRAINT fk_ticket_refaccion_refaccion
        FOREIGN KEY (id_refaccion) REFERENCES refaccion (id_refaccion)
);

-- 7. CITA_SERVICIO
CREATE TABLE cita_servicio (
    id_cita SERIAL PRIMARY KEY,
    id_moto INTEGER NOT NULL,
    fecha_programada TIMESTAMP NOT NULL,
    tipo_servicio VARCHAR(40) NOT NULL,
    estado VARCHAR(12) NOT NULL DEFAULT 'Pendiente' CHECK (estado IN ('Pendiente', 'Completada')),
    CONSTRAINT fk_cita_moto
        FOREIGN KEY (id_moto) REFERENCES moto (id_moto)
);

-- 8. VENTA (Ventas de mostrador)
CREATE TABLE venta (
    id_venta SERIAL PRIMARY KEY,
    id_usuario INTEGER NOT NULL,
    fecha_hora TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_venta_usuario
        FOREIGN KEY (id_usuario) REFERENCES usuario (id_usuario)
);

-- 9. DETALLE_VENTA
CREATE TABLE detalle_venta (
    id_venta INTEGER NOT NULL,
    id_refaccion INTEGER NOT NULL,
    cantidad INTEGER NOT NULL CHECK (cantidad > 0),
    precio_unitario NUMERIC(10, 2) NOT NULL CHECK (precio_unitario >= 0),
    PRIMARY KEY (id_venta, id_refaccion),
    CONSTRAINT fk_detalle_venta
        FOREIGN KEY (id_venta) REFERENCES venta (id_venta) ON DELETE CASCADE,
    CONSTRAINT fk_detalle_refaccion
        FOREIGN KEY (id_refaccion) REFERENCES refaccion (id_refaccion)
);

-- 10. COBRO
CREATE TABLE cobro (
    id_cobro SERIAL PRIMARY KEY,
    id_ticket INTEGER NULL UNIQUE,
    id_venta INTEGER NULL UNIQUE,
    id_usuario INTEGER NOT NULL,
    monto_total NUMERIC(10, 2) NOT NULL CHECK (monto_total > 0),
    metodo_pago VARCHAR(15) NOT NULL CHECK (metodo_pago IN ('Efectivo', 'Tarjeta', 'Transferencia')),
    CONSTRAINT fk_cobro_ticket
        FOREIGN KEY (id_ticket) REFERENCES ticket_reparacion (id_ticket),
    CONSTRAINT fk_cobro_venta
        FOREIGN KEY (id_venta) REFERENCES venta (id_venta),
    CONSTRAINT fk_cobro_usuario
        FOREIGN KEY (id_usuario) REFERENCES usuario (id_usuario),
    CONSTRAINT chk_cobro_origen_exclusivo
        CHECK (
            (id_ticket IS NOT NULL AND id_venta IS NULL) OR
            (id_ticket IS NULL AND id_venta IS NOT NULL)
        )
);

COMMIT;
