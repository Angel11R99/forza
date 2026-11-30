# Información de comidas recomendadas · Issue #175

La acción de información de cada comida abre un panel con:

- El motivo que el motor puede afirmar hoy: la receta pasó los filtros
  alimentarios disponibles y pertenece a la rotación del catálogo. El motor no
  prioriza recetas por objetivo de peso, entrenamiento ni metas diarias.
- Los nutrientes conocidos por ingrediente, calculados como el dato del
  catálogo por 100 g multiplicado por los gramos del plan; también muestra el
  total estimado de la comida. Los valores ausentes se omiten, nunca se
  completan por inferencia.
- Un enlace externo a la fuente del registro del alimento. El catálogo actual
  cita [USDA FoodData Central](https://fdc.nal.usda.gov/download-datasets/).
- La preferencia existente para ocultar estimaciones de energía también se
  respeta en el panel.

El planificador actual rota recetas compatibles y no tiene un motor de
clasificación nutricional por objetivos. Por eso, el panel explica la selección
que sí ocurre y presenta composición del alimento; no asegura beneficios,
resultados ni adecuación clínica. El catálogo identifica su alcance nutricional
como datos de composición USDA, no como tabla regional, y no recoge precios.

## Validación

- `flutter analyze --fatal-infos`: limpio.
- Pruebas del panel: español/inglés, aporte según cantidad, enlace a la fuente y
  ocultamiento de energía.
- Prueba de integración: abrir el panel desde una comida recomendada.

La revisión de un profesional cualificado sigue siendo necesaria antes de
publicar interpretaciones de beneficios o recomendaciones personalizadas. No
se añadieron metas ni reglas nutricionales nuevas.
