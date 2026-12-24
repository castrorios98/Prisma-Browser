# PB-003B — Validación real de Firefox ESR

**Fecha:** 24 de diciembre de 2026. **Base:** rama `pb-003-validacion-firefox`. **Estado:** mediciones reales ejecutadas en un perfil temporal aislado.

## 1. Entorno y versión

- Sistema: Windows con aproximadamente 14,6 GB de RAM total y 185,6 GB libres en C:.
- Firefox instalado: Mozilla Firefox ESR 153.9.0 (en-US), instalado desde el instalador oficial de Mozilla mediante winget.
- No se modificó el navegador predeterminado ni se importaron datos personales.
- Se usaron dos perfiles temporales aislados; no se tocó el perfil personal del usuario.

## 2. Configuración optimizada evaluada

Preferencias aplicadas en el perfil optimizado:

- `browser.sessionstore.restore_on_demand = true`
- `browser.sessionstore.max_tabs_undo = 3`
- `browser.tabs.unloadOnLowMemory = true`
- `media.autoplay.default = 5`
- `browser.newtabpage.enabled = false`
- `datareporting.healthreport.uploadEnabled = false`
- `toolkit.telemetry.enabled = false`

Las protecciones de seguridad, el aislamiento de sitios y las funciones esenciales se mantuvieron activas.

## 3. Resultados medidos

Memoria privada total de todos los procesos de Firefox, en MiB, tras 30 segundos de estabilización. Trabajo realizado con una página local equivalente.

| Perfil | Pestañas | Rep 1 | Rep 2 | Rep 3 | Procesos típicos |
|---|---:|---:|---:|---:|---:|
| Original | 1 | 670,5 | 333,8 | 271,3 | 8-11 |
| Original | 5 | 642,7 | 276,6 | 152,2 | 3-11 |
| Original | 15 | 535,6 | 153,8 | 152,4 | 3-10 |
| Optimizado | 1 | 603,2 | 744,7 | 572,4 | 10 |
| Optimizado | 5 | 613,4 | 592,8 | 576,8 | 10 |
| Optimizado | 15 | 649,0 | 652,7 | 653,0 | 10 |

Observaciones:

- El perfil optimizado fue más estable en número de procesos (10 en casi todas las corridas).
- Algunas corridas del perfil original terminaron con solo 3 procesos, lo que indica que no todas las pestañas se cargaron realmente; esas mediciones no son comparables.
- En las corridas comparables con carga efectiva, el perfil optimizado no mostró una reducción clara de memoria privada; en 15 pestañas usó alrededor de 649-653 MiB frente a 535,6 MiB de la corrida comparable del perfil original.
- Las repeticiones del perfil optimizado fueron más consistentes, pero no menores.

## 4. Limitaciones

- Se usó una página local simple, no sitios reales.
- La estabilización fue de 30 segundos; corridas más largas podrían diferir.
- El arranque y la latencia de cambio entre pestañas no se midieron con instrumentación automática; solo se registró tiempo de CPU acumulado.
- Algunas corridas del perfil original no cargaron todas las pestañas por restauración bajo demanda, por lo que no son comparables.
- Solo se probó una versión de Firefox ESR y un equipo.

## 5. Conclusión

La configuración optimizada no demostró un ahorro claro y reproducible de memoria frente a Firefox original en este ensayo. Por tanto, no se justifica adoptar cambios de memoria basados únicamente en estas preferencias. Se pueden conservar cambios no funcionales y de privacidad que no afecten compatibilidad, pero cualquier optimización de memoria debe validarse con mediciones reales adicionales y páginas más representativas.

Firefox ESR sigue siendo candidato técnico, pero no se ha demostrado que una configuración simple reduzca su consumo de forma suficiente. El primer prototipo de Prisma Browser debe repetir estas pruebas con una carga más representativa y medir arranque y recuperación de pestañas de forma más precisa.
