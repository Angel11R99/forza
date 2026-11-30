# Revisión de espaciado de formularios

Se revisaron los formularios de Perfil nutricional y Conexiones de salud, junto
con los tokens globales de `AppSpacing` y `InputDecorationTheme`.

## Cambios aplicados

- Se añadieron tokens semánticos para separación etiqueta-control, entre campos
  y entre secciones; los valores reutilizan la escala existente.
- Perfil nutricional ahora separa las secciones personales, preferencias y
  restricciones, y deja aire consistente entre selectores, su explicación,
  presupuesto, país y región. Las ayudas y etiquetas siguen permitiendo crecer
  con el contenido.
- Conexiones de salud separa la introducción de la tarjeta informativa y las
  filas de permisos. Cada explicación permanece asociada a su checkbox, con
  altura natural y el control alineado al inicio.
- Los mensajes de resultado de Health connections usan `AppFeedback`, sin
  alterar permisos ni lógica de importación.

La auditoría global de todas las demás rutas y la validación visual en Android e
iOS, tamaños de pantalla, temas, idiomas, texto ampliado, teclado y lectores de
pantalla siguen pendientes antes de cerrar #168.
