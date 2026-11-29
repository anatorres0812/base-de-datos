/* ============================================================
   SISTEMA DE GESTION ACADEMICA - IEP 20973
   SCRIPT 03: CRUD Y CONSULTAS JOIN
   BASE DE DATOS: GestionAcademica
   MOTOR: SQL SERVER 2022
   ============================================================ */

USE GestionAcademica;
GO

SET NOCOUNT ON;
GO

/* ============================================================
   PARTE 1. CRUD
   CREATE - READ - UPDATE - DELETE

   Se utiliza dbo.student como tabla de demostracion.
   Los cambios se revierten al terminar la prueba.
   ============================================================ */

BEGIN TRY

    BEGIN TRANSACTION;

    DECLARE @student_id INT;

    /* --------------------------------------------------------
       1. CREATE - INSERTAR UN ESTUDIANTE
       -------------------------------------------------------- */

    PRINT '1. CREATE - REGISTRAR ESTUDIANTE';

    INSERT INTO dbo.student
    (
        document_type,
        document_number,
        first_name,
        last_name,
        birth_date,
        gender
    )
    VALUES
    (
        'DNI',
        '99999991',
        'ESTUDIANTE',
        'PRUEBA CRUD',
        '2010-05-15',
        'M'
    );

    SET @student_id = SCOPE_IDENTITY();

    PRINT 'ESTUDIANTE INSERTADO CORRECTAMENTE';

    /* --------------------------------------------------------
       2. READ - CONSULTAR EL ESTUDIANTE
       -------------------------------------------------------- */

    PRINT '2. READ - CONSULTAR ESTUDIANTE';

    SELECT
        student_id,
        document_type,
        document_number,
        first_name,
        last_name,
        birth_date,
        gender,
        status
    FROM dbo.student
    WHERE student_id = @student_id;

    /* --------------------------------------------------------
       3. UPDATE - ACTUALIZAR EL ESTUDIANTE
       -------------------------------------------------------- */

    PRINT '3. UPDATE - ACTUALIZAR ESTUDIANTE';

    UPDATE dbo.student
    SET
        first_name = 'ESTUDIANTE ACTUALIZADO',
        last_name = 'PRUEBA CRUD',
        updated_at = SYSDATETIME()
    WHERE student_id = @student_id;

    SELECT
        student_id,
        first_name,
        last_name,
        updated_at
    FROM dbo.student
    WHERE student_id = @student_id;

    /* --------------------------------------------------------
       4. DELETE - ELIMINAR EL ESTUDIANTE
       -------------------------------------------------------- */

    PRINT '4. DELETE - ELIMINAR ESTUDIANTE';

    DELETE FROM dbo.student
    WHERE student_id = @student_id;

    SELECT
        student_id,
        first_name,
        last_name
    FROM dbo.student
    WHERE student_id = @student_id;

    PRINT 'EL REGISTRO FUE ELIMINADO DENTRO DE LA TRANSACCION';

    /* --------------------------------------------------------
       5. ROLLBACK - REVERTIR LOS CAMBIOS DE LA PRUEBA
       -------------------------------------------------------- */

    ROLLBACK TRANSACTION;

    PRINT 'TRANSACCION REVERTIDA: NO SE CONSERVARON CAMBIOS';

END TRY
BEGIN CATCH

    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;

    PRINT 'ERROR EN LA PRUEBA CRUD';
    PRINT ERROR_MESSAGE();

END CATCH;
GO


/* ============================================================
   PARTE 2. CONSULTAS JOIN
   Consultas entre tablas maestras y transaccionales.
   ============================================================ */


/* ------------------------------------------------------------
   6. INNER JOIN
   ESTUDIANTES CON SUS MATRICULAS, SECCIONES,
   GRADOS Y PERIODOS ACADEMICOS.
   ------------------------------------------------------------ */

PRINT '6. INNER JOIN - ESTUDIANTES Y MATRICULAS';

SELECT
    st.student_id,
    st.document_number,
    st.first_name,
    st.last_name,
    e.enrollment_id,
    e.enrollment_date,
    e.status AS enrollment_status,
    sec.section_name,
    gl.grade_name,
    ap.period_name,
    ap.academic_year
FROM dbo.student AS st
INNER JOIN dbo.enrollment AS e
    ON st.student_id = e.student_id
INNER JOIN dbo.section AS sec
    ON e.section_id = sec.section_id
INNER JOIN dbo.grade_level AS gl
    ON e.grade_id = gl.grade_id
INNER JOIN dbo.academic_period AS ap
    ON e.academic_period_id = ap.academic_period_id
ORDER BY st.last_name, st.first_name;
GO


/* ------------------------------------------------------------
   7. LEFT JOIN
   TODOS LOS ESTUDIANTES, INCLUSO LOS QUE NO TIENEN MATRICULA.
   ------------------------------------------------------------ */

PRINT '7. LEFT JOIN - ESTUDIANTES Y MATRICULAS';

SELECT
    st.student_id,
    st.first_name,
    st.last_name,
    e.enrollment_id,
    e.enrollment_date,
    e.status AS enrollment_status
FROM dbo.student AS st
LEFT JOIN dbo.enrollment AS e
    ON st.student_id = e.student_id
ORDER BY st.last_name, st.first_name;
GO


/* ------------------------------------------------------------
   8. INNER JOIN
   ESTUDIANTES Y SUS APODERADOS.
   ------------------------------------------------------------ */

PRINT '8. INNER JOIN - ESTUDIANTES Y APODERADOS';

SELECT
    st.student_id,
    st.first_name AS student_first_name,
    st.last_name AS student_last_name,
    g.guardian_id,
    g.first_name AS guardian_first_name,
    g.last_name AS guardian_last_name,
    sg.relationship,
    sg.is_primary
FROM dbo.student AS st
INNER JOIN dbo.student_guardian AS sg
    ON st.student_id = sg.student_id
INNER JOIN dbo.guardian AS g
    ON sg.guardian_id = g.guardian_id
ORDER BY st.last_name, g.last_name;
GO


/* ------------------------------------------------------------
   9. INNER JOIN
   REGISTRO DE NOTAS CON ESTUDIANTE, CURSO,
   COMPETENCIA Y DOCENTE.
   ------------------------------------------------------------ */

PRINT '9. INNER JOIN - NOTAS Y DATOS ACADEMICOS';

SELECT
    gr.grade_record_id,
    st.student_id,
    st.first_name,
    st.last_name,
    c.course_name,
    cp.competency_name,
    t.first_name AS teacher_first_name,
    t.last_name AS teacher_last_name,
    gr.score,
    gr.registration_date
FROM dbo.grade_record AS gr
INNER JOIN dbo.enrollment AS e
    ON gr.enrollment_id = e.enrollment_id
INNER JOIN dbo.student AS st
    ON e.student_id = st.student_id
INNER JOIN dbo.course AS c
    ON gr.course_id = c.course_id
INNER JOIN dbo.competency AS cp
    ON gr.competency_id = cp.competency_id
INNER JOIN dbo.teacher AS t
    ON gr.teacher_id = t.teacher_id
ORDER BY st.last_name, c.course_name;
GO


/* ------------------------------------------------------------
   10. INNER JOIN
   REGISTRO DE ASISTENCIAS CON ESTUDIANTE Y MATRICULA.
   ------------------------------------------------------------ */

PRINT '10. INNER JOIN - ASISTENCIAS';

SELECT
    att.attendance_id,
    st.student_id,
    st.first_name,
    st.last_name,
    e.enrollment_id,
    att.attendance_date,
    att.attendance_status,
    att.observation
FROM dbo.attendance AS att
INNER JOIN dbo.enrollment AS e
    ON att.enrollment_id = e.enrollment_id
INNER JOIN dbo.student AS st
    ON e.student_id = st.student_id
ORDER BY att.attendance_date DESC;
GO


/* ------------------------------------------------------------
   11. INNER JOIN
   CURSOS, DOCENTES, SECCIONES Y GRADOS.
   ------------------------------------------------------------ */

PRINT '11. INNER JOIN - CURSOS Y DOCENTES';

SELECT
    sc.section_course_id,
    c.course_name,
    t.first_name AS teacher_first_name,
    t.last_name AS teacher_last_name,
    sec.section_name,
    gl.grade_name,
    sc.status
FROM dbo.section_course AS sc
INNER JOIN dbo.course AS c
    ON sc.course_id = c.course_id
INNER JOIN dbo.teacher AS t
    ON sc.teacher_id = t.teacher_id
INNER JOIN dbo.section AS sec
    ON sc.section_id = sec.section_id
INNER JOIN dbo.grade_level AS gl
    ON sec.grade_id = gl.grade_id
ORDER BY c.course_name, sec.section_name;
GO


/* ------------------------------------------------------------
   12. GROUP BY
   CANTIDAD DE ESTUDIANTES MATRICULADOS POR GRADO.
   ------------------------------------------------------------ */

PRINT '12. GROUP BY - MATRICULAS POR GRADO';

SELECT
    gl.grade_id,
    gl.grade_name,
    COUNT(e.enrollment_id) AS total_enrollments
FROM dbo.grade_level AS gl
LEFT JOIN dbo.enrollment AS e
    ON gl.grade_id = e.grade_id
GROUP BY
    gl.grade_id,
    gl.grade_name
ORDER BY gl.grade_id;
GO


/* ------------------------------------------------------------
   13. GROUP BY
   CANTIDAD DE ASISTENCIAS POR ESTADO.
   ------------------------------------------------------------ */

PRINT '13. GROUP BY - ASISTENCIAS POR ESTADO';

SELECT
    attendance_status,
    COUNT(*) AS total_attendances
FROM dbo.attendance
GROUP BY attendance_status
ORDER BY attendance_status;
GO


/* ------------------------------------------------------------
   14. VERIFICACION GENERAL DE REGISTROS
   ------------------------------------------------------------ */

PRINT '14. TOTAL DE REGISTROS POR TABLA';

SELECT 'student' AS tabla, COUNT(*) AS total FROM dbo.student
UNION ALL
SELECT 'guardian', COUNT(*) FROM dbo.guardian
UNION ALL
SELECT 'teacher', COUNT(*) FROM dbo.teacher
UNION ALL
SELECT 'course', COUNT(*) FROM dbo.course
UNION ALL
SELECT 'enrollment', COUNT(*) FROM dbo.enrollment
UNION ALL
SELECT 'section', COUNT(*) FROM dbo.section
UNION ALL
SELECT 'grade_record', COUNT(*) FROM dbo.grade_record
UNION ALL
SELECT 'attendance', COUNT(*) FROM dbo.attendance
ORDER BY tabla;
GO

PRINT 'FIN DEL SCRIPT 03: CRUD Y JOINS';
GO