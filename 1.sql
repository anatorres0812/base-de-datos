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
   La tabla dbo.student de una base EXISTENTE no se convierte automáticamente
   de IDENTITY a SEQUENCE por este script; requiere migración separada.
   ================================================================ */

IF DB_ID(N'GestionAcademica') IS NULL
BEGIN
    EXEC(N'CREATE DATABASE GestionAcademica');
END;
GO

USE GestionAcademica;
GO

/*
   VALIDACION CRITICA DE STUDENT:
   La aplicacion Java utiliza dbo.student_id_seq (GenerationType.SEQUENCE).
   Si dbo.student ya existe como IDENTITY, este script se detiene SIN borrar
   ni modificar estudiantes. Ejecuta primero la migracion segura aparte.
*/
IF OBJECT_ID(N'dbo.student', N'U') IS NOT NULL
   AND COLUMNPROPERTY(OBJECT_ID(N'dbo.student'), N'student_id', 'IsIdentity') = 1
BEGIN
    THROW 51001,
      'dbo.student.student_id sigue siendo IDENTITY. No se modifico nada. Migra la tabla conservando sus datos antes de ejecutar este script.',
      1;
END;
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

/* 7. ESTUDIANTES
   IMPORTANTE: Student.java utiliza GenerationType.SEQUENCE y solicita
   dbo.student_id_seq. Por eso student_id NO debe ser IDENTITY.
   La secuencia se crea antes de la tabla y también sirve como DEFAULT
   para inserciones SQL que no proporcionen student_id.
*/
IF NOT EXISTS (
    SELECT 1
    FROM sys.sequences
    WHERE name = N'student_id_seq'
      AND schema_id = SCHEMA_ID(N'dbo')
)
BEGIN
    CREATE SEQUENCE dbo.student_id_seq
        AS INT
        START WITH 1
        INCREMENT BY 1;
END;
GO

IF OBJECT_ID(N'dbo.student', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.student
    (
        student_id INT NOT NULL
            CONSTRAINT DF_student_student_id DEFAULT (NEXT VALUE FOR dbo.student_id_seq)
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
   3. SECUENCIA STUDENT: CREAR / ALINEAR SIN REINICIAR A 1
   ================================================================ */
DECLARE @nextStudentId BIGINT;
DECLARE @sql NVARCHAR(4000);

SELECT @nextStudentId = ISNULL(MAX(CONVERT(BIGINT, student_id)), 0) + 1
FROM dbo.student;

IF NOT EXISTS (
    SELECT 1 FROM sys.sequences
    WHERE name = N'student_id_seq' AND schema_id = SCHEMA_ID(N'dbo')
)
BEGIN
    SET @sql = N'CREATE SEQUENCE dbo.student_id_seq AS INT START WITH '
             + CONVERT(NVARCHAR(30), @nextStudentId)
             + N' INCREMENT BY 1;';
    EXEC sys.sp_executesql @sql;
END
ELSE
BEGIN
    -- Asegura que el próximo ID no choque con estudiantes ya guardados.
    SET @sql = N'ALTER SEQUENCE dbo.student_id_seq RESTART WITH '
             + CONVERT(NVARCHAR(30), @nextStudentId) + N';';
    EXEC sys.sp_executesql @sql;
END;
GO

/* ================================================================
   4. VISTAS PARA ALIMENTAR LOS SELECTS DE ANGULAR
   Consultar estas vistas desde endpoints Java; no contienen datos ficticios.
   ================================================================ */

CREATE OR ALTER VIEW dbo.vw_profesores_activos
AS
SELECT
    teacher_id,
    document_type,
    document_number,
    first_name,
    last_name,
    CONCAT(first_name, N' ', last_name) AS full_name,
    specialty,
    education_level,
    phone,
    email,
    status
FROM dbo.teacher
WHERE UPPER(status) IN ('ACTIVO', 'ACTIVE');
GO

CREATE OR ALTER VIEW dbo.vw_grados_activos
AS
SELECT
    grade_id,
    grade_name,
    education_level,
    description,
    grade_order,
    status
FROM dbo.grade_level
WHERE UPPER(status) IN ('ACTIVO', 'ACTIVE');
GO

CREATE OR ALTER VIEW dbo.vw_secciones_activas
AS
SELECT
    s.section_id,
    s.section_name,
    s.grade_id,
    g.grade_name,
    g.education_level,
    s.academic_period_id,
    p.period_name,
    s.classroom_id,
    s.capacity,
    s.shift,
    s.status
FROM dbo.section AS s
INNER JOIN dbo.grade_level AS g ON g.grade_id = s.grade_id
LEFT JOIN dbo.academic_period AS p ON p.academic_period_id = s.academic_period_id
WHERE UPPER(s.status) IN ('ACTIVO', 'ACTIVE');
GO

CREATE OR ALTER VIEW dbo.vw_cursos_activos
AS
SELECT
    c.course_id,
    c.code,
    c.course_name,
    c.description,
    c.education_level,
    c.weekly_hours,
    c.teacher_id,
    CONCAT(t.first_name, N' ', t.last_name) AS teacher_name,
    c.status
FROM dbo.course AS c
LEFT JOIN dbo.teacher AS t ON t.teacher_id = c.teacher_id
WHERE UPPER(c.status) IN ('ACTIVO', 'ACTIVE');
GO

CREATE OR ALTER VIEW dbo.vw_periodos_academicos_activos
AS
SELECT
    academic_period_id,
    period_name,
    academic_year,
    start_date,
    end_date,
    is_active,
    status
FROM dbo.academic_period
WHERE is_active = 1
  AND UPPER(status) IN ('ACTIVO', 'ACTIVE');
GO

CREATE OR ALTER VIEW dbo.vw_aulas
AS
SELECT
    a.aula_id,
    a.code,
    a.name,
    a.education_level,
    a.grado_id AS grade_id,
    g.grade_name,
    a.seccion_id AS section_id,
    s.section_name,
    a.academic_year,
    a.capacity,
    a.profesor_id AS teacher_id,
    CONCAT(t.first_name, N' ', t.last_name) AS profesor_tutor,
    t.email AS profesor_email,
    a.status,
    a.created_at,
    a.updated_at
FROM dbo.aula AS a
INNER JOIN dbo.grade_level AS g ON g.grade_id = a.grado_id
INNER JOIN dbo.section AS s ON s.section_id = a.seccion_id
LEFT JOIN dbo.teacher AS t ON t.teacher_id = a.profesor_id;
GO

CREATE OR ALTER VIEW dbo.vw_competencias_activas
AS
SELECT
    cp.competency_id,
    cp.code,
    cp.competency_name,
    cp.description,
    cp.education_level,
    cp.course_id,
    c.code AS course_code,
    c.course_name,
    cp.status
FROM dbo.competency AS cp
INNER JOIN dbo.course AS c ON c.course_id = cp.course_id
WHERE UPPER(cp.status) IN ('ACTIVO', 'ACTIVE');
GO

CREATE OR ALTER VIEW dbo.vw_matriculas_activas
AS
SELECT
    e.enrollment_id,
    e.student_id,
    st.student_code,
    st.document_type,
    st.document_number,
    st.first_name,
    st.last_name,
    CONCAT(st.first_name, N' ', st.last_name) AS student_name,
    e.grade_id,
    g.grade_name,
    e.section_id,
    s.section_name,
    e.academic_period_id,
    p.period_name,
    e.academic_year,
    e.enrollment_date,
    e.status
FROM dbo.enrollment AS e
INNER JOIN dbo.student AS st ON st.student_id = e.student_id
INNER JOIN dbo.grade_level AS g ON g.grade_id = e.grade_id
INNER JOIN dbo.section AS s ON s.section_id = e.section_id
INNER JOIN dbo.academic_period AS p ON p.academic_period_id = e.academic_period_id
WHERE e.status IN ('PENDIENTE', 'MATRICULADO')
  AND UPPER(st.status) IN ('ACTIVO', 'ACTIVE');
GO

CREATE OR ALTER VIEW dbo.vw_estudiantes_apoderados
AS
SELECT
    st.student_id,
    st.student_code,
    st.document_type AS student_document_type,
    st.document_number AS student_document_number,
    st.first_name AS student_first_name,
    st.last_name AS student_last_name,
    st.birth_date,
    st.gender,
    st.status AS student_status,
    gu.guardian_id,
    gu.document_type AS guardian_document_type,
    gu.document_number AS guardian_document_number,
    gu.first_name AS guardian_first_name,
    gu.last_name AS guardian_last_name,
    gu.phone AS guardian_phone,
    gu.email AS guardian_email,
    sg.relationship,
    sg.is_primary
FROM dbo.student AS st
LEFT JOIN dbo.student_guardian AS sg ON sg.student_id = st.student_id
LEFT JOIN dbo.guardian AS gu ON gu.guardian_id = sg.guardian_id;
GO

CREATE OR ALTER VIEW dbo.vw_notas_detalle
AS
SELECT
    gr.grade_record_id,
    gr.score,
    gr.notes,
    gr.registration_date,
    gr.recorded_at,
    e.enrollment_id,
    st.student_id,
    st.student_code,
    CONCAT(st.first_name, N' ', st.last_name) AS student_name,
    g.grade_id,
    g.grade_name,
    s.section_id,
    s.section_name,
    c.course_id,
    c.course_name,
    cp.competency_id,
    cp.code AS competency_code,
    cp.competency_name,
    ap.academic_period_id,
    ap.period_name,
    ap.academic_year,
    t.teacher_id,
    CONCAT(t.first_name, N' ', t.last_name) AS teacher_name
FROM dbo.grade_record AS gr
INNER JOIN dbo.enrollment AS e ON e.enrollment_id = gr.enrollment_id
INNER JOIN dbo.student AS st ON st.student_id = e.student_id
INNER JOIN dbo.grade_level AS g ON g.grade_id = e.grade_id
INNER JOIN dbo.section AS s ON s.section_id = e.section_id
INNER JOIN dbo.course AS c ON c.course_id = gr.course_id
INNER JOIN dbo.competency AS cp ON cp.competency_id = gr.competency_id
INNER JOIN dbo.academic_period AS ap ON ap.academic_period_id = gr.academic_period_id
INNER JOIN dbo.teacher AS t ON t.teacher_id = gr.teacher_id;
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











