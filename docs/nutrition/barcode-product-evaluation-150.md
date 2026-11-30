# Evaluación de código de barras y Open Food Facts (#150)

Revisión del repositorio y fuentes oficiales: 30 de noviembre de 2026.

## Estado del repositorio

No hay referencias a `mobile_scanner`, Open Food Facts ni consulta de códigos de barras en `pubspec.yaml`, `pubspec.lock` o `lib/`. El registro manual del catálogo local sigue disponible. No se añadió dependencia ni se hizo petición al servicio.

## Fuentes verificadas

- [`mobile_scanner` en pub.dev](https://pub.dev/packages/mobile_scanner): la versión publicada más reciente mostrada al revisar fue 7.5.0, con soporte Android e iOS. La licencia del paquete es BSD-3-Clause. La compatibilidad exacta con la versión fijada de Flutter y los ajustes nativos deben confirmarse al implementar y compilar ambas plataformas.
- [API Open Food Facts](https://openfoodfacts.github.io/documentation/docs/Product-Opener/api/): lecturas de producto limitadas a 15 solicitudes/minuto por usuario; búsquedas a 10/minuto. La documentación recomienda no implementar búsqueda mientras se escribe y exige un `User-Agent` identificable. Para el MVP conviene consultar solamente tras escanear o introducir explícitamente un código.
- [Endpoint de lectura v3](https://openfoodfacts.github.io/documentation/docs/Product-Opener/v3/products/get-api-v3-product-code/): permite consultar un producto por código. Hay que tratar por separado producto ausente, respuesta incompleta, fallo de red y códigos inválidos.
- [Licencias de Open Food Facts](https://openfoodfacts.github.io/documentation/docs/Product-Opener/api/tutorials/license-be-on-the-legal-side/): la base usa ODbL y el contenido individual tiene Database Contents License; imágenes tienen licencia CC BY-SA y posibles derechos adicionales. No reutilizar imágenes en esta función hasta completar una revisión específica.

## Criterio recomendado de integración

1. Escanear de forma opcional con permiso de cámara solicitado en contexto y ofrecer entrada manual del código; la biblioteca local y entrada manual siguen funcionando sin cámara ni red.
2. Consultar solo tras acción explícita, con `User-Agent` de FORZA, límite de concurrencia y errores acotados. No usar búsqueda incremental ni subir fotos.
3. Tratar cada respuesta como dato de tercero: confirmar nombre, tamaño/porción, unidades, valores por 100 g/ml e ingredientes antes de guardarla. Un campo ausente conserva estado desconocido; nunca se transforma en cero.
4. Conservar en el registro un snapshot inmutable de lo confirmado y su fuente/fecha/código. Corregir localmente no publica una edición a Open Food Facts ni reescribe el historial previo.
5. Ante alergia, ingrediente compuesto o alérgeno desconocido, no recomendar automáticamente el producto. Mostrar procedencia y recordar contrastar la etiqueta física.
6. Separar metadatos de producto de alimentos genéricos del catálogo, tal como exige #137; persistencia, consentimiento y backup se deben coordinar con las brechas de #142.

## Pendientes antes de habilitar

- Medir cobertura y calidad real por país piloto con una muestra controlada; la disponibilidad de API no demuestra cobertura o exactitud local.
- Revisar obligación ODbL, `User-Agent`, política de privacidad y atribuciones para la distribución de FORZA.
- Implementar adaptador y cache local fechada, fixtures de datos parciales/unidades/errores, y probar códigos inválidos, duplicados, denegación de cámara, uso offline y escaneo/confirmación en Android e iOS.

La evaluación no equivale a revisión legal, clínica ni a una prueba de dispositivo. La issue permanece abierta y no se añadió dependencia.
