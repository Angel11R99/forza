# Mapa actual de experiencia de Nutrición (#140)

## Recorridos que ya existen

- Inicio mantiene cinco áreas de navegación y muestra un bloque compacto con
  acceso a Nutrición; Perfil ofrece Perfil nutricional y Mi plan nutricional.
- Mi plan abre la pantalla integrada con destinos internos Hoy, Semana, Recetas,
  Compras e Historial. No se añadió una sexta pestaña de navegación principal.
- El estado sin perfil ofrece configurar preferencias y registrar alimento o
  hidratación; carga, fallo recuperable y ausencia de comidas compatibles tienen
  pantallas/acciones explícitas. El historial sigue disponible sin plan.
- La pantalla usa persistencia local y catálogo empaquetado; los recorridos
  básicos no requieren iniciar sesión ni conexión de red. Perfil concentra
  preferencias y entradas a permisos de salud/sincronización.

## Huecos observados

- No se encontró un control de receta/ingrediente «No lo consigo» que marque un
  alimento como no disponible y proponga una alternativa. El modelo conserva
  `unavailableFoodIds` y el generador lo filtra, pero el formulario visible no
  permite editar esa lista. Por tanto, #140 todavía no integra el flujo de
  disponibilidad que pide junto a #137/#139.
- El bloque de Inicio abre el módulo, pero no muestra resumen de plan,
  hidratación o comida registrada; se mantiene breve y evita inventar datos.
- La pantalla declara estimaciones del catálogo general, pero no existe una
  etiqueta de conectividad en nutrición porque el catálogo y registros usados
  son locales. No prometer disponibilidad en una región.
- Hay entradas para revisión desde Nutrición y Progreso, y para hidratación en
  Hoy. Las funciones futuras de escáner, meal prep y comer fuera dependen de
  #150–#152 y no se deben presentar como disponibles antes de implementarlas.

La revisión de código confirma la jerarquía y destinos actuales; no equivale a
un prototipo probado con usuarios ni a capturas de Android/iOS. #140 sigue
abierta hasta implementar el flujo contextual de alternativa y validar
accesibilidad, idioma, tema, tamaños y uso con invitados.
