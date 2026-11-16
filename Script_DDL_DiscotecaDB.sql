-- =============================================================================
-- PROYECTO: SISTEMA DE GESTIÓN DE UNA DISCOTECA (DiscotecaDB)
-- CURSO: BASE DE DATOS 2026-2 - TERCERA ENTREGA (MODELO FÍSICO)
-- INTEGRANTES: Javier Sierra, Miguel Alzate, Samuel Quintero
-- DESCRIPCIÓN: Script DDL del modelo físico con documentación integrada
--              (COMMENT), restricciones de dominio, funciones, procedimientos
--              almacenados y triggers que implementan las reglas de negocio.
-- MOTOR: MySQL 8.0.16 o superior (requerido para que los CHECK se apliquen).
--
-- CAMBIOS FRENTE A LA SEGUNDA ENTREGA (correcciones del profesor):
--   1. fecha_solicitud y hora_solicitud se unificaron en un solo campo
--      DATETIME: fecha_hora_solicitud.
--   2. Se eliminaron los índices idx_reserva_cliente e idx_reserva_empleado,
--      porque MySQL ya crea un índice para cada llave foránea.
--   3. La regla de mayoría de edad quedó documentada en las reglas de negocio.
-- OBJETOS NUEVOS DE LA TERCERA ENTREGA:
--   Funciones:      fn_calcular_edad, fn_mesa_disponible
--   Procedimientos: sp_cancelar_reserva, sp_reservas_por_evento
--   Triggers:       trg_mesa_bu, trg_reserva_bd, trg_evento_bu
--   CHECK:          chk_evento_hora_inicio, chk_evento_hora_fin (horas del día)
-- =============================================================================

-- Fuerza UTF-8 para que tildes y eñes se guarden bien (comentarios y mensajes).
SET NAMES utf8mb4;

DROP DATABASE IF EXISTS DiscotecaDB;
CREATE DATABASE DiscotecaDB
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;

USE DiscotecaDB;

-- -----------------------------------------------------------------------------
-- 1. Tabla: CLIENTE
-- -----------------------------------------------------------------------------
CREATE TABLE CLIENTE (
    id_cliente INT NOT NULL AUTO_INCREMENT
        COMMENT 'Identificador único de cada cliente registrado en la discoteca',
    nombre VARCHAR(50) NOT NULL
        COMMENT 'Nombres de pila del cliente',
    apellido VARCHAR(50) NOT NULL
        COMMENT 'Apellidos completos del cliente',
    fecha_nacimiento DATE NOT NULL
        COMMENT 'Fecha de nacimiento del cliente (permite derivar la edad y validar la mayoría de edad)',
    telefono VARCHAR(15) NULL
        COMMENT 'Número telefónico móvil o fijo de contacto del cliente (Opcional)',
    correo VARCHAR(100) NULL
        COMMENT 'Dirección de correo electrónico del cliente (Opcional)',
    CONSTRAINT pk_cliente PRIMARY KEY (id_cliente),
    CONSTRAINT chk_cliente_nombre CHECK (TRIM(nombre) <> '' AND TRIM(apellido) <> '')
) ENGINE=InnoDB
  COMMENT='Almacena los datos personales y de contacto de los clientes que realizan reservas';

-- -----------------------------------------------------------------------------
-- 2. Tabla: EMPLEADO
-- -----------------------------------------------------------------------------
CREATE TABLE EMPLEADO (
    id_empleado INT NOT NULL AUTO_INCREMENT
        COMMENT 'Identificador único del empleado encargado de gestionar reservas',
    nombre VARCHAR(50) NOT NULL
        COMMENT 'Nombres de pila del empleado',
    apellido VARCHAR(50) NOT NULL
        COMMENT 'Apellidos completos del empleado',
    cargo VARCHAR(50) NOT NULL
        COMMENT 'Cargo o rol operativo que desempeña en la discoteca',
    telefono VARCHAR(15) NULL
        COMMENT 'Número telefónico de contacto del empleado (Opcional)',
    correo VARCHAR(100) NULL
        COMMENT 'Correo electrónico corporativo o personal del empleado (Opcional)',
    CONSTRAINT pk_empleado PRIMARY KEY (id_empleado),
    CONSTRAINT chk_empleado_nombre CHECK (TRIM(nombre) <> '' AND TRIM(apellido) <> '')
) ENGINE=InnoDB
  COMMENT='Registra la información de los trabajadores que atienden y gestionan las solicitudes';

-- -----------------------------------------------------------------------------
-- 3. Tabla: EVENTO
-- -----------------------------------------------------------------------------
CREATE TABLE EVENTO (
    id_evento INT NOT NULL AUTO_INCREMENT
        COMMENT 'Identificador único del evento programado',
    nombre VARCHAR(100) NOT NULL
        COMMENT 'Nombre comercial o temática del evento (ej. Noche Retro)',
    fecha DATE NOT NULL
        COMMENT 'Fecha calendario en la que inicia el evento',
    hora_inicio TIME NOT NULL
        COMMENT 'Hora de apertura o inicio del evento',
    hora_fin TIME NOT NULL
        COMMENT 'Hora de finalización; si es menor que hora_inicio, corresponde al día siguiente',
    descripcion TEXT NULL
        COMMENT 'Descripción detallada, artistas invitados o notas del evento (Opcional)',
    CONSTRAINT pk_evento PRIMARY KEY (id_evento),
    CONSTRAINT chk_evento_horas CHECK (hora_fin <> hora_inicio),
    CONSTRAINT chk_evento_hora_inicio CHECK (hora_inicio >= '00:00:00' AND hora_inicio < '24:00:00'),
    CONSTRAINT chk_evento_hora_fin CHECK (hora_fin >= '00:00:00' AND hora_fin < '24:00:00')
) ENGINE=InnoDB
  COMMENT='Contiene el catálogo de eventos programados con sus fechas y horarios';

-- -----------------------------------------------------------------------------
-- 4. Tabla: MESA
-- -----------------------------------------------------------------------------
CREATE TABLE MESA (
    id_mesa INT NOT NULL AUTO_INCREMENT
        COMMENT 'Identificador interno único de la mesa en la base de datos',
    numero_mesa INT NOT NULL
        COMMENT 'Número físico visible de la mesa dentro de la discoteca',
    capacidad INT NOT NULL
        COMMENT 'Capacidad máxima de personas que pueden ocupar la mesa',
    ubicacion VARCHAR(100) NOT NULL
        COMMENT 'Zona o sector donde se ubica la mesa (ej. VIP, Palco, Pista)',
    estado_operativo VARCHAR(20) NOT NULL
        COMMENT 'Condición física actual de la mesa: Activa o Fuera de servicio',
    CONSTRAINT pk_mesa PRIMARY KEY (id_mesa),
    CONSTRAINT uq_mesa_numero UNIQUE (numero_mesa),
    CONSTRAINT chk_mesa_numero CHECK (numero_mesa > 0),
    CONSTRAINT chk_mesa_capacidad CHECK (capacidad > 0),
    CONSTRAINT chk_mesa_estado CHECK (CAST(estado_operativo AS BINARY) IN ('Activa', 'Fuera de servicio'))
) ENGINE=InnoDB
  COMMENT='Almacena el inventario físico de mesas, su capacidad, ubicación y estado operativo';

-- -----------------------------------------------------------------------------
-- 5. Tabla: RESERVA
-- -----------------------------------------------------------------------------
-- Índices: MySQL crea automáticamente un índice para cada llave foránea
-- (fk_reserva_cliente y fk_reserva_empleado usan esos índices automáticos).
-- Solo se declaran dos índices compuestos, que además sirven como índice de
-- las llaves foráneas id_evento e id_mesa, porque empiezan por esa columna.
CREATE TABLE RESERVA (
    id_reserva INT NOT NULL AUTO_INCREMENT
        COMMENT 'Identificador único de la solicitud de reserva',
    id_cliente INT NOT NULL
        COMMENT 'Llave foránea que referencia al cliente que realiza la reserva (Relación REALIZA)',
    id_empleado INT NOT NULL
        COMMENT 'Llave foránea que referencia al empleado que gestiona la reserva (Relación GESTIONA)',
    id_evento INT NOT NULL
        COMMENT 'Llave foránea que referencia al evento para el cual se reserva (Relación CORRESPONDE)',
    id_mesa INT NOT NULL
        COMMENT 'Llave foránea que referencia la mesa asignada a la reserva (Relación ASIGNA)',
    fecha_hora_solicitud DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
        COMMENT 'Fecha y hora en que el cliente solicitó la reserva (no es la fecha del evento)',
    numero_personas INT NOT NULL
        COMMENT 'Cantidad de personas incluidas en la reserva',
    estado VARCHAR(20) NOT NULL
        COMMENT 'Estado actual de la reserva: Pendiente, Confirmada o Cancelada',
    observaciones TEXT NULL
        COMMENT 'Requerimientos especiales o comentarios sobre la reserva (Opcional)',
    CONSTRAINT pk_reserva PRIMARY KEY (id_reserva),
    INDEX idx_reserva_evento_mesa (id_evento, id_mesa, estado)
        COMMENT 'Consulta de reservas y mesas disponibles por evento',
    INDEX idx_reserva_mesa_estado (id_mesa, estado)
        COMMENT 'Validación de cruces de horario de una mesa',
    CONSTRAINT fk_reserva_cliente FOREIGN KEY (id_cliente)
        REFERENCES CLIENTE (id_cliente)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_reserva_empleado FOREIGN KEY (id_empleado)
        REFERENCES EMPLEADO (id_empleado)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_reserva_evento FOREIGN KEY (id_evento)
        REFERENCES EVENTO (id_evento)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_reserva_mesa FOREIGN KEY (id_mesa)
        REFERENCES MESA (id_mesa)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT chk_reserva_personas CHECK (numero_personas > 0),
    CONSTRAINT chk_reserva_estado CHECK (CAST(estado AS BINARY) IN ('Pendiente', 'Confirmada', 'Cancelada'))
) ENGINE=InnoDB
  COMMENT='Tabla central que registra las reservas vinculando cliente, empleado, evento y mesa';

DELIMITER //

-- -----------------------------------------------------------------------------
-- 6. Funciones
-- -----------------------------------------------------------------------------

-- fn_calcular_edad: devuelve la edad en años cumplidos a partir de una fecha
-- de nacimiento. Implementa el atributo derivado "edad" de CLIENTE.
CREATE FUNCTION fn_calcular_edad (p_fecha_nacimiento DATE)
RETURNS INT
NOT DETERMINISTIC
NO SQL
COMMENT 'Calcula la edad en años cumplidos a partir de la fecha de nacimiento'
BEGIN
    RETURN TIMESTAMPDIFF(YEAR, p_fecha_nacimiento, CURDATE());
END//

-- fn_mesa_disponible: devuelve 1 si la mesa no tiene ninguna reserva activa
-- (Pendiente o Confirmada) en el evento indicado ni en otro evento cuyo
-- horario se cruce; devuelve 0 si no existe, está fuera de servicio, el
-- evento no existe o hay un cruce. p_id_reserva_excluir
-- permite ignorar la propia reserva cuando se está modificando (NULL si es
-- una reserva nueva).
CREATE FUNCTION fn_mesa_disponible (
    p_id_mesa             INT,
    p_id_evento           INT,
    p_id_reserva_excluir  INT
)
RETURNS TINYINT
NOT DETERMINISTIC
READS SQL DATA
COMMENT 'Indica si una mesa activa está libre para un evento existente (1 = sí, 0 = no)'
BEGIN
    DECLARE v_inicio DATETIME;
    DECLARE v_fin DATETIME;

    IF NOT EXISTS (SELECT 1 FROM MESA
                    WHERE id_mesa = p_id_mesa AND estado_operativo = 'Activa')
       OR NOT EXISTS (SELECT 1 FROM EVENTO WHERE id_evento = p_id_evento) THEN
        RETURN 0;
    END IF;

    -- Inicio y fin reales del evento. Si hora_fin < hora_inicio, el evento
    -- termina al día siguiente (por ejemplo, de 22:00 a 03:00).
    SELECT TIMESTAMP(fecha, hora_inicio),
           TIMESTAMP(IF(hora_fin < hora_inicio, fecha + INTERVAL 1 DAY, fecha), hora_fin)
      INTO v_inicio, v_fin
      FROM EVENTO WHERE id_evento = p_id_evento;

    IF EXISTS (
        SELECT 1
          FROM RESERVA r
          JOIN EVENTO e ON e.id_evento = r.id_evento
         WHERE r.id_mesa = p_id_mesa
           AND r.estado <> 'Cancelada'
           AND r.id_reserva <> IFNULL(p_id_reserva_excluir, 0)
           AND TIMESTAMP(e.fecha, e.hora_inicio) < v_fin
           AND v_inicio < TIMESTAMP(IF(e.hora_fin < e.hora_inicio,
                                       e.fecha + INTERVAL 1 DAY, e.fecha), e.hora_fin)
    ) THEN
        RETURN 0;
    END IF;
    RETURN 1;
END//

-- -----------------------------------------------------------------------------
-- 7. Procedimientos almacenados
-- -----------------------------------------------------------------------------

-- sp_validar_reserva: validación común de una reserva. Lo usan los triggers
-- de INSERT y UPDATE de RESERVA para no duplicar la lógica.
CREATE PROCEDURE sp_validar_reserva (
    IN p_id_reserva           INT,
    IN p_id_evento            INT,
    IN p_id_mesa              INT,
    IN p_numero_personas      INT,
    IN p_estado               VARCHAR(20),
    IN p_fecha_hora_solicitud DATETIME
)
COMMENT 'Valida fecha de solicitud, mesa activa, capacidad y cruce de horarios'
BEGIN
    DECLARE v_capacidad INT;
    DECLARE v_estado_mesa VARCHAR(20);
    DECLARE v_inicio DATETIME;

    SELECT TIMESTAMP(fecha, hora_inicio) INTO v_inicio
      FROM EVENTO WHERE id_evento = p_id_evento;

    -- Regla: la solicitud no puede ser posterior al inicio del evento.
    IF p_fecha_hora_solicitud > v_inicio THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'La fecha de solicitud es posterior al inicio del evento';
    END IF;

    -- Una reserva cancelada no ocupa la mesa: no se validan mesa ni horario.
    IF p_estado <> 'Cancelada' THEN

        SELECT capacidad, estado_operativo
          INTO v_capacidad, v_estado_mesa
          FROM MESA WHERE id_mesa = p_id_mesa;

        -- Regla: no se asigna una mesa fuera de servicio.
        IF v_estado_mesa <> 'Activa' THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'La mesa está fuera de servicio';
        END IF;

        -- Regla: la capacidad de la mesa debe alcanzar para todos los asistentes.
        IF p_numero_personas > v_capacidad THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'El número de personas supera la capacidad de la mesa';
        END IF;

        -- Regla: la mesa no puede tener otra reserva activa en el mismo evento
        -- ni en un evento cuyo horario se cruce (se usa la función).
        IF fn_mesa_disponible(p_id_mesa, p_id_evento, p_id_reserva) = 0 THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'La mesa ya tiene una reserva activa en un horario que se cruza';
        END IF;
    END IF;
END//

-- sp_cancelar_reserva: cancela una reserva y deja el motivo en observaciones.
-- Al quedar Cancelada, la mesa vuelve a estar disponible para ese evento.
CREATE PROCEDURE sp_cancelar_reserva (
    IN p_id_reserva INT,
    IN p_motivo     VARCHAR(200)
)
COMMENT 'Cambia el estado de una reserva a Cancelada y registra el motivo'
BEGIN
    DECLARE v_estado VARCHAR(20);

    SELECT estado INTO v_estado
      FROM RESERVA WHERE id_reserva = p_id_reserva;

    IF v_estado IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'La reserva no existe';
    END IF;

    IF v_estado = 'Cancelada' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'La reserva ya estaba cancelada';
    END IF;

    UPDATE RESERVA
       SET estado = 'Cancelada',
           observaciones = CONCAT_WS(' | ', observaciones,
                                     CONCAT('Cancelada: ', IFNULL(NULLIF(TRIM(p_motivo), ''), 'sin motivo')))
     WHERE id_reserva = p_id_reserva;
END//

-- sp_reservas_por_evento: lista las reservas de un evento con los datos del
-- cliente, la mesa y el empleado que la gestionó.
CREATE PROCEDURE sp_reservas_por_evento (
    IN p_id_evento INT
)
COMMENT 'Consulta las reservas de un evento con cliente, mesa y empleado'
BEGIN
    IF NOT EXISTS (SELECT 1 FROM EVENTO WHERE id_evento = p_id_evento) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'El evento no existe';
    END IF;

    SELECT r.id_reserva,
           CONCAT(c.nombre, ' ', c.apellido)  AS cliente,
           m.numero_mesa,
           m.ubicacion,
           r.numero_personas,
           r.estado,
           CONCAT(em.nombre, ' ', em.apellido) AS empleado,
           r.fecha_hora_solicitud
      FROM RESERVA r
      JOIN CLIENTE  c  ON c.id_cliente   = r.id_cliente
      JOIN MESA     m  ON m.id_mesa      = r.id_mesa
      JOIN EMPLEADO em ON em.id_empleado = r.id_empleado
     WHERE r.id_evento = p_id_evento
     ORDER BY FIELD(r.estado, 'Confirmada', 'Pendiente', 'Cancelada'), m.numero_mesa;
END//

-- -----------------------------------------------------------------------------
-- 8. Triggers: reglas de negocio que no se pueden expresar con CHECK
--    (MySQL no permite en un CHECK funciones como CURDATE() ni consultar
--    otras tablas, por eso estas reglas se implementan con triggers).
-- -----------------------------------------------------------------------------

-- Regla: solo se registran clientes mayores de edad (18 años o más).
CREATE TRIGGER trg_cliente_bi BEFORE INSERT ON CLIENTE
FOR EACH ROW
BEGIN
    IF fn_calcular_edad(NEW.fecha_nacimiento) < 18 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'El cliente debe ser mayor de edad';
    END IF;
END//

CREATE TRIGGER trg_cliente_bu BEFORE UPDATE ON CLIENTE
FOR EACH ROW
BEGIN
    IF fn_calcular_edad(NEW.fecha_nacimiento) < 18 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'El cliente debe ser mayor de edad';
    END IF;
END//

-- Reglas de la reserva: se delega la validación al procedimiento.
CREATE TRIGGER trg_reserva_bi BEFORE INSERT ON RESERVA
FOR EACH ROW
BEGIN
    CALL sp_validar_reserva(NEW.id_reserva, NEW.id_evento, NEW.id_mesa,
                            NEW.numero_personas, NEW.estado, NEW.fecha_hora_solicitud);
END//

CREATE TRIGGER trg_reserva_bu BEFORE UPDATE ON RESERVA
FOR EACH ROW
BEGIN
    CALL sp_validar_reserva(OLD.id_reserva, NEW.id_evento, NEW.id_mesa,
                            NEW.numero_personas, NEW.estado, NEW.fecha_hora_solicitud);
END//

-- Regla: una reserva Confirmada no se borra; primero debe cancelarse.
-- Las reservas canceladas sí pueden borrarse; no se conserva un historial permanente.
CREATE TRIGGER trg_reserva_bd BEFORE DELETE ON RESERVA
FOR EACH ROW
BEGIN
    IF OLD.estado = 'Confirmada' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'No se puede borrar una reserva confirmada; primero cancélela';
    END IF;
END//

-- Reglas de la mesa: no puede ponerse fuera de servicio con reservas activas
-- en eventos no terminados, ni reducir su capacidad por debajo de los asistentes de esas reservas.
CREATE TRIGGER trg_mesa_bu BEFORE UPDATE ON MESA
FOR EACH ROW
BEGIN
    IF NEW.estado_operativo = 'Fuera de servicio'
       AND OLD.estado_operativo = 'Activa'
       AND EXISTS (
            SELECT 1
              FROM RESERVA r
              JOIN EVENTO e ON e.id_evento = r.id_evento
             WHERE r.id_mesa = OLD.id_mesa
               AND r.estado <> 'Cancelada'
               AND TIMESTAMP(IF(e.hora_fin < e.hora_inicio, e.fecha + INTERVAL 1 DAY, e.fecha),
                             e.hora_fin) > NOW()
       ) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'La mesa tiene reservas activas en eventos futuros; cancélelas o reasígnelas primero';
    END IF;

    IF NEW.capacidad < OLD.capacidad
       AND EXISTS (
            SELECT 1
              FROM RESERVA r
              JOIN EVENTO e ON e.id_evento = r.id_evento
             WHERE r.id_mesa = OLD.id_mesa
               AND r.estado <> 'Cancelada'
               AND r.numero_personas > NEW.capacidad
               AND TIMESTAMP(IF(e.hora_fin < e.hora_inicio, e.fecha + INTERVAL 1 DAY, e.fecha),
                             e.hora_fin) > NOW()
       ) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'La nueva capacidad es menor que una reserva activa de la mesa';
    END IF;
END//

-- Reglas del evento: si se cambia la fecha o el horario de un evento, el
-- nuevo horario no puede dejar una mesa con reservas activas cruzadas ni
-- reservas solicitadas después del nuevo inicio.
CREATE TRIGGER trg_evento_bu BEFORE UPDATE ON EVENTO
FOR EACH ROW
BEGIN
    DECLARE v_inicio DATETIME;
    DECLARE v_fin DATETIME;

    IF NEW.fecha <> OLD.fecha OR NEW.hora_inicio <> OLD.hora_inicio
       OR NEW.hora_fin <> OLD.hora_fin THEN

        SET v_inicio = TIMESTAMP(NEW.fecha, NEW.hora_inicio);
        SET v_fin = TIMESTAMP(IF(NEW.hora_fin < NEW.hora_inicio,
                                 NEW.fecha + INTERVAL 1 DAY, NEW.fecha), NEW.hora_fin);

        IF EXISTS (
            SELECT 1 FROM RESERVA r
             WHERE r.id_evento = OLD.id_evento
               AND r.estado <> 'Cancelada'
               AND r.fecha_hora_solicitud > v_inicio
        ) THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Hay reservas solicitadas después del nuevo inicio del evento';
        END IF;

        IF EXISTS (
            SELECT 1
              FROM RESERVA r
              JOIN RESERVA r2 ON r2.id_mesa = r.id_mesa
                             AND r2.id_evento <> r.id_evento
                             AND r2.estado <> 'Cancelada'
              JOIN EVENTO e2 ON e2.id_evento = r2.id_evento
             WHERE r.id_evento = OLD.id_evento
               AND r.estado <> 'Cancelada'
               AND TIMESTAMP(e2.fecha, e2.hora_inicio) < v_fin
               AND v_inicio < TIMESTAMP(IF(e2.hora_fin < e2.hora_inicio,
                                           e2.fecha + INTERVAL 1 DAY, e2.fecha), e2.hora_fin)
        ) THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Con el nuevo horario, una mesa quedaría con reservas cruzadas';
        END IF;
    END IF;
END//

DELIMITER ;

-- -----------------------------------------------------------------------------
-- 9. Vista de apoyo para consultar el atributo derivado (edad del cliente)
-- -----------------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_clientes_con_edad AS
SELECT
    id_cliente,
    nombre,
    apellido,
    fecha_nacimiento,
    fn_calcular_edad(fecha_nacimiento) AS edad,
    telefono,
    correo
FROM CLIENTE;
