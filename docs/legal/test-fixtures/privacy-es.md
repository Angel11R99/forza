# Política de privacidad de FORZA — DATOS DE PRUEBA

> **DOCUMENTO FICTICIO DE PRUEBA. NO ES UNA POLÍTICA VIGENTE Y NO SE DEBE
> PUBLICAR NI MOSTRAR A USUARIOS.** Todos los valores legales y de contacto son
> ficticios; el contenido requiere verificación y revisión jurídica.

- Versión de fixture: `TEST-v0.1`
- Fecha de prueba: `2026-11-30` (no es fecha de vigencia)
- Responsable ficticio: `FORZA Example Test, S.A. [ENTIDAD FICTICIA]`
- Contacto ficticio: `privacy-test@example.invalid`
- Dirección ficticia: `123 Calle de Prueba, Ciudad Ejemplo, 00000 [FICTICIA]`
- Jurisdicción y países: `[NO DEFINIDOS — TEST; PENDIENTES DEL PROPIETARIO]`
- Base jurídica: `[MARCADOR DE PRUEBA — NO DETERMINADA]`
- Retención: `[MARCADOR DE PRUEBA — PENDIENTE DE DEFINIR]`

## 1. Información que puede tratar la versión actual

- **Inicio de sesión:** Google/Firebase Authentication puede procesar correo,
  nombre, foto, proveedor e identificadores técnicos de cuenta durante el
  acceso. Firebase Auth también puede tratar datos técnicos según su
  documentación.
- **Copia de cuenta opcional:** si la persona la activa, el respaldo de
  Firestore puede incluir preferencias de la aplicación, plan e historial de
  entrenamiento, sesiones activas, objetivos y medidas corporales.
- **Nutrición opcional:** los datos nutricionales de la copia se filtran salvo
  que se active su autorización separada. Pueden abarcar perfil, registro de
  comidas, hidratación, recetas privadas, favoritos y revisiones.
- **Salud del dispositivo:** los registros importados de HealthKit y Health
  Connect no forman parte de este flujo de respaldo nutricional en la
  implementación auditada.
- **Datos locales:** el dispositivo conserva una copia para uso offline y la
  app aún ofrece importación/exportación JSON. Los archivos exportados quedan
  bajo el control de quien los guarda.

## 2. Finalidades, servicios y ubicación

El acceso de Google permite autenticación. La copia opcional de Firestore
permite sincronizar/restaurar datos del perfil entre sesiones o dispositivos,
según las opciones activadas. Firebase/Google presta los servicios de
autenticación y almacenamiento. El repositorio configura Firestore en
`us-east1`, pero esa configuración no fue verificada en consola y no determina
por sí sola todas las operaciones o ubicaciones de procesamiento de Google.

La base jurídica por país, transferencias aplicables, destinatarios completos,
telemetría de terceros y retención efectiva permanecen sin definir en este
fixture. No afirma que no haya publicidad, terceros o tratamientos técnicos.

## 3. Autorizaciones y datos sensibles

La copia en la nube está desactivada hasta que la persona la habilita; los datos
nutricionales requieren un control separado. Este consentimiento no equivale a
autorizar la subida de datos de HealthKit o Health Connect. No se deben activar
transferencias de salud sin verificar permisos, finalidad, plataforma y una
autorización específica permitida.

## 4. Conservación, acceso y eliminación

La opción actual puede borrar el perfil/copia de Firestore manteniendo los
datos locales; no elimina por sí sola la cuenta de Firebase Authentication.
Períodos concretos de conservación, excepciones, rectificación, acceso,
portabilidad y procedimiento para eliminar cuenta necesitan definición real y
revisión jurídica. El correo `.invalid` no recibe solicitudes.

## 5. Proveedores y referencias

Las referencias de prueba son [Apple App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/), [Google Play User Data policy](https://support.google.com/googleplay/android-developer/answer/10144311) y [Firebase Privacy and Security](https://firebase.google.com/support/privacy). Son documentación de proveedor/plataforma, no validan el cumplimiento de FORZA.

**Fin del fixture. No usar para consentimiento, tiendas ni solicitudes de derechos.**
