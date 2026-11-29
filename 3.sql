/* ============================================================
   SISTEMA DE GESTION ACADEMICA - IEP 20973
   SCRIPT 02: RESTRICCIONES Y PRUEBAS
   BASE DE DATOS: GestionAcademica
   MOTOR: SQL SERVER 2022
   ============================================================ */

USE GestionAcademica;
GO

SET NOCOUNT ON;
GO

/* ============================================================
   1. CLAVES PRIMARIAS (PRIMARY KEY)
   Identifican de manera unica cada registro.
   ============================================================ */

PRINT '1. CLAVES PRIMARIAS';

SELECT
    t.name AS tabla,
    kc.name AS clave_primaria,
    c.name AS columna
FROM sys.key_constraints AS kc
INNER JOIN sys.tables AS t
    ON t.object_id = kc.parent_object_id
INNER JOIN sys.index_columns AS ic
    ON ic.object_id = kc.parent_object_id
   AND ic.index_id = kc.unique_index_id
INNER JOIN sys.columns AS c
    ON c.object_id = ic.object_id
   AND c.column_id = ic.column_id
WHERE kc.type = 'PK'
ORDER BY t.name, ic.key_ordinal;
GO

/* ============================================================
   2. CLAVES FORANEAS (FOREIGN KEY)
   Garantizan la integridad entre tablas relacionadas.
   ============================================================ */

PRINT '2. CLAVES FORANEAS';

SELECT
    fk.name AS clave_foranea,
    OBJECT_NAME(fk.parent_object_id) AS tabla,
    OBJECT_NAME(fk.referenced_object_id) AS tabla_referenciada,
    fk.is_disabled AS deshabilitada,
    fk.is_not_trusted AS no_verificada
FROM sys.foreign_keys AS fk
ORDER BY tabla, clave_foranea;
GO

/* ============================================================
   3. RESTRICCIONES UNIQUE
   Evitan duplicidad en los valores definidos como unicos.
   ============================================================ */

PRINT '3. RESTRICCIONES E INDICES UNIQUE';

SELECT
    t.name AS tabla,
    i.name AS restriccion_o_indice_unique,
    i.type_desc AS tipo,
    i.is_primary_key AS es_clave_primaria,
    i.is_unique AS es_unico
FROM sys.indexes AS i
INNER JOIN sys.tables AS t
    ON t.object_id = i.object_id
WHERE i.is_unique = 1
  AND i.is_primary_key = 0
ORDER BY t.name, i.name;
GO

/* ============================================================
   4. RESTRICCIONES CHECK
   Validan que los datos cumplan condiciones establecidas.
   ============================================================ */

PRINT '4. RESTRICCIONES CHECK';

SELECT
    OBJECT_NAME(parent_object_id) AS tabla,
    name AS restriccion_check,
    definition AS condicion,
    is_disabled AS deshabilitada
FROM sys.check_constraints
ORDER BY tabla, name;
GO

/* ============================================================
   5. VALORES PREDETERMINADOS DEFAULT
   Asignan valores automaticamente cuando no se especifican.
   ============================================================ */

PRINT '5. RESTRICCIONES DEFAULT';

SELECT
    OBJECT_NAME(parent_object_id) AS tabla,
    name AS restriccion_default,
    COL_NAME(parent_object_id, parent_column_id) AS columna,
    definition AS valor_predeterminado
FROM sys.default_constraints
ORDER BY tabla, columna;
GO

/* ============================================================
   6. VERIFICAR RESTRICCIONES DE TODA LA BASE DE DATOS
   DBCC CHECKCONSTRAINTS comprueba las restricciones existentes.
   ============================================================ */

PRINT '6. VERIFICACION DE RESTRICCIONES';

DBCC CHECKCONSTRAINTS WITH ALL_CONSTRAINTS;
GO

/* ============================================================
   7. EJEMPLOS DE RESTRICCIONES DEL SISTEMA

   CHECK:
   - student.gender: M, F u O.
   - classroom.capacity: mayor que cero.
   - enrollment.status: estados permitidos.
   - attendance.attendance_status: estados permitidos.
   - grade_record.score: no puede ser negativo.

   UNIQUE:
   - student.document_type + document_number.
   - teacher.document_type + document_number.
   - teacher.email.
   - classroom.code.
   - course.code.
   - competency.code.

   PRIMARY KEY:
   - Identificador principal de cada tabla.

   FOREIGN KEY:
   - Relaciona registros dependientes con sus tablas padre.
   ============================================================ */

PRINT 'FIN DEL SCRIPT 02: RESTRICCIONES Y PRUEBAS';
GO