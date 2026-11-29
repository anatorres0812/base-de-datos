/* ============================================================
   SISTEMA DE GESTION ACADEMICA - IEP 20973
   SCRIPT 01: RELACIONES Y CARDINALIDAD
   BASE DE DATOS: GestionAcademica
   MOTOR: SQL SERVER 2022
   ============================================================ */

USE GestionAcademica;
GO

SET NOCOUNT ON;
GO

/* ============================================================
   1. RELACIONES ENTRE TABLAS
   Se muestran las claves foraneas existentes.
   ============================================================ */

PRINT '1. RELACIONES Y CLAVES FORANEAS';

SELECT
    fk.name AS nombre_relacion,
    OBJECT_SCHEMA_NAME(fk.parent_object_id) AS esquema_hijo,
    OBJECT_NAME(fk.parent_object_id) AS tabla_hija,
    COL_NAME(
        fkc.parent_object_id,
        fkc.parent_column_id
    ) AS columna_hija,
    OBJECT_SCHEMA_NAME(fk.referenced_object_id) AS esquema_padre,
    OBJECT_NAME(fk.referenced_object_id) AS tabla_padre,
    COL_NAME(
        fkc.referenced_object_id,
        fkc.referenced_column_id
    ) AS columna_padre
FROM sys.foreign_keys AS fk
INNER JOIN sys.foreign_key_columns AS fkc
    ON fk.object_id = fkc.constraint_object_id
ORDER BY tabla_padre, tabla_hija;
GO

/* ============================================================
   2. CARDINALIDAD DE LAS RELACIONES
   Una FK no unica representa normalmente N:1 desde la hija
   hacia la tabla padre.
   Una FK unica representa 1:1 desde la hija hacia la padre.
   ============================================================ */

PRINT '2. CARDINALIDAD DE LAS RELACIONES';

SELECT
    OBJECT_NAME(fk.parent_object_id) AS tabla_hija,
    OBJECT_NAME(fk.referenced_object_id) AS tabla_padre,
    fk.name AS relacion,
    CASE
        WHEN EXISTS (
            SELECT 1
            FROM sys.indexes AS i
            INNER JOIN sys.index_columns AS ic
                ON i.object_id = ic.object_id
               AND i.index_id = ic.index_id
            WHERE i.object_id = fk.parent_object_id
              AND i.is_unique = 1
              AND ic.column_id IN (
                    SELECT parent_column_id
                    FROM sys.foreign_key_columns
                    WHERE constraint_object_id = fk.object_id
              )
            GROUP BY i.index_id
            HAVING COUNT(*) = (
                SELECT COUNT(*)
                FROM sys.foreign_key_columns
                WHERE constraint_object_id = fk.object_id
            )
        )
        THEN '1:1'
        ELSE 'N:1'
    END AS cardinalidad_desde_hija
FROM sys.foreign_keys AS fk
ORDER BY tabla_padre, tabla_hija;
GO

/* ============================================================
   3. RELACIONES PRINCIPALES DEL SISTEMA
   ============================================================ */

/*
   RELACIONES 1:N

   academic_period  -> section
   grade_level      -> section
   classroom        -> section
   teacher          -> course
   student          -> enrollment
   section          -> enrollment
   grade_level      -> enrollment
   academic_period  -> enrollment
   course           -> competency
   section          -> section_course
   course           -> section_course
   teacher          -> section_course
   enrollment       -> grade_record
   enrollment       -> attendance
   student          -> sale
   sale             -> sale_detail
   product          -> sale_detail

   RELACIONES N:M

   student <-> guardian:
       tabla intermedia student_guardian

   course <-> grade_level:
       tabla intermedia course_grade

   course <-> section:
       tabla intermedia section_course
       (ademas registra al docente asignado)
*/

/* ============================================================
   4. VERIFICAR LAS TABLAS INTERMEDIAS N:M
   ============================================================ */

PRINT '4. TABLAS INTERMEDIAS PARA RELACIONES N:M';

SELECT
    t.name AS tabla_intermedia,
    COUNT(fk.object_id) AS cantidad_de_claves_foraneas
FROM sys.tables AS t
LEFT JOIN sys.foreign_keys AS fk
    ON fk.parent_object_id = t.object_id
WHERE t.name IN (
    'student_guardian',
    'course_grade',
    'section_course'
)
GROUP BY t.name
ORDER BY t.name;
GO

/* ============================================================
   5. VERIFICAR INTEGRIDAD REFERENCIAL
   Busca registros hijos que no tengan registro padre.
   ============================================================ */

PRINT '5. ESTADO DE LAS CLAVES FORANEAS';

SELECT
    name AS nombre_clave_foranea,
    OBJECT_NAME(parent_object_id) AS tabla_hija,
    OBJECT_NAME(referenced_object_id) AS tabla_padre,
    is_disabled AS deshabilitada,
    is_not_trusted AS no_verificada
FROM sys.foreign_keys
ORDER BY tabla_hija, name;
GO

PRINT 'FIN DEL SCRIPT 01: RELACIONES Y CARDINALIDAD';
GO