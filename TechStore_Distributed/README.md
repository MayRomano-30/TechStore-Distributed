# TechStore Distributed — repositorio de entrega

Oracle AI Database 26ai, tres máquinas virtuales Linux, VirtualBox y Tailscale. Esquema TECHSTORE. Catálogos replicados y tablas comerciales fragmentadas por sucursal. Replicación mediante cola, triggers, procedimientos y Scheduler cada 30 segundos.

## Organización
Cada NODO contiene su DDL final, componentes adicionales, configuración del job, scripts históricos y evidencias. La exportación final prevalece sobre los scripts históricos en caso de discrepancia. No se incluye el archivo .bak ni los respaldos privados DMP.

## Conexiones
| Nodo | Host VPN | Servicio | Sucursal |
|---|---|---|---|
| 1 | 100.64.41.99 | orclpdb1 | Apizaco |
| 2 | 100.68.106.3 | freepdb1 | Tlaxcala |
| 3 | 100.101.199.81 | orclpdb1 | Puebla |

## Uso y límites
Este repositorio documenta la implementación existente; no es un instalador autónomo probado. El DDL contiene claves foráneas que requieren ordenar tablas, y vistas/procedimientos con dependencias locales y remotas. Para reconstruir, preparar usuarios y servicios, crear tablas en orden de dependencias, cargar datos, configurar enlaces privados y permisos, compilar componentes, comprobar catálogos y habilitar jobs al final. Los datos completos y credenciales no forman parte de los paquetes. No ejecutar scripts históricos en producción: pueden contener DDL destructivo, pruebas o versiones anteriores. La restauración Data Pump no fue probada. No se ejecutó SQL contra Oracle durante esta revisión.

## Seguridad
No publicar sin autorización: contiene topología privada y evidencias de desarrollo. No se detectaron coincidencias de patrones comunes de contraseña literal en los archivos revisados; esto no garantiza ausencia de secretos. Rotar credenciales previamente expuestas y actualizar enlaces. El permiso INHERIT PRIVILEGES exportado se dejó comentado para revisión administrativa.

## Resultados comunicados durante las pruebas
30 ventas, 70 unidades, ingresos 191180; 60 detalles. Comparación final de cuatro catálogos: 16 diferencias comparadas, todas cero. Consulta convencional y optimizada: dos filas cada una, diferencias cero; costo estimado 7 en ambas, la optimizada utiliza IDX_VENTAS_FECHA. No se midió mejora de tiempo real.
