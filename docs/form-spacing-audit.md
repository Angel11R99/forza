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

## Validación pendiente

La auditoría de código fuente no equivale a revisión visual. Siguen pendientes
capturas comparativas y validación en Android e iOS, tamaños de pantalla,
temas, idiomas, texto ampliado, teclado, scroll, SafeArea y lectores de pantalla
antes de cerrar #168. Las alturas de botones o visualizaciones con contenido
variable también requieren contraste visual con texto ampliado.
