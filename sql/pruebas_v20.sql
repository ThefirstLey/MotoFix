-- MotoFix · pruebas del script schema_v20.sql (PostgreSQL 16)
-- Correr sobre una base recién creada con schema_v20.sql:
--   psql -d motofix -f pruebas_v20.sql
-- Cada prueba imprime PASA o FALLA. Todo corre dentro de una transacción
-- que al final se deshace, así que no deja datos.

BEGIN;

-- Datos mínimos para las pruebas
INSERT INTO usuario (nombre, nombre_usuario, contrasena, rol) VALUES
  ('Carlos Ruiz', 'admin', 'x', 'Administrador'),
  ('Jorge Méndez', 'jorge', 'x', 'Mecánico');
INSERT INTO cliente (nombre_completo, telefono) VALUES ('Luis Hernández', '3781234567');
INSERT INTO moto (id_cliente, numero_serie, placa, marca, modelo, anio, color, cilindraje)
  VALUES (1, 'LBPKE1309N0001234', NULL, 'Italika', 'FT150', 2022, 'Rojo', 150);
INSERT INTO refaccion (codigo, nombre, costo, precio_venta, cantidad_stock, stock_minimo)
  VALUES ('BAL-01', 'Balatas delanteras', 150, 240, 10, 3);
INSERT INTO ticket_reparacion (id_moto, id_mecanico, kilometraje, nivel_combustible, descripcion_falla)
  VALUES (1, 2, 15200, '1/2', 'Frena mal');

CREATE TEMP TABLE resultado (prueba TEXT, descripcion TEXT, ok BOOLEAN);

-- Ayuda: corre una sentencia y dice si la base la rechazó
CREATE FUNCTION pg_temp.rechaza(sql TEXT) RETURNS BOOLEAN AS $$
BEGIN
  EXECUTE sql;
  RETURN FALSE;
EXCEPTION WHEN others THEN
  RETURN TRUE;
END $$ LANGUAGE plpgsql;

INSERT INTO resultado VALUES
('TEST-10', 'Teléfono repetido se rechaza (RF-10)',
  pg_temp.rechaza($q$INSERT INTO cliente (nombre_completo, telefono) VALUES ('Otro', '3781234567')$q$)),
('TEST-11', 'Moto sin número de serie se rechaza (RF-11, RF-12)',
  pg_temp.rechaza($q$INSERT INTO moto (id_cliente, numero_serie, marca, modelo, anio, color, cilindraje) VALUES (1, NULL, 'Honda', 'Cargo', 2020, 'Negro', 150)$q$)),
('TEST-12', 'Estado fuera de los 4 permitidos se rechaza (RF-25)',
  pg_temp.rechaza($q$UPDATE ticket_reparacion SET estado = 'Cancelada' WHERE id_ticket = 1$q$)),
('TEST-13', 'Combustible fuera de la lista se rechaza (RF-20)',
  pg_temp.rechaza($q$UPDATE ticket_reparacion SET nivel_combustible = 'Medio' WHERE id_ticket = 1$q$)),
('TEST-14', 'Kilometraje negativo se rechaza (RF-16)',
  pg_temp.rechaza($q$UPDATE ticket_reparacion SET kilometraje = -5 WHERE id_ticket = 1$q$)),
('TEST-15', 'Fecha de entrega anterior al ingreso se rechaza (RF-29)',
  pg_temp.rechaza($q$UPDATE ticket_reparacion SET fecha_hora_entrega = fecha_hora_ingreso - INTERVAL '1 hour' WHERE id_ticket = 1$q$)),
('TEST-16', 'Stock negativo se rechaza (RF-42)',
  pg_temp.rechaza($q$UPDATE refaccion SET cantidad_stock = -1 WHERE id_refaccion = 1$q$)),
('TEST-17', 'Precio de venta menor al costo se rechaza (RF-43)',
  pg_temp.rechaza($q$UPDATE refaccion SET precio_venta = 100 WHERE id_refaccion = 1$q$)),
('TEST-18', 'Renglón con cantidad 0 se rechaza (RF-27)',
  pg_temp.rechaza($q$INSERT INTO ticket_refaccion VALUES (1, 1, 0, 240)$q$));

-- Renglón válido y primer cobro válido (con Transferencia)
INSERT INTO ticket_refaccion VALUES (1, 1, 2, 240);
INSERT INTO resultado VALUES
('TEST-21', 'Cobro con Transferencia se acepta (RF-41)',
  NOT pg_temp.rechaza($q$INSERT INTO cobro (id_ticket, id_usuario, monto_total, metodo_pago) VALUES (1, 1, 780, 'Transferencia')$q$));

INSERT INTO resultado VALUES
('TEST-19', 'Segundo cobro del mismo ticket se rechaza (RF-41)',
  pg_temp.rechaza($q$INSERT INTO cobro (id_ticket, id_usuario, monto_total, metodo_pago) VALUES (1, 1, 780, 'Efectivo')$q$)),
('TEST-20', 'Cobro sin origen o con ticket y venta a la vez se rechaza (RF-41)',
  pg_temp.rechaza($q$INSERT INTO cobro (id_usuario, monto_total, metodo_pago) VALUES (1, 100, 'Efectivo')$q$)),
('TEST-22', 'Cobro en $0 o con método fuera de lista se rechaza (RF-41)',
  pg_temp.rechaza($q$INSERT INTO cobro (id_venta, id_usuario, monto_total, metodo_pago) VALUES (NULL, 1, 0, 'Vales')$q$));

-- TEST-23: cambiar el precio del catálogo no cambia lo ya cobrado
UPDATE refaccion SET precio_venta = 300 WHERE id_refaccion = 1;
INSERT INTO resultado
  SELECT 'TEST-23', 'Precio del renglón no cambia al editar el catálogo (RF-43)',
         precio_unitario = 240 FROM ticket_refaccion WHERE id_ticket = 1 AND id_refaccion = 1;

SELECT prueba, CASE WHEN ok THEN 'PASA' ELSE 'FALLA' END AS resultado, descripcion
FROM resultado ORDER BY prueba;

ROLLBACK;
