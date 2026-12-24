# PB-005 — Prueba de descarga nativa de pestañas en Firefox ESR

**Fecha:** 24 de diciembre de 2026. **Base:** rama `pb-004-liberacion-memoria`, commit `825d44c` (tip de PB-004; el SHA `a9bbe262...` citado no existe localmente). **Estado:** mediciones de carga reales; bloqueo documentado para la descarga controlada de pestañas.

## 1. Conclusión breve

- Firefox ESR 153.9.0 con 15 pestañas locales cargadas: memoria privada estable ~643–682 MiB a los 30 s y ~644–724 MiB a los 120 s, sin variación sistemática clara entre ambos tiempos.
- No se pudo medir la descarga de pestañas inactivas porque Firefox no expone esa función por línea de comandos y no hay herramientas de automatización de UI instaladas para clickear about:unloads ni el menú contextual de pestañas.
- No se instalaron extensiones ni herramientas adicionales, conforme a la tarea. El bloqueo queda documentado; no se repite una medición incompleta como si fuera válida.

## 2. Entorno y versiones

- Sistema Windows con aproximadamente 14,6 GB de RAM y 185,6 GB libres en C:.
- Firefox ESR 153.9.0 instalado oficialmente.
- Páginas de prueba reutilizadas: `page1.html` a `page15.html` en `C:\Users\jotam\AppData\Local\Temp\kilo\pb004/`, cada una con identificador único, formulario y carga ligera de JavaScript.
- Perfil temporal aislado; no se modificó el perfil personal ni el navegador predeterminado.

## 3. Datos de carga (15 pestañas, 3 repeticiones)

Memoria privada total de todos los procesos de Firefox, en MiB:

| Repetición | 30 s (privado) | 120 s (privado) | 30 s (procesos) | 120 s (procesos) | CPU 30 s | CPU 120 s |
|---:|---:|---:|---:|---:|---:|---:|
| 1 | 682,2 | 723,8 | 11 | 11 | 9,3 | 21,1 |
| 2 | 648,3 | 644,1 | 11 | 11 | 5,8 | 6,4 |
| 3 | 646,7 | 643,5 | 11 | 11 | 6,3 | 7,1 |

Observaciones:
- Rep 1 es atípico (más memoria y CPU), probablemente por inicialización en frío del perfil.
- Reps 2 y 3 son muy estables (~644–648 MiB).
- No hay diferencia clara entre 30 s y 120 s una vez estabilizado.
- El número de procesos se mantiene en 11 en todas las mediciones.

## 4. Bloqueo: descarga de pestañas inactivas

La tarea requiere descargar 14 de 15 pestañas mediante la interfaz nativa de Firefox (menú contextual de pestañas o `about:unloads`), sin extensiones ni herramientas adicionales, y medir memoria liberada y latencia de reapertura.

**Bloqueo exacto:** Firefox no ofrece una API de línea de comandos ni una preferencia de `about:config` para descargar pestañas individuales bajo demanda. La función de descarga automática (`browser.tabs.unloadOnLowMemory`) solo actúa bajo presión de memoria del sistema y no es controlable por pestaña. Para dispararla por UI sería necesario:
1. Abrir `about:unloads` y clickear el botón "Unload" de cada pestaña, o
2. Abrir el menú contextual de cada pestaña y elegir la opción de descarga.

Ambas requieren automatización de interfaz (clics en botones del navegador), que no está disponible en este entorno sin instalar módulos de UI Automation, lo cual la tarea prohíbe ("no instales dependencias adicionales").

Por tanto:
- No se midió memoria liberada por descarga de pestañas.
- No se midió latencia de reapertura de pestañas descargadas.
- No se verificó protección de formularios, audio o descargas bajo política automática.
- No se contrastó con Chrome ni Edge en condiciones equivalentes de descarga.

## 5. Limitaciones

- Páginas locales ligeras, no sitios reales de uso cotidiano.
- Solo tres repeticiones para Firefox.
- No se midió arranque frío/caliente ni latencia de cambio de pestaña con instrumentación automática.
- No se ejecutó la descarga controlada de pestañas inactivas por el bloqueo de UI documentado arriba.

## 6. Recomendación y pasos pendientes

- Los datos de carga son válidos y muestran que Firefox ESR mantiene ~644–648 MiB estable con 15 pestañas locales ligeras.
- Para completar PB-005 se necesita un entorno con control de interfaz (UI Automation, Selenium, Playwright, o similar) que permita clickear en `about:unloads` o en el menú contextual de pestañas de Firefox.
- Con ese control, se debe repetir: cargar 15 pestañas, medir, descargar 14, medir liberado, reabrir una a una y medir latencia.
- Solo entonces se podrá determinar si la descarga de pestañas consigue un ahorro útil y si Prisma Browser puede mejorar sobre Firefox nativo.
