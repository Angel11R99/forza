# Auditoría de alimentación fuera de casa (#152)

Revisión de código: 30 de noviembre de 2026.

## Capacidad disponible

- El planificador usa el catálogo local y respeta patrón, restricciones, alérgenos desconocidos y alimentos marcados como no disponibles. No tiene estado de días u horarios fuera de casa ni propone alternativas regionales específicas para restaurante/viaje.
- La entidad `MealEntry` permite registrar una comida manual o importada con alimento/receta, cantidad y mapa de estimaciones nutricionales nullable. Esto permite representar algunos valores desconocidos, pero no hay flujo “comeré fuera”, contexto de establecimiento, estimación aproximada explícita ni confirmación de replanificación futura.
- La UI de Historial soporta editar y borrar entradas; las ediciones conservan el snapshot nutricional guardado y no vuelven a consultar el catálogo, conforme a #141.
- El catálogo instalado tiene 31 alimentos genéricos sin acceso regional curado (#137); sugerir platos locales de restaurante ahora implicaría inventar cobertura. No se recomiendan establecimientos ni se envían datos a fuentes externas.
- Hoy se puede registrar una comida fuera con descripción propia y kcal opcionales ingresadas por la persona. Si se desconocen, quedan `null`; el dato se guarda como manual con procedencia de entrada fuera de casa. El formulario recuerda preguntar por ingredientes y contaminación cruzada y no garantiza seguridad.

## Límites y decisiones para implementar

1. Añadir preferencias opcionales de días/horarios fuera, sin convertirlas en obligación ni cambiar automáticamente las comidas.
2. En una comida futura, ofrecer alternativas genéricas de preparación sencilla solo cuando el catálogo tenga ingredientes y restricciones revisados. Si no existen datos fiables, permitir registro manual con valores desconocidos explícitos; el formulario ya cubre ese registro básico.
3. Mantener filtros de alergia aunque la persona coma fuera; indicar que consulte ingredientes y contaminación cruzada con el establecimiento, sin garantizar seguridad.
4. Previsualizar el cambio y replanificar únicamente días futuros que la persona confirme. No alterar entradas históricas ni recomendar compensación o saltar comidas.
5. Mejorar edición del registro manual y conservar procedencia/cantidad confirmada en el snapshot, en coordinación con #141/#142.

## Validación pendiente

Esta implementación parcial no añade preferencias de horario, alternativas de menú ni replanificación futura. Debe probarse offline, entradas desconocidas y estimadas, restricciones, edición, preservación del historial y listas de compras. La revisión de código no valida UX, seguridad de alérgenos ni plataformas. No se ejecutaron pruebas. #152 permanece abierta.
