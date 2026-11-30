# Auditoría inicial de recomendaciones de entrenamiento (#164)

## Hallazgos de código

- `TrainingPlanBuilder` usa una lista interna de 27 ejercicios con un único
  campo `focus`; no consume el catálogo completo ni sus metadatos como patrones,
  músculos secundarios o dificultad.
- De 1 a 3 días crea sesiones de cuerpo completo; desde 4 días alterna
  superior/inferior por el índice de la sesión, sin analizar la distribución
  semanal ni historial/recuperación. La prescripción también es una heurística
  fija por nivel, objetivo y minutos.
- `DemoExerciseRepository.alternativesFor` primero usa IDs declarados en el
  catálogo y, si no existen, filtra por igualdad de `muscleGroup`. En los 1.324
  registros locales auditados no hay IDs explícitos que crucen de grupo; el
  fallback actual tampoco devuelve un grupo distinto.
- La sustitución de ejercicios del detalle usa ese repositorio; con el catálogo
  actual no se reprodujo el caso piernas → hombros. El informe original no
  incluye ejercicio, configuración, versión ni pasos, así que no se puede
  atribuir esa observación al constructor o a la sustitución.
- El resumen de enfoque que se guarda para una sesión generada ahora se deriva
  de los grupos musculares de sus ejercicios elegidos. Antes se guardaban tres
  etiquetas genéricas de split, incluso cuando el subconjunto rotado no
  contenía todos esos grupos. Esto mejora la explicación del calendario, pero
  no demuestra cobertura semanal ni valida la prescripción.

## Estado

No se cambiaron reglas deportivas ni se presenta la planificación actual como
validada profesionalmente. Hace falta una reproducción concreta y revisión de
un entrenador cualificado antes de rediseñar splits, progresión o prescripción.
La matriz de casos y la aprobación profesional requeridas por #164 siguen
pendientes; esta auditoría es un primer inventario de la implementación real.
