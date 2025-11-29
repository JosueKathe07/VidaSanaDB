/* =========================================================================
   1. CREAR LA BASE DE DATOS (SI NO EXISTE) Y USARLA
   ========================================================================= */
IF DB_ID('VidaSanaDB') IS NULL
BEGIN
    CREATE DATABASE VidaSanaDB;
END;
GO

USE VidaSanaDB;
GO

/* =========================================================================
   2. ELIMINAR TABLAS SI YA EXISTEN (PARA REEJECUTAR SIN ERRORES)
   ========================================================================= */
IF OBJECT_ID('dbo.Turnos', 'U') IS NOT NULL
    DROP TABLE dbo.Turnos;
GO

IF OBJECT_ID('dbo.Pacientes', 'U') IS NOT NULL
    DROP TABLE dbo.Pacientes;
GO

IF OBJECT_ID('dbo.Medicos', 'U') IS NOT NULL
    DROP TABLE dbo.Medicos;
GO

/* =========================================================================
   3. CREAR TABLAS: MEDICOS, PACIENTES, TURNOS
   ========================================================================= */

-- Tabla Médicos
CREATE TABLE dbo.Medicos
(
    MedicoID       INT IDENTITY(1,1)      NOT NULL PRIMARY KEY,
    Nombre         NVARCHAR(100)          NOT NULL,
    Especialidad   NVARCHAR(100)          NOT NULL,
    Email          NVARCHAR(150)          NOT NULL UNIQUE,
    Telefono       NVARCHAR(20)           NULL,
    Activo         BIT                    NOT NULL DEFAULT(1)
);
GO

-- Tabla Pacientes
CREATE TABLE dbo.Pacientes
(
    PacienteID     INT IDENTITY(1,1)      NOT NULL PRIMARY KEY,
    Nombre         NVARCHAR(100)          NOT NULL,
    FechaNacimiento DATE                  NOT NULL,
    Email          NVARCHAR(150)          NULL,
    Telefono       NVARCHAR(20)           NULL,
    FechaRegistro  DATETIME               NOT NULL DEFAULT(GETDATE())
);
GO

-- Tabla Turnos (citas médicas)
CREATE TABLE dbo.Turnos
(
    TurnoID        INT IDENTITY(1,1)      NOT NULL PRIMARY KEY,
    MedicoID       INT                    NOT NULL,
    PacienteID     INT                    NOT NULL,
    FechaTurno     DATE                   NOT NULL,
    HoraTurno      TIME(0)                NOT NULL,
    Estado         NVARCHAR(20)           NOT NULL DEFAULT('Programado'), -- Programado, Cancelado, Atendido
    Observaciones  NVARCHAR(255)          NULL
);
GO

-- Llaves foráneas
ALTER TABLE dbo.Turnos
ADD CONSTRAINT FK_Turnos_Medicos
    FOREIGN KEY (MedicoID)
    REFERENCES dbo.Medicos (MedicoID);

ALTER TABLE dbo.Turnos
ADD CONSTRAINT FK_Turnos_Pacientes
    FOREIGN KEY (PacienteID)
    REFERENCES dbo.Pacientes (PacienteID);
GO

/* =========================================================================
   4. INSERTAR DATOS DE EJEMPLO
   ========================================================================= */

-- Médicos
INSERT INTO dbo.Medicos (Nombre, Especialidad, Email, Telefono)
VALUES
('Dra. Laura Morales',      'Medicina General',   'laura.morales@vidasana.com',   '2222-1111'),
('Dr. Carlos Jiménez',      'Pediatría',          'carlos.jimenez@vidasana.com',  '2222-2222'),
('Dr. Andrés González',     'Cardiología',        'andres.gonzalez@vidasana.com', '2222-3333'),
('Dra. Sofía Herrera',      'Dermatología',       'sofia.herrera@vidasana.com',   '2222-4444');
GO

-- Pacientes
INSERT INTO dbo.Pacientes (Nombre, FechaNacimiento, Email, Telefono)
VALUES
('Juan Pérez',      '1990-05-10', 'juan.perez@correo.com',     '8888-1111'),
('María López',     '1985-09-22', 'maria.lopez@correo.com',    '8888-2222'),
('Pedro Sánchez',   '2000-01-15', 'pedro.sanchez@correo.com',  '8888-3333'),
('Ana Castillo',    '1995-12-30', 'ana.castillo@correo.com',   '8888-4444'),
('Luis Ramírez',    '1988-03-05', 'luis.ramirez@correo.com',   '8888-5555'); -- Paciente sin turno
GO

/* =========================================================================
   5. INSERTAR TURNOS (CITAS) SIMULANDO PROGRAMACIÓN
      Algunos turnos serán del día actual (GETDATE())
   ========================================================================= */

DECLARE @Hoy DATE = CAST(GETDATE() AS DATE);

INSERT INTO dbo.Turnos (MedicoID, PacienteID, FechaTurno, HoraTurno, Estado, Observaciones)
VALUES
-- Turnos para hoy
(1, 1, @Hoy, '09:00', 'Programado', 'Consulta general'),
(1, 2, @Hoy, '10:00', 'Programado', 'Control de presión'),
(2, 3, @Hoy, '11:00', 'Programado', 'Control pediátrico'),
(2, 4, @Hoy, '14:00', 'Programado', 'Vacunación'),
(3, 1, @Hoy, '15:00', 'Programado', 'Revisión cardiológica'),
-- Turnos para otros días
(4, 3, DATEADD(DAY, 1, @Hoy), '09:30', 'Programado', 'Revisión dermatológica'),
(3, 2, DATEADD(DAY, -1, @Hoy), '16:00', 'Atendido',  'Control cardiológico previo');
GO

/* =========================================================================
   6. CONSULTA: TURNOS DEL DÍA ACTUAL
   ========================================================================= */

SELECT
    t.TurnoID,
    t.FechaTurno,
    t.HoraTurno,
    t.Estado,
    m.Nombre    AS NombreMedico,
    m.Especialidad,
    p.Nombre    AS NombrePaciente
FROM dbo.Turnos t
INNER JOIN dbo.Medicos m   ON t.MedicoID = m.MedicoID
INNER JOIN dbo.Pacientes p ON t.PacienteID = p.PacienteID
WHERE t.FechaTurno = CAST(GETDATE() AS DATE)
ORDER BY t.HoraTurno;
GO

/* =========================================================================
   7. JOIN: LISTAR PACIENTES CON SU MÉDICO ASIGNADO (A TRAVÉS DE TURNOS)
   ========================================================================= */

SELECT DISTINCT
    p.PacienteID,
    p.Nombre          AS NombrePaciente,
    m.MedicoID,
    m.Nombre          AS NombreMedico,
    m.Especialidad
FROM dbo.Turnos t
INNER JOIN dbo.Pacientes p ON t.PacienteID = p.PacienteID
INNER JOIN dbo.Medicos m   ON t.MedicoID = m.MedicoID
ORDER BY p.Nombre, m.Nombre;
GO

/* =========================================================================
   8.a) SUBCONSULTA: MÉDICO CON MÁS CITAS DEL DÍA
   ========================================================================= */

-- Subconsulta que calcula la cantidad máxima de turnos por médico en el día
SELECT
    m.MedicoID,
    m.Nombre       AS NombreMedico,
    m.Especialidad,
    COUNT(t.TurnoID) AS CantidadTurnosHoy
FROM dbo.Medicos m
INNER JOIN dbo.Turnos t ON m.MedicoID = t.MedicoID
WHERE t.FechaTurno = CAST(GETDATE() AS DATE)
GROUP BY m.MedicoID, m.Nombre, m.Especialidad
HAVING COUNT(t.TurnoID) = (
    SELECT MAX(TurnosPorMedico.CantidadTurnos)
    FROM (
        SELECT
            t2.MedicoID,
            COUNT(t2.TurnoID) AS CantidadTurnos
        FROM dbo.Turnos t2
        WHERE t2.FechaTurno = CAST(GETDATE() AS DATE)
        GROUP BY t2.MedicoID
    ) AS TurnosPorMedico
);
GO

/* =========================================================================
   8.b) SUBCONSULTA: PACIENTES QUE NO TIENEN CITAS REGISTRADAS
   ========================================================================= */

SELECT
    p.PacienteID,
    p.Nombre,
    p.Email,
    p.Telefono,
    p.FechaRegistro
FROM dbo.Pacientes p
WHERE p.PacienteID NOT IN
(
    SELECT DISTINCT t.PacienteID
    FROM dbo.Turnos t
);
GO

/* =========================================================================
   9. FUNCIONES AGREGADAS: COUNT, AVG
      Estadísticas de citas por médico
   ========================================================================= */

-- Cantidad de citas por médico
SELECT
    m.MedicoID,
    m.Nombre       AS NombreMedico,
    m.Especialidad,
    COUNT(t.TurnoID) AS TotalTurnos
FROM dbo.Medicos m
LEFT JOIN dbo.Turnos t ON m.MedicoID = t.MedicoID
GROUP BY m.MedicoID, m.Nombre, m.Especialidad
ORDER BY TotalTurnos DESC;
GO

-- Promedio de turnos por médico (sobre todos los médicos)
;WITH CitasPorMedico AS
(
    SELECT
        m.MedicoID,
        COUNT(t.TurnoID) AS TotalTurnos
    FROM dbo.Medicos m
    LEFT JOIN dbo.Turnos t ON m.MedicoID = t.MedicoID
    GROUP BY m.MedicoID
)
SELECT
    COUNT(*) AS CantidadMedicos,
    SUM(TotalTurnos) AS TotalTurnosGlobal,
    AVG(CAST(TotalTurnos AS DECIMAL(10,2))) AS PromedioTurnosPorMedico
FROM CitasPorMedico;
GO




