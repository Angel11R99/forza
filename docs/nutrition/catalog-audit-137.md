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

La cobertura piloto, evaluación de recetas y alérgenos, conversions, búsqueda,
alternativas offline y la matriz de pruebas de consistencia siguen pendientes;
no se da #137 por cerrada con el inventario inicial.
