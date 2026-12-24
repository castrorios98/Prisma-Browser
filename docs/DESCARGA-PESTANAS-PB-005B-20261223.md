# PB-005B — Desbloqueo y medición de descarga de pestañas

**Fecha:** 24 de diciembre de 2026. **Base:** rama `pb-005-descarga-pestanas`, commit `663bc84`. **Estado:** bloqueo documentado; no se obtuvo medición válida de descarga controlada.

## 1. Conclusión breve

- No se logró medir la descarga de pestañas inactivas de forma controlada y reproducible.
- La única prueba parcialmente exitosa (20 clics en el botón "Unload" de about:unloads) redujo la memoria privada de ~654 MiB a ~597 MiB (~8,7%), pero no fue controlada ni reproducible.
- El bloqueo específico es la inconsistencia de UI Automation con Firefox: la navegación por SendKeys (Ctrl+T, Ctrl+L, about:unloads) funciona en algunas ejecuciones pero no en otras, sin causa identificable.
- No se repitió la medición de carga como si fuera válida; se documenta el bloqueo exacto.

## 2. Lo que sí se midió

### Carga de 15 pestañas (Firefox ESR 153.9.0, perfil temporal aislado)

| Repetición | 30 s (privado) | 120 s (privado) | Procesos |
|---:|---:|---:|---:|
| 1 | 638,8 | 637,5 | 11 |
| 2 | 657,5 | 681,6 | 11 |
| 3 | 850,1 | 726,8 | 11 |
| 4 | 905,7 | 748,6 | 11 |
| 5 | 654,0 | 654,0 | 11 |

(Mediana de las cinco repeticiones: 657,5 MiB a los 30 s y 681,6 MiB a los 120 s. Las repeticiones 3 y 4 se conservan; no hay evidencia suficiente para excluirlas.)

### Prueba parcial de descarga (no controlada)

- Una ejecución logró hacer clic en el botón "Unload" de about:unloads 20 veces consecutivas.
- Memoria privada bajó de ~654 MiB a ~597 MiB (~57 MiB, ~8,7%).
- No se verificó qué pestañas se descargaron realmente ni si se recargaron.
- No se midió latencia de reapertura.
- No se repitió ni se validó.

## 3. Bloqueo específico

**Problema:** UI Automation de Windows (System.Windows.Automation) puede encontrar la ventana de Firefox (`MozillaWindowClass`) de forma intermitente, pero la navegación por SendKeys (Ctrl+T para nueva pestaña, Ctrl+L para barra de direcciones, escritura de "about:unloads", Enter) falla de forma inconsistente:

- En algunas ejecuciones, about:unloads se carga correctamente y se encuentra el botón "Unload".
- En otras, el título de la ventana sigue siendo "PB004 Page 1" y no se encuentran botones "Unload".
- No se identificó la causa: puede ser timing, foco de ventana, o carga de 15 pestañas ocupando recursos de UI.
- El método `SetForegroundWindow` no garantiza que Firefox reciba el foco de teclado.

**Intentos realizados:**
1. Ctrl+T + Ctrl+L + about:unloads + Enter (funcionó en 1 de varias ejecuciones).
2. about:unloads como 16ª pestaña al lanzar Firefox (no funcionó: title no cambió).
3. Ctrl+9 para ir a la última pestaña (no funcionó: title no cambió).
4. Ciclar pestañas con Ctrl+Tab para encontrar "Tab Unloading" (no funcionó).

**Alternativa no ejecutada:** extensión local con `browser.tabs.discard()` (requiere autorización explícita de Andrés y carga en about:debugging).

## 4. Lo que no se pudo medir

- Memoria liberada por descarga de 14 pestañas de forma controlada.
- Latencia de reapertura de pestañas descargadas.
- Protección de formularios, audio y descargas bajo política automática.
- Comparación con Chrome/Edge en condiciones equivalentes de descarga.
- Porcentaje de ahorro real frente a Firefox original.

## 5. Limitaciones

- Páginas locales ligeras, no sitios reales.
- UI Automation intermitente; no se pudo automatizar de forma confiable.
- No se verificó qué pestañas se descargaron realmente en la prueba parcial.
- No se midió arranque frío/caliente ni latencia de cambio de pestaña con instrumentación automática.

## 6. Recomendación

Para completar PB-005B se necesita un método confiable de descarga de pestañas. Opciones:

1. **Extensión WebExtension local** con `browser.tabs.discard()` y verificación de estado `discarded`: requiere autorización de Andrés para cargar en Firefox temporalmente (no instalar en perfil personal, no descargar de terceros).
2. **Firefox con patches**: compilar Firefox con un flag que exponga la descarga de pestañas por línea de comandos o API.
3. **UI Automation más robusta**: usar FlaUI o similar (requiere instalación, no permitida por la tarea).

La prueba parcial sugiere que la descarga de pestañas podría reducir ~8,7% de memoria, pero esto no es suficiente para alcanzar la meta provisional del 30% y no fue verificado.

**No se afirma ahorro de Prisma Browser frente a Firefox original.** La descarga de pestañas inactivas ya es una función nativa de Firefox; cualquier mejora adicional debe medirse contra esa línea base.

## 7. Revisión de la entrega

- Base remota verificada: `663bc843a5945351fc4c91d996b1ad04ff8a34bc` es el ancestro directo de la entrega `be519a6ba9b904884b84bc9a4755a7af6820665b`; continuidad correcta.
- Los 57 MiB de diferencia corresponden a una observación aislada, no una medida reproducible atribuible a la descarga. No permiten concluir que el objetivo del 30 % sea alcanzable o inalcanzable.
- Siguiente prueba condicionada a autorización: extensión local temporal, con permisos mínimos, perfiles aislados y verificación individual de `discarded` antes y después. Medir memoria de todos los procesos, instrumentación comparable, reapertura y protección de actividad. No repetir la prueba de carga sin antes demostrar descarga controlada.
