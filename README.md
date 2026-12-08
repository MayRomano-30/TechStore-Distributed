# TechStore Distributed

## Descripción del proyecto

TechStore Distributed es un sistema de base de datos distribuida desarrollado como proyecto académico para la asignatura de Bases de Datos Distribuidas.

El sistema simula la administración de una empresa comercial con tres sucursales, mediante tres máquinas virtuales Linux instaladas en equipos físicos independientes, interconectadas a través de una red privada virtual.

## Tecnologías utilizadas

- Oracle Database 26ai.
- Oracle VirtualBox.
- Linux.
- Tailscale VPN.
- SQL y PL/SQL.
- Oracle Database Links.
- Oracle DBMS Scheduler.
- Oracle Data Pump.
- GitHub.

## Arquitectura distribuida

| Nodo | Sucursal | Función |
|---|---|---|
| NODO1 | Apizaco | Operaciones locales y consultas globales |
| NODO2 | Tlaxcala | Operaciones locales y replicación |
| NODO3 | Puebla | Operaciones locales y replicación |

Los tres nodos permiten realizar operaciones locales, establecer conexiones remotas e intercambiar información mediante mecanismos de replicación.

## Funcionalidades implementadas

- Comunicación entre tres nodos independientes.
- Seis Database Links.
- Operaciones CRUD locales y remotas.
- Replicación manual y automática.
- Fragmentación horizontal por sucursal.
- Fragmentación vertical lógica.
- Detección de conflictos y reconciliación administrativa.
- Consultas distribuidas.
- Optimización mediante índices y planes de ejecución.
- Procedimientos almacenados.
- Disparadores y tareas programadas.
- Prácticas académicas de SQL y PL/SQL.
- Auditoría y generación de respaldos.

## Resultados obtenidos

| Indicador | Resultado |
|---|---:|
| Nodos implementados | 3 |
| Database Links | 6 |
| Catálogos replicados | 4 |
| Tablas comerciales fragmentadas horizontalmente | 6 |
| Ventas registradas | 30 |
| Unidades vendidas | 70 |
| Ingresos totales | $191,180.00 |
| Eventos de replicación probados | 19 |
| Sincronizaciones exitosas por destino | 35 |
| Estados superados mediante reconciliación | 3 |
| Conflictos pendientes al cierre | 0 |
| Errores de replicación pendientes al cierre | 0 |

## Organización del repositorio

- [NODO1 — Apizaco](TechStore_Distributed/NODO1/)
- [NODO2 — Tlaxcala](TechStore_Distributed/NODO2/)
- [NODO3 — Puebla](TechStore_Distributed/NODO3/)
- [Documentación técnica del repositorio](TechStore_Distributed/README.md)
- [Inventario de archivos](TechStore_Distributed/INVENTARIO.tsv)
- [Informe de revisión](TechStore_Distributed/REVISION.md)

Cada nodo contiene las definiciones finales de su esquema, componentes adicionales, scripts históricos y evidencias de auditoría.

## Estado del proyecto

Implementación técnica concluida y pruebas funcionales realizadas satisfactoriamente.

El repositorio documenta la implementación existente. No constituye un instalador automático validado desde cero. La restauración de los respaldos Data Pump permanece pendiente de comprobación.

## Seguridad

Repositorio privado de uso académico. No se incluyen deliberadamente contraseñas ni respaldos privados de la base de datos.

## ## Documentación técnica

La documentación técnica describe el proceso completo de desarrollo de TechStore Distributed, desde la creación y configuración de las máquinas virtuales hasta la implementación, validación y auditoría final de la base de datos distribuida.

Incluye la configuración de Oracle Database 26ai, Tailscale, Database Links, fragmentación, replicación automática, resolución de conflictos, optimización de consultas, procedimientos almacenados y respaldos.

[Consultar documentación técnica completa (PDF)](Documentacion/TechStore_Documentacion_Tecnica.pdf)

### Presentación final del proyecto

La presentación contiene una descripción de la arquitectura distribuida, las tecnologías utilizadas, la implementación de los tres nodos, los mecanismos de fragmentación y replicación, las prácticas académicas y los resultados obtenidos durante las pruebas de funcionamiento.

[Consultar presentación final (PDF)](Documentacion/TechStore_Presentacion.pdf)
---

**TechStore Distributed | Proyecto académico 2026**
