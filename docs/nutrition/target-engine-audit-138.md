# Auditoría del motor de objetivos nutricionales (#138)

## Implementación actual

`NutritionTargetReadiness` es una puerta del dominio sin dependencias de UI.
Comprueba edad, peso, talla, nivel de actividad, objetivo y señales de
exclusión (embarazo/lactancia, riesgo de trastorno alimentario y condiciones
que requieren supervisión). Mantiene el contexto de agenda como información y
no lo convierte en calorías. Incluso con todos los datos presentes, bloquea
los objetivos mientras la revisión profesional del conjunto de reglas siga
pendiente; `targets` permanece `null`.

El perfil acepta usuarios desde 13 años para guardar información de nutrición,
pero la puerta impide objetivos automatizados antes de los 18. No hay todavía
un cálculo de energía/macros ni una UI que deba presentarlo como una
prescripción. Esta separación evita que el catálogo o el somatotipo se usen
como sustituto de una regla validada.

## Fuentes que requieren revisión

- El consenso de la Sociedad Española de Nutrición de 2025 (PMID 41470807)
  advierte que no existe una estrategia dietética universal y recomienda
  individualizar según deporte, fase y contexto: [registro PubMed](https://pubmed.ncbi.nlm.nih.gov/41470807/).
- El position stand de nutrición y rendimiento del ACSM de 2009 (PMID 19225360)
  debe revisarse frente a evidencia y guías actuales antes de incorporarlo como
  base suficiente: [registro PubMed](https://pubmed.ncbi.nlm.nih.gov/19225360/).

Estas publicaciones no equivalen a una revisión de reglas de producto por un
profesional que asuma la responsabilidad de su aplicación. No se agregaron
rangos ni fórmulas a partir de ellas.

## Dependencias y pendientes

El motor puede recibir agenda/días de entrenamiento, pero aún falta conectar
tendencias confirmadas y preferencias de revisión (#141/#147). Los datos de
Health Connect/HealthKit (#145) son opcionales y no deben ser necesarios para
un objetivo básico ni convertirse en estimaciones de calorías de reloj. El
catálogo regional #137 sigue siendo una dependencia para planes de comidas,
pero no reemplaza el cálculo de objetivos. Antes de habilitar resultados se
necesita: responsable profesional identificado, matriz/versionado de reglas,
alcance adulto elegible y revisión de seguridad; luego, fixtures técnicos y
validación clínica/deportiva acordes al alcance.
