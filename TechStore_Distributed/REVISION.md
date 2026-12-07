# Revisión de integración
- Se verificó la integridad gzip de los tres paquetes finales y se inspeccionaron sus listados y archivos de texto.
- Se retiró la transcripción SQL*Plus inicial y final del DDL de nodos 1 y 3.
- Se comentó el GRANT INHERIT PRIVILEGES mal formado cuando estaba presente.
- Se conservan scripts históricos por trazabilidad, separados del DDL final. No se deduplicaron definiciones entre nodos porque pueden diferir por fragmentación y origen.
- Se excluyó una copia .bak del nodo 2.
- No se dispone de scripts completos de aprovisionamiento ni de exportaciones de todos los datos; no se certifica reinstalación desde cero.
- No se compararon hashes con una fuente externa original en esta revisión; se registran los hashes de los paquetes recibidos.

- `TechStore_nodo2_FINAL.tar.gz`: `9e8770ce107820622dc4c4980cf556e0750139a079d3d474c515dea8f6317052`

- `TechStore_oracle-nodo1_FINAL.tar.gz`: `dfd6d17f67bbeb0c8957da58483e3cae3f68bbf8a714d8ff671292f2456b4180`

- `TechStore_oracle-nodo3_FINAL.tar.gz`: `c94a35323f338ba25a3d44db532f34858762312199fec8dc69587dd331f4572e`
