-- Para realizar el ejericio usé ORACLE CLOUD

-- =========
-- CASO 1
-- =========

------------------------------------------------------
-- EJECUTAR LA SIGUIENTE SECCION CON EL USUARIO ADMIN
------------------------------------------------------

/*
Creacion de usuarios
*/

-- Creacion del usuario PRY2205_USER1
CREATE USER PRY2205_USER1
IDENTIFIED BY "PasswordUser1"
DEFAULT TABLESPACE DATA
TEMPORARY TABLESPACE TEMP
QUOTA UNLIMITED ON DATA;

-- La siguiente linea permite al usuario PRY2205_USER1 establecer una conexion a la base de datos
GRANT CREATE SESSION TO PRY2205_USER1;

-- Creacion del usuario PRY2205_USER2
CREATE USER PRY2205_USER2
IDENTIFIED BY "PasswordUser2"
DEFAULT TABLESPACE DATA
TEMPORARY TABLESPACE TEMP
QUOTA UNLIMITED ON DATA;

-- La siguiente linea permite al usuario PRY2205_USER2 establecer una conexion a la base de datos
GRANT CREATE SESSION TO PRY2205_USER2;

/*
Creacion y asignacion de roles
*/

-- Creacion del rol PRY2205_ROL_D
CREATE ROLE PRY2205_ROL_D;
-- Asignacion de privilegios
GRANT CREATE TABLE TO PRY2205_ROL_D; -- Privilegio para crear tablas
GRANT CREATE VIEW TO PRY2205_ROL_D; -- Privilegio para crear vistas
GRANT CREATE PUBLIC SYNONYM TO PRY2205_ROL_D; -- Privilegio para crear sinonimos publicos
GRANT CREATE SYNONYM TO PRY2205_ROL_D; -- Privilegio para crear sinonimos privados
-- Se asigna el rol PRY2205_ROL_D al usuario PRY2205_USER1
GRANT PRY2205_ROL_D TO PRY2205_USER1;
ALTER USER PRY2205_USER1 DEFAULT ROLE PRY2205_ROL_D;

-- Creacion del rol PRY2205_ROL_P
CREATE ROLE PRY2205_ROL_P;
-- Asignacion de privilegios
GRANT CREATE SEQUENCE TO PRY2205_ROL_P; -- Privilegio para crear secuencias
GRANT CREATE TRIGGER TO PRY2205_ROL_P; -- Privilegio para crear disparadores (no se usa, pero se pide en las instrucciones del ejercicio)
GRANT CREATE TABLE TO PRY2205_ROL_P;-- Privilegio para crear tablas
--Se asigna el rol PRY2205_ROL_P al usuario PRY2205_USER2
GRANT PRY2205_ROL_P TO PRY2205_USER2;
ALTER USER PRY2205_USER2 DEFAULT ROLE PRY2205_ROL_P;

/*
Aca se deben establecer las conexiones a la base de datos usando los
usuarios PRY2205_USER1 y PRY2205_USER2
*/

--------------------------------------------------------------
-- EJECUTAR LA SIGUIENTE SECCION CON EL USUARIO PRY2205_USER1
--------------------------------------------------------------

/*
En este punto del programa se debe ejecutar el script adjunto en las instrucciones
para poblar las tablas. El script se debe ejecutar usando la conexion correspondiente
al usuario PRY2205_USER1
*/

-- Creacion de sinonimos privados para ser usados por el usuario PRY2205_USER1
-- en la creacion de la vista del caso 3
CREATE OR REPLACE SYNONYM SYN_ALUMNO FOR ALUMNO;
CREATE OR REPLACE SYNONYM SYN_CARRERA FOR CARRERA;
CREATE OR REPLACE SYNONYM SYN_REBAJA FOR REBAJA_MULTA;
CREATE OR REPLACE SYNONYM SYN_CARRERA FOR CARRERA;


-- Creacion de sinonimos publicos para ser usados por el usuario PRY2205_USER2
-- en la elaboracion de su informe
CREATE OR REPLACE PUBLIC SYNONYM SYN_LIBRO FOR LIBRO;
CREATE OR REPLACE PUBLIC SYNONYM SYN_PRESTAMO FOR PRESTAMO;
CREATE OR REPLACE PUBLIC SYNONYM SYN_EJEMPLAR FOR EJEMPLAR;


-- Se otorgan permisos de lectura de las tablas al rol PRY2205_ROL_P
-- para que el usuario PRY2205_USER2 pueda hacer SELECT se las tablas a traves
-- de los sinonimos publicos
GRANT SELECT ON PRY2205_USER1.LIBRO TO PRY2205_ROL_P;
GRANT SELECT ON PRY2205_USER1.PRESTAMO TO PRY2205_ROL_P;
GRANT SELECT ON PRY2205_USER1.EJEMPLAR TO PRY2205_ROL_P;


-- =========
-- CASO 2
-- =========

--------------------------------------------------------------
-- EJECUTAR LA SIGUIENTE SECCION CON EL USUARIO PRY2205_USER2
--------------------------------------------------------------

-- Creacion de la secuencia SEQ_CONTROL_STOCK para ser usada en la 
-- creacion de la tabla CONTROL_STOCK_LIBROS
CREATE SEQUENCE SEQ_CONTROL_STOCK
    START WITH 1
    INCREMENT BY 1;


-- Se crea la tabla CONTROL_STOCK_LIBROS a traves de una subconsulta
CREATE TABLE CONTROL_STOCK_LIBROS AS
SELECT 
    -- Se añade un ID de control usando la secuencia SEQ_CONTROL_STOCK
    SEQ_CONTROL_STOCK.NEXTVAL AS ID_CONTROL,
    SUBCONSULTA.* FROM
-- Subconsulta con la informacion de libros prestados y stock
(SELECT
    L.LIBROID AS LIBRO_ID, -- ID del libro
    L.NOMBRE_LIBRO AS NOMBRE_LIBRO, -- Nombre del libro
    COUNT(E.EJEMPLARID) AS TOTAL_EJEMPLARES, -- Total de ejemplares
    COUNT(P.PRESTAMOID) AS EN_PRESTAMO, -- Ejemplares en prestamo
    COUNT(E.EJEMPLARID) - COUNT(P.PRESTAMOID) AS DISPONIBLES, -- Ejemplares disponibles
    -- Porcentaje de ejemplares prestados (redondeado)
    ROUND(COUNT(P.PRESTAMOID) * 100 / COUNT(E.EJEMPLARID),2) AS PORCENTAJE_PRESTAMO, 
    (CASE
        WHEN (COUNT(E.EJEMPLARID) - COUNT(P.PRESTAMOID)) < 2 THEN 'N'
        ELSE 'S'
    END) AS STOCK_CRITICO -- Indicador de stock critico (se usa CASE)
-- La consulta se realiza desde la tabla LIBRO. Se une a las tablas EJEMPLAR
-- y PRESTAMO (se usa LEFT OUTER JOIN para contar los ejemplares no prestados).
-- Se usan los sinonimos de las respectivas tablas
FROM SYN_LIBRO L
    JOIN SYN_EJEMPLAR E ON L.LIBROID = E.LIBROID
    -- Solo se consideran los prestamos realizados hace dos años por los empleados de ID 190, 180 y 150
    LEFT OUTER JOIN SYN_PRESTAMO P 
        ON L.LIBROID = P.LIBROID AND P.EJEMPLARID = E.EJEMPLARID AND
        ((EXTRACT(YEAR FROM P.FECHA_INICIO) = EXTRACT(YEAR FROM SYSDATE) - 2) AND
        (P.EMPLEADOID IN (190, 180, 150)))
-- Solo se cuentan los libros que hayan sido prestados dos años antes del año
-- de ejecucion del programa por los empleados de ID 190, 180 y 150
-- Se usa subconsulta para filtrar los ID de libro
WHERE L.LIBROID IN (
    SELECT
        LIBROID
    FROM SYN_PRESTAMO
    WHERE (EXTRACT(YEAR FROM FECHA_INICIO) = EXTRACT(YEAR FROM SYSDATE) - 2)
    AND (EMPLEADOID IN (190, 180, 150))
    )
-- Los resultados se agrupan por libro
GROUP BY L.LIBROID, L.NOMBRE_LIBRO
-- Se ordenan por ID de libro
ORDER BY L.LIBROID) SUBCONSULTA;

-- Commit para guardar la tabla
COMMIT;

-- SELECT de la tabla CONTROL_STOCK_LIBROS para visualizar el informe generado
SELECT * FROM CONTROL_STOCK_LIBROS;


-- ========
-- CASO 3
-- ========

--------------------------------------------------------------
-- EJECUTAR LA SIGUIENTE SECCION CON EL USUARIO PRY2205_USER1
--------------------------------------------------------------

-- Se crea la vista VW_DETALLE_MULTAS a traves de una subconsulta
CREATE OR REPLACE VIEW VW_DETALLE_MULTAS AS
SELECT
    -- Datos de prestamos, alumno y multas
    P.PRESTAMOID AS ID_PRESTAMO,
    INITCAP(A.NOMBRE || ' ' || A.APATERNO) AS NOMBRE_ALUMNO,
    C.DESCRIPCION AS NOMBRE_CARRERA,
    P.LIBROID AS ID_LIBRO,
    TO_CHAR(L.PRECIO, '$999G999G999') AS VALOR_LIBRO,
    TO_CHAR(P.FECHA_TERMINO, 'DD/MM/YYYY') AS FECHA_TERMINO,
    TO_CHAR(P.FECHA_ENTREGA, 'DD/MM/YYYY') AS FECHA_ENTREGA,
    P.FECHA_ENTREGA - P.FECHA_TERMINO AS DIAS_ATRASO,
    -- Valor de la multa (redondeado y formateado)
    TO_CHAR(ROUND((P.FECHA_ENTREGA - P.FECHA_TERMINO) * 3 / 100 * L.PRECIO),'$999G999G999') AS VALOR_MULTA,
    -- Porcentaje de rebaja de la multa segun carrera (se usa NVL)
    NVL(R.PORC_REBAJA_MULTA / 100, 0) AS PORCENTAJE_REBAJA_MULTA,
    -- Valor rebajado de la multa (redondeado y formateado)
    TO_CHAR(ROUND(NVL(((P.FECHA_ENTREGA - P.FECHA_TERMINO) * 3 / 100 * L.PRECIO) * (1 - (R.PORC_REBAJA_MULTA / 100)),
        (P.FECHA_ENTREGA - P.FECHA_TERMINO) * 3 / 100 * L.PRECIO)),'$999G999G999') AS VALOR_REBAJADO
-- La subconsulta se realiza desde la tabla PRESTAMO. Se realiza INNER JOIN con
-- las tablas LIBRO, ALUMNO y CARRERA. Se realiza LEFT OUTER JOIN con la tabla
-- REBAJA_MULTA para no excluir a los alumnos sin rebaja. Se usan los sinonimos
-- privados creados en el CASO 1  para acceder a las tablas
FROM SYN_PRESTAMO P
    JOIN SYN_LIBRO L ON P.LIBROID = L.LIBROID
    JOIN SYN_ALUMNO A ON P.ALUMNOID = A.ALUMNOID
    JOIN SYN_CARRERA C ON A.CARRERAID = C.CARRERAID
    LEFT OUTER JOIN SYN_REBAJA R ON A.CARRERAID = R.CARRERAID
-- Solo se consideran los prestamos con fecha de termino de hace dos años y con atraso
WHERE (EXTRACT(YEAR FROM P.FECHA_TERMINO) = EXTRACT(YEAR FROM SYSDATE) - 2) AND
    (P.FECHA_ENTREGA > P.FECHA_TERMINO)
-- Se ordenan por fecha de entrega (descendente)
ORDER BY P.FECHA_ENTREGA DESC
-- La vista es solo de lectura
WITH READ ONLY;

-- SELECT para visualizar la vista VW_DETALLE_MULTAS
-- Se debe visualizar el plan de ejecucion de este SELECT para comprobar si
-- el indice creado mas adelante funciona
SELECT * FROM VW_DETALLE_MULTAS;

-- Se crea un indice compuesto para la tabla PRESTAMO que apuntan al año de la 
-- fecha de termino del prestamo (que se usa para filtrar resultados) y la fecha
-- de entrega
CREATE INDEX IDX_PRESTAMO_FECTER ON SYN_PRESTAMO(EXTRACT(YEAR FROM FECHA_TERMINO), FECHA_ENTREGA);