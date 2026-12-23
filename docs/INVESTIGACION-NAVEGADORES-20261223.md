# Investigación inicial: proyectos abiertos de navegador

**Fecha de consulta:** 23 de diciembre de 2026. **Estado:** investigación, no integración. Se revisaron páginas oficiales de repositorios GitHub y documentación de los proyectos. Los recuentos de estrellas se muestran redondeados como en GitHub y pueden variar. Se incluyen únicamente repositorios cuya cifra observada supera claramente 1.000 estrellas. Popularidad no equivale a seguridad, calidad, mantenimiento o bajo consumo de memoria.

## 1. Candidatos con utilidad directa

| Proyecto | Estrellas aprox. | Qué aporta a Prisma Browser | Decisión |
|---|---:|---|---|
| [Brave adblock-rust](https://github.com/brave/adblock-rust) | 3.000 | Motor de bloqueo de solicitudes y filtrado cosmético, compilable como biblioteca. Es el motor publicado de Brave (MPL-2.0). | Primer candidato para bloqueo integrado. Medir coste de reglas y adaptación al motor antes de adoptar. |
| [webview/webview](https://github.com/webview/webview) | 14.400 | Biblioteca C/C++ pequeña que aloja WebView2 en Windows. | Alternativa de capa nativa a medir si la interfaz WPF añade sobrecarga importante; no elimina el motor Chromium ni constituye un navegador completo. |
| [Mozilla Firefox](https://github.com/mozilla-firefox/firefox) | 14.200 | Código del motor Gecko y comportamiento de navegador; especialmente útil la [descarga de pestañas por presión de memoria](https://support.mozilla.org/en-US/kb/unload-inactive-tabs-save-system-memory-firefox). | Referencia técnica para priorizar pestañas, proteger multimedia/WebRTC y liberar memoria. GeckoView es el candidato Android; no compilar Firefox completo como primer paso. |
| [CefSharp](https://github.com/cefsharp/CefSharp) | 10.300 | Controles Chromium Embedded Framework para C# WPF/WinForms, incluidos ejemplos. | Reserva para Windows si WebView2 no satisface requisitos. Añade un motor distribuido y su mantenimiento; no presupone menor RAM ni soluciona automáticamente OAuth. |
| [Microsoft Playwright](https://github.com/microsoft/playwright) | 103.300 | Automatización de navegación, páginas de prueba y comprobaciones de formularios/descargas. | Herramienta de pruebas de desarrollo, no dependencia del navegador distribuido. Verificar el mecanismo de conexión/adaptador real; no confundir pruebas de un navegador independiente con las del prototipo. |

## 2. Navegadores que conviene estudiar, no copiar completos

| Proyecto | Estrellas aprox. | Qué aprender | Límite |
|---|---:|---|---|
| [Min Browser](https://github.com/minbrowser/min) | 9.300 | Interfaz sin distracciones, organización de pestañas por tareas, funciones esenciales. | Su [package.json](https://github.com/minbrowser/min/blob/master/package.json) usa Electron. Tomar ideas de UX, no asumir ahorro de RAM ni adoptar Electron por apariencia. |
| [DuckDuckGo Android](https://github.com/duckduckgo/Android) | 5.000 | Experiencia móvil, controles de privacidad y panel de protección; código Apache-2.0. | Utiliza WebView; estudiar componentes concretos y no copiar toda la aplicación ni desactivar protecciones de seguridad. |
| [Brave Browser](https://github.com/brave/brave-browser) | 24.600 | Integración del bloqueador, controles por sitio y privacidad predeterminada. | Fork de navegador completo; para Prisma basta empezar evaluando adblock-rust. |
| [Zen Browser](https://github.com/zen-browser/desktop) | 46.500 | Referencia visual y organización de navegación orientada a productividad; basado en Firefox, MPL-2.0. | Puede inspirar diseño sin reproducir marca ni interfaz exactamente. No hay evidencia de menor RAM para nuestro caso. |
| [Ungoogled Chromium](https://github.com/ungoogled-software/ungoogled-chromium) | 28.600 | Elimina dependencias innecesarias de servicios y aplica cambios al navegador Chromium. | Mantener sus parches y builds implicaría esfuerzo elevado. No adoptar un fork completo ni desactivar actualizaciones/aislamiento. |
| [uBlock Origin](https://github.com/gorhill/uBlock) | 70.500 | Casos de filtrado de red/cosmético, excepciones y enfoque en eficiencia. | GPLv3; estudiar comportamiento y pruebas, no copiar automáticamente código ni incorporar una segunda arquitectura de bloqueo. |

## 3. Descartes y límites

- [mozilla-mobile/firefox-android](https://github.com/mozilla-mobile/firefox-android) (~1.800 estrellas) está archivado. Citarlo solo como referencia histórica; para código vigente seguir el repositorio oficial Firefox y [GeckoView](https://mozilla.github.io/geckoview/).
- [WebView2Samples](https://github.com/MicrosoftEdge/WebView2Samples) mostró 1,0 k redondeado. No se considera un proyecto verificado por encima del umbral estricto, aunque sus ejemplos oficiales siguen siendo documentación técnica útil.
- [Wry](https://github.com/tauri-apps/wry) (~5.100 estrellas) es una capa Rust para vistas web, pero no un navegador. No añadir otra capa ni usar Android WebView en lugar de GeckoView sin motivación medible y pruebas de compatibilidad.
- Una interfaz ligera no significa que una página de alto consumo deje de reservar memoria. Un fork de otro navegador o una biblioteca pequeña tampoco garantizan menor RAM.
- Revisar licencias, avisos, fuentes, dependencias mantenidas y política de actualizaciones antes de reutilizar código. Los ejemplos de diseño son referencias, no permiso para copiar marcas.

## 4. Orden de trabajo recomendado

1. **Referencia medible (Lote 0 del README).** Edge, Chrome, Brave y añadir Firefox si está disponible y resulta útil para comparar su descarga de pestañas. Usar las mismas páginas, perfil y condiciones. Medir procesos completos, no solo ventana principal.
2. **Prototipo básico Windows.** Mantener C# WPF + WebView2 como candidato inicial. Usar un motor, cargar pestañas a demanda, comprobar inicio de sesión legítimo, reproducción, descargas y seguridad. Medir si el contenedor consume una parte relevante; evaluar alternativa C/C++ solo si hay evidencia.
3. **Política de memoria inspirada en Firefox.** Separar suspendida de descargada. Ordenar por última interacción y necesidad real; proteger trabajo activo. Comparar 1/5/15 pestañas y recuperación. Ninguna ventaja cuenta si se pierde trabajo no guardado.
4. **Bloqueador nativo.** Evaluar adblock-rust y listas elegidas como EasyList/EasyPrivacy, respetar sus licencias; medir bloqueador encendido/apagado. Usar uBlock Origin y Brave como referencia de compatibilidad y controles, sin instalar/agregar ambos.
5. **Experiencia de usuario.** Tomar la simplicidad de Min, la organización visual de Zen y los controles móviles de privacidad de DuckDuckGo; mantener la marca propia de Prisma y no trasladar todas sus funciones.
6. **Android.** GeckoView con la menor cantidad necesaria de componentes; revisar ciclo de pestañas, consumo PSS, restauración y tamaño real sin suponer que GeckoView sea siempre más ligero.

No hay benchmarks comparativos ejecutados todavía; las estrellas son un filtro de descubrimiento, no resultados. Esta investigación no cambia la arquitectura candidata ni autoriza instalación, gastos o implementación.
