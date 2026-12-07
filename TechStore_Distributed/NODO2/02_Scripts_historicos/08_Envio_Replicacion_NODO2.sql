SET SQLBLANKLINES ON
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
SET SERVEROUTPUT ON
SET LINESIZE 200
SET PAGESIZE 100

ALTER SESSION SET CONTAINER=FREEPDB1;
ALTER SESSION SET CURRENT_SCHEMA=TECHSTORE;

PROMPT ===== PROCEDIMIENTO DE ENVIO =====

CREATE OR REPLACE PROCEDURE TECHSTORE.SP_ENVIAR_REPLICACION
AS
    V_RESULTADO VARCHAR2(30);
    V_ANTERIORES VARCHAR2(4000);
    V_NUEVOS VARCHAR2(4000);
    V_ERROR VARCHAR2(4000);
    V_CONFLICTOS NUMBER;

BEGIN

    FOR D IN (
        SELECT 1 AS NODO_DESTINO FROM DUAL
        UNION ALL
        SELECT 3 AS NODO_DESTINO FROM DUAL
    ) LOOP

        SELECT COUNT(*)
        INTO V_CONFLICTOS
        FROM CONTROL_REPLICACION
        WHERE NODO_DESTINO = D.NODO_DESTINO
        AND ESTADO = 'CONFLICTO';

        IF V_CONFLICTOS > 0 THEN
            CONTINUE;
        END IF;

        FOR E IN (
            SELECT
                C.ID_EVENTO,
                C.NODO_ORIGEN,
                C.TABLA_ORIGEN,
                C.OPERACION,
                C.ID_REGISTRO,
                C.DATOS_ANTERIORES,
                C.DATOS_NUEVOS
            FROM COLA_REPLICACION C
            INNER JOIN CONTROL_REPLICACION R
                ON C.ID_EVENTO = R.ID_EVENTO
            WHERE R.NODO_DESTINO = D.NODO_DESTINO
            AND R.ESTADO IN ('PENDIENTE','ERROR')
            ORDER BY C.ID_EVENTO
        ) LOOP

            BEGIN

                V_RESULTADO := NULL;
                V_ANTERIORES := NULL;
                V_NUEVOS := NULL;

                IF E.DATOS_ANTERIORES IS NOT NULL THEN

                    IF DBMS_LOB.GETLENGTH(
                        E.DATOS_ANTERIORES
                    ) > 4000 THEN
                        RAISE_APPLICATION_ERROR(
                            -20050,
                            'Datos anteriores exceden el limite.'
                        );
                    END IF;

                    V_ANTERIORES :=
                        DBMS_LOB.SUBSTR(
                            E.DATOS_ANTERIORES,4000,1
                        );

                    IF LENGTHB(V_ANTERIORES) > 4000
                    OR LENGTH(V_ANTERIORES) <>
                       DBMS_LOB.GETLENGTH(E.DATOS_ANTERIORES)
                    THEN
                        RAISE_APPLICATION_ERROR(
                            -20051,
                            'Datos anteriores exceden limite en bytes.'
                        );
                    END IF;

                END IF;

                IF E.DATOS_NUEVOS IS NOT NULL THEN

                    IF DBMS_LOB.GETLENGTH(
                        E.DATOS_NUEVOS
                    ) > 4000 THEN
                        RAISE_APPLICATION_ERROR(
                            -20052,
                            'Datos nuevos exceden el limite.'
                        );
                    END IF;

                    V_NUEVOS :=
                        DBMS_LOB.SUBSTR(
                            E.DATOS_NUEVOS,4000,1
                        );

                    IF LENGTHB(V_NUEVOS) > 4000
                    OR LENGTH(V_NUEVOS) <>
                       DBMS_LOB.GETLENGTH(E.DATOS_NUEVOS)
                    THEN
                        RAISE_APPLICATION_ERROR(
                            -20053,
                            'Datos nuevos exceden limite en bytes.'
                        );
                    END IF;

                END IF;

                IF D.NODO_DESTINO = 1 THEN

                    EXECUTE IMMEDIATE
                        'BEGIN
                            TECHSTORE.SP_RECIBIR_REPLICACION@LINK_NODE1(
                                :1,:2,:3,:4,:5,:6,:7,:8
                            );
                         END;'
                    USING
                        IN E.ID_EVENTO,
                        IN E.NODO_ORIGEN,
                        IN E.TABLA_ORIGEN,
                        IN E.OPERACION,
                        IN E.ID_REGISTRO,
                        IN V_ANTERIORES,
                        IN V_NUEVOS,
                        OUT V_RESULTADO;

                ELSIF D.NODO_DESTINO = 3 THEN

                    EXECUTE IMMEDIATE
                        'BEGIN
                            TECHSTORE.SP_RECIBIR_REPLICACION@LINK_NODE3(
                                :1,:2,:3,:4,:5,:6,:7,:8
                            );
                         END;'
                    USING
                        IN E.ID_EVENTO,
                        IN E.NODO_ORIGEN,
                        IN E.TABLA_ORIGEN,
                        IN E.OPERACION,
                        IN E.ID_REGISTRO,
                        IN V_ANTERIORES,
                        IN V_NUEVOS,
                        OUT V_RESULTADO;

                END IF;

                IF V_RESULTADO = 'SINCRONIZADO' THEN

                    UPDATE CONTROL_REPLICACION
                    SET ESTADO = 'SINCRONIZADO',
                        INTENTOS = INTENTOS + 1,
                        ULTIMO_INTENTO = SYSTIMESTAMP,
                        FECHA_SINCRONIZACION = SYSTIMESTAMP,
                        MENSAJE_ERROR = NULL
                    WHERE ID_EVENTO = E.ID_EVENTO
                    AND NODO_DESTINO = D.NODO_DESTINO;

                    INSERT INTO BITACORA_REPLICACION (
                        ID_EVENTO,
                        NODO_DESTINO,
                        RESULTADO,
                        MENSAJE
                    )
                    VALUES (
                        E.ID_EVENTO,
                        D.NODO_DESTINO,
                        'EXITOSO',
                        'Replicacion completada correctamente.'
                    );

                    COMMIT;

                ELSIF V_RESULTADO = 'CONFLICTO' THEN

                    UPDATE CONTROL_REPLICACION
                    SET ESTADO = 'CONFLICTO',
                        INTENTOS = INTENTOS + 1,
                        ULTIMO_INTENTO = SYSTIMESTAMP,
                        MENSAJE_ERROR =
                            'Conflicto detectado en nodo remoto.'
                    WHERE ID_EVENTO = E.ID_EVENTO
                    AND NODO_DESTINO = D.NODO_DESTINO;

                    INSERT INTO BITACORA_REPLICACION (
                        ID_EVENTO,
                        NODO_DESTINO,
                        RESULTADO,
                        MENSAJE
                    )
                    VALUES (
                        E.ID_EVENTO,
                        D.NODO_DESTINO,
                        'CONFLICTO',
                        'Requiere reconciliacion distribuida.'
                    );

                    COMMIT;

                    EXIT;

                ELSE

                    RAISE_APPLICATION_ERROR(
                        -20054,
                        'Respuesta inesperada del nodo remoto.'
                    );

                END IF;

            EXCEPTION

                WHEN OTHERS THEN

                    V_ERROR := SUBSTR(SQLERRM,1,4000);

                    ROLLBACK;

                    UPDATE CONTROL_REPLICACION
                    SET ESTADO = 'ERROR',
                        INTENTOS = INTENTOS + 1,
                        ULTIMO_INTENTO = SYSTIMESTAMP,
                        MENSAJE_ERROR = V_ERROR
                    WHERE ID_EVENTO = E.ID_EVENTO
                    AND NODO_DESTINO = D.NODO_DESTINO;

                    INSERT INTO BITACORA_REPLICACION (
                        ID_EVENTO,
                        NODO_DESTINO,
                        RESULTADO,
                        MENSAJE
                    )
                    VALUES (
                        E.ID_EVENTO,
                        D.NODO_DESTINO,
                        'ERROR',
                        V_ERROR
                    );

                    COMMIT;

                    EXIT;

            END;

        END LOOP;

    END LOOP;

END;
/

SHOW ERRORS PROCEDURE TECHSTORE.SP_ENVIAR_REPLICACION

PROMPT ===== VERIFICACION DEL PROCEDIMIENTO =====

COLUMN OBJECT_NAME FORMAT A35
COLUMN STATUS FORMAT A12

SELECT OBJECT_NAME,STATUS
FROM DBA_OBJECTS
WHERE OWNER = 'TECHSTORE'
AND OBJECT_TYPE = 'PROCEDURE'
AND OBJECT_NAME = 'SP_ENVIAR_REPLICACION';

DECLARE
    V_TOTAL NUMBER;
BEGIN
    SELECT COUNT(*) INTO V_TOTAL
    FROM DBA_OBJECTS
    WHERE OWNER = 'TECHSTORE'
    AND OBJECT_TYPE = 'PROCEDURE'
    AND OBJECT_NAME = 'SP_ENVIAR_REPLICACION'
    AND STATUS = 'VALID';

    IF V_TOTAL <> 1 THEN
        RAISE_APPLICATION_ERROR(
            -20002,
            'Procedimiento de envio invalido.'
        );
    END IF;
END;
/

PROMPT ===== VERIFICACION DE DATABASE LINKS =====

COLUMN DB_LINK FORMAT A25
COLUMN USERNAME FORMAT A20

SELECT DB_LINK,USERNAME
FROM DBA_DB_LINKS
WHERE OWNER = 'TECHSTORE'
ORDER BY DB_LINK;

PROMPT ===== FIN DEL BLOQUE 8 =====

EXIT;
