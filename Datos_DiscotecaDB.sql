-- =============================================================================
-- DiscotecaDB - DATOS DE EJEMPLO (TERCERA ENTREGA)
-- Ejecutar después de Script_DDL_DiscotecaDB.sql
-- Los eventos están programados para diciembre de 2026 y enero de 2027.
-- =============================================================================
SET NAMES utf8mb4;
USE DiscotecaDB;

INSERT INTO CLIENTE (nombre, apellido, fecha_nacimiento, telefono, correo) VALUES
('Ana',      'Gómez Restrepo',  '2000-03-15', '3001234567', 'ana.gomez@correo.com'),
('Luis',     'Pérez Zapata',    '1998-07-22', '3109876543', NULL),
('Valentina','Ríos Cardona',    '2002-11-05', NULL,         'vale.rios@correo.com'),
('Andrés',   'Mejía Ochoa',     '1995-01-30', '3205551122', 'andres.mejia@correo.com'),
('Camila',   'Torres Vélez',    '2001-09-12', '3014443322', NULL),
('Santiago', 'Londoño Arango',  '1999-05-08', '3157778899', 'santi.londono@correo.com');

INSERT INTO EMPLEADO (nombre, apellido, cargo, telefono, correo) VALUES
('Laura',   'Henao',     'Recepcionista', '3021112233', 'laura.henao@discoteca.com'),
('Carlos',  'Ramírez',   'Promotor',      '3042223344', NULL),
('Daniela', 'Osorio',    'Administradora','3063334455', 'daniela.osorio@discoteca.com'),
('Mateo',   'Castaño',   'Recepcionista', NULL,         'mateo.castano@discoteca.com');

INSERT INTO EVENTO (nombre, fecha, hora_inicio, hora_fin, descripcion) VALUES
('Noche Retro',        '2026-12-04', '20:00:00', '23:30:00', 'Música de los 80 y 90 con DJ invitado'),
('After Party',        '2026-12-04', '23:00:00', '03:00:00', 'Electrónica hasta el amanecer'),
('Fiesta de Velitas',  '2026-12-07', '21:00:00', '02:00:00', 'Celebración del 7 de diciembre'),
('Noche Crossover',    '2026-12-11', '21:00:00', '02:30:00', NULL),
('Fin de Año',         '2026-12-31', '22:00:00', '04:00:00', 'Fiesta de fin de año con cena y orquesta'),
('Reggaetón Clásico',  '2027-01-15', '21:00:00', '02:00:00', 'Éxitos del 2005 al 2015');

INSERT INTO MESA (numero_mesa, capacidad, ubicacion, estado_operativo) VALUES
(1,  2,  'Barra',          'Activa'),
(2,  4,  'Pista Central',  'Activa'),
(3,  4,  'Pista Central',  'Activa'),
(4,  6,  'Terraza',        'Activa'),
(5,  6,  'Terraza',        'Activa'),
(6,  8,  'Palco VIP',      'Activa'),
(7,  10, 'Palco VIP',      'Activa'),
(8,  4,  'Pista Central',  'Activa'),
(9,  4,  'Barra',          'Fuera de servicio'),
(10, 12, 'Palco VIP',      'Activa');

INSERT INTO RESERVA (id_cliente, id_empleado, id_evento, id_mesa, fecha_hora_solicitud,
                     numero_personas, estado, observaciones) VALUES
(1, 1, 1, 8,  '2026-11-20 18:45:00', 4,  'Confirmada', 'Cumpleaños de Ana'),
(2, 2, 1, 4,  '2026-11-21 10:15:00', 5,  'Pendiente',  NULL),
(3, 1, 3, 6,  '2026-11-22 16:30:00', 7,  'Confirmada', 'Piden botella de bienvenida'),
(4, 3, 5, 10, '2026-11-25 12:00:00', 12, 'Confirmada', 'Cena de fin de año de la empresa'),
(5, 4, 4, 2,  '2026-11-26 20:10:00', 3,  'Pendiente',  NULL),
(6, 2, 2, 7,  '2026-11-27 09:40:00', 9,  'Confirmada', NULL),
(1, 1, 6, 3,  '2026-11-28 14:05:00', 2,  'Cancelada',  'Cancelada: viaje'),
(2, 3, 5, 6,  '2026-11-29 11:25:00', 6,  'Pendiente',  'Mesa cerca de la tarima');
