
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
SET LINESIZE 200
SET PAGESIZE 200
SET SERVEROUTPUT ON

DECLARE
    V_DIFERENCIAS NUMBER;
    V_SQL VARCHAR2(4000);
    V_TABLA VARCHAR2(30);
    V_LINK VARCHAR2(30);
    V_COLUMNAS VARCHAR2(500);
BEGIN
    FOR N IN 2..3 LOOP

        V_LINK := 'LINK_NODE' || N;

        DBMS_OUTPUT.PUT_LINE(
            '=== COMPARACION NODO1 - NODO' || N || ' ==='
        );

        FOR T IN (
            SELECT 'CATEGORIAS' AS TABLA,
                   'ID_CATEGORIA,NOMBRE' AS COLUMNAS
            FROM DUAL
            UNION ALL
            SELECT 'PROVEEDORES',
                   'ID_PROVEEDOR,NOMBRE,TELEFONO,CORREO'
            FROM DUAL
            UNION ALL
            SELECT 'SUCURSALES',
                   'ID_SUCURSAL,NOMBRE,CIUDAD'
            FROM DUAL
            UNION ALL
            SELECT 'PRODUCTOS',
                   'ID_PRODUCTO,ID_CATEGORIA,ID_PROVEEDOR,NOMBRE,PRECIO'
            FROM DUAL
        ) LOOP

            V_TABLA := T.TABLA;
            V_COLUMNAS := T.COLUMNAS;

            V_SQL :=
                'SELECT COUNT(*) FROM (' ||
                'SELECT ' || V_COLUMNAS ||
                ' FROM TECHSTORE.' || V_TABLA ||
                ' MINUS SELECT ' || V_COLUMNAS ||
                ' FROM TECHSTORE.' || V_TABLA ||
                '@' || V_LINK || ')';

            EXECUTE IMMEDIATE V_SQL
            INTO V_DIFERENCIAS;

            DBMS_OUTPUT.PUT_LINE(
                V_TABLA ||
                ' | Diferencias NODO1 -> NODO' ||
                N || ': ' || V_DIFERENCIAS
            );

            V_SQL :=
                'SELECT COUNT(*) FROM (' ||
                'SELECT ' || V_COLUMNAS ||
                ' FROM TECHSTORE.' || V_TABLA ||
                '@' || V_LINK ||
                ' MINUS SELECT ' || V_COLUMNAS ||
                ' FROM TECHSTORE.' || V_TABLA || ')';

            EXECUTE IMMEDIATE V_SQL
            INTO V_DIFERENCIAS;

            DBMS_OUTPUT.PUT_LINE(
                V_TABLA ||
                ' | Diferencias NODO' ||
                N || ' -> NODO1: ' || V_DIFERENCIAS
            );

        END LOOP;
    END LOOP;
END;
/

EXIT;
