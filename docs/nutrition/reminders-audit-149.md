# Auditoría de recordatorios de nutrición (#149)

Revisión de código: 30 de noviembre de 2026.

## Estado encontrado

- `NotificationSettings` contiene solo `workoutReminders`, `reminderHour` y `reminderMinute`; los valores predeterminados dejan las notificaciones apagadas.
- La sección actual de Perfil edita únicamente recordatorios de entrenamiento y un único horario. `WorkoutReminderRepository` cancela y vuelve a programar sus propios IDs al sincronizar la agenda de sesiones; consulta zona horaria del dispositivo y limita la cola a 50 avisos.
- `LocalNotificationService` ya solicita permisos por plataforma, comprueba si están habilitados y usa notificaciones locales. No existe una configuración, horario o política de privacidad de notificaciones para comidas, hidratación o preparación de comidas.
- El registro de comidas y la hidratación no notifican ni intentan estimar si el usuario ya comió/bebió. La revisión #147 no emite recordatorios.
- El backup incluye `NotificationSettings` de entrenamiento. Añadir preferencias nutricionales requiere definir versionado/migración y sus controles de backup; no deben quedar acopladas al consentimiento de nube nutricional sin decisión explícita.

## Implementación necesaria

1. Extender preferencias con tipos y horarios nutricionales apagados por defecto, pausa/silencio y días seleccionables; preservar compatibilidad con JSON antiguo que solo tiene campos de entrenamiento.
2. Aislar IDs/payloads de cada clase de recordatorio para que la resincronización de comidas nunca cancele entrenamientos. Recalcular de forma idempotente ante cambios de zona horaria, agenda o preferencias.
3. Pedir permiso desde una explicación contextual, manejar denegación y reinicio del sistema, y mostrar mensajes neutrales sin contenido sensible en pantalla bloqueada.
4. Definir política para evitar avisos después de registros confirmados sin leer ni subir datos fuera del dispositivo. Aceptar que el sistema puede retrasar o no entregar avisos.
5. Añadir navegación al destino correcto al tocar y controles desde un único lugar en Perfil, con acceso contextual desde Nutrición.

## Validación pendiente

Permisos y denegación, reinicio, horario de verano/cambio de zona, cancelación y ausencia de duplicados necesitan evidencia Android/iOS. En este cambio de auditoría no se ejecutaron pruebas. La issue permanece abierta hasta implementar y comprobar el flujo completo.
