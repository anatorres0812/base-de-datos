/* ================================================================
Vali Express
   ================================================================ */

IF DB_ID(N'ValiExpress') IS NULL
BEGIN
    EXEC(N'CREATE DATABASE ValiExpress');
END;
GO

USE ValiExpress;
GO

/* ================================================================
   1. Tablas Maestras
   ================================================================ */

/* 1. Destinatario */
IF OBJECT_ID(N'destinatario', N'U') IS NULL
BEGIN
    CREATE TABLE destinatario
    (
        id_destinatario INT IDENTITY(1,1) NOT NULL
        tipo_documento VARCHAR(100) NOT NULL,
        documento VARCHAR(100) NOT NULL,
        nombres NVARCHAR(100) NOT NULL,
        apellidos NVARCHAR(100) NOT NULL,
        telefono VARCHAR(20) NULL,
        ubigeo INTEGER NULL,
        created_at DATETIME2 NOT NULL CONSTRAINT DF_destinatario_created_at DEFAULT (SYSDATETIME()),
        updated_at DATETIME2 NULL,
        deleted_at DATETIME2 NULL,
        restored_at DATETIME2 NULL,
       '))
    );
END;
GO

/* 2. REMITENTE */
IF OBJECT_ID(N'remitente', N'U') IS NULL
BEGIN
    CREATE TABLE remitente
    (
        id_remitente INT IDENTITY(1,1) NOT NULL
        tipo_documento VARCHAR(100) NOT NULL,
        documento VARCHAR(100) NOT NULL,
        nombres NVARCHAR(100) NOT NULL,
        apellidos NVARCHAR(100) NOT NULL,
        telefono VARCHAR(20) NULL,
        UBIGEO INTEGER NULL,
        created_at DATETIME2 NOT NULL CONSTRAINT DF_remitente_created_at DEFAULT (SYSDATETIME()),
        updated_at DATETIME2 NULL,
        deleted_at DATETIME2 NULL,
        restored_at DATETIME2 NULL,
       '))
    );
END;
GO

/* 3. REMITENTE */
IF OBJECT_ID(N'dato_envio', N'U') IS NULL
BEGIN
    CREATE TABLE dato_envio
    (
        id_dato_envio INT IDENTITY(1,1) NOT NULL
        tipo_servicio VARCHAR(100) NOT NULL,
        servicio VARCHAR(100) NOT NULL,
        UBIGEO INTEGER NULL,
        CODIGO_VERIFICACION INTEGER NULL,
        created_at DATETIME2 NOT NULL CONSTRAINT DF_remitente_created_at DEFAULT (SYSDATETIME()),
        updated_at DATETIME2 NULL,
        deleted_at DATETIME2 NULL,
        restored_at DATETIME2 NULL,
       '))
    );
END;
GO
   
/* 4. UBIGEO */
IF OBJECT_ID(N'ubigeo', N'U') IS NULL
BEGIN
    CREATE TABLE ubigeo
    (
        id_ubigeo INT IDENTITY(1,1) NOT NULL
        tipo_servicio VARCHAR(100) NOT NULL,
        servicio VARCHAR(100) NOT NULL,
        UBIGEO INTEGER NULL,
        CODIGO_VERIFICACION INTEGER NULL,
        created_at DATETIME2 NOT NULL CONSTRAINT DF_remitente_created_at DEFAULT (SYSDATETIME()),
        updated_at DATETIME2 NULL,
        deleted_at DATETIME2 NULL,
        restored_at DATETIME2 NULL,
       '))
    );
END;
GO

/* ================================================================
   5. INDICES DE CONSULTA (IDEMPOTENTES)
   ================================================================ */
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_section_grade_status' AND object_id = OBJECT_ID(N'dbo.section'))
    CREATE INDEX IX_section_grade_status ON dbo.section(grade_id, status);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_enrollment_context' AND object_id = OBJECT_ID(N'dbo.enrollment'))
    CREATE INDEX IX_enrollment_context ON dbo.enrollment(academic_period_id, grade_id, section_id, status);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_grade_record_context' AND object_id = OBJECT_ID(N'dbo.grade_record'))
    CREATE INDEX IX_grade_record_context ON dbo.grade_record(academic_period_id, course_id, teacher_id);
GO

/* ================================================================
   6. VALIDACION FINAL
   ================================================================ */
SELECT
    N'student_id' AS columna,
    COLUMNPROPERTY(OBJECT_ID(N'dbo.student'), N'student_id', 'IsIdentity') AS is_identity,
    CASE
        WHEN COLUMNPROPERTY(OBJECT_ID(N'dbo.student'), N'student_id', 'IsIdentity') = 0
             AND EXISTS (SELECT 1 FROM sys.sequences WHERE name = N'student_id_seq' AND schema_id = SCHEMA_ID(N'dbo'))
        THEN N'OK: SEQUENCE configurada'
        ELSE N'REVISAR: configuracion de student_id'
    END AS resultado;

SELECT
    t.name AS tabla,
    SUM(p.rows) AS registros
FROM sys.tables AS t
LEFT JOIN sys.partitions AS p
    ON p.object_id = t.object_id AND p.index_id IN (0,1)
WHERE t.schema_id = SCHEMA_ID(N'dbo')
GROUP BY t.name
ORDER BY t.name;

SELECT name AS vista
FROM sys.views
WHERE schema_id = SCHEMA_ID(N'dbo')
  AND name LIKE N'vw[_]%'
ORDER BY name;

PRINT N'ESQUEMA Y VISTAS LISTOS. Angular debe consumirlas mediante endpoints Java.';
GO

SELECT * FROM dbo.academic_period;
SELECT * FROM dbo.grade_level;
SELECT * FROM dbo.classroom;
SELECT * FROM dbo.teacher;
SELECT * FROM dbo.section;
SELECT * FROM dbo.guardian;
SELECT * FROM dbo.student;
SELECT * FROM dbo.student_guardian;
SELECT * FROM dbo.users;
SELECT * FROM dbo.course;
SELECT * FROM dbo.course_grade;
SELECT * FROM dbo.competency;
SELECT * FROM dbo.aula;
SELECT * FROM dbo.enrollment;
SELECT * FROM dbo.section_course;
SELECT * FROM dbo.assessment;
SELECT * FROM dbo.grade_record;
SELECT * FROM dbo.attendance;
SELECT * FROM dbo.product;
SELECT * FROM dbo.sale;
SELECT * FROM dbo.sale_detail;
SELECT * FROM dbo.contact_message;
GO

/*
  FIX DEFINITIVO: GRADOS + PERIODO 2026 + SECCIONES A/B
  Base: GestionAcademica (SQL Server)
  Crea 14 grados:
    Inicial: 3, 4 y 5 años
    Primaria: 1ero a 6to
    Secundaria: 1ero a 5to
  Crea A y B para cada grado en Primer periodo 2026.
  Es re-ejecutable y NO elimina datos.
*/

USE GestionAcademica;
GO
SET NOCOUNT ON;
SET XACT_ABORT ON;
GO

BEGIN TRY
    BEGIN TRANSACTION;

    IF OBJECT_ID(N'dbo.grade_level', N'U') IS NULL
        THROW 52001, 'No existe la tabla dbo.grade_level.', 1;

    IF OBJECT_ID(N'dbo.academic_period', N'U') IS NULL
        THROW 52002, 'No existe la tabla dbo.academic_period.', 1;

    IF OBJECT_ID(N'dbo.section', N'U') IS NULL
        THROW 52003, 'No existe la tabla dbo.section.', 1;

    DECLARE @ExpectedGrades TABLE
    (
        education_level NVARCHAR(30) NOT NULL,
        grade_name NVARCHAR(100) NOT NULL,
        grade_order SMALLINT NOT NULL
    );

    INSERT INTO @ExpectedGrades (education_level, grade_name, grade_order)
    VALUES
        (N'Inicial', N'3 años', 3),
        (N'Inicial', N'4 años', 4),
        (N'Inicial', N'5 años', 5),
        (N'Primaria', N'1ero de Primaria', 1),
        (N'Primaria', N'2do de Primaria', 2),
        (N'Primaria', N'3ero de Primaria', 3),
        (N'Primaria', N'4to de Primaria', 4),
        (N'Primaria', N'5to de Primaria', 5),
        (N'Primaria', N'6to de Primaria', 6),
        (N'Secundaria', N'1ero de Secundaria', 1),
        (N'Secundaria', N'2do de Secundaria', 2),
        (N'Secundaria', N'3ero de Secundaria', 3),
        (N'Secundaria', N'4to de Secundaria', 4),
        (N'Secundaria', N'5to de Secundaria', 5);

    /*
      1) Insertar grados faltantes.
      La coincidencia es por nivel + orden para Primaria/Secundaria,
      y por nivel + nombre para Inicial.
    */
    INSERT INTO dbo.grade_level
        (grade_name, education_level, description, grade_order, status)
    SELECT
        E.grade_name,
        E.education_level,
        NULL,
        E.grade_order,
        'ACTIVE'
    FROM @ExpectedGrades E
    WHERE NOT EXISTS
    (
        SELECT 1
        FROM dbo.grade_level G
        WHERE UPPER(LTRIM(RTRIM(G.education_level))) =
              UPPER(E.education_level)
          AND
          (
              (E.education_level = N'Inicial'
               AND REPLACE(LOWER(LTRIM(RTRIM(G.grade_name))), N' ', N'') =
                   REPLACE(LOWER(E.grade_name), N' ', N''))
              OR
              (E.education_level IN (N'Primaria', N'Secundaria')
               AND G.grade_order = E.grade_order)
          )
    );

    /*
      2) Normalizar nombre y activar los 14 grados esperados.
      No cambia IDs existentes.
    */
    UPDATE G
       SET G.grade_name = E.grade_name,
           G.education_level = E.education_level,
           G.grade_order = E.grade_order,
           G.status = 'ACTIVE',
           G.updated_at = SYSDATETIME()
    FROM dbo.grade_level G
    INNER JOIN @ExpectedGrades E
        ON UPPER(LTRIM(RTRIM(G.education_level))) =
           UPPER(E.education_level)
       AND
       (
           (E.education_level = N'Inicial'
            AND REPLACE(LOWER(LTRIM(RTRIM(G.grade_name))), N' ', N'') =
                REPLACE(LOWER(E.grade_name), N' ', N''))
           OR
           (E.education_level IN (N'Primaria', N'Secundaria')
            AND G.grade_order = E.grade_order)
       );

    /*
      3) Crear o activar Primer periodo 2026.
      Si ya existe otro periodo de 2026, no se elimina ni modifica.
    */
    DECLARE @PeriodId INT;

    SELECT TOP (1) @PeriodId = academic_period_id
    FROM dbo.academic_period
    WHERE academic_year = 2026
      AND UPPER(LTRIM(RTRIM(period_name))) IN
          ('PRIMER PERIODO', 'I BIMESTRE', 'PRIMER BIMESTRE')
    ORDER BY
        CASE WHEN UPPER(LTRIM(RTRIM(period_name))) = 'PRIMER PERIODO'
             THEN 0 ELSE 1 END,
        academic_period_id;

    IF @PeriodId IS NULL
    BEGIN
        INSERT INTO dbo.academic_period
        (
            period_name, academic_year, start_date, end_date,
            is_active, status
        )
        VALUES
        (
            N'Primer periodo', 2026,
            '2026-01-01', '2026-12-31',
            1, 'ACTIVO'
        );

        SET @PeriodId = CONVERT(INT, SCOPE_IDENTITY());
    END
    ELSE
    BEGIN
        UPDATE dbo.academic_period
        SET is_active = 1,
            status = 'ACTIVO',
            updated_at = SYSDATETIME()
        WHERE academic_period_id = @PeriodId;
    END;

    /*
      4) Crear A y B para los 14 grados en el periodo elegido.
    */
    INSERT INTO dbo.section
    (
        section_name, grade_id, academic_period_id,
        classroom_id, capacity, shift, status
    )
    SELECT
        X.section_name,
        G.grade_id,
        @PeriodId,
        NULL,
        30,
        'MANANA',
        'ACTIVE'
    FROM @ExpectedGrades E
    INNER JOIN dbo.grade_level G
        ON UPPER(LTRIM(RTRIM(G.education_level))) =
           UPPER(E.education_level)
       AND
       (
           (E.education_level = N'Inicial'
            AND REPLACE(LOWER(LTRIM(RTRIM(G.grade_name))), N' ', N'') =
                REPLACE(LOWER(E.grade_name), N' ', N''))
           OR
           (E.education_level IN (N'Primaria', N'Secundaria')
            AND G.grade_order = E.grade_order)
       )
    CROSS JOIN (VALUES (N'A'), (N'B')) X(section_name)
    WHERE NOT EXISTS
    (
        SELECT 1
        FROM dbo.section S
        WHERE S.grade_id = G.grade_id
          AND S.academic_period_id = @PeriodId
          AND UPPER(LTRIM(RTRIM(S.section_name))) = X.section_name
    );

    /* 5) Reactivar A/B del periodo seleccionado */
    UPDATE S
       SET S.status = 'ACTIVE',
           S.updated_at = SYSDATETIME()
    FROM dbo.section S
    WHERE S.academic_period_id = @PeriodId
      AND UPPER(LTRIM(RTRIM(S.section_name))) IN ('A', 'B');

    COMMIT TRANSACTION;

    PRINT 'CORRECTO: grados, periodo 2026 y secciones A/B creados o verificados.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO

/* RESULTADO 1: deben aparecer 14 grados */
SELECT
    grade_id, grade_name, education_level, grade_order, status
FROM dbo.grade_level
ORDER BY
    CASE UPPER(education_level)
        WHEN 'INICIAL' THEN 1
        WHEN 'PRIMARIA' THEN 2
        WHEN 'SECUNDARIA' THEN 3
        ELSE 4
    END,
    grade_order;
GO

/* RESULTADO 2: periodo 2026 */
SELECT
    academic_period_id, period_name, academic_year,
    start_date, end_date, is_active, status
FROM dbo.academic_period
WHERE academic_year = 2026;
GO

/* RESULTADO 3: deben aparecer 28 filas (14 grados x A/B) */
SELECT
    S.section_id,
    S.section_name AS seccion,
    G.grade_name AS grado,
    G.education_level AS nivel,
    P.period_name AS periodo,
    P.academic_year AS anio,
    S.status
FROM dbo.section S
INNER JOIN dbo.grade_level G ON G.grade_id = S.grade_id
INNER JOIN dbo.academic_period P
    ON P.academic_period_id = S.academic_period_id
WHERE P.academic_year = 2026
  AND UPPER(LTRIM(RTRIM(S.section_name))) IN ('A', 'B')
ORDER BY
    CASE UPPER(G.education_level)
        WHEN 'INICIAL' THEN 1
        WHEN 'PRIMARIA' THEN 2
        WHEN 'SECUNDARIA' THEN 3
        ELSE 4
    END,
    G.grade_order,
    S.section_name;
GO

/* RESULTADO 4: validacion por grado: A=1 y B=1 */
SELECT
    G.education_level AS nivel,
    G.grade_name AS grado,
    MAX(CASE WHEN UPPER(LTRIM(RTRIM(S.section_name))) = 'A'
             AND UPPER(S.status) IN ('ACTIVE','ACTIVO') THEN 1 ELSE 0 END) AS tiene_A,
    MAX(CASE WHEN UPPER(LTRIM(RTRIM(S.section_name))) = 'B'
             AND UPPER(S.status) IN ('ACTIVE','ACTIVO') THEN 1 ELSE 0 END) AS tiene_B,
    CASE
      WHEN MAX(CASE WHEN UPPER(LTRIM(RTRIM(S.section_name))) = 'A'
                    AND UPPER(S.status) IN ('ACTIVE','ACTIVO') THEN 1 ELSE 0 END) = 1
       AND MAX(CASE WHEN UPPER(LTRIM(RTRIM(S.section_name))) = 'B'
                    AND UPPER(S.status) IN ('ACTIVE','ACTIVO') THEN 1 ELSE 0 END) = 1
      THEN 'OK: A Y B'
      ELSE 'FALTA SECCION'
    END AS resultado
FROM dbo.grade_level G
LEFT JOIN dbo.section S
    ON S.grade_id = G.grade_id
   AND S.academic_period_id = (
       SELECT TOP (1) academic_period_id
       FROM dbo.academic_period
       WHERE academic_year = 2026
         AND UPPER(LTRIM(RTRIM(period_name))) = 'PRIMER PERIODO'
       ORDER BY academic_period_id
   )
WHERE
    (UPPER(G.education_level) = 'INICIAL' AND G.grade_order BETWEEN 3 AND 5)
 OR (UPPER(G.education_level) = 'PRIMARIA' AND G.grade_order BETWEEN 1 AND 6)
 OR (UPPER(G.education_level) = 'SECUNDARIA' AND G.grade_order BETWEEN 1 AND 5)
GROUP BY G.education_level, G.grade_name, G.grade_order
ORDER BY
    CASE UPPER(G.education_level)
        WHEN 'INICIAL' THEN 1
        WHEN 'PRIMARIA' THEN 2
        WHEN 'SECUNDARIA' THEN 3
        ELSE 4
    END,
    G.grade_order;
GO

USE GestionAcademica;
GO

SELECT
    s.section_id,
    s.section_name,
    s.grade_id,
    g.grade_name,
    g.education_level,
    s.academic_period_id,
    p.period_name,
    p.academic_year,
    s.status
FROM dbo.section s
INNER JOIN dbo.grade_level g
    ON g.grade_id = s.grade_id
INNER JOIN dbo.academic_period p
    ON p.academic_period_id = s.academic_period_id
WHERE g.grade_name = '2do de Primaria'
  AND p.academic_year = 2026
ORDER BY s.section_name;
GO



USE GestionAcademica;
GO

SET NOCOUNT ON;
SET XACT_ABORT ON;

BEGIN TRY
    BEGIN TRANSACTION;

    /* 1. OBTENER EL PERIODO 2026 */

    DECLARE @PeriodoId INT;

    SELECT TOP 1
        @PeriodoId = academic_period_id
    FROM dbo.academic_period
    WHERE academic_year = 2026
      AND LTRIM(RTRIM(period_name)) = N'Primer periodo'
    ORDER BY academic_period_id;

    IF @PeriodoId IS NULL
        THROW 52001, 'No se encontro Primer periodo 2026.', 1;


    /* 2. COMPROBAR LOS 14 GRADOS */

    IF (
        SELECT COUNT(*)
        FROM dbo.grade_level
        WHERE
            (
                education_level = N'Inicial'
                AND grade_name IN (
                    N'3 años', N'4 años', N'5 años'
                )
            )
            OR
            (
                education_level = N'Primaria'
                AND grade_order BETWEEN 1 AND 6
            )
            OR
            (
                education_level = N'Secundaria'
                AND grade_order BETWEEN 1 AND 5
            )
    ) <> 14
        THROW 52002, 'No se encontraron los 14 grados esperados.', 1;


    /* 3. CREAR SECCION A Y B PARA CADA GRADO */

    INSERT INTO dbo.section
    (
        section_name,
        grade_id,
        academic_period_id,
        classroom_id,
        capacity,
        shift,
        status
    )
    SELECT
        X.section_name,
        G.grade_id,
        @PeriodoId,
        NULL,
        30,
        'MANANA',
        'ACTIVE'
    FROM dbo.grade_level G

    CROSS JOIN (
        VALUES
            (N'A'),
            (N'B')
    ) X(section_name)

    WHERE
    (
        (
            G.education_level = N'Inicial'
            AND G.grade_name IN (
                N'3 años', N'4 años', N'5 años'
            )
        )
        OR
        (
            G.education_level = N'Primaria'
            AND G.grade_order BETWEEN 1 AND 6
        )
        OR
        (
            G.education_level = N'Secundaria'
            AND G.grade_order BETWEEN 1 AND 5
        )
    )

    AND NOT EXISTS
    (
        SELECT 1
        FROM dbo.section S
        WHERE S.grade_id = G.grade_id
          AND S.academic_period_id = @PeriodoId
          AND UPPER(LTRIM(RTRIM(S.section_name)))
              = X.section_name
    );


    COMMIT TRANSACTION;

    PRINT 'SECCIONES A Y B VERIFICADAS CORRECTAMENTE.';

END TRY
BEGIN CATCH

    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;

    THROW;

END CATCH;
GO


/* 4. MOSTRAR TODAS LAS SECCIONES */

SELECT
    S.section_id,
    S.section_name AS SECCION,
    G.grade_id,
    G.grade_name AS GRADO,
    G.education_level AS NIVEL,
    P.academic_period_id,
    P.period_name AS PERIODO,
    P.academic_year AS ANIO,
    S.status AS ESTADO
FROM dbo.section S

INNER JOIN dbo.grade_level G
    ON G.grade_id = S.grade_id

INNER JOIN dbo.academic_period P
    ON P.academic_period_id = S.academic_period_id

WHERE P.academic_period_id = 2
  AND UPPER(LTRIM(RTRIM(S.section_name))) IN ('A', 'B')

ORDER BY
    CASE G.education_level
        WHEN N'Inicial' THEN 1
        WHEN N'Primaria' THEN 2
        WHEN N'Secundaria' THEN 3
    END,
    G.grade_order,
    S.section_name;
GO


/* 5. VALIDAR A Y B */

SELECT
    G.grade_name AS GRADO,
    G.education_level AS NIVEL,

    MAX(CASE
        WHEN UPPER(S.section_name) = 'A' THEN 1
        ELSE 0
    END) AS SECCION_A,

    MAX(CASE
        WHEN UPPER(S.section_name) = 'B' THEN 1
        ELSE 0
    END) AS SECCION_B,

    CASE
        WHEN MAX(CASE WHEN UPPER(S.section_name) = 'A'
                      THEN 1 ELSE 0 END) = 1
         AND MAX(CASE WHEN UPPER(S.section_name) = 'B'
                      THEN 1 ELSE 0 END) = 1
        THEN 'CORRECTO'
        ELSE 'FALTA SECCION'
    END AS RESULTADO

FROM dbo.grade_level G

LEFT JOIN dbo.section S
    ON S.grade_id = G.grade_id
   AND S.academic_period_id = 2
   AND UPPER(LTRIM(RTRIM(S.section_name))) IN ('A', 'B')

WHERE
    (
        G.education_level = N'Inicial'
        AND G.grade_name IN (
            N'3 años', N'4 años', N'5 años'
        )
    )
    OR
    (
        G.education_level = N'Primaria'
        AND G.grade_order BETWEEN 1 AND 6
    )
    OR
    (
        G.education_level = N'Secundaria'
        AND G.grade_order BETWEEN 1 AND 5
    )

GROUP BY
    G.grade_name,
    G.education_level,
    G.grade_order

ORDER BY
    CASE G.education_level
        WHEN N'Inicial' THEN 1
        WHEN N'Primaria' THEN 2
        WHEN N'Secundaria' THEN 3
    END,
    G.grade_order;
GO











