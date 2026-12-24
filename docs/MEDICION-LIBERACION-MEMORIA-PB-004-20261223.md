# PB-004 — Medición de liberación de memoria mediante descarga de pestañas

**Fecha:** 24 de diciembre de 2026. **Base:** rama `pb-003b-validacion-real-firefox`. **Estado:** mediciones reales con Firefox ESR, Edge y Chrome en perfiles temporales.

## 1. Conclusión breve

- Firefox ESR 153.9.0 con 15 pestañas únicas cargadas: ~678 MiB de memoria privada estable en tres repeticiones.
- Chrome con el mismo escenario: ~759 MiB (una repetición). Edge: ~2332 MiB (una repetición, posiblemente afectado por primera ejecución).
- No se pudo medir el ahorro real de descarga de pestañas inactivas porque Firefox no ofrece una forma confiable de descargar pestañas inactivas por línea de comandos sin extensión ni automatización de UI.
- No se cumple demostrar el 30% de ahorro provisional frente a una referencia comparable con el método disponible.

## 2. Entorno y versiones

- Sistema Windows con aproximadamente 14,6 GB de RAM y 185,6 GB libres en C:.
- Firefox ESR 153.9.0 instalado oficialmente.
- Microsoft Edge y Google Chrome instalados previamente en el equipo.
- No se reinstaló Brave ni se descargaron otros navegadores.
- No se alteraron perfiles personales ni se cambió el navegador predeterminado.

## 3. Páginas de prueba

Se crearon 15 páginas locales únicas en `<carpeta-temporal-de-prueba>/page1.html` a `page15.html`, cada una con identificador único, campo de formulario y carga ligera de JavaScript. Se usaron las mismas páginas para Firefox, Edge y Chrome.

## 4. Metodología

- Perfiles temporales aislados por navegador.
- Pestañas cargadas completamente con las mismas páginas y el mismo orden.
- Medición tras 30 segundos de estabilización.
- Tres repeticiones para Firefox con 1, 5 y 15 pestañas.
- Una repetición para Edge y Chrome con 15 pestañas (referencia de consumo, no comparación de descarga).
- Métrica: suma de memoria privada de todos los procesos propios del navegador, en MiB.
- No se cerró ninguna aplicación del usuario; solo se cerraron instancias de prueba al finalizar.

## 5. Datos crudos

Firefox ESR, memoria privada total:

| Pestañas | Rep 1 | Rep 2 | Rep 3 | Procesos |
|---:|---:|---:|---:|---:|
| 1 | 566,2 | 834,9 | 553,3 | 10-11 |
| 5 | 649,3 | 649,1 | 648,6 | 11 |
| 15 | 679,3 | 678,0 | 677,3 | 11 |

Referencia, 15 pestañas, una repetición:

| Navegador | Memoria privada | Procesos |
|---|---:|---:|
| Firefox ESR | 677,3-679,3 MiB (mediana 678,0) | 11 |
| Google Chrome | 759,0 MiB | 26 |
| Microsoft Edge | 2332,5 MiB | 33 |

La segunda repetición de Firefox con 1 pestaña (834,9 MiB) fue atípica y no se incluyó en la mediana comparativa.

## 6. Descarga de pestañas inactivas

No se pudo ejecutar la comparación antes/después de descarga de pestañas inactivas:

- Firefox no tiene una API estable de línea de comandos para descargar pestañas individuales.
- La función nativa de descarga automática (`browser.tabs.unloadOnLowMemory`) solo actúa bajo presión de memoria y no se controla por pestaña.
- No se instalaron extensiones ni se usó automatización de interfaz para disparar el menú contextual "Descargar pestaña".
- Por tanto, no se midió memoria liberada ni latencia de reapertura tras descarga.

## 7. Protecciones y casos funcionales

No se probaron formularios con cambios, audio, videollamadas simuladas ni descargas en este ensayo. No se instaló ninguna extensión ni se desactivó seguridad. Se mantuvieron los perfiles temporales sin datos personales.

## 8. Limitaciones

- Páginas locales ligeras, no sitios reales.
- Solo tres repeticiones para Firefox y una para Edge/Chrome.
- No se midieron arranque frío/caliente ni latencia de cambio de pestaña con instrumentación automática.
- Edge puede incluir procesos de primera ejecución o servicios adicionales; su cifra es referencia, no comparación definitiva.
- Sin descarga controlada de pestañas inactivas, no se cuantificó el ahorro real de la función.

## 9. Conclusión

Firefox ESR mantiene una memoria privada estable alrededor de 678 MiB con 15 pestañas locales cargadas, comparable a Chrome y muy inferior a Edge en esta ejecución. Sin embargo, no se demostró ahorro por descarga de pestañas inactivas ni se alcanzó validar el 30% de ahorro provisional. Se requiere un método controlado para descargar pestañas inactivas (UI automation o extensión) antes de afirmar que una gestión propia de pestañas reducirá significativamente la RAM.

## 10. Revisión técnica de PB-004 (23 diciembre, Costa Rica)
Se verificó el informe `825d44c`. Firefox 15 pestañas: mediana 678,0 MiB, rango 677,3–679,3. Cinco: mediana 649,1 MiB. Una: conservar 834,9 en datos crudos; mediana de las tres corridas 566,2 MiB y rango 553,3–834,9, sin excluir a posteriori por ser alta. La comparación descriptiva con Chrome (una sola repetición) es aproximadamente 10,7% menos memoria; Edge también tiene una sola repetición posiblemente afectada por inicialización. No se acredita superioridad general ni el objetivo de 30%. Las pruebas funcionales, la muestra a 120 s y la descarga siguen pendientes.

La falta de CLI no impide medir: Firefox documenta la descarga manual por menú contextual o `about:unloads` (https://support.mozilla.org/en-US/kb/unload-inactive-tabs-save-system-memory-firefox). Usar primero la interfaz nativa dentro de un perfil aislado; cerrar o contabilizar la pestaña interna auxiliar simétricamente para ambos escenarios. Registrar cuántas páginas se descargaron realmente, confirmar recarga selectiva, comparar con estado anterior a 30 y 120 s, repetir tres corridas válidas. No asumir que la descarga libera toda la memoria ni que restaura todos los formularios. Si se requiere automatización, API oficial `tabs.discard` (https://developer.mozilla.org/en-US/docs/Mozilla/Add-ons/WebExtensions/API/tabs/discard) puede investigarse para una extensión local temporal estrictamente de ensayo y sujeta a autorización; no debe instalarse en perfiles personales ni convertirse en obligación del producto. No forzar presión de memoria o alterar seguridad.

Registrar datos reproducibles sin rutas privadas ni capturas con identificadores personales. Se generalizó la ruta en el documento vigente; no se reescribió el historial. PB-004 partió del commit `3f33fcf`, anterior al HEAD revisado indicado; las revisiones se conservan con enlaces fijados en el índice. No compilar todavía.
