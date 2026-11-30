# Auditoría de Meal Prep y compras (#151)

Revisión del repositorio: 30 de noviembre de 2026.

## Estado actual

- El planificador semanal calcula una lista consolidada en gramos por ID de alimento y la pantalla muestra esos renglones. La lista no persiste checks de comprado, cantidad disponible ni descartes.
- La lista semanal ahora permite anotar gramos disponibles en casa y marcar cada alimento como comprado. El avance se guarda offline en preferencias locales y se agrupa por fecha inicial de semana; la cantidad a comprar se calcula como el requerimiento del plan menos lo disponible, sin inferir consumo.
- El modelo del perfil ya puede excluir IDs que la persona declara no disponibles; el flujo para marcar existencias de despensa y restarlas de la compra no está implementado.
- Se pueden fijar recetas compatibles durante la planificación, pero no hay calendario de preparación, preferencias de días/tiempo/equipamiento, agrupación por preparación o escalado de batch/rendimiento.
- No hay contenido de conservación/recalentado o fecha de preparación y el sistema no infiere caducidad. Se evita así presentar una fecha no validada como garantía.
- La lista se deriva del plan; los nuevos checks y cantidades se guardan en local, pero todavía no se incluyen en respaldo/restauración autorizados por #142.

## Límites de seguridad alimentaria

Antes de añadir instrucciones, usar fuentes oficiales y presentar límites generales claramente contextualizados. FoodSafety.gov indica refrigerar perecederos dentro de dos horas (una hora sobre 32 °C), enfriar en recipientes poco profundos y usar sobras cocidas refrigeradas en 3–4 días; el gráfico de almacenamiento en frío también indica que los tiempos aplican a refrigeración doméstica a 4 °C o menos. Fuentes: [seguridad al guardar sobras](https://www.foodsafety.gov/food-poisoning/bacteria-and-viruses) y [tabla de almacenamiento frío](https://www.foodsafety.gov/food-safety-charts/cold-food-storage-charts). La guía es estadounidense; su aplicabilidad local debe revisarse antes de presentarla como instrucción universal en otros países.

No deducir seguridad o caducidad de la fecha de compra, de que un ingrediente esté disponible, ni de una etiqueta creada por la app. No recomendar mantener preparaciones toda la semana refrigeradas. Para un MVP seguro, mostrar fuentes/alcance y dejar al usuario registrar cuándo preparó o descartó algo solo si se implementa un modelo explícito; no automatizar vencimientos sin evidencia por tipo de alimento y condición de almacenamiento.

## Próximos cortes de implementación

1. Añadir categorías cuando los datos del catálogo tengan procedencia y clasificación verificables; por ahora los ingredientes se presentan por nombre para no inventar categorías.
2. Diseñar calendario Meal Prep y escalado únicamente cuando receta, rendimiento cocido y porción sean distinguibles; impedir agregación de unidades incompatibles.
3. Trasladar checks/cantidades a respaldo/restauración según la decisión de #142, en una capa aparte del catálogo público.
4. Validar persistencia por semana, cambios del plan, alergias, restricciones, duplicados, offline, reinstalación y accesibilidad en Android/iOS antes del cierre.

Esta implementación parcial no añade calendario, escalado de tandas, categorías, orientación de conservación ni respaldo de los checks; tampoco se ejecutaron pruebas ni validación en dispositivo. #151 permanece abierta.
