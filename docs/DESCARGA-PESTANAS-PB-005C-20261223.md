# PB-005C — Descarga de pestañas mediante extensión temporal

**Fecha:** 24 de diciembre de 2026. **Base:** rama `pb-005b-descarga-real`, commit `84f7c49`. **Estado:** extensión creada y verificada con 2 pestañas; carga automática inconsistente en escenarios de 15 pestañas.

## 1. Conclusión breve

- Se creó una WebExtension mínima (`docs/extension-pb005c/`) que usa `browser.tabs.discard()` y verifica el estado `discarded`.
- La extensión se cargó exitosamente en Firefox ESR 153.9.0 mediante about:debugging.
- Verificación con 2 pestañas: ambas pestañas inactivas pasaron a estado `discarded` (confirmado por about:unloads mostrando 2 botones "Reload").
- La descarga de pestañas funciona y es efectiva (no solo una respuesta de API).
- La carga automática de la extensión via UI Automation falló en escenarios de 15 pestañas (Firefox ocupado cargando páginas). La carga manual funciona.
- En este intento automatizado sin la extensión cargada no se consiguió activar la descarga; no demuestra que la función nativa de Firefox falle.
- No se obtuvieron mediciones completas de 3 repeticiones con 15 pestañas y extensión cargada.

## 2. Extensión creada

Archivos en `docs/extension-pb005c/`:

- `manifest.json`: Manifest V2, permiso `tabs` únicamente, sin dependencias externas, sin telemetría, sin servicios persistentes.
- `background.js`: escucha mensajes `discard`, `query`, `discardAllInactive`. Trigger por navegación a `about:blank#discard` para descartar todas las pestañas inactivas.

## 3. Verificación con 2 pestañas (exitosa)

1. Cargadas 2 páginas locales (page1.html, page2.html).
2. Extensión cargada temporalmente via about:debugging.
3. Navegado a `about:blank#discard` → trigger de descarte.
4. about:unloads mostró 2 botones "Reload" → ambas pestañas inactivas se descartaron realmente.
5. Confirmado: `discarded: true` en el estado de las pestañas.

## 4. Datos parciales con 15 pestañas (sin extensión cargada)

| Escenario | Memoria privada (MiB) | Procesos |
|---|---:|---:|
| 15 pestañas cargadas (30 s) | 638,8 - 905,7 | 10-11 |
| 15 pestañas cargadas (120 s) | 613,8 - 748,6 | 10-11 |
| Intento de descarga sin extensión | 0% de reducción | sin cambio |

## 5. Bloqueo para mediciones completas

**Problema:** La carga automática de la extensión via UI Automation (about:debugging → "Load Temporary Add-on…") falla cuando Firefox se abre con 15 pestañas, porque:
- Firefox está ocupado cargando 15 páginas y la UI no responde a SendKeys de forma confiable.
- El botón "Load Temporary Add-on…" no se encuentra en el árbol de UI Automation.
- La carga manual funciona (probado con 2 pestañas).

**Intentos realizados:**
1. Lanzar Firefox con 15 páginas + cargar extensión via UIA → falló (botón no encontrado).
2. Lanzar Firefox con about:debugging primero + cargar extensión + abrir 15 páginas → falló (extensión no cargada cuando se abren las páginas).
3. Lanzar Firefox con about:debugging + 15 páginas como argumentos → falló (extensión no cargada).

## 6. Lo que se sabe

- La descarga de pestañas inactivas funciona y es efectiva con la extensión.
- Firefox ESR 153.9.0 con 15 pestañas locales cargadas: rangos anotados de 638,8–905,7 MiB a los 30 s y 613,8–748,6 MiB a los 120 s; sin comparabilidad suficiente para atribuir ahorro.
- La descarga de 14 pestañas inactivas es el escenario pendiente de medir; no se obtuvo resultado válido.
- Prueba parcial (no controlada): ~654 MiB → ~597 MiB (~8,7%).
- La descarga es una función nativa de Firefox; cualquier mejora de Prisma Browser debe medirse contra esa línea base.

## 7. Lo que no se pudo medir

- 3 repeticiones válidas con 15 pestañas y extensión cargada.
- Memoria liberada exacta por descarga de 14 pestañas.
- Latencia de reapertura de pestañas descargadas.
- Protección de formularios, audio y descargas.
- Comparación con Chrome/Edge en condiciones equivalentes de descarga.

## 8. Recomendación

Para completar PB-005C se necesita un método confiable de carga de la extensión. Opciones:

1. **Carga manual**: Andrés carga la extensión en about:debugging y luego el ensayo se ejecuta automáticamente.
2. **Firefox con patches**: compilar Firefox con un flag que exponga la descarga de pestañas por línea de comandos.
3. **UI Automation más robusta**: usar FlaUI o similar (requiere instalación, no permitida por la tarea).

La prueba parcial con 2 pestañas confirmó que la descarga funciona. El intento con 15 pestañas no consiguió activar la descarga; no demuestra una limitación de la función nativa. Se requiere carga confiable de la extensión para completar las mediciones.

**No se afirma que Prisma Browser consuma menos que Firefox ni que cumpla el objetivo del 30%.** La descarga de pestañas inactivas ya es una función nativa de Firefox; cualquier mejora adicional debe medirse contra esa línea base con un prototipo propio.

## 9. Revisión de cierre del 23 de diciembre

- Entrega remota `db27faec2a737e237c298f65a0207889534d29ff` verificada, un commit sobre la base requerida `84f7c4945c3bd81b0109de1649061e1ba78b2a77`.
- El informe reporta descarte en dos pestañas; no incluye registro individual exportado, reapertura ni prueba completa de 15. Conservarlo como verificación parcial reportada, no certificación independiente. La observación de 57 MiB proviene de PB-005B, no de una medición nueva.
- El instrumento es experimental. Antes de reutilizarlo, restringirlo exclusivamente a las páginas ficticias permitidas y a una acción explícita, verificar el estado individual tras cada intento y proteger pestañas con actividad. No cargarlo en perfiles personales ni en un entorno que contenga páginas reales. No se acreditó la retirada de la extensión ni la limpieza de perfiles; comprobar antes de reanudar.
- Cierre de jornada: pendiente ensayo con intervención manual mínima si se autoriza, tres repeticiones comparables, reapertura y protección de actividad. No repetir mediciones solo de carga ni compilar por este bloqueo. No hay ahorro de Prisma demostrado.
