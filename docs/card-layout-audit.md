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

Se revisaron las estructuras que alojan tarjetas compartidas en Inicio,
Actividad, Ejercicios, Progreso y Perfil, además de las vistas de Nutrición. Las
tarjetas dentro de listas o columnas con constraints finitos pueden expandirse;
las tarjetas en filas, opciones compactas y cuadrículas mantienen el ancho que
define su layout padre. No se impuso ancho ni altura global a todas las
instancias de `AppSurfaceCard`.

La comprobación visual en Android/iOS, 320 dp, tablet, texto 2×, orientación,
temas e idiomas, así como la matriz de overflow y las pruebas de widgets,
permanece pendiente antes de cerrar #162.
