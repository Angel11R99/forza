# Auditoría del catálogo nutricional (#137)

Revisión del asset `assets/data/nutrition_catalog.json` al 30-11-2026.

## Inventario encontrado

- Versión local `forza-food-catalog-2026.10.1`: 31 alimentos y 11 recetas.
- Las referencias de nutrientes usan IDs de registro de USDA FoodData Central,
  valores por 100 g comestibles y `null` cuando un dato no está disponible.
  Las recetas hacen referencia a alimentos existentes y su composición se
  calcula desde esos ingredientes.
- El esquema conserva fuente, registro, preparación, fecha del dato, porciones,
  puntos de datos nutricionales, alias y procedencia opcional de acceso.
- Los 31 alimentos tienen alérgenos como desconocidos y acceso/coste como
  desconocidos, sin procedencia regional. Esa ausencia no se interpreta como
  seguro, barato, disponible o no disponible. Con una restricción de alergia,
  el planificador ya excluye alimentos de alérgenos desconocidos.

## Procedencia y límites de reutilización

El asset cita Foundation Foods de USDA FoodData Central, versión octubre de
2026, con licencia CC0 1.0; USDA registra FoodData Central v16.0 el 29-10-2026 y
publica el dataset Foundation Foods de octubre de 2026. La licencia y versión
están verificadas en la [página oficial de licenciamiento](https://fdc.nal.usda.gov/)
y el [log de actualizaciones](https://fdc.nal.usda.gov/log/).

La [TCAC del ICBF](https://www.icbf.gov.co/tabla-de-composicion-de-alimentos-colombianos-tcac)
es una referencia oficial para alimentos y preparaciones de Colombia, pero su
portal no indica en esa página una licencia de redistribución del conjunto.
No copiar datos de TCAC al asset hasta verificar términos con el ICBF. La
[FAO/INFOODS](https://www.fao.org/infoods/infoods/standards-guidelines/en/)
publica pautas para comprobar tablas, emparejar alimentos y convertir unidades;
estas guías orientan el control de calidad y no constituyen una licencia de los
datos nacionales.

## Siguiente trabajo seguro

El catálogo actual es genérico y principalmente basado en USDA; no acredita
cobertura nutricional ni disponibilidad en República Dominicana, Colombia,
México, España o Argentina. La fase regional debe agregar alimentos solo con
IDs, preparación y correspondencia de nutrientes verificables y una licencia
compatible. La clasificación de acceso debe mantenerse aparte y quedar
desconocida hasta que cada combinación alimento-país cuente con una fuente,
fecha y método reproducibles. Las recetas actuales son semillas de producto,
no una revisión dietética profesional ni prueba de variedad regional.

## Revisión de fuentes regionales (30-11-2026)

| País | Fuente primaria revisada | Hallazgo y uso permitido en esta fase |
| --- | --- | --- |
| Colombia | [TCAC del ICBF](https://www.icbf.gov.co/tabla-de-composicion-de-alimentos-colombianos-tcac) | Tabla oficial de composición, pero la página no concede una licencia de redistribución. No importar nutrientes hasta obtener permiso explícito. |
| México | [Base de Alimentos de México (BAM), INSP](https://www.insp.mx/informacion-relevante/bam-bienvenida) | El INSP describe BAM 18.1.1 (2019), una compilación indirecta de aproximadamente 1,980 alimentos con datos de 2016–2018. La página revisada no ofrece una licencia para redistribuir registros en la app; no importar datos sin autorización y trazabilidad de cada registro. |
| España | [Condiciones de uso AESAN/BEDCA](https://www.bedca.net/bdpub/UsoBD.pdf) | La cláusula de copyright permite reproducción con atribución, pero exige autorización expresa para uso electrónico en software que no sea personal, educativo o no comercial. No integrar la base sin autorización. |
| Argentina | [Buscador de información nutricional de ANMAT/SIFeGA](https://www.argentina.gob.ar/node/225105) | Permite consultar nutrientes declarados para productos autorizados; no equivale a una tabla genérica de alimentos frescos, y la página no documenta licencia de extracción/redistribución. No copiar registros a este catálogo. |
| República Dominicana | [Registro Sanitario de Alimentos y Bebidas, datos.gov.do](https://www.datos.gov.do/dataset/registro-sanitario-de-alimentos-y-bebidas) | Dataset ODbL de registros sanitarios (2018–2026), no de composición nutricional, coste ni disponibilidad habitual. Puede apoyar identificación de productos registrados, pero no cubre esos atributos. |

Estas fuentes confirman que hay recursos nacionales de consulta, pero no resuelven por sí solos la licencia para empaquetar nutrientes en la aplicación ni respaldan equivalencias culinarias. El catálogo conserva la composición USDA genérica, sigue sin atribuirla a países y deja desconocidos el acceso, coste y alérgenos. La clasificación alimentaria vegetariana/vegana/pescetariana sirve como filtro de catálogo, no como validación de alergias ni recomendación clínica.

## Cambio de búsqueda y límites pendientes

La búsqueda local ahora normaliza tildes y permite filtrar por patrón dietario; las etiquetas regionales existentes se consultan como aliases offline. Se valida la normalización de tildes, alias, filtros dietarios, resultados vacíos y la exclusión de alérgenos desconocidos. Esto mejora el uso de la base, pero no completa la aceptación regional: siguen pendientes datos/licencias nacionales, revisión profesional de recetas, alternativas nutricionalmente comparables, conversiones adicionales y validación visual/plataforma.
