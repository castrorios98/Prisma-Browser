# Cierre de alcance: navegador de uso diario

**Fecha:** 23 de diciembre de 2026. **Estado:** planificación. No se ha implementado ni probado un ejecutable. Esta revisión cubre decisiones que suelen aparecer tarde en el desarrollo de navegadores y organiza funcionalidades por prioridad. Complementa los documentos de rendimiento y quejas; no duplica los casos PB-01 a PB-12 ni obliga a desarrollar todo a la vez.

## 1. Decisión crítica antes de programar una interfaz completa

Prisma Browser debe ser un navegador de uso diario, no solamente una ventana que carga páginas. La [comparación oficial de WebView2 con Edge](https://learn.microsoft.com/es-es/microsoft-edge/webview2/concepts/browser-features) documenta una diferencia importante: Google deshabilita su autenticación en WebViews integradas, incluyendo WebView2. Además, varias funciones de Edge (favoritos propios del navegador, sincronización, traducción, anotación PDF y otros controles) no vienen disponibles como funciones de Edge en WebView2. Algunas interfaces deben implementarse en el contenedor propio y otras pueden requerir una alternativa.

- **Windows:** WebView2 sigue como candidato para un ensayo acotado de memoria, no decisión irrevocable para el producto. Primero documentar compatibilidad real de autenticación, navegación, video, descargas y controles del motor. Si el inicio de sesión habitual de un servicio indispensable no está admitido, no aceptar el candidato como navegador principal ni falsificar identificadores o usar cookies de otra app para evadir la restricción. Abrir en otro navegador es una salida explícita, no prueba de compatibilidad de Prisma Browser.
- **Alternativas si falla esa puerta:** investigar una base de navegador completo mantenida, como Firefox o Chromium, con la mínima adaptación necesaria. Evitar un motor desde cero. Las instrucciones de compilación de [Firefox para Windows](https://source.firefox.dev/docs/setup/windows_build.html) indican al menos 40 GB de disco; las de [Chromium](https://chromium.googlesource.com/chromium/src.git/%2B/HEAD/docs/windows_build_instructions.md) al menos 100 GB y un entorno de compilación específico. Mantener un fork supone recibir correcciones de seguridad, no solo compilar una vez. No descargar ninguno hasta evaluar esa necesidad y autorizar el uso de recursos. CefSharp es otra integración de Chromium, no un remedio automático para las restricciones de autenticación en un entorno incrustado.
- **Android:** GeckoView como candidato de navegador; probar sus APIs de versión estable y los flujos reales de autenticación, PDF, formularios y permisos. No asumir que documentación de desarrollo equivale a funciones de producción.
- Mantener una sola especificación de producto compartida, con adaptadores para Windows y Android. No acoplar la identidad o las funciones esenciales a una API de un motor particular cuando se pueda mantener un límite claro. Evitar capas atractivas pero no necesarias hasta conocer el coste de la base.

## 2. Funciones esenciales antes de recomendar el navegador para uso diario

P0 significa puerta del prototipo básico. P1 significa requisito de la primera versión apta para uso cotidiano, que se implementará de forma gradual y solo se declarará disponible con pruebas. No es necesario que el primer ejecutable experimental ya tenga todas las funciones.

| Área | Requisitos P1 (salvo indicación) |
|---|---|
| Navegación (P0) | Barra real de direcciones/búsqueda, atrás/adelante/recargar/detener, estado de carga/error, origen visible, enlace nuevo, copiar URL; manejo correcto de redirecciones y errores de conexión. |
| Pestañas (P0 básico) | Abrir, cerrar, cambiar, fijar/desfijar, reordenar, recuperar las cerradas, suspender/descargar con estado real. Búsqueda de pestañas cuando hay muchas y cierre selectivo con protección del trabajo. Evitar crear una pestaña vacía cuando basta reutilizar una nueva pestaña sin contenido. |
| Navegación cómoda | Buscar texto en página, zoom por sitio con restauración explícita, copiar/pegar y seleccionar, menús contextuales (abrir enlace, copiar, guardar imagen), modo pantalla completa, compartir URL, abrir archivos locales escogidos por el usuario. |
| Buscador y página inicial | Elección explícita del buscador y página inicial; autocompletar primero direcciones, favoritos e historial locales. Sugerencias remotas opcionales e identificadas, no enviar cada carácter tecleado fuera del dispositivo por defecto. No cambiar preferencias sin consentimiento. |
| Favoritos e historial | Buscar, organizar, editar/borrar, importar/exportar HTML y recuperar copia de favoritos; historial por fecha/sitio y borrado selectivo. No obligar al usuario a crear una cuenta. Recuperación según el documento de quejas. |
| Documentos | Abrir/leer PDF, navegar por páginas y zoom, imprimir y guardar PDF cuando el motor/sistema lo permita. Distinguir visualización de edición o anotación PDF; la edición no es esencial. No anunciar compatibilidad de búsqueda dentro de PDF si la API solo soporta parcialmente el recorrido de coincidencias. |
| Formularios y archivos | Subir archivos elegidos (incluidas fotos en Android), selectores nativos, campos de texto, IME/teclados, copiar/pegar, confirmaciones web legítimas y ventanas nuevas de autenticación. No perder cambios por suspensiones forzadas de Prisma Browser. |
| Multimedia | Reproducción HTML5, audio, video a pantalla completa, volumen y controles habituales. Picture-in-Picture si el motor estable lo soporta; indicar límites. Prueba de video en segundo plano cuando el sitio y el sistema lo permiten, sin saltar restricciones de la plataforma. |
| Descargas | Progreso, pausa/continuación admitida por el motor, carpeta/archivo elegido, errores claros, manejo de nombres duplicados y apertura explícita. No ejecutar archivos automáticamente; no inventar reanudación si el servidor no la admite. |
| Permisos y sitios | Bloqueador nativo, lista de excepciones, permisos por origen, HTTPS, advertencias de seguridad, cookies y almacenamiento por sitio. Limpiar caché por sitio es diferente de borrar datos del sitio/cookies y puede afectar apps offline; ofrecer categorías separadas. |
| Sesiones y perfiles | Modo normal y privado aislados, pestañas normales restauradas bajo demanda, cookies gestionadas por el motor, registros locales mínimos. Iniciar sesión en los sitios con medios legítimos; probar WebAuthn/passkeys y autorrelleno del sistema donde exista soporte. No crear un gestor de contraseñas propio en esta etapa ni importar secretos automáticamente. No publicar notas, registros o volcados de los perfiles. |
| Integración con el sistema | Permitir ser navegador predeterminado **cuando el usuario lo elige** en mecanismos de Windows/Android. Abrir enlaces de WhatsApp/correo u otras apps a través de handlers legítimos, recibir URL compartidas y compartirlas por UI nativa. No secuestrar asociaciones ni lanzar esquemas externos no solicitados. |
| Rendimiento y ayuda | Panel simple de consumo/estado, modo ligero/equilibrado, protección de pestañas, diagnóstico local exportable bajo revisión y actualización disponible visible. La app no reinicia el equipo ni cierra otras apps. |
| Accesibilidad | Contraste y tamaños legibles, foco visible y navegación por teclado/lector de pantalla, etiquetas de controles, modos claro/oscuro, tamaños de texto configurables y reducción de movimiento. El tema oscuro del navegador no debe modificar todas las páginas por defecto. Las webs conservan su propio esquema salvo elección explícita de un mecanismo compatible. |
| Idioma | Español en la primera interfaz; separar recursos de traducción del código para permitir inglés y coreano sin hardcodear textos. Mostrar nombres internacionales y texto Unicode correctamente, respetar teclado y fuentes del sistema. No transmitir el texto privado a un traductor remoto de modo automático. |

Fuentes de capacidades a validar: [API WebView2](https://learn.microsoft.com/en-us/microsoft-edge/webview2/concepts/overview-features-apis), [diferencias Edge/WebView2](https://learn.microsoft.com/es-es/microsoft-edge/webview2/concepts/browser-features), [GeckoSession](https://mozilla.github.io/geckoview/javadoc/mozilla-central/org/mozilla/geckoview/GeckoSession.html), [SessionFinder](https://mozilla.github.io/geckoview/javadoc/mozilla-central/org/mozilla/geckoview/SessionFinder.html), [apertura de enlaces Android](https://developer.android.com/training/package-visibility/use-cases). La presencia de una API en documentación no sustituye prueba de la versión real.

### Atajos y uso normal

En Windows contemplar como mínimo Ctrl+L/T/W/Shift+T/F/D/J/H, Ctrl+Tab, Escape y Ctrl+/− para zoom, con comportamiento convencional cuando corresponde; Backspace y otras teclas de edición no deben provocar navegación inesperada. La capa de interfaz debe gestionar los atajos de funciones del navegador cuando el motor embebido no lo haga. En pantalla táctil gestos y controles claros, y botón atrás con prioridad correcta (cerrar diálogo o regresar en la página antes de cerrar la app). Verificar menús y control por teclado externo también en tablet.

## 3. PWA y trabajo sin conexión

Prisma Browser debe poder usar sitios que ya funcionan como aplicaciones web en lugar de intentar reconstruir su contenido. Si una app web incluye service worker y almacenamiento local, la política de ahorro no debe borrar sus datos no sincronizados. Probar en un fixture PWA: abrir online, crear datos sintéticos, poner offline, reabrir, editar si la app lo admite, reconectar y comprobar sincronización sin duplicados. No confundir «pestaña descargada de RAM» con «borrada del disco».

- La UI, historial y favoritos del navegador funcionan localmente. Páginas arbitrarias que nunca se guardaron no estarán disponibles offline por el solo hecho de usar Prisma.
- **Instalar una PWA como aplicación independiente** y crear accesos directos adecuados son capacidades a evaluar (P2); utilizarla correctamente desde una pestaña, si el motor admite sus APIs, es parte de P1. No prometer el instalador PWA de Edge dentro de WebView2 sin evidencia.
- Para desarrollo de sitios locales, herramientas de inspección/DevTools accesibles mediante opción explícita (P2), sin puerto de depuración remota habilitado permanentemente en la versión normal. No acceder a datos privados de otras aplicaciones ni usar DevTools para eludir permisos.

Fuente: [descripción de PWA y requisitos del navegador](https://learn.microsoft.com/en-us/microsoft-edge/progressive-web-apps-chromium/), [API WebView2, workers y soporte offline](https://learn.microsoft.com/en-us/microsoft-edge/webview2/concepts/overview-features-apis).

## 4. Tablets Android (misma app y mismo navegador)

La versión Android incluirá pantallas de teléfono y tablet, también horizontal y vertical. Adaptar por **ancho real de ventana**, no solo por nombre del dispositivo: barra de pestañas y paneles compactos en pantallas grandes; menú/pestañas adaptados en ancho reducido. No agrandar controles de teléfono de forma burda.

- Usar teclado, ratón/trackpad, toque, selección de texto, scroll, zoom y menús contextuales cuando estén disponibles.
- Soportar pantalla dividida y redimensionamiento sin recargar deliberadamente la página ni duplicar sesiones. Si el sistema termina la app, recuperar metadatos normales de forma perezosa según diseño. Conservación de estado privado solo mientras la sesión privada realmente siga viva.
- Alternar vista móvil/escritorio por sitio si el motor lo admite; no falsificar agente de usuario para saltar restricciones de acceso.
- Pruebas de interfaz en dispositivo/fixture de tamaños pequeños y tablet, orientación, teclado externo y ventana dividida; medir RAM y latencia en cada modo. No confundir emulador con batería/fluidez reales de una tablet.

Fuente: [Android: aplicaciones adaptables](https://developer.android.com/develop/adaptive-apps/guides/get-started-with-adaptive-apps), [guías de calidad para pantallas grandes](https://developer.android.com/guide/topics/large-screens/tier-2-overview).

### Único widget de Android: barra de búsqueda (P1, decisión del propietario)

Ofrecer un solo tipo de widget opcional para el lanzador de teléfonos y tablets Android: una barra horizontal con el isotipo de Prisma Browser, texto «Buscar o escribir dirección» e icono de búsqueda. Al tocarla, abrir el navegador directamente con la barra de dirección enfocada y el teclado disponible. Usar el buscador elegido por el usuario; no mostrar noticias, historial privado ni otros accesos. Adaptar el ancho al espacio del lanzador y mantener legibilidad en temas claro/oscuro.

Usar un App Widget nativo y ligero (RemoteViews como candidato inicial; ver https://developer.android.com/develop/ui/views/appwidgets/overview). No cargar GeckoView, crear una pestaña, consultar la red, ejecutar servicios periódicos ni mantener el navegador despierto solamente por colocar el widget. No instalarlo automáticamente en la pantalla de inicio, ni ofrecer otros widgets. Reutilizar el recorrido de búsqueda existente; evitar duplicar sesiones al tocarlo repetidamente. Probar instalación manual, redimensionamiento, rotación, toque con app cerrada y abierta, búsqueda y dirección, retirada del widget, ausencia de actividad periódica y consumo en reposo. El requisito es para la primera versión Android apta para uso diario, no para el prototipo Windows. No implementado ni probado.

## 5. Distribución, mantenimiento y compatibilidad de versiones

- Versionar cada entrega, indicar versión de app/motor/sistema compatible y disponer de una forma reproducible de build y actualización. Usar versiones estables del motor con correcciones de seguridad; nunca elegir uno obsoleto para ahorrar recursos.
- Mantener identificador de aplicación y almacenamiento de perfil estable desde la primera versión que conserve datos reales. Migrar esquema con copias verificadas, no borrar preferencias tras actualización y no mezclar perfiles por error. Incluir exportación básica de favoritos y diagnósticos antes de depender diariamente de la app.
- Windows: preparar instalador con integridad y modelo de firma verificable, o distribución de prueba claramente etiquetada. No pedir desactivar SmartScreen; si una firma de distribución requiere costo, decidirlo antes de adquirirla. Actualizaciones normales no requieren cancelar sesiones de otras aplicaciones.
- Android: preservar clave privada de firma de release fuera de GitHub y respaldada de forma segura. La [documentación de firma de Android](https://developer.android.com/studio/publish/app-signing) explica la relación entre la clave de firma y actualizaciones; no publicar un APK definitivo firmado con credenciales expuestas ni sustituirlo por una firma distinta sin plan. Pruebas debug internas separadas de release.
- Definir la licencia del proyecto antes de ofrecer uso/distribución a terceros; publicación del repositorio no fija una licencia. Incluir avisos de dependencias y listas del bloqueador. No publicar datos de navegación, llaves, perfiles, tokens o material privado. No contratar servidores, tiendas ni certificados pagos sin autorización.
- No exigir sincronización ni cuenta para usar el navegador. No usar una restricción de licencia como excusa para copiar una app completa o su marca.

## 6. Pospuesto: funciones no esenciales (P2)

Por decisión del propietario, Prisma Browser debe permanecer minimalista y profesional, con las funciones fundamentales de uso cotidiano. Estos candidatos quedan pospuestos y fuera del trabajo activo; conservarlos como motivos de descarte o evaluación futura no autoriza asignar tareas ni añadir botones. Revisarlos solo si surge una necesidad concreta del usuario y se mantiene la ligereza:

- Sincronización opcional de favoritos/pestañas/preferencias entre PC y Android (con privacidad, cifrado, conflictos y costo por definir); importación manual primero.
- Integración con Prisma AI o la futura bóveda para permisos y autorrelleno, con autorización por cuenta, acceso mínimo y navegador autónomo cuando Prisma AI esté apagado. No crear un segundo gestor propio de contraseñas ni un puente que exponga datos de la bóveda al sitio.
- Grupos/espacios de pestañas, pestañas verticales, buscadores personalizados avanzados, modo lectura, traducción bajo demanda, exportación de páginas, capturas, anotaciones PDF, instalación de PWA como aplicación, herramientas de desarrollo, extensiones seleccionadas y reglas de personalización. Evaluar por necesidad real y coste. No prometer compatibilidad con toda la tienda de extensiones.
- No incluir IA permanente, noticias, wallet, VPN, cuentas obligatorias, recompensas ni promociones. Tampoco duplicar historial, almacenamiento, motor de anuncios o políticas de memoria para cada dispositivo.

## 7. Recorridos de aceptación complementarios

Añadir estos recorridos a los casos existentes, reutilizando las pruebas PB correspondientes. Son datos ficticios o servicios de prueba hasta que se autorice una prueba de cuenta real.

| Recorrido | Condición |
|---|---|
| U1: cambiar de navegador | Importar favoritos HTML dos veces sin duplicación, elegir buscador, abrir un enlace del sistema, verificar que no se alteró navegador predeterminado sin aprobación. |
| U2: trabajar | Correo, autenticación legítima, editor de formulario, adjuntar documento, descargarlo, buscar texto y usar otra pestaña; no perder sesión por liberar memoria. |
| U3: leer un documento | Abrir PDF, zoom, buscar cuando admitido, imprimir/guardar; mostrar claramente capacidades no disponibles. |
| U4: multimedia | Video local y servicio autorizado, sonido, pantalla completa y volver; probar carga de GPU/CPU y que un modo ligero no corte actividad protegida. |
| U5: privacidad y datos | Navegar normal y privado; cambiar permisos, limpiar solo una categoría de datos elegida y revisar que una app offline no pierda datos por suspensión. |
| U6: móvil/tablet | Abrir enlace compartido, compartir URL, adjuntar archivo, volver atrás, cambiar orientación y pantalla dividida, utilizar teclado; sin duplicar sesiones o recarga artificial. |
| U6B: widget de búsqueda Android | Colocarlo voluntariamente en teléfono y tablet, adaptar ancho, tocar y abrir la búsqueda existente; sin actividad de motor/red mientras está inactivo. |
| U7: actualización | Actualizar una copia de prueba con favoritos, pestañas normales y preferencias, verificar versiones y migración; no restaurar privada. |
| U8: salida e inicio | Cerrar todas las ventanas sin trabajo protegido, verificar procesos propios, reabrir con sesión normal perezosa o inicio limpio según configuración. UI local utilizable sin conexión. |

**Criterio de congelación de alcance:** los requisitos P0/P1 anteriores permiten comenzar el desarrollo con un objetivo real, sin esperar a inventar todos los extras. Priorizar las pruebas de compatibilidad inicial y consumo; después implementar funciones P1 por lotes. P2 queda pospuesto, no se programa como horizonte obligatorio ni se incluye en la primera entrega. La revisión futura depende de una necesidad concreta. Futuros hallazgos se contrastan con esta matriz antes de añadir trabajo. Diseñado no significa implementado; reconocer qué ha pasado pruebas reales.
