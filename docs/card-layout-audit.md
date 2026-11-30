# Revisión de ancho de tarjetas

`AppSurfaceCard` no fuerza el ancho: esa decisión depende del padre. Esto
permite usarlo en listas verticales y en filas compactas sin provocar overflow.
Las listas que necesitan alinear los bordes pueden activar `expand: true` bajo
un constraint horizontal finito.

## Corrección aplicada

En Nutrición > Semana, `_WeekTab` coloca cada `_MealCard` en una `Column` con
alineación inicial. Eso permitía que el ancho dependiera del texto de la receta.
`_MealCard` ahora solicita expansión mediante `AppSurfaceCard.expand`, por lo
que Hoy y Semana usan el ancho disponible de su lista y conservan altura natural
para nombres e ingredientes largos.

## Revisión de rutas

Se ajustaron tarjetas ubicadas en columnas verticales de Inicio, Actividad,
Ejercicios, Progreso, Perfil y onboarding para que ocupen el ancho disponible.
Nutrición > Hoy/Semana y la búsqueda de alimentos ya usan expansión en sus
tarjetas de lista. Las cuadrículas mantienen la anchura de su celda; controles
compactos y elementos dentro de filas no fuerzan el ancho de la pantalla. No se
impuso altura global: cada tarjeta conserva la altura que requiere su contenido.

| Ruta inspeccionada | Decisión |
| --- | --- |
| Inicio | Resumen semanal y enlace de Nutrición se expanden dentro de la columna. |
| Actividad | Calendario y detalle de la fecha seleccionada usan el ancho útil. |
| Ejercicios | Tarjeta compartida llena la celda de cuadrícula o la fila de lista. |
| Progreso | Resumen, tendencia, objetivos, historial y accesos a detalles se alinean. |
| Perfil | Identidad y grupos de ajustes comparten los márgenes de la columna. |
| Onboarding | Configuración semanal y guía de recuperación usan el ancho del paso. |
| Nutrición | Las listas de comidas ya se expandían; catálogo de alimentos conserva ese contrato. |

`AppSurfaceCard.expand` sigue siendo opt-in porque el componente también se usa
en filas, cuadrículas y controles compactos. La prueba
`test/app_surface_card_layout_test.dart` verifica tanto el ancho completo bajo
una restricción finita de 320 dp como el ancho natural por defecto.

La comprobación visual en Android/iOS, 320 dp, tablet, texto 2×, orientación,
temas e idiomas permanece pendiente; este entorno no aporta emulador Android ni
Xcode/iOS. La suite completa se ejecutó: el análisis global pasa, pero hay
14 pruebas fallaron en otros flujos (incluidos accesibilidad del shell,
persistencia/backup, evolución corporal y varios casos de Nutrición); el test
de `ProgressView` y los tests focalizados de Inicio, Actividad, Perfil,
onboarding, catálogo de ejercicios y `AppSurfaceCard` pasaron. El análisis global
`flutter analyze --fatal-infos` pasó. No se afirma validación visual completa.
