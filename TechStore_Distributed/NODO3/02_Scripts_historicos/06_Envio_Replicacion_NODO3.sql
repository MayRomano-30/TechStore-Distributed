WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK

ALTER SESSION SET CONTAINER=ORCLPDB1;
ALTER SESSION SET CURRENT_SCHEMA=TECHSTORE;

PROMPT === PROCEDIMIENTO DE ENVIO ===

CREATE OR REPLACE PROCEDURE SP_ENVIAR_REPLICACION AS

    V_RESULTADO VARCHAR2(30);
    V_ANTERIORES VARCHAR2(4000);
    V_NUEVOS VARCHAR2(4000);
    V_ERROR VARCHAR2(4000);
    V_CONFLICTOS NUMBER;

BEGIN

    FOR D IN (
        SELECT 1 AS NODO_DESTINO FROM DUAL
        UNION ALL
        SELECT 2 AS NODO_DESTINO FROM DUAL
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
                C.TABLA_ORIGEN,
                C.OPERACION,
                C.ID_REGISTRO,
                C.DATOS_ANTERIORES,
                C.DATOS_NUEVOS
            FROM COLA_REPLICACION C
            JOIN CONTROL_REPLICACION CR
                ON C.ID_EVENTO = CR.ID_EVENTO
            WHERE CR.NODO_DESTINO = D.NODO_DESTINO
            AND CR.ESTADO IN ('PENDIENTE','ERROR')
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
                            -20060,
                            'Datos anteriores demasiado extensos.'
                        );
                    END IF;

                    V_ANTERIORES := DBMS_LOB.SUBSTR(
                        E.DATOS_ANTERIORES,4000,1
                    );

                END IF;

                IF E.DATOS_NUEVOS IS NOT NULL THEN

                    IF DBMS_LOB.GETLENGTH(
                        E.DATOS_NUEVOS
                    ) > 4000 THEN
                        RAISE_APPLICATION_ERROR(
                            -20061,
                            'Datos nuevos demasiado extensos.'
                        );
                    END IF;

                    V_NUEVOS := DBMS_LOB.SUBSTR(
                        E.DATOS_NUEVOS,4000,1
                    );

                END IF;

                IF NVL(LENGTHB(V_ANTERIORES),0) > 4000
                OR NVL(LENGTHB(V_NUEVOS),0) > 4000 THEN
                    RAISE_APPLICATION_ERROR(
                        -20062,
                        'Se excede el limite de bytes.'
                    );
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
                        IN 3,
                        IN E.TABLA_ORIGEN,
                        IN E.OPERACION,
                        IN E.ID_REGISTRO,
                        IN V_ANTERIORES,
                        IN V_NUEVOS,
                        OUT V_RESULTADO;

                ELSIF D.NODO_DESTINO = 2 THEN

                    EXECUTE IMMEDIATE
                        'BEGIN
                            TECHSTORE.SP_RECIBIR_REPLICACION@LINK_NODE2(
                                :1,:2,:3,:4,:5,:6,:7,:8
                            );
                         END;'
                    USING
                        IN E.ID_EVENTO,
                        IN 3,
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
                    ) VALUES (
                        E.ID_EVENTO,
                        D.NODO_DESTINO,
                        'EXITOSO',
                        'Evento sincronizado correctamente.'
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
                    ) VALUES (
                        E.ID_EVENTO,
                        D.NODO_DESTINO,
                        'CONFLICTO',
                        'Se requiere reconciliacion.'
                    );

                    COMMIT;

                    EXIT;

                ELSE

                    RAISE_APPLICATION_ERROR(
                        -20063,
                        'Respuesta inesperada del nodo remoto.'
                    );

                END IF;

            EXCEPTION

                WHEN OTHERS THEN

                    V_ERROR := SUBSTR(SQLERRM,1,1000);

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
                    ) VALUES (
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

END SP_ENVIAR_REPLICACION;
/

SET LINESIZE 180
SET PAGESIZE 100

COLUMN OBJECT_NAME FORMAT A35
COLUMN STATUS FORMAT A15

PROMPT === VERIFICACION FINAL ===

SELECT OBJECT_NAME,OBJECT_TYPE,STATUS
FROM DBA_OBJECTS
WHERE OWNER = 'TECHSTORE'
AND OBJECT_NAME = 'SP_ENVIAR_REPLICACION';

PROMPT === ERRORES DE COMPILACION ===

SELECT NAME,LINE,TEXT
FROM DBA_ERRORS
WHERE OWNER = 'TECHSTORE'
AND NAME = 'SP_ENVIAR_REPLICACION'
ORDER BY SEQUENCE;

DECLARE
    V_VALIDOS NUMBER;
BEGIN
    SELECT COUNT(*) INTO V_VALIDOS
    FROM DBA_OBJECTS
    WHERE OWNER = 'TECHSTORE'
    AND OBJECT_NAME = 'SP_ENVIAR_REPLICACION'
    AND OBJECT_TYPE = 'PROCEDURE'
    AND STATUS = 'VALID';

    IF V_VALIDOS <> 1 THEN
        RAISE_APPLICATION_ERROR(
            -20064,'Procedimiento no valido.'
        );
    END IF;
END;
/

EXIT;
