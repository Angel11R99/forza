# Auditoría del registro de comidas (#141)

## Funciones presentes

- El registro usa Drift/SQLite local, conserva datos sin conexión y serializa
  escrituras. `save` usa IDs estables para actualizar en lugar de duplicar.
- `MealEntry` distingue `consumedPlanned`, `manual` e `imported`; mantiene
  fecha, gramos/cantidad, estimaciones nutricionales, versión del catálogo y
  procedencia de la comida planificada. Los campos desconocidos permanecen
  `null`.
- Hoy permite marcar comidas planificadas como realizadas, añadir alimentos o
  recetas, ajustar porciones, borrar registros y deshacer el registro manual.
  Historial agrupa por fecha local y permite editar/eliminar.
- Las revisiones del plan son voluntarias y generan vista previa; no se
  cambian días pasados al aplicar una revisión.
- Progreso muestra un resumen de siete días con elementos realmente
  registrados, días con registro y estimaciones de energía cuando las métricas
  están visibles en el perfil. Los datos incompletos se señalan como parciales
  y un día vacío no se interpreta como ayuno ni consumo cero.
- La tendencia alimentaria aparece separada de las sesiones y medidas; no
  atribuye cambios ni resultados a una relación causal. Se actualiza desde los
  datos locales guardados.

## Brechas frente a #141

- El tipo `imported` está reservado, no es prueba de que ya se importen datos
  de #145. La preferencia existente para ocultar calorías se respeta en el
  resumen de Progreso. No se calculan rachas ni puntuaciones de cumplimiento.
- La edición de porciones escala linealmente las estimaciones guardadas y no
  vuelve a consultar el catálogo. El registro conserva la versión del catálogo,
  pero una revisión completa de versiones históricas falta.
- Queda validar la vista con lectores de pantalla, texto 2×, ambos idiomas y
  temas, y tamaños móviles. La compatibilidad iOS requiere entorno de
  dispositivo.

No se debe inferir ausencia de consumo a partir de un día sin registros, mezclar
nutrición y fuerza en un único índice ni afirmar que una sesión causó un cambio
de peso. #141 sigue abierta para validar fechas/unidades, accesibilidad y
pruebas de integración, sin penalizaciones ni sobrescritura histórica.
