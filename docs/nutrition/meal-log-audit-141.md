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

## Brechas frente a #141

- El historial permite consultar y editar, pero no presenta un resumen semanal
  de tendencias nutricionales en Progreso ni una relación contextual con las
  sesiones/medidas existentes. El tipo `imported` está reservado, no es prueba
  de que ya se importen datos de #145.
- No hay una preferencia para ocultar estimaciones de kcal; la tarjeta de comida
  las muestra cuando existen. No se calcularon rachas ni puntuaciones de
  cumplimiento.
- La edición de porciones escala linealmente las estimaciones guardadas y no
  vuelve a consultar el catálogo. El registro conserva la versión del catálogo,
  pero una revisión completa de versiones históricas falta.

No se debe inferir ausencia de consumo a partir de un día sin registros, mezclar
nutrición y fuerza en un único índice ni afirmar que una sesión causó un cambio
de peso. #141 sigue abierta para tendencia optativa, preferencia de métricas y
validación de fechas/unidades, sin penalizaciones ni sobrescritura histórica.
