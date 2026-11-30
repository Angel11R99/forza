# Auditoría de persistencia y privacidad nutricional (#142)

Fecha de revisión: 2026-11-30  
Firestore: edición Standard, proyecto `forza-6cd98`, región `us-east1`.

## Estado observado

| Dato | Almacenamiento actual | Respaldo JSON | Sincronización de nube |
| --- | --- | --- | --- |
| Perfil nutricional | Drift/SQLite (`nutritionProfiles`), con migración desde `SharedPreferences` legado | Sí | Incluido solo con consentimiento nutricional |
| Comidas registradas | Drift/SQLite (`nutritionMealLogs`) | Sí | Incluido solo con consentimiento nutricional |
| Hidratación e indicador | `SharedPreferences` (`nutrition_hydration_v1`) | Sí | El respaldo los filtra sin consentimiento y los mantiene en remoto al revocar consentimiento sin pedir borrado; la persistencia no es Drift |
| Recetas privadas | `SharedPreferences` (`nutrition_private_recipes_v1`) | No | No |
| Favoritos del catálogo | `SharedPreferences` (`nutrition_catalog_recipe_favorites_v1`) | No | No |
| Revisión del plan y comentarios | `SharedPreferences` vía `ProfilePreferencesStorage` (`nutrition_review_v1`) | No | No |
| Catálogo regional estático | Asset público de solo lectura | No como datos personales | No |
| Datos de HealthKit/Health Connect | Registros del módulo Health según consentimiento de plataforma | No se observó integración en el respaldo nutricional | No se observó sincronización por este flujo |

## Controles existentes

- `BackupRepository` exporta el perfil, las comidas y la hidratación. La validación y restauración aceptan campos nutricionales ausentes, permitiendo leer respaldos antiguos.
- `withoutNutrition` quita esos campos al preparar una subida sin consentimiento. `retainRemoteNutrition` conserva el snapshot remoto al revocar consentimiento sin solicitud de borrado. La retirada del consentimiento, por sí sola, no equivale a borrar datos remotos.
- El consentimiento nutricional y los estados de sincronización están separados por UID en `ProfileSettingsRepository`; el perfil local se identifica con `id = 'local'` en la base local.
- El catálogo público no se mezcla con el snapshot personal.

## Brechas para completar la issue

1. Trasladar hidratación a Drift con migración versionada, manteniendo compatibilidad de lectura y restauración de datos existentes.
2. Definir respaldo, restauración, borrado y consentimiento para recetas privadas, favoritos, revisiones y futuras preferencias de acceso/país; hoy quedan fuera del respaldo actual.
3. Formalizar revocación con opción explícita para borrar el snapshot nutricional remoto; el comportamiento actual lo conserva.
4. Verificar con reglas Firestore que lecturas/escrituras se limiten al UID propietario y probar cambio de cuenta, invitado y restauración. La inspección local no prueba las reglas desplegadas.
5. Completar pruebas de migración sin pérdida, reinicio, modo offline, respaldo antiguo/nuevo, conflictos, errores de red, borrado local/remoto y consentimiento. No se ejecutaron pruebas ni se afirmó validación de dispositivo en esta auditoría.
6. Para HealthKit/Health Connect, mantener consentimiento/autorización de plataforma específico y no añadir esos datos al respaldo de nube automáticamente.

## Decisión de alcance

No se cambiaron reglas Firestore, infraestructura ni esquema de almacenamiento durante esta auditoría. Los puntos de aceptación requieren implementación y validación adicionales; la issue permanece abierta.
