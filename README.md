# Prisma Browser

Navegador ligero para Windows y Android, con prioridad en el consumo de memoria, la facilidad de uso y la compatibilidad con la web actual. Proyecto del ecosistema Prisma.

**Estado: diseño inicial.** Todavía no existe un navegador Prisma implementado. PB-003B midió Firefox ESR con perfiles de prueba; no constituye un benchmark de Prisma Browser. Los objetivos de rendimiento son metas de ensayo, no resultados garantizados.

## 1. Objetivo

Navegar sin ocupar recursos innecesarios que podrían utilizar otras aplicaciones. No basta con una interfaz minimalista: el navegador debe conservar menos páginas ejecutándose a la vez y demostrar un menor impacto sobre el equipo.

- Interfaz nativa sencilla y adaptable a Windows y Android (incluidas tablets).
- Sin noticias, recomendaciones, asistentes IA en segundo plano, precargas ni sincronización obligatoria.
- Funcionamiento básico sin servicios de pago. Las páginas en línea seguirán necesitando conexión.
- Seguridad, compatibilidad y actualizaciones del motor no se sacrifican a cambio de memoria.

## Criterio de calidad del producto

La eficiencia debe lograrse sin convertir el navegador en una aplicación rudimentaria. La experiencia debe ser moderna, profesional, rápida, estable y fácil de usar, en PC y Android.

- Diseño visual propio, claro y cuidado: tipografía legible, proporciones coherentes, buena organización de pestañas y controles, temas claro/oscuro, iconos consistentes, soporte de teclado y adaptación a pantallas grandes o pequeñas.
- El diseño no depende de efectos costosos: evitar animaciones permanentes, fondos con desenfoque que se recalculan continuamente y capas innecesarias. Preferir controles nativos y transiciones breves; respetar la reducción de movimiento.
- Optimizar de forma comprobable el arranque, navegación, cambios entre pestañas, recuperación, desplazamiento, CPU, RAM, GPU y batería. Priorizar los mayores costos medidos, evitar degradar la fluidez y no desactivar la aceleración gráfica o las protecciones de seguridad a ciegas.
- Probar la interfaz en una aplicación real: claridad de estados, respuesta al toque/clic, contraste, errores recuperables, estabilidad tras sesiones prolongadas y facilidad para encontrar las funciones principales. Una captura atractiva por sí sola no es evidencia de rendimiento.
- Una mejora solo se considera aceptable si mantiene la compatibilidad y calidad de uso. No recortar funciones esenciales para aprobar artificialmente una prueba ni confundir una maqueta con un producto terminado.

### Identidad visual compartida con Prisma AI

Por decisión de diseño, Prisma Browser utiliza el mismo isotipo triangular facetado de Prisma AI, sin rediseñarlo ni sustituirlo por la mascota Cristal vivo. El [SVG maestro](assets/brand/prisma-logo.svg) es una copia exacta del recurso vectorial oficial de marca (fondo transparente, gradiente azul hielo/cian hacia lavanda/violeta). Derivar los iconos de Windows, Android y la interfaz de ese único recurso, preservando su geometría, proporciones y colores. Usar el nombre «Prisma Browser» para distinguir el producto. Validar legibilidad a tamaños pequeños y contraste en los temas; no usar un resplandor permanente ni una animación para mostrar el logo. El recurso está respaldado; todavía no se ha integrado en aplicaciones compiladas.

### Alcance minimalista, con calidad profesional (decisión del propietario)

La interfaz principal debe limitarse a las tareas de navegación que la mayoría de personas usa: buscar y abrir webs, pestañas, atrás/adelante/recargar, favoritos, historial, descargas, búsqueda y zoom de página, visualización básica de PDF, navegación privada y protección de anuncios. Mantener la barra limpia, con controles familiares y un menú corto; no incluir paneles permanentes, barras laterales, herramientas de IA ni funciones promocionales. Las opciones de privacidad, memoria, permisos y accesibilidad se ofrecen en ajustes o controles discretos cuando son necesarias. En Android y tablet se conserva la misma experiencia.

La calidad del motor, seguridad, restauración, compatibilidad y optimización siguen siendo obligatorias, aunque no se conviertan en botones o funciones visibles. Los extras P2 del documento de alcance están **pospuestos**, no son tareas de la primera versión ni se implementarán por defecto. Para añadir una función debe existir una necesidad concreta y demostrar que no compromete la ligereza. No convertir el navegador en una segunda Prisma AI.

## 2. Alcance del primer prototipo

- Barra de dirección y búsqueda, atrás, adelante, recargar y pestañas.
- Favoritos, historial local, gestión de descargas y navegación privada con aislamiento adecuado.
- Restauración de direcciones y sesión de pestañas tras cerrar o reiniciar el navegador.
- Indicador de memoria del navegador completo y estado visible de cada pestaña.
- Modo ligero y control explícito para mantener una pestaña activa. Nada de precargar todas las pestañas restauradas.
- Controles del sitio para permisos de cámara, micrófono, ubicación, ventanas emergentes, HTTPS y descargas. No eludir advertencias de certificado ni desactivar aislamiento por rendimiento.

No incluir todavía extensiones instalables por el usuario, cuentas propias, sincronización, integración con la bóveda de Prisma ni gestor propio de contraseñas. Se evaluarán únicamente si no deterioran los objetivos iniciales. Prisma Browser no debe depender de Prisma AI para navegar.

## 3. Arquitectura candidata

**Actualización PB-001/PB-002 (investigación, pendiente de pruebas):** Firefox ESR completo con parches mínimos es el candidato preferente para Windows. WebView2 permanece experimental por sus limitaciones de autenticación. La tabla conserva las primeras opciones históricas evaluadas; no es una arquitectura definitiva. ETP sirve como referencia de privacidad inicial, no como sustituto del bloqueador de anuncios exigido para uso diario. No se ha seleccionado una arquitectura definitiva.

| Plataforma | Primera opción | Motivo y límite |
|---|---|---|
| Windows | Aplicación nativa C# (WPF) + WebView2 Evergreen, un entorno compartido | Aprovecha el motor instalado y permite suspender WebViews. Sigue siendo un motor Chromium; no garantiza ahorro. |
| Android | Kotlin + GeckoView y los componentes mínimos necesarios | Motor de Firefox diseñado para navegadores. No usar Android WebView como sustituto automático de un navegador completo. GeckoView se distribuye con la app y necesita actualizaciones periódicas. |

No desarrollar un motor HTML/JS propio ni mantener un fork completo de Chromium o Firefox como primer paso. Evaluar compatibilidad antes de elegir definitivamente. En Windows, verificar especialmente autenticación, reproducción protegida, descarga y permisos. Microsoft documenta que [la autenticación de Google está deshabilitada en WebViews integradas, incluido WebView2](https://learn.microsoft.com/es-es/microsoft-edge/webview2/concepts/browser-features). Por tanto, WebView2 solo es candidato de ensayo: si no admite el inicio de sesión legítimo de un servicio esencial, evaluar una base de navegador completo antes de adoptar el motor como versión de uso diario. No simular otro navegador para saltar esas restricciones; si no cumple la compatibilidad necesaria, comparar una alternativa basada en un motor de navegador completo.

## 4. Gestión de pestañas y memoria

1. **Activa:** página en uso normal.
2. **Protegida:** marcada por el usuario o durante actividad relevante reconocida (audio, descarga, llamada, etc.). No suspender automáticamente.
3. **Suspendida:** pausar actividad de una página oculta conservando su sesión cuando el motor lo permita. La liberación efectiva de memoria se mide, no se presume.
4. **Descargada:** cerrar el objeto de navegación y conservar los datos mínimos autorizados para reabrir (URL, título y estado recuperable). Destruir una página puede perder formularios o estado de aplicaciones; advertirlo, respetar pestañas fijadas y ofrecer una acción explícita. No prometer restauración exacta de formularios.
5. **Recuperación:** reabrir progresivamente al seleccionar una pestaña; no resucitar todas al mismo tiempo. Distinguir un cierre normal de la terminación de un proceso por el sistema.

Usar señales del motor y memoria disponible para decidir cuándo reducir actividad. Una pestaña suspendida no equivale a una descargada: ambas deben tener indicadores distintos. En reposo no ejecutar IA, consultas permanentes ni procesos de mantenimiento pesados. Al cerrar, liberar las instancias y verificar que no permanezcan procesos propios sin una actividad explícita en curso; no terminar procesos compartidos de otras aplicaciones.

### Bloqueador de anuncios integrado (estilo Brave Shields)

Requisito de Prisma Browser para Windows y Android: bloquear publicidad y rastreadores de forma local, con una protección incorporada y activada por defecto. No exigir instalar una extensión externa, contratar un servicio, registrar una cuenta ni enviar el historial a servidores de clasificación.

- Bloqueo de solicitudes antes de descargar recursos publicitarios y de seguimiento; ocultación cosmética de elementos sobrantes cuando sea necesaria. Las ventanas emergentes y redirecciones abusivas se tratan sin impedir las legítimas.
- Un icono discreto con estado, contador por página y opción de desactivar temporalmente o permitir un sitio. No alterar el aislamiento del navegador al usar una excepción.
- Evaluar listas mantenidas como EasyList y EasyPrivacy con avisos/licencias de cada versión. Un único conjunto de reglas compilado y compartido entre pestañas, sin analizar todas las listas desde cero por solicitud. Actualizaciones de listas verificadas, de tamaño/frecuencia acotados, fuera de la carga crítica; conservar la última versión válida si falla una actualización.
- Candidato de investigación: [adblock-rust](https://github.com/brave/adblock-rust), motor de Brave (MPL-2.0) con filtrado de red y cosmético. Revisar integraciones y licencias antes de adoptar. No portar Brave completo.
- Windows: evaluar el filtro de solicitudes de [WebView2](https://learn.microsoft.com/microsoft-edge/webview2/reference/winrt/microsoft_web_webview2_core/corewebview2) y la cobertura de solicitudes de páginas y workers. El manejador puede retrasar solicitudes, así que medir su coste y no bloquear el hilo de interfaz. No prometer equivalencia con Shields sin validación.
- Android: evaluar bloqueo del motor y una [WebExtension integrada en GeckoView](https://mozilla.github.io/geckoview/consumer/docs/web-extensions) si se necesitan reglas publicitarias adicionales, sin instalación por el usuario. Medir memoria, cobertura y permisos; protección local sin exponer puente nativo a páginas de terceros.
- Pruebas: fixture local con anuncios, rastreadores y recursos legítimos; confirmar que lo bloqueado no fue descargado, no solo ocultado. Comparar mismo navegador con bloqueo activo/inactivo (RAM total, CPU, tiempo de carga, bytes transferidos) y verificar excepciones y sitios reales esenciales. No garantizar bloqueo universal de anuncios de video, contenido patrocinado ni evasión de restricciones de acceso. Si un sitio falla, informar y permitir una excepción elegida por el usuario.

El objetivo es que el propio bloqueador reduzca trabajo de página sin convertirse en otro proceso pesado. La función está diseñada, aún no implementada ni verificada.

## 5. Plan de rendimiento antes de ampliar el producto

**Lote 0: Medición de referencia.** Comparar en el mismo PC y teléfono, con versiones anotadas, Edge (incluida su suspensión configurada), Chrome y Brave, cuando estén disponibles. No cerrar programas del usuario para obtener resultados artificiales. Usar perfiles de prueba y un contenido equivalente, sin credenciales ni datos privados.

**Lote 1: Prototipo mínimo en Windows.** Una ventana, una página, pestañas limitadas, suspensión/descarga explícita y reapertura. Comprobar compatibilidad antes de añadir extras.

**Lote 2: Comparación y política automática.** Probar la gestión de pestañas con límites configurables; verificar que no interrumpe formularios, llamadas, descargas o escenas de trabajo, y que recuperar pestañas no genera una ráfaga de carga.

**Lote 2B: Bloqueador nativo.** Comparar candidatos y probar el bloqueo integrado con mediciones activo/inactivo, antes de ampliar la interfaz.

**Lote 3: Prototipo Android.** Repetir las pruebas de memoria y navegación con GeckoView; incluir rotación, tablets, proceso suspendido por Android y restauración.

### Casos repetibles

| Caso | Qué comprobar |
|---|---|
| Apertura y reposo con una página local ligera | Memoria tras estabilización, CPU en reposo y tiempo de inicio. |
| 1, 5 y 15 páginas equivalentes | Huella completa de memoria, CPU, rapidez y contenido visible. |
| Pestañas inactivas tras suspensión y descarga | Memoria que realmente se libera, latencia de reapertura y estabilidad. |
| Sitios modernos de referencia | Búsqueda, GitHub, correo web, video, formularios, autenticación, permisos y descargas. |
| Trabajo simultáneo y presión de memoria | Navegar mientras otra aplicación tiene carga representativa, sin cerrarla ni reiniciarla. |
| Cierre y reinicio | Sesión recuperada de forma perezosa y ausencia de procesos propios innecesarios. |

Medir tres repeticiones, en condiciones comparables. Contabilizar el proceso principal y todos sus procesos descendientes (motor, GPU y renderizadores), y registrar memoria disponible del sistema. No sumar páginas compartidas como si fueran memoria privada; en Windows registrar memoria privada/comprometida y memoria del sistema; en Android registrar PSS total del navegador y renderizadores. Presentar frío/caliente por separado y anotar cualquier proceso ajeno que altere el resultado. El tamaño del instalador no mide RAM.

### Metas iniciales, sujetas a evidencia

- Aspirar a **150–300 MB** de huella del navegador en un caso mínimo en reposo; si no es alcanzable, informar lo medido y por qué, sin minimizar el conteo.
- Como criterio provisional para continuar: buscar **al menos 30% menos memoria** que la mejor referencia en el ensayo de varias pestañas inactivas, con una experiencia aún usable. No es un límite universal para páginas pesadas ni una promesa comercial.
- Mantener navegación y funciones clave. Si el prototipo solo ahorra memoria rompiendo sitios, perdiendo formularios o ralentizando insoportablemente la reapertura, no supera la prueba.
- No anunciar superioridad frente a otros navegadores hasta contar con resultados reproducibles. Si una configuración de un navegador existente iguala o supera la propuesta, reconsiderar el desarrollo.

## 6. Fuentes técnicas iniciales

- [Bloqueador: caché y actualización de listas](docs/PB-BLOQUEADOR-CACHE-Y-ACTUALIZACIONES.md): reutilizar caché compilada compatible, actualizar únicamente cambios y probar fallos sin perder el conjunto validado; candidato PB-10, no implementado.

- [Protección de pestañas y restauración perezosa](docs/PB-POLITICA-PESTANAS-Y-RESTAURACION.md): política conservadora, límites de las señales y ensayos separados para carga/descarga y arranque.

- [Android: sesiones GeckoView y mantenimiento](docs/PB-ANDROID-SESIONES-Y-MANTENIMIENTO.md): distinguir vista oculta de sesión cerrada, preservar estado permitido y medir PSS del conjunto; ruta de actualizaciones verificables para impedir un motor sin soporte.

- [Investigación complementaria: BiDi y bloqueo integrado](docs/PB-005D-INVESTIGACION-BIDI-Y-BLOQUEO.md): vía oficial de ensayo para instalar temporalmente el instrumento sin depender de SendKeys. **Probada y bloqueada:** WebDriver BiDi WebSocket no alcanzable en Firefox ESR 153.9.0 (`ws://localhost:<puerto>/` devuelve HTTP 200 en lugar de upgrade 101), por lo que `webExtension.install`/`uninstall` y el piloto de descarte no se ejecutaron. Véase [acta de evidencia](docs/PB-005D-EVIDENCIA-BLOQUEO-BIDI.md). DNR y empaquetado como candidatos de bloqueo, sin implementación.

- [Descarga nativa PB-005](docs/DESCARGA-NATIVA-PESTANAS-PB-005-20261223.md): referencia de carga 30/120 s y bloqueo de descarga explícita; revisión y método de ensayo pendiente.
- [Descarga PB-005B](docs/DESCARGA-PESTANAS-PB-005B-20261223.md): automatización intermitente; cinco mediciones de carga y una observación aislada, sin descarga reproducible.
- [Descarga PB-005C](docs/DESCARGA-PESTANAS-PB-005C-20261223.md): extensión temporal, descarte reportado de dos pestañas; faltan descarga reproducible de 15, reapertura y protección de actividad.

- [Medición PB-004](docs/MEDICION-LIBERACION-MEMORIA-PB-004-20261223.md): referencia Firefox con 15 páginas cargadas, comparación preliminar Chrome/Edge, descarga controlada pendiente y revisión.

- [Validación real Firefox ESR (PB-003B)](https://github.com/castrorios98/Prisma-Browser/blob/1f85677283f0bd5e4d04e017091b31efad5406ab/docs/VALIDACION-REAL-FIREFOX-ESR-PB-003B-20261223.md): preferencias probadas sin ahorro claro; las corridas no equivalentes no cuentan como prueba de rendimiento. Revisión técnica y siguiente ensayo.


- [Validación de recursos Firefox (PB-003)](https://github.com/castrorios98/Prisma-Browser/blob/cd381d5e1af75695452e4b2fb537645d6145c177/docs/VALIDACION-RECURSOS-FIREFOX-PB-003-20261223.md): procedimiento pendiente; no se encontró Firefox instalado, sin mediciones.
- [Decisión posterior: único widget Android](https://github.com/castrorios98/Prisma-Browser/blob/main/docs/ALCANCE-USO-DIARIO-Y-COMPATIBILIDAD-20261223.md#único-widget-de-android-barra-de-búsqueda-p1-decisión-del-propietario): requisito de uso diario en móvil y tablet, independiente del ensayo Windows.

- [Cierre de alcance de uso diario y compatibilidad](docs/ALCANCE-USO-DIARIO-Y-COMPATIBILIDAD-20261223.md): requisitos esenciales y futuros, puerta de motor Windows, Android/tablet, PWA, distribución y recorridos de aceptación.

- [Quejas de usuarios de navegadores y mejoras](docs/QUEJAS-DE-USUARIOS-Y-MEJORAS-20261223.md): problemas reales reportados, controles para usuarios y casos de regresión; complementar los lotes existentes sin añadir motores.

- [Investigación de funcionamiento correcto y eficiencia](docs/INVESTIGACION-FUNCIONAMIENTO-Y-EFICIENCIA-20261223.md): arquitectura de pestañas, medición multiproceso, estabilidad, seguridad y 12 casos de aceptación. Complementa el plan por lotes.

- [Estrategia ligera de desarrollo y mantenimiento sobre Firefox (PB-002)](https://github.com/castrorios98/Prisma-Browser/blob/cd381d5e1af75695452e4b2fb537645d6145c177/docs/INVESTIGACION-ESTRATEGIA-FIREFOX-PB-002-20261223.md): artifact builds, proyectos derivados, simplificación, bloqueador sobre Gecko, requisitos y ruta de prototipo.

- [Investigación y selección del motor para Windows (PB-001)](https://github.com/castrorios98/Prisma-Browser/blob/cd381d5e1af75695452e4b2fb537645d6145c177/docs/INVESTIGACION-MOTOR-WINDOWS-PB-001-20261223.md): comparación de motores, compatibilidad, pruebas y revisión.

- [Investigación de navegadores y herramientas abiertas con más de 1.000 estrellas](docs/INVESTIGACION-NAVEGADORES-20261223.md): candidatos, referencias, descartes y orden de evaluación.

- [Microsoft: recomendaciones de rendimiento de WebView2](https://learn.microsoft.com/microsoft-edge/webview2/concepts/performance)
- [Microsoft: WebView2 Evergreen y actualizaciones](https://learn.microsoft.com/es-es/microsoft-edge/webview2/concepts/distribution)
- [Microsoft: pestañas en suspensión de Edge](https://support.microsoft.com/es-es/edge/learn-about-performance-features-in-microsoft-edge)
- [Mozilla: GeckoView](https://mozilla.github.io/geckoview/)
- [Mozilla: componentes para navegadores Android](https://github.com/mozilla-mobile/firefox-android/blob/main/docs/components.md)
- [Google: buenas prácticas de autenticación y restricciones de WebViews](https://developers.google.com/identity/protocols/oauth2/resources/best-practices)

**Cierre de jornada:** PB-005C reportó descarte de dos pestañas con extensión temporal autorizada. Falta medir de forma reproducible 15 pestañas, verificar reapertura y protección de actividad. Reanudar únicamente cuando el propietario lo indique con un instrumento restringido al ensayo aislado. No repetir la misma medición de carga ni compilar. No se autoriza realizar instalaciones adicionales o gastos; ningún producto desplegado. No se ha elegido licencia de distribución.
