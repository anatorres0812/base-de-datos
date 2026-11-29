/* ================================================================
   GESTION ACADEMICA - IEP 20973
   SQL SERVER 2022
   SCRIPT INTEGRAL DE TABLAS MAESTRAS Y TRANSACCIONALES
   Alineado con los cambios realizados para los formularios:
   - enrollment: student_id, section_id, grade_id, academic_period_id,
     academic_year, enrollment_date, status, created_at, updated_at.
   - competency: competency_id, code obligatorio, education_level,
     status y campos de auditoria.
   - course: teacher_id INT para coincidir con dbo.teacher.
   - aula: referencias con tipos compatibles con grade_level, section y teacher.
   - section: admite estados ACTIVE/INACTIVE y ACTIVO/INACTIVO.
   IMPORTANTE: ejecutar primero en una base nueva o con respaldo.
   No elimina tablas ni registros existentes.
   ================================================================ */

IF DB_ID(N'GestionAcademica') IS NULL
BEGIN
    EXEC(N'CREATE DATABASE GestionAcademica');
END;
GO

USE GestionAcademica;
GO

SET NOCOUNT ON;
GO

/* ================================================================
   1. TABLAS MAESTRAS
   ================================================================ */

/* 1. PERIODOS ACADEMICOS */
IF OBJECT_ID(N'dbo.academic_period', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.academic_period
    (
        academic_period_id INT IDENTITY(1,1) NOT NULL
            CONSTRAINT PK_academic_period PRIMARY KEY,
        period_name NVARCHAR(100) NOT NULL,
        academic_year SMALLINT NOT NULL,
        start_date DATE NOT NULL,
        end_date DATE NOT NULL,
        is_active BIT NOT NULL CONSTRAINT DF_academic_period_is_active DEFAULT (1),
        status VARCHAR(20) NOT NULL CONSTRAINT DF_academic_period_status DEFAULT ('ACTIVO'),
        created_at DATETIME2 NOT NULL CONSTRAINT DF_academic_period_created_at DEFAULT (SYSDATETIME()),
        updated_at DATETIME2 NULL,
        deleted_at DATETIME2 NULL,
        restored_at DATETIME2 NULL,
        CONSTRAINT CK_period_dates CHECK (end_date >= start_date),
        CONSTRAINT CK_period_status CHECK (status IN ('ACTIVO','INACTIVO','CERRADO','ACTIVE','INACTIVE'))
    );
END;
GO

/* 2. GRADOS */
IF OBJECT_ID(N'dbo.grade_level', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.grade_level
    (
        grade_id INT IDENTITY(1,1) NOT NULL
            CONSTRAINT PK_grade_level PRIMARY KEY,
        grade_name NVARCHAR(100) NOT NULL,
        education_level NVARCHAR(30) NOT NULL,
        description NVARCHAR(300) NULL,
        grade_order SMALLINT NOT NULL,
        status VARCHAR(20) NOT NULL CONSTRAINT DF_grade_level_status DEFAULT ('ACTIVE'),
        created_at DATETIME2 NOT NULL CONSTRAINT DF_grade_level_created_at DEFAULT (SYSDATETIME()),
        updated_at DATETIME2 NULL,
        deleted_at DATETIME2 NULL,
        restored_at DATETIME2 NULL,
        CONSTRAINT CK_grade_order CHECK (grade_order > 0),
        CONSTRAINT CK_grade_status CHECK (status IN ('ACTIVE','INACTIVE','DELETED','ACTIVO','INACTIVO'))
    );
END;
GO

/* 3. AMBIENTES FISICOS */
IF OBJECT_ID(N'dbo.classroom', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.classroom
    (
        classroom_id INT IDENTITY(1,1) NOT NULL
            CONSTRAINT PK_classroom PRIMARY KEY,
        code VARCHAR(30) NOT NULL,
        classroom_name NVARCHAR(100) NOT NULL,
        capacity SMALLINT NOT NULL,
        status VARCHAR(20) NOT NULL CONSTRAINT DF_classroom_status DEFAULT ('ACTIVO'),
        created_at DATETIME2 NOT NULL CONSTRAINT DF_classroom_created_at DEFAULT (SYSDATETIME()),
        updated_at DATETIME2 NULL,
        CONSTRAINT UQ_classroom_code UNIQUE (code),
        CONSTRAINT CK_classroom_capacity CHECK (capacity > 0),
        CONSTRAINT CK_classroom_status CHECK (status IN ('ACTIVO','INACTIVO','ACTIVE','INACTIVE'))
    );
END;
GO

/* 4. PROFESORES */
IF OBJECT_ID(N'dbo.teacher', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.teacher
    (
        teacher_id INT IDENTITY(1,1) NOT NULL
            CONSTRAINT PK_teacher PRIMARY KEY,
        document_type VARCHAR(10) NOT NULL,
        document_number VARCHAR(20) NOT NULL,
        first_name NVARCHAR(100) NOT NULL,
        last_name NVARCHAR(100) NOT NULL,
        specialty NVARCHAR(150) NOT NULL,
        education_level NVARCHAR(100) NULL,
        phone VARCHAR(20) NULL,
        email NVARCHAR(150) NOT NULL,
        hire_date DATE NOT NULL,
        status VARCHAR(20) NOT NULL CONSTRAINT DF_teacher_status DEFAULT ('ACTIVO'),
        created_at DATETIME2 NOT NULL CONSTRAINT DF_teacher_created_at DEFAULT (SYSDATETIME()),
        updated_at DATETIME2 NULL,
        deleted_at DATETIME2 NULL,
        restored_at DATETIME2 NULL,
        CONSTRAINT UQ_teacher_document UNIQUE (document_type, document_number),
        CONSTRAINT UQ_teacher_email UNIQUE (email),
        CONSTRAINT CK_teacher_status CHECK (status IN ('ACTIVO','INACTIVO','LICENCIA','ACTIVE','INACTIVE'))
    );
END;
GO

/* 5. SECCIONES */
IF OBJECT_ID(N'dbo.section', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.section
    (
        section_id BIGINT IDENTITY(1,1) NOT NULL
            CONSTRAINT PK_section PRIMARY KEY,
        section_name NVARCHAR(100) NOT NULL,
        grade_id INT NOT NULL,
        academic_period_id INT NULL,
        classroom_id INT NULL,
        capacity SMALLINT NOT NULL CONSTRAINT DF_section_capacity DEFAULT (30),
        shift VARCHAR(20) NOT NULL,
        status VARCHAR(20) NOT NULL CONSTRAINT DF_section_status DEFAULT ('ACTIVE'),
        created_at DATETIME2 NOT NULL CONSTRAINT DF_section_created_at DEFAULT (SYSDATETIME()),
        updated_at DATETIME2 NULL,
        CONSTRAINT CK_section_capacity CHECK (capacity > 0),
        CONSTRAINT CK_section_shift CHECK (shift IN ('MAÑANA','MANANA','TARDE','NOCHE')),
        CONSTRAINT CK_section_status CHECK (status IN ('ACTIVE','INACTIVE','DELETED','ACTIVO','INACTIVO')),
        CONSTRAINT FK_section_grade FOREIGN KEY (grade_id)
            REFERENCES dbo.grade_level(grade_id),
        CONSTRAINT FK_section_period FOREIGN KEY (academic_period_id)
            REFERENCES dbo.academic_period(academic_period_id),
        CONSTRAINT FK_section_classroom FOREIGN KEY (classroom_id)
            REFERENCES dbo.classroom(classroom_id)
    );
END;
GO

/* 6. APODERADOS */
IF OBJECT_ID(N'dbo.guardian', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.guardian
    (
        guardian_id INT IDENTITY(1,1) NOT NULL
            CONSTRAINT PK_guardian PRIMARY KEY,
        document_type VARCHAR(10) NULL,
        document_number VARCHAR(20) NULL,
        first_name NVARCHAR(100) NOT NULL,
        last_name NVARCHAR(100) NULL,
        phone VARCHAR(20) NOT NULL,
        email NVARCHAR(150) NULL,
        created_at DATETIME2 NOT NULL CONSTRAINT DF_guardian_created_at DEFAULT (SYSDATETIME()),
        updated_at DATETIME2 NULL
    );
END;
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'UX_guardian_document' AND object_id = OBJECT_ID(N'dbo.guardian'))
BEGIN
    CREATE UNIQUE INDEX UX_guardian_document
        ON dbo.guardian(document_type, document_number)
        WHERE document_number IS NOT NULL;
END;
GO

/* 7. ESTUDIANTES */
IF OBJECT_ID(N'dbo.student', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.student
    (
        student_id INT IDENTITY(1,1) NOT NULL
            CONSTRAINT PK_student PRIMARY KEY,
        student_code VARCHAR(30) NULL,
        document_type VARCHAR(10) NOT NULL,
        document_number VARCHAR(20) NOT NULL,
        first_name NVARCHAR(100) NOT NULL,
        last_name NVARCHAR(100) NOT NULL,
        birth_date DATE NOT NULL,
        gender CHAR(1) NOT NULL,
        education_level NVARCHAR(30) NULL,
        grade_id INT NULL,
        section_id BIGINT NULL,
        guardian_id INT NULL,
        status VARCHAR(20) NOT NULL CONSTRAINT DF_student_status DEFAULT ('ACTIVO'),
        created_at DATETIME2 NOT NULL CONSTRAINT DF_student_created_at DEFAULT (SYSDATETIME()),
        updated_at DATETIME2 NULL,
        deleted_at DATETIME2 NULL,
        restored_at DATETIME2 NULL,
        CONSTRAINT UQ_student_document UNIQUE (document_type, document_number),
        CONSTRAINT CK_student_gender CHECK (gender IN ('M','F','O')),
        CONSTRAINT CK_student_status CHECK (status IN ('ACTIVO','INACTIVO','ACTIVE','INACTIVE','DELETED')),
        CONSTRAINT FK_student_grade FOREIGN KEY (grade_id)
            REFERENCES dbo.grade_level(grade_id),
        CONSTRAINT FK_student_section FOREIGN KEY (section_id)
            REFERENCES dbo.section(section_id),
        CONSTRAINT FK_student_guardian FOREIGN KEY (guardian_id)
            REFERENCES dbo.guardian(guardian_id)
    );
END;
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'UX_student_student_code' AND object_id = OBJECT_ID(N'dbo.student'))
BEGIN
    CREATE UNIQUE INDEX UX_student_student_code
        ON dbo.student(student_code)
        WHERE student_code IS NOT NULL;
END;
GO

/* 8. RELACION ESTUDIANTE - APODERADO */
IF OBJECT_ID(N'dbo.student_guardian', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.student_guardian
    (
        student_id INT NOT NULL,
        guardian_id INT NOT NULL,
        relationship NVARCHAR(50) NOT NULL,
        is_primary BIT NOT NULL CONSTRAINT DF_student_guardian_is_primary DEFAULT (0),
        CONSTRAINT PK_student_guardian PRIMARY KEY (student_id, guardian_id),
        CONSTRAINT FK_student_guardian_student FOREIGN KEY (student_id)
            REFERENCES dbo.student(student_id),
        CONSTRAINT FK_student_guardian_guardian FOREIGN KEY (guardian_id)
            REFERENCES dbo.guardian(guardian_id)
    );
END;
GO

/* 9. USUARIOS DEL SISTEMA */
IF OBJECT_ID(N'dbo.users', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.users
    (
        user_id INT IDENTITY(1,1) NOT NULL
            CONSTRAINT PK_users PRIMARY KEY,
        username NVARCHAR(80) NOT NULL,
        password_hash NVARCHAR(255) NOT NULL,
        first_name NVARCHAR(100) NOT NULL,
        last_name NVARCHAR(100) NOT NULL,
        email NVARCHAR(150) NOT NULL,
        role VARCHAR(30) NOT NULL,
        is_active BIT NOT NULL CONSTRAINT DF_users_is_active DEFAULT (1),
        created_at DATETIME2 NOT NULL CONSTRAINT DF_users_created_at DEFAULT (SYSDATETIME()),
        updated_at DATETIME2 NULL,
        deleted_at DATETIME2 NULL,
        restored_at DATETIME2 NULL,
        CONSTRAINT UQ_users_username UNIQUE (username),
        CONSTRAINT UQ_users_email UNIQUE (email)
    );
END;
GO

/* 10. CURSOS */
IF OBJECT_ID(N'dbo.course', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.course
    (
        course_id INT IDENTITY(1,1) NOT NULL
            CONSTRAINT PK_course PRIMARY KEY,
        code VARCHAR(30) NOT NULL,
        course_name NVARCHAR(150) NOT NULL,
        description NVARCHAR(500) NULL,
        education_level NVARCHAR(30) NULL,
        weekly_hours INT NOT NULL CONSTRAINT DF_course_weekly_hours DEFAULT (1),
        teacher_id INT NULL,
        status VARCHAR(20) NOT NULL CONSTRAINT DF_course_status DEFAULT ('ACTIVO'),
        created_at DATETIME2 NOT NULL CONSTRAINT DF_course_created_at DEFAULT (SYSDATETIME()),
        updated_at DATETIME2 NULL,
        deleted_at DATETIME2 NULL,
        restored_at DATETIME2 NULL,
        CONSTRAINT UQ_course_code UNIQUE (code),
        CONSTRAINT CK_course_hours CHECK (weekly_hours > 0),
        CONSTRAINT FK_course_teacher FOREIGN KEY (teacher_id)
            REFERENCES dbo.teacher(teacher_id)
    );
END;
GO

/* 11. CURSOS POR GRADO */
IF OBJECT_ID(N'dbo.course_grade', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.course_grade
    (
        course_id INT NOT NULL,
        grade_id INT NOT NULL,
        CONSTRAINT PK_course_grade PRIMARY KEY (course_id, grade_id),
        CONSTRAINT FK_course_grade_course FOREIGN KEY (course_id)
            REFERENCES dbo.course(course_id),
        CONSTRAINT FK_course_grade_grade FOREIGN KEY (grade_id)
            REFERENCES dbo.grade_level(grade_id)
    );
END;
GO

/* 12. COMPETENCIAS - ESTRUCTURA FINAL PARA EL FORMULARIO */
IF OBJECT_ID(N'dbo.competency', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.competency
    (
        competency_id INT IDENTITY(1,1) NOT NULL
            CONSTRAINT PK_competency PRIMARY KEY,
        code VARCHAR(20) NOT NULL,
        competency_name NVARCHAR(200) NOT NULL,
        description NVARCHAR(500) NULL,
        education_level VARCHAR(30) NULL,
        course_id INT NOT NULL,
        status VARCHAR(20) NOT NULL CONSTRAINT DF_competency_status DEFAULT ('ACTIVO'),
        created_at DATETIME2 NOT NULL CONSTRAINT DF_competency_created_at DEFAULT (SYSDATETIME()),
        updated_at DATETIME2 NULL,
        deleted_at DATETIME2 NULL,
        restored_at DATETIME2 NULL,
        CONSTRAINT UQ_competency_code UNIQUE (code),
        CONSTRAINT FK_competency_course FOREIGN KEY (course_id)
            REFERENCES dbo.course(course_id)
    );
END;
GO

/* 13. AULAS ACADEMICAS - CAMPOS USADOS POR EL FORMULARIO */
IF OBJECT_ID(N'dbo.aula', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.aula
    (
        aula_id BIGINT IDENTITY(1,1) NOT NULL
            CONSTRAINT PK_aula PRIMARY KEY,
        code VARCHAR(30) NOT NULL,
        name NVARCHAR(100) NOT NULL,
        education_level VARCHAR(30) NOT NULL,
        grado_id INT NOT NULL,
        seccion_id BIGINT NOT NULL,
        academic_year INT NOT NULL,
        capacity INT NOT NULL,
        profesor_id INT NULL,
        status VARCHAR(20) NOT NULL CONSTRAINT DF_aula_status DEFAULT ('ACTIVO'),
        created_at DATETIME2 NOT NULL CONSTRAINT DF_aula_created_at DEFAULT (SYSDATETIME()),
        updated_at DATETIME2 NULL,
        CONSTRAINT UQ_aula_code UNIQUE (code),
        CONSTRAINT CK_aula_capacity CHECK (capacity > 0),
        CONSTRAINT FK_aula_grade FOREIGN KEY (grado_id)
            REFERENCES dbo.grade_level(grade_id),
        CONSTRAINT FK_aula_section FOREIGN KEY (seccion_id)
            REFERENCES dbo.section(section_id),
        CONSTRAINT FK_aula_teacher FOREIGN KEY (profesor_id)
            REFERENCES dbo.teacher(teacher_id)
    );
END;
GO

/* ================================================================
   2. TABLAS TRANSACCIONALES
   ================================================================ */

/* 14. MATRICULAS - ESTRUCTURA ACTUALIZADA PARA EL FORMULARIO */
IF OBJECT_ID(N'dbo.enrollment', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.enrollment
    (
        enrollment_id INT IDENTITY(1,1) NOT NULL
            CONSTRAINT PK_enrollment PRIMARY KEY,
        student_id INT NOT NULL,
        section_id BIGINT NOT NULL,
        grade_id INT NOT NULL,
        academic_period_id INT NOT NULL,
        academic_year INT NOT NULL,
        enrollment_date DATE NOT NULL,
        status VARCHAR(15) NOT NULL
            CONSTRAINT DF_enrollment_status DEFAULT ('MATRICULADO'),
        created_at DATETIME2 NOT NULL
            CONSTRAINT DF_enrollment_created_at DEFAULT (SYSDATETIME()),
        updated_at DATETIME2 NULL,
        CONSTRAINT CK_enrollment_status CHECK
            (status IN ('PENDIENTE','MATRICULADO','TRASLADADO','RETIRADO','ELIMINADO')),
        CONSTRAINT CK_enrollment_year CHECK (academic_year BETWEEN 2000 AND 2100),
        CONSTRAINT FK_enrollment_student FOREIGN KEY (student_id)
            REFERENCES dbo.student(student_id),
        CONSTRAINT FK_enrollment_section FOREIGN KEY (section_id)
            REFERENCES dbo.section(section_id),
        CONSTRAINT FK_enrollment_grade FOREIGN KEY (grade_id)
            REFERENCES dbo.grade_level(grade_id),
        CONSTRAINT FK_enrollment_period FOREIGN KEY (academic_period_id)
            REFERENCES dbo.academic_period(academic_period_id)
    );
END;
GO

/* 15. CURSOS ASIGNADOS A SECCIONES Y DOCENTES */
IF OBJECT_ID(N'dbo.section_course', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.section_course
    (
        section_course_id INT IDENTITY(1,1) NOT NULL
            CONSTRAINT PK_section_course PRIMARY KEY,
        course_id INT NOT NULL,
        section_id BIGINT NOT NULL,
        teacher_id INT NOT NULL,
        status VARCHAR(20) NOT NULL CONSTRAINT DF_section_course_status DEFAULT ('ACTIVO'),
        created_at DATETIME2 NOT NULL CONSTRAINT DF_section_course_created_at DEFAULT (SYSDATETIME()),
        updated_at DATETIME2 NULL,
        CONSTRAINT UQ_section_course UNIQUE (course_id, section_id),
        CONSTRAINT FK_section_course_course FOREIGN KEY (course_id)
            REFERENCES dbo.course(course_id),
        CONSTRAINT FK_section_course_section FOREIGN KEY (section_id)
            REFERENCES dbo.section(section_id),
        CONSTRAINT FK_section_course_teacher FOREIGN KEY (teacher_id)
            REFERENCES dbo.teacher(teacher_id)
    );
END;
GO

/* 16. EVALUACIONES */
IF OBJECT_ID(N'dbo.assessment', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.assessment
    (
        assessment_id INT IDENTITY(1,1) NOT NULL
            CONSTRAINT PK_assessment PRIMARY KEY,
        section_course_id INT NOT NULL,
        competency_id INT NOT NULL,
        assessment_name NVARCHAR(150) NOT NULL,
        assessment_date DATE NOT NULL,
        maximum_score DECIMAL(6,2) NOT NULL,
        status VARCHAR(20) NOT NULL CONSTRAINT DF_assessment_status DEFAULT ('ACTIVO'),
        created_at DATETIME2 NOT NULL CONSTRAINT DF_assessment_created_at DEFAULT (SYSDATETIME()),
        CONSTRAINT CK_assessment_max CHECK (maximum_score > 0),
        CONSTRAINT FK_assessment_section_course FOREIGN KEY (section_course_id)
            REFERENCES dbo.section_course(section_course_id),
        CONSTRAINT FK_assessment_competency FOREIGN KEY (competency_id)
            REFERENCES dbo.competency(competency_id)
    );
END;
GO

/* 17. REGISTRO DE NOTAS */
IF OBJECT_ID(N'dbo.grade_record', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.grade_record
    (
        grade_record_id INT IDENTITY(1,1) NOT NULL
            CONSTRAINT PK_grade_record PRIMARY KEY,
        enrollment_id INT NOT NULL,
        competency_id INT NOT NULL,
        course_id INT NOT NULL,
        academic_period_id INT NOT NULL,
        teacher_id INT NOT NULL,
        score DECIMAL(6,2) NOT NULL,
        notes NVARCHAR(500) NULL,
        registration_date DATE NOT NULL,
        assessment_id INT NULL,
        recorded_at DATETIME2 NOT NULL CONSTRAINT DF_grade_record_recorded_at DEFAULT (SYSDATETIME()),
        updated_at DATETIME2 NULL,
        CONSTRAINT CK_grade_record_score CHECK (score >= 0),
        CONSTRAINT FK_grade_record_enrollment FOREIGN KEY (enrollment_id)
            REFERENCES dbo.enrollment(enrollment_id),
        CONSTRAINT FK_grade_record_competency FOREIGN KEY (competency_id)
            REFERENCES dbo.competency(competency_id),
        CONSTRAINT FK_grade_record_course FOREIGN KEY (course_id)
            REFERENCES dbo.course(course_id),
        CONSTRAINT FK_grade_record_period FOREIGN KEY (academic_period_id)
            REFERENCES dbo.academic_period(academic_period_id),
        CONSTRAINT FK_grade_record_teacher FOREIGN KEY (teacher_id)
            REFERENCES dbo.teacher(teacher_id),
        CONSTRAINT FK_grade_record_assessment FOREIGN KEY (assessment_id)
            REFERENCES dbo.assessment(assessment_id)
    );
END;
GO

/* 18. ASISTENCIAS */
IF OBJECT_ID(N'dbo.attendance', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.attendance
    (
        attendance_id INT IDENTITY(1,1) NOT NULL
            CONSTRAINT PK_attendance PRIMARY KEY,
        enrollment_id INT NOT NULL,
        section_course_id INT NULL,
        attendance_date DATE NOT NULL,
        attendance_status VARCHAR(15) NOT NULL,
        observation NVARCHAR(500) NULL,
        registered_at DATETIME2 NOT NULL CONSTRAINT DF_attendance_registered_at DEFAULT (SYSDATETIME()),
        updated_at DATETIME2 NULL,
        CONSTRAINT CK_attendance_status CHECK
            (attendance_status IN ('PRESENTE','AUSENTE','TARDANZA','JUSTIFICADO')),
        CONSTRAINT FK_attendance_enrollment FOREIGN KEY (enrollment_id)
            REFERENCES dbo.enrollment(enrollment_id),
        CONSTRAINT FK_attendance_section_course FOREIGN KEY (section_course_id)
            REFERENCES dbo.section_course(section_course_id)
    );
END;
GO

/* 19. PRODUCTOS */
IF OBJECT_ID(N'dbo.product', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.product
    (
        product_id INT IDENTITY(1,1) NOT NULL
            CONSTRAINT PK_product PRIMARY KEY,
        product_name NVARCHAR(150) NOT NULL,
        description NVARCHAR(500) NULL,
        base_price DECIMAL(10,2) NOT NULL,
        stock INT NOT NULL CONSTRAINT DF_product_stock DEFAULT (0),
        status VARCHAR(20) NOT NULL CONSTRAINT DF_product_status DEFAULT ('ACTIVO'),
        created_at DATETIME2 NOT NULL CONSTRAINT DF_product_created_at DEFAULT (SYSDATETIME()),
        updated_at DATETIME2 NULL,
        CONSTRAINT CK_product_price CHECK (base_price >= 0),
        CONSTRAINT CK_product_stock CHECK (stock >= 0)
    );
END;
GO

/* 20. VENTAS Y COBROS */
IF OBJECT_ID(N'dbo.sale', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.sale
    (
        sale_id INT IDENTITY(1,1) NOT NULL
            CONSTRAINT PK_sale PRIMARY KEY,
        student_id INT NULL,
        sale_date DATETIME2 NOT NULL CONSTRAINT DF_sale_sale_date DEFAULT (SYSDATETIME()),
        concept NVARCHAR(200) NOT NULL,
        description NVARCHAR(500) NULL,
        amount DECIMAL(10,2) NOT NULL,
        payment_method NVARCHAR(30) NULL,
        payment_status VARCHAR(20) NOT NULL CONSTRAINT DF_sale_payment_status DEFAULT ('PENDIENTE'),
        status VARCHAR(20) NOT NULL CONSTRAINT DF_sale_status DEFAULT ('ACTIVO'),
        created_at DATETIME2 NOT NULL CONSTRAINT DF_sale_created_at DEFAULT (SYSDATETIME()),
        updated_at DATETIME2 NULL,
        deleted_at DATETIME2 NULL,
        restored_at DATETIME2 NULL,
        CONSTRAINT CK_sale_amount CHECK (amount >= 0),
        CONSTRAINT CK_sale_payment_status CHECK (payment_status IN ('PENDIENTE','PAGADO','ANULADO')),
        CONSTRAINT FK_sale_student FOREIGN KEY (student_id)
            REFERENCES dbo.student(student_id)
    );
END;
GO

/* 21. DETALLE DE VENTA */
IF OBJECT_ID(N'dbo.sale_detail', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.sale_detail
    (
        sale_detail_id INT IDENTITY(1,1) NOT NULL
            CONSTRAINT PK_sale_detail PRIMARY KEY,
        sale_id INT NOT NULL,
        product_id INT NULL,
        concept NVARCHAR(200) NOT NULL,
        quantity INT NOT NULL CONSTRAINT DF_sale_detail_quantity DEFAULT (1),
        unit_price DECIMAL(10,2) NOT NULL,
        subtotal AS (quantity * unit_price) PERSISTED,
        CONSTRAINT CK_sale_detail_quantity CHECK (quantity > 0),
        CONSTRAINT CK_sale_detail_price CHECK (unit_price >= 0),
        CONSTRAINT FK_sale_detail_sale FOREIGN KEY (sale_id)
            REFERENCES dbo.sale(sale_id),
        CONSTRAINT FK_sale_detail_product FOREIGN KEY (product_id)
            REFERENCES dbo.product(product_id)
    );
END;
GO

/* 22. MENSAJES DE CONTACTO */
IF OBJECT_ID(N'dbo.contact_message', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.contact_message
    (
        contact_message_id INT IDENTITY(1,1) NOT NULL
            CONSTRAINT PK_contact_message PRIMARY KEY,
        full_name NVARCHAR(150) NOT NULL,
        email NVARCHAR(150) NOT NULL,
        subject NVARCHAR(200) NOT NULL,
        message NVARCHAR(MAX) NOT NULL,
        sent_at DATETIME2 NOT NULL CONSTRAINT DF_contact_message_sent_at DEFAULT (SYSDATETIME()),
        status VARCHAR(20) NOT NULL CONSTRAINT DF_contact_message_status DEFAULT ('NUEVO'),
        created_at DATETIME2 NOT NULL CONSTRAINT DF_contact_message_created_at DEFAULT (SYSDATETIME()),
        updated_at DATETIME2 NULL,
        deleted_at DATETIME2 NULL,
        restored_at DATETIME2 NULL
    );
END;
GO

/* ================================================================
   3. CREAR SECCIONES A Y B PARA LOS 14 GRADOS INDICADOS
   Se ejecuta solo si existe el periodo academico ID = 1.
   No duplica secciones ya registradas.
   ================================================================ */
IF EXISTS (SELECT 1 FROM dbo.academic_period WHERE academic_period_id = 1)
BEGIN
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
        L.section_name,
        G.grade_id,
        1,
        NULL,
        30,
        'MANANA',
        'ACTIVE'
    FROM (VALUES
        (65),(66),(67),(68),(69),(70),(71),
        (72),(73),(1),(2),(74),(75),(76)
    ) AS G(grade_id)
    INNER JOIN dbo.grade_level AS GL
        ON GL.grade_id = G.grade_id
    CROSS JOIN (VALUES (N'A'),(N'B')) AS L(section_name)
    WHERE NOT EXISTS
    (
        SELECT 1
        FROM dbo.section AS S
        WHERE S.grade_id = G.grade_id
          AND S.academic_period_id = 1
          AND UPPER(LTRIM(RTRIM(S.section_name))) = L.section_name
    );
END
ELSE
BEGIN
    PRINT 'No se crearon secciones: primero registre academic_period_id = 1.';
END;
GO

/* ================================================================
   4. VERIFICACION DE TODAS LAS TABLAS
   ================================================================ */
PRINT '========== TABLAS REGISTRADAS EN dbo ==========';
SELECT
    s.name AS esquema,
    t.name AS tabla,
    SUM(p.rows) AS cantidad_registros
FROM sys.tables AS t
INNER JOIN sys.schemas AS s
    ON s.schema_id = t.schema_id
LEFT JOIN sys.partitions AS p
    ON p.object_id = t.object_id
   AND p.index_id IN (0,1)
WHERE s.name = 'dbo'
GROUP BY s.name, t.name
ORDER BY t.name;
GO

PRINT '========== ESTRUCTURA DE COLUMNAS ==========';
SELECT
    TABLE_NAME AS tabla,
    ORDINAL_POSITION AS orden,
    COLUMN_NAME AS columna,
    DATA_TYPE AS tipo_dato,
    CHARACTER_MAXIMUM_LENGTH AS longitud,
    IS_NULLABLE AS permite_null
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = 'dbo'
ORDER BY TABLE_NAME, ORDINAL_POSITION;
GO

/* ================================================================
   5. SELECT DE TODAS LAS TABLAS PARA REVISION MANUAL
   Cada SELECT devuelve los registros de su tabla.
   ================================================================ */

SELECT * FROM dbo.academic_period ORDER BY academic_period_id;
GO
SELECT * FROM dbo.grade_level ORDER BY grade_id;
GO
SELECT * FROM dbo.classroom ORDER BY classroom_id;
GO
SELECT * FROM dbo.teacher ORDER BY teacher_id;
GO
SELECT * FROM dbo.section ORDER BY section_id;
GO
SELECT * FROM dbo.guardian ORDER BY guardian_id;
GO
SELECT * FROM dbo.student ORDER BY student_id;
GO
SELECT * FROM dbo.student_guardian ORDER BY student_id, guardian_id;
GO
SELECT * FROM dbo.users ORDER BY user_id;
GO
SELECT * FROM dbo.course ORDER BY course_id;
GO
SELECT * FROM dbo.course_grade ORDER BY course_id, grade_id;
GO
SELECT * FROM dbo.competency ORDER BY competency_id;
GO
SELECT * FROM dbo.aula ORDER BY aula_id;
GO
SELECT * FROM dbo.enrollment ORDER BY enrollment_id;
GO
SELECT * FROM dbo.section_course ORDER BY section_course_id;
GO
SELECT * FROM dbo.assessment ORDER BY assessment_id;
GO
SELECT * FROM dbo.grade_record ORDER BY grade_record_id;
GO
SELECT * FROM dbo.attendance ORDER BY attendance_id;
GO
SELECT * FROM dbo.product ORDER BY product_id;
GO
SELECT * FROM dbo.sale ORDER BY sale_id;
GO
SELECT * FROM dbo.sale_detail ORDER BY sale_detail_id;
GO
SELECT * FROM dbo.contact_message ORDER BY contact_message_id;
GO

PRINT 'SCRIPT FINALIZADO. REVISE LOS RESULTADOS DE LOS SELECT.';
GO
