--1 Crear a base de datos
--Observa que SQL Server crea dos archivos:.mdf (datos) y .ldf (log de transacciones). Anota su ubicación por defecto en tu instancia.


CREATE DATABASE bd_universidad;
GO

USE bd_universidad;
GO

--02
-- Tabla Carrera
CREATE TABLE Carrera (
    carreraID INT PRIMARY KEY IDENTITY(1,1),

    nombreCarrera NVARCHAR(100) NOT NULL,

    modalidad NVARCHAR(100) NOT NULL
        CONSTRAINT ck_modalidad_carrera
        CHECK (modalidad IN (N'Presencial', N'Virtual', N'Semipresencial')),

    duracion_anios TINYINT NOT NULL
);

-- Tabla Materia
CREATE TABLE Materia (
    materiaID INT PRIMARY KEY IDENTITY(1,1),

    codigo VARCHAR(15) NOT NULL,

    nombreMateria NVARCHAR(100) NOT NULL,

    creditos TINYINT
        CONSTRAINT ck_creditos_positivos
        CHECK (creditos > 0),

    semestre TINYINT
        CONSTRAINT ck_semestre
        CHECK (semestre BETWEEN 1 AND 10)
);

--03

CREATE TABLE Estudiante (
    estudianteID INT PRIMARY KEY IDENTITY(1,1),

    carnet NVARCHAR(10) NOT NULL UNIQUE,

    nombre_completo NVARCHAR(150) NOT NULL,

    email NVARCHAR(100) NOT NULL UNIQUE,

    carreraID INT NOT NULL,

    CONSTRAINT fk_estudiante_carrera
        FOREIGN KEY (carreraID)
        REFERENCES Carrera(carreraID)
        ON DELETE NO ACTION
);

SELECT * 
FROM INFORMATION_SCHEMA.REFERENTIAL_CONSTRAINTS;

INSERT INTO Estudiante
(carnet, nombre_completo, email, carreraID)
VALUES
(N'20260001', N'Juan Pérez', N'juan@gmail.com', 99);


---4 Tabla INSCRIPCION — relación N:M
CREATE TABLE Inscripcion (
    inscripcionID INT PRIMARY KEY IDENTITY(1,1),

    estudianteID INT NOT NULL,

    materiaID INT NOT NULL,

    anio SMALLINT NOT NULL
        CONSTRAINT ck_anio_valido
        CHECK (anio BETWEEN 2000 AND 2099),

    periodo NVARCHAR(3) NOT NULL
        CONSTRAINT ck_periodo_valido
        CHECK (periodo IN (N'I', N'II', N'III')),

    nota_final DECIMAL(4,2) NULL,

    CONSTRAINT fk_inscripcion_estudiante
        FOREIGN KEY (estudianteID)
        REFERENCES Estudiante(estudianteID),

    CONSTRAINT fk_inscripcion_materia
        FOREIGN KEY (materiaID)
        REFERENCES Materia(materiaID),

    CONSTRAINT uq_inscripcion
        UNIQUE (estudianteID, materiaID, anio, periodo)
);

--05 Agregar columnas nuevas

-- Agregar telefono a Estudiante
ALTER TABLE Estudiante
ADD telefono NVARCHAR(20) NULL;

-- Agregar estado a Estudiante
ALTER TABLE Estudiante
ADD estado NVARCHAR(10) NOT NULL
    CONSTRAINT df_estado_estudiante DEFAULT N'Activo';

-- Agregar CHECK para estado
ALTER TABLE Estudiante
ADD CONSTRAINT ck_estado_valido
CHECK (estado IN (N'Activo', N'Inactivo'));

-- Agregar descripcion a Materia
ALTER TABLE Materia
ADD descripcion NVARCHAR(MAX) NULL;


--06 Modificar y renombrar columnas

-- Cambiar tamaño de telefono
ALTER TABLE Estudiante
ALTER COLUMN telefono NVARCHAR(25);

-- Renombrar columna duracion_anios a duracion
EXEC sp_rename 
    'Carrera.duracion_anios',
    'duracion',
    'COLUMN';

-- Modificar precision de nota_final
ALTER TABLE Inscripcion
ALTER COLUMN nota_final DECIMAL(5,2);


--07 Gestionar restricciones (constraints)

-- Agregar CHECK a Carrera
ALTER TABLE Carrera
ADD CONSTRAINT ck_duracion_carrera
CHECK (duracion BETWEEN 3 AND 6);

-- Crear índice no agrupado sobre email
CREATE NONCLUSTERED INDEX IX_estudiante_email
ON Estudiante(email);

-- Consultar constraints CHECK de Materia
SELECT name
FROM sys.check_constraints
WHERE parent_object_id = OBJECT_ID('Materia');

-- Eliminar el CHECK encontrado
ALTER TABLE Materia
DROP CONSTRAINT ck_semestre;

-- Volver a crear el CHECK con nombre explícito
ALTER TABLE Materia
ADD CONSTRAINT ck_semestre_valido
CHECK (semestre BETWEEN 1 AND 10);

--08
SELECT 
    dc.name AS nombre_constraint,
    c.name AS columna
FROM sys.default_constraints dc
INNER JOIN sys.columns c
    ON dc.parent_object_id = c.object_id
    AND dc.parent_column_id = c.column_id
WHERE OBJECT_NAME(dc.parent_object_id) = 'Materia'
AND c.name = 'descripcion';

-- Si existe un DEFAULT constraint, eliminarlo
-- (reemplazar nombre_constraint por el nombre encontrado)

ALTER TABLE Materia
DROP CONSTRAINT nombre_constraint;

-- Eliminar la columna descripcion
ALTER TABLE Materia
DROP COLUMN descripcion;

-- Verificar columnas restantes
SELECT COLUMN_NAME
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_NAME = 'Materia';

--09
DROP TABLE Carrera;

-- Primero se elimina la tabla más dependiente
DROP TABLE IF EXISTS Inscripcion;

-- Luego Estudiante porque depende de Carrera
DROP TABLE IF EXISTS Estudiante;

-- Materia ya no tiene dependencias
DROP TABLE IF EXISTS Materia;

-- Finalmente Carrera
DROP TABLE IF EXISTS Carrera;

/* El orden es obligatorio porque SQL Server protege la integridad referencial.

El motor de base de datos no permite eliminar una tabla padre mientras existan:

FOREIGN KEY
índices relacionados
objetos dependientes

que apunten a ella.

En este caso:

Inscripcion depende de Estudiante y Materia
Estudiante depende de Carrera

Por eso se eliminan primero las tablas hijas y después las padres.*/

ALTER TABLE Estudiante
DROP CONSTRAINT fk_estudiante_carrera;

--TRUNCATE + ROLLBACK

-- Insertar datos de prueba
INSERT INTO Carrera (nombreCarrera, modalidad, duracion)
VALUES
(N'Ingeniería en Sistemas', N'Presencial', 5),
(N'Administración', N'Virtual', 4);

-- Ver datos
SELECT * FROM Carrera;

-- Iniciar transacción
BEGIN TRANSACTION;

-- Vaciar tabla
TRUNCATE TABLE Carrera;

-- Verificar que quedó vacía
SELECT * FROM Carrera;

-- Recuperar datos
ROLLBACK;

-- Verificar recuperación
SELECT * FROM Carrera;

---
-- Insertar 3 filas
INSERT INTO Carrera (nombreCarrera, modalidad, duracion)
VALUES
(N'Derecho', N'Presencial', 5),
(N'Medicina', N'Presencial', 6),
(N'Contabilidad', N'Virtual', 4);

SELECT * FROM Carrera;

-- Eliminar filas
DELETE FROM Carrera;

-- Insertar nueva fila
INSERT INTO Carrera (nombreCarrera, modalidad, duracion)
VALUES
(N'Arquitectura', N'Semipresencial', 5);

SELECT * FROM Carrera;
---
-- Vaciar completamente
TRUNCATE TABLE Carrera;

-- Insertar nueva fila
INSERT INTO Carrera (nombreCarrera, modalidad, duracion)
VALUES
(N'Psicología', N'Virtual', 4);

SELECT * FROM Carrera;

---



--11
--Sección DOWN: elimina la base de datos completa con DROP DATABASE IF EXISTS — asegúrate de hacer
--USE master primero o de desconectar sesiones activas

USE master; 
GO 

ALTER DATABASE UniversidadDB 
SET SINGLE_USER 
WITH ROLLBACK IMMEDIATE; 
GO

CREATE DATABASE UniversidadDB; 
GO 

USE UniversidadDB; 
GO

```sql
/* =========================================================
   TABLA CARRERA
   ========================================================= */

-- NVARCHAR se usa para soportar caracteres Unicode
-- como tildes y ñ

-- IDENTITY(1,1):
-- inicia en 1 y aumenta automáticamente de 1 en 1

CREATE TABLE Carrera (

    carreraID INT PRIMARY KEY IDENTITY(1,1),

    nombreCarrera NVARCHAR(100) NOT NULL,

    modalidad NVARCHAR(20) NOT NULL
        CONSTRAINT ck_modalidad_carrera
        CHECK (
            modalidad IN
            (N'Presencial', N'Virtual', N'Semipresencial')
        ),

    duracion TINYINT NOT NULL
        CONSTRAINT ck_duracion_carrera
        CHECK (duracion BETWEEN 3 AND 6)

);
GO


/* =========================================================
   TABLA MATERIA
   ========================================================= */

CREATE TABLE Materia (

    materiaID INT PRIMARY KEY IDENTITY(1,1),

    -- VARCHAR se usa porque el código no requiere Unicode
    codigo VARCHAR(15) NOT NULL,

    nombreMateria NVARCHAR(100) NOT NULL,

    creditos TINYINT NOT NULL
        CONSTRAINT ck_creditos_positivos
        CHECK (creditos > 0),

    semestre TINYINT NOT NULL
        CONSTRAINT ck_semestre_valido
        CHECK (semestre BETWEEN 1 AND 10)

);
GO


/* =========================================================
   TABLA ESTUDIANTE
   ========================================================= */

CREATE TABLE Estudiante (

    estudianteID INT PRIMARY KEY IDENTITY(1,1),

    carnet NVARCHAR(10) NOT NULL UNIQUE,

    nombre_completo NVARCHAR(150) NOT NULL,

    email NVARCHAR(100) NOT NULL UNIQUE,

    telefono NVARCHAR(25) NULL,

    estado NVARCHAR(10) NOT NULL
        CONSTRAINT df_estado_estudiante
        DEFAULT N'Activo',

    carreraID INT NOT NULL,

    CONSTRAINT ck_estado_valido
    CHECK (estado IN (N'Activo', N'Inactivo')),

    -- FK hacia Carrera
    CONSTRAINT fk_estudiante_carrera
        FOREIGN KEY (carreraID)
        REFERENCES Carrera(carreraID)
        ON DELETE NO ACTION

);
GO


/* =========================================================
   TABLA INSCRIPCION
   Relación N:M entre estudiantes y materias
   ========================================================= */

CREATE TABLE Inscripcion (

    inscripcionID INT PRIMARY KEY IDENTITY(1,1),

    estudianteID INT NOT NULL,

    materiaID INT NOT NULL,

    anio SMALLINT NOT NULL
        CONSTRAINT ck_anio_valido
        CHECK (anio BETWEEN 2000 AND 2099),

    periodo NVARCHAR(3) NOT NULL
        CONSTRAINT ck_periodo_valido
        CHECK (periodo IN (N'I', N'II', N'III')),

    nota_final DECIMAL(5,2) NULL,

    CONSTRAINT fk_inscripcion_estudiante
        FOREIGN KEY (estudianteID)
        REFERENCES Estudiante(estudianteID),

    CONSTRAINT fk_inscripcion_materia
        FOREIGN KEY (materiaID)
        REFERENCES Materia(materiaID),

    CONSTRAINT uq_inscripcion
        UNIQUE (estudianteID, materiaID, anio, periodo)

);
GO


/* =========================================================
   ÍNDICES
   ========================================================= */

CREATE NONCLUSTERED INDEX IX_estudiante_email
ON Estudiante(email);
GO
```
