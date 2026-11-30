# Revisión de espaciado de formularios

La revisión de código cubrió Inicio, Actividad, Ejercicios, sesión activa,
Progreso, Perfil, nutrición, conexiones de salud, onboarding y ajustes, además
de los tokens globales `AppSpacing` y `InputDecorationTheme`.

## Cambios aplicados

- Se añadieron tokens semánticos para separación etiqueta-control, entre campos
  y entre secciones; los valores reutilizan la escala existente.
- Perfil nutricional separa las secciones personales, preferencias y
  restricciones, y deja espacio consistente entre selectores, ayudas,
  presupuesto, país y región.
- Conexiones de salud separa la introducción de la tarjeta informativa y las
  filas de permisos. Cada explicación permanece asociada a su checkbox, con
  altura natural y el control alineado al inicio.
- Los mensajes de resultado de Health connections usan `AppFeedback`, sin
  alterar permisos ni lógica de importación.
- No se encontraron alturas fijas en campos de formulario durante la auditoría
  estática; las alturas fijas observadas pertenecen a gráficos, imágenes o
  controles con tamaño táctil. Los dos textos con ellipsis encontrados están
  en tarjetas de comida, fuera de los formularios revisados.
- El tema global permite hasta tres líneas para ayudas y errores de campos
  Material, también en formularios de otras áreas. En Editar perfil, la nota
  del nombre ahora usa el espacio semántico `formHelp` en lugar del espacio
  mínimo `x1`.

## Superficies de entrada revisadas

La pasada estática cubre la edición del plan y el registro de series durante el
entrenamiento; búsqueda y filtros de Ejercicios; calendario y reprogramación en
Actividad; medidas y objetivos en Progreso; nombre, ajustes, perfil nutricional
y permisos de salud en Perfil; y registro de comidas, cantidades, hidratación,
recetas propias y código de barras en Nutrición. Los datos numéricos usan tipos
de teclado y unidades acordes al dato; los formularios editables tienen etiquetas
y validación donde el campo es obligatorio. Los buscadores conservan una pista
visible de búsqueda; los controles de fecha y selección no se implementan como
campos de texto.

## Verificación del 30-11-2026

La inspección manual en Flutter Web recorrió Perfil > Nutrición y el editor de
metas de Progreso, junto con Inicio y Actividad, en un viewport de 428 × 760 con
tema oscuro. Los campos numéricos muestran teclado/tipo esperado y unidad, las
etiquetas continúan asociadas a sus valores y las ayudas se envuelven sin
recortes en las capturas observadas. La suite Flutter y
`flutter analyze --fatal-infos` pasan.

Esta pasada no cubrió cada campo, diálogo y estado en ambos temas ni tamaños.
Siguen pendientes capturas comparativas y validación en Android/iOS, 320 dp,
tablet, texto 2×, orientación, teclado, scroll, SafeArea y lectores de pantalla.
No hay emulador Android ni Xcode/iOS en este entorno; el build nativo Windows se
detiene por falta de ATL (`atlbase.h`). No se declara #168 validado en todos los
criterios.
