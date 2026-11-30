# Auditoría del planificador semanal (#139)

## Funciones presentes

- `NutritionWeekPlanner` genera siete días offline a partir del catálogo local
  y configura el número de comidas (1–10), respetando país/perfil, dieta,
  restricciones, alergias, intolerancias, exclusiones, alimentos no disponibles
  y recetas privadas fijadas.
- Si los alérgenos de una comida no están revisados, el planificador la excluye
  cuando el perfil indica alergias/intolerancias. Si no queda una receta segura,
  devuelve `noSafeRecipes`; la interfaz muestra ese estado y no relaja filtros.
- El cambio de ingrediente crea una vista previa, exige permiso y equivalencia
  nutricional conservadora y vuelve a calcular totales y lista de compras. La
  regeneración puede conservar los días pasados y ya consumidos.
- Las comidas guardan cantidades en gramos y estimaciones derivadas del asset;
  los nutrientes incompletos permanecen como desconocidos. La lista suma gramos
  por alimento y no presenta precios ni tiendas.
- Si no hay recetas seguras distintas para completar cada comida del día, el
  plan conserva las restricciones y comunica que algunas opciones se repiten.
- Cuando se eligió un presupuesto, la pantalla aclara que no pudo influir en el
  menú porque el catálogo no contiene costes verificados. Los días de
  entrenamiento se describen como contexto; las comidas y porciones no se
  ajustan al ejercicio.

## Brechas frente a #139

- El conjunto actual tiene 11 recetas y 31 alimentos. El asset indica que las
  regiones, coste y disponibilidad aún son desconocidos; por eso el generador
  no pondera presupuesto o acceso regional. No debe inferirlos por el país o el
  nombre del alimento.
- Las recetas se eligen con rotación determinista por ID y `servings` es 1. Aún
  no hay ranking por variedad/nutrientes ni preferencias de tiempo/preparación;
  tampoco se demuestra adecuación de los totales a objetivos energéticos
  revisados (#138).
- Los días de entrenamiento se etiquetan, pero no cambian composición ni
  horarios. No se debe presentar el menú como periodizado según el ejercicio.
- Hacen falta evidencia y fixtures para países y presupuestos, alergias,
  catálogo parcial, equivalencias, lista de compras y preservación de historial.
- La diversidad se avisa cuando el conjunto seguro no alcanza para cubrir las
  comidas diarias, pero todavía no se optimiza con ranking de nutrientes o
  coste; los objetivos de #138 siguen bloqueados para revisión profesional.

El comportamiento de restricciones es explícito y conservador. La cobertura
regional y la utilidad nutricional del ranking siguen bloqueadas por las
fuentes/evaluaciones pendientes en #137 y la revisión profesional de #138.
