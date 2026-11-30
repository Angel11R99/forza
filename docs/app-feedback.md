# Feedback breve en la aplicación

`AppFeedback` (`lib/ui/core/feedback/app_feedback.dart`) ofrece un punto único
para mensajes transitorios en cualquier ruta. `MaterialApp` conecta la clave
global de `ScaffoldMessenger`, por lo que los módulos no necesitan conservar un
`BuildContext` para presentar el mensaje.

Los mensajes se localizan en la interfaz que conoce la operación y se envían
solo después de confirmar su resultado:

```dart
AppFeedback.success(context.l10n.activitySkipUndone);
AppFeedback.error(
  context.l10n.activityRescheduleConflict,
  deduplicationKey: 'profile-settings-save-failed',
);
AppFeedback.show(
  context.l10n.activitySessionSkipped,
  severity: AppFeedbackSeverity.info,
  action: AppFeedbackAction(label: undoLabel, onPressed: undo),
);
```

Use feedback breve para confirmaciones importantes y errores recuperables. No lo
use para validaciones de campos, estados que deben permanecer visibles,
confirmaciones destructivas, información médica o notificaciones del sistema.
Una acción debe corresponder a una operación real. Las claves de deduplicación
son opcionales y suprimen repeticiones durante tres segundos. `clear()` vacía
mensajes y claves al cambiar o cerrar la cuenta; el shell raíz escucha la
identidad y limpia ese estado automáticamente.

Las llamadas reemplazan los avisos en cola para conservar solo el actual y el
más reciente; un aviso con acción descarta el actual para que Deshacer/Reintentar
no quede esperando detrás de mensajes anteriores. Se usa en Actividad, Inicio,
Nutrición, Progreso, Ejercicios, Perfil, onboarding y respaldo. Los errores que
necesitan resolución siguen dentro del formulario o pantalla cuando corresponde.
