-- =============================================================================
-- DiscotecaDB - PRUEBAS DEL MODELO FÍSICO (TERCERA ENTREGA)
-- Ejecutar después de Script_DDL_DiscotecaDB.sql y Datos_DiscotecaDB.sql.
-- Varias pruebas DEBEN fallar (son las que comprueban las reglas). Para que el
-- script siga después de cada error:
--   * Consola:   mysql -u root -p --force < Pruebas_DiscotecaDB.sql
--   * Workbench: Query > desmarcar "Stop Script Execution on Errors"
-- =============================================================================
SET NAMES utf8mb4;
USE DiscotecaDB;

-- P1. Reserva válida: 4 personas en la mesa 5 (Terraza, cap. 6) para Noche Retro. -> SE REGISTRA
INSERT INTO RESERVA (id_cliente, id_empleado, id_evento, id_mesa, fecha_hora_solicitud, numero_personas, estado)
VALUES (3, 1, 1, 5, '2026-11-30 19:00:00', 4, 'Pendiente');

-- P2. Mesa 9 está fuera de servicio. -> RECHAZADA (trg_reserva_bi)
INSERT INTO RESERVA (id_cliente, id_empleado, id_evento, id_mesa, fecha_hora_solicitud, numero_personas, estado)
VALUES (4, 1, 3, 9, '2026-11-30 19:00:00', 2, 'Pendiente');

-- P3. 10 personas en la mesa 2 (capacidad 4). -> RECHAZADA (trg_reserva_bi)
INSERT INTO RESERVA (id_cliente, id_empleado, id_evento, id_mesa, fecha_hora_solicitud, numero_personas, estado)
VALUES (4, 1, 3, 2, '2026-11-30 19:00:00', 10, 'Pendiente');

-- P4. Mesa 8 ya reservada para Noche Retro (reserva 1). -> RECHAZADA (cruce)
INSERT INTO RESERVA (id_cliente, id_empleado, id_evento, id_mesa, fecha_hora_solicitud, numero_personas, estado)
VALUES (5, 2, 1, 8, '2026-11-30 19:00:00', 2, 'Pendiente');

-- P5. Mesa 8 en After Party (23:00-03:00), que se cruza con Noche Retro (20:00-23:30). -> RECHAZADA (cruce)
INSERT INTO RESERVA (id_cliente, id_empleado, id_evento, id_mesa, fecha_hora_solicitud, numero_personas, estado)
VALUES (5, 2, 2, 8, '2026-11-30 19:00:00', 2, 'Pendiente');

-- P6. Mesa 8 en otra fecha (Noche Crossover, 11 dic). -> SE REGISTRA
INSERT INTO RESERVA (id_cliente, id_empleado, id_evento, id_mesa, fecha_hora_solicitud, numero_personas, estado)
VALUES (5, 2, 4, 8, '2026-11-30 19:00:00', 2, 'Pendiente');

-- P7. Cancelar la reserva 1 con el procedimiento y volver a ofrecer la mesa 8. -> SE REGISTRA
CALL sp_cancelar_reserva(1, 'El cliente cambió de planes');
INSERT INTO RESERVA (id_cliente, id_empleado, id_evento, id_mesa, fecha_hora_solicitud, numero_personas, estado)
VALUES (6, 4, 1, 8, '2026-12-01 15:00:00', 3, 'Confirmada');

-- P8. Reactivar la reserva 1 cuando la mesa 8 ya está ocupada. -> RECHAZADA (cruce)
UPDATE RESERVA SET estado = 'Confirmada' WHERE id_reserva = 1;

-- P9. Solicitud hecha después del inicio del evento. -> RECHAZADA (trg_reserva_bi)
INSERT INTO RESERVA (id_cliente, id_empleado, id_evento, id_mesa, fecha_hora_solicitud, numero_personas, estado)
VALUES (2, 1, 1, 3, '2026-12-05 10:00:00', 2, 'Pendiente');

-- P10. Estado escrito en minúsculas. -> RECHAZADA (chk_reserva_estado)
INSERT INTO RESERVA (id_cliente, id_empleado, id_evento, id_mesa, fecha_hora_solicitud, numero_personas, estado)
VALUES (2, 1, 4, 3, '2026-11-30 19:00:00', 2, 'confirmada');

-- P11. Estado de mesa 'Disponible'. -> RECHAZADA (chk_mesa_estado)
INSERT INTO MESA (numero_mesa, capacidad, ubicacion, estado_operativo) VALUES (11, 4, 'Barra', 'Disponible');

-- P12. Número de mesa duplicado. -> RECHAZADA (uq_mesa_numero)
INSERT INTO MESA (numero_mesa, capacidad, ubicacion, estado_operativo) VALUES (3, 4, 'Barra', 'Activa');

-- P13. Cliente menor de edad. -> RECHAZADA (trg_cliente_bi)
INSERT INTO CLIENTE (nombre, apellido, fecha_nacimiento) VALUES ('Tomás', 'Uribe', '2012-06-01');

-- P14. Evento con la misma hora de inicio y fin. -> RECHAZADA (chk_evento_horas)
INSERT INTO EVENTO (nombre, fecha, hora_inicio, hora_fin) VALUES ('Prueba', '2027-02-01', '21:00:00', '21:00:00');

-- P15. Borrar un cliente que tiene reservas. -> RECHAZADA (fk_reserva_cliente)
DELETE FROM CLIENTE WHERE id_cliente = 1;

-- P16. Consultar la edad (atributo derivado) con la vista y la función. -> MUESTRA LA EDAD
SELECT id_cliente, nombre, apellido, edad FROM vw_clientes_con_edad;

-- P17. Mesas activas libres para Noche Retro usando fn_mesa_disponible. -> LISTA DE MESAS
SELECT numero_mesa, capacidad, ubicacion
  FROM MESA
 WHERE estado_operativo = 'Activa'
   AND fn_mesa_disponible(id_mesa, 1, NULL) = 1
 ORDER BY numero_mesa;

-- P18. Cancelar una reserva que ya estaba cancelada. -> RECHAZADA (sp_cancelar_reserva)
CALL sp_cancelar_reserva(7, 'Prueba');

-- P19. Reporte de reservas de Noche Retro con el procedimiento. -> LISTA DE RESERVAS
CALL sp_reservas_por_evento(1);

-- P20. Borrar una reserva confirmada (reserva 3). -> RECHAZADA (trg_reserva_bd)
DELETE FROM RESERVA WHERE id_reserva = 3;

-- P21. Borrar una reserva pendiente (reserva 5). -> SE BORRA
DELETE FROM RESERVA WHERE id_reserva = 5;

-- P22. Poner fuera de servicio la mesa 10, que tiene una reserva para Fin de Año. -> RECHAZADA (trg_mesa_bu)
UPDATE MESA SET estado_operativo = 'Fuera de servicio' WHERE id_mesa = 10;

-- P23. Bajar la capacidad de la mesa 10 a 8 (tiene una reserva de 12 personas). -> RECHAZADA (trg_mesa_bu)
UPDATE MESA SET capacidad = 8 WHERE id_mesa = 10;

-- P24. Poner fuera de servicio la mesa 1, que no tiene reservas. -> SE ACTUALIZA
UPDATE MESA SET estado_operativo = 'Fuera de servicio' WHERE id_mesa = 1;

-- P25. Mover Noche Crossover (mesa 8 reservada) al 4 dic 22:00, donde la mesa 8 ya está en Noche Retro. -> RECHAZADA (trg_evento_bu)
UPDATE EVENTO SET fecha = '2026-12-04', hora_inicio = '22:00:00', hora_fin = '02:00:00' WHERE id_evento = 4;

-- P26. Evento de 25:00 a 30:00. -> RECHAZADA (chk_evento_hora_inicio / chk_evento_hora_fin)
INSERT INTO EVENTO (nombre, fecha, hora_inicio, hora_fin) VALUES ('Prueba', '2027-02-01', '25:00:00', '30:00:00');

-- P27. Mover Reggaetón Clásico (solo tiene una reserva cancelada) al 22 ene. -> SE ACTUALIZA
UPDATE EVENTO SET fecha = '2027-01-22' WHERE id_evento = 6;

-- P28. Disponibilidad de una mesa inexistente. -> DEVUELVE 0
SELECT fn_mesa_disponible(999, 1, NULL) AS mesa_inexistente;

-- P29. Disponibilidad para un evento inexistente. -> DEVUELVE 0
SELECT fn_mesa_disponible(1, 999, NULL) AS evento_inexistente;

-- P30. Disponibilidad de la mesa 9, fuera de servicio. -> DEVUELVE 0
SELECT fn_mesa_disponible(9, 1, NULL) AS mesa_fuera_de_servicio;

-- P31. Cambiar el identificador de una reserva activa sin cambiar su asignación. -> SE ACTUALIZA
UPDATE RESERVA SET id_reserva = 30 WHERE id_reserva = 3;

-- P32. Cambiar simultáneamente el identificador y el horario de Noche Crossover creando un cruce. -> RECHAZADA
UPDATE EVENTO SET id_evento = 40, fecha = '2026-12-04', hora_inicio = '22:00:00', hora_fin = '02:00:00' WHERE id_evento = 4;
