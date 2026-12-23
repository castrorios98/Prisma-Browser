# Quejas de usuarios de navegadores y mejoras para Prisma Browser

**Consulta:** 23 de diciembre de 2026. **Estado:** investigación cualitativa, no encuesta representativa ni prueba propia. Se revisaron experiencias publicadas por usuarios en foros de Chrome, Edge y Firefox, incidencias de Brave y DuckDuckGo en GitHub y documentación técnica de los fabricantes. Los reportes describen casos particulares, a veces de versiones anteriores; no significan que cada navegador padezca actualmente el problema en todos los equipos. No cuantificar prevalencia ni atribuir causas no demostradas.

Objetivo: convertir los patrones repetidos en requisitos útiles sin duplicar la arquitectura y los casos PB-01 a PB-12 del documento de funcionamiento y eficiencia.

## 1. Consumo de RAM, CPU y rendimiento que empeora con el tiempo

**Observado:** [Chrome: 16 GB y problemas con 15 pestañas](https://support.google.com/chrome/thread/479779384/i-have-a-16gb-of-ram-cant-even-open-15-tabs?hl=en), [Edge: consumo alto con varias pestañas](https://learn.microsoft.com/en-us/questions/5972047/how-can-i-troubleshoot-high-memory-usage-in-micros), [Brave #58807](https://github.com/brave/brave-browser/issues/58807) y [Brave #51627](https://github.com/brave/brave-browser/issues/51627). Los usuarios reportan memoria alta, bloqueos y frustración porque el problema empeora incluso con pocas pestañas. Un caso con una página específica no prueba una fuga general del motor. [Firefox documenta](https://support.mozilla.org/en-US/kb/firefox-uses-too-much-memory-or-cpu-resources) cómo distinguir páginas, extensiones, memoria y CPU.

**Mejora:** panel sencillo «Rendimiento» con memoria total del navegador, actividad actual, estado de pestañas, motivo de protección y opción para liberar una pestaña inactiva. Si el motor no puede atribuir memoria con precisión a una pestaña compartida, mostrar el valor como estimación de grupo o no disponible. Advertir presión sostenida, no por cada pico y sin llevar un servicio continuo pesado. Al cerrar todo, no dejar procesos propios con actividad innecesaria.

**Pruebas:** reutilizar PB-01, PB-03 y PB-11; incluir sesión de 20 ciclos y un período inactivo largo, medir CPU y bytes escritos al disco en reposo (véase [Brave #51489](https://github.com/brave/brave-browser/issues/51489)). No desactivar navegación segura para mejorar artificialmente esas cifras.

## 2. Ahorrar memoria a costa de perder trabajo

**Observado:** [Chrome: estado real de pestañas inactivas](https://support.google.com/chrome/thread/482343642/google-chrome-ram?hl=en), [Brave #57073: controles de ahorro poco accesibles](https://github.com/brave/brave-browser/issues/57073), [Chrome Android: recargas y pérdida de trabajo](https://support.google.com/chrome/thread/315925664/chrome-tabs-keep-reloading-all-the-time-android?hl=en) y [Firefox Android: recargas al pasar al fondo](https://support.mozilla.org/en-US/questions/1571836). También hay [una incidencia de Brave Android al cambiar el ahorro de batería/tema](https://github.com/brave/brave-browser/issues/49692), con trazas de corrección en el propio hilo. Android puede terminar procesos por recursos: no es siempre una decisión del navegador.

**Mejora:** selector visible «Equilibrado / Ligero» y excepciones por sitio, además de mantener activa una pestaña seleccionada. Equilibrado conserva las tareas sensibles; Ligero aplica la descarga conservadora descrita en el diseño y explica que puede provocar recarga. Posponer un descarte desconocido y preservar metadatos normales sin guardar información de formularios en texto plano. Permitir una acción manual «Liberar memoria» sobre las pestañas que el usuario elige, con aviso cuando pueda perder trabajo. Navegar a otra app por unos segundos no debe por sí solo provocar una recarga deliberada.

**Pruebas:** PB-04, PB-05 y PB-12 con un editor sin guardar, audio/Picture-in-Picture y conmutación de temas claro/oscuro y ahorro de batería mientras navega; verificar que el navegador no reinicia su sesión por un cambio visual. No prometer sobrevivir a una terminación impuesta por el sistema.

## 3. Funciones que estorban y notificaciones

**Observado:** [Edge: titulares no deseados](https://learn.microsoft.com/en-us/answers/questions/5924232/how-do-i-get-rid-of-edge-news-headlines), [Brave #54416: desactivar funciones que no se usan](https://github.com/brave/brave-browser/issues/54416), [Brave #51982: petición de edición Lite](https://github.com/brave/brave-browser/issues/51982) y [Firefox: usuario que no quería el asistente en la barra](https://support.mozilla.org/en-US/questions/1568722). También se encontraron peticiones inversas de funciones por parte de otros usuarios: no hay un gusto universal. [Chrome: anuncios y avisos persistentes](https://support.google.com/chrome/thread/481469463/block-pop-up-ads?hl=en) ilustra que el problema puede provenir de permisos, extensiones o software externo, no solamente de la web.

**Mejora:** pantalla inicial rápida, limpia, con búsqueda, favoritos elegidos y personalización opcional. Sin titulares, promociones, IA, billetera, recompensas, VPN o avisos comerciales integrados que el usuario no solicitó. No solicitar permiso de notificaciones de un sitio de forma intrusiva ni concederlo por defecto. Mostrar controles por sitio para aceptar o revocar; evitar abrir ventanas emergentes abusivas. No añadir servicios que permanezcan en segundo plano sin una función explícita. Las alertas legítimas de seguridad no se suprimen.

**Pruebas:** comprobar inicio sin cuenta e internet (UI funcional, sin solicitudes promocionales); sitio de prueba solicita notificación varias veces, se deniega y no invade el escritorio; permitir y revocar un sitio mediante controles accesibles.

## 4. Pérdida de pestañas, favoritos y sesiones

**Observado:** [Firefox: favoritos desaparecidos tras actualizar](https://support.mozilla.org/en-US/questions/1596885), [Firefox: pestañas, incluidas fijadas](https://support.mozilla.org/en-US/questions/1562751), [Chrome Android: pestañas desaparecidas](https://support.google.com/chrome/thread/441816675/android-chrome-browser-tabs-dissapeared?hl=en) y [Brave #60050: restauración masiva con picos de CPU/RAM](https://github.com/brave/brave-browser/issues/60050). No todos son pérdida irreversible; puede tratarse de otro perfil o configuración. Algunos usuarios prefieren comenzar con una página nueva, por lo que la restauración debe poder configurarse.

**Mejora:** restauración perezosa de la última sesión normal, opción «Empezar de nuevo» sin borrar favoritos, lista de pestañas cerradas recientemente y posibilidad de recuperar una ventana sin recargarla entera. Copia local versionada de favoritos/metadatos y restauración con vista previa, sin duplicar registros. Ofrecer importación/exportación explícita de favoritos en HTML, con resumen y sin sobrescribir favoritos ya existentes (referencia: [exportación HTML Firefox](https://support.mozilla.org/en-US/kb/export-firefox-bookmarks-to-backup-or-transfer)). No copiar cookies, contraseñas, perfiles ajenos o sesiones privadas. No requiere sincronización ni cuenta.

**Pruebas:** extender PB-07, PB-08 y PB-11: importar dos veces los mismos favoritos, actualizar desde copia normal con tres pestañas fijadas, simular cierre inesperado durante guardado y recuperar 100 entradas de pestañas bajo demanda sin navegar a ellas hasta ser elegidas. Confirmar que las privadas no reaparecen.

## 5. Cambios no solicitados en configuración

**Observado:** [Edge: navegador predeterminado cambiado, reporte de usuario](https://learn.microsoft.com/en-gb/answers/questions/5900648/microsoft-edge-setting-itself-as-my-default-browse), [Brave #52527: buscadores desaparecidos](https://github.com/brave/brave-browser/issues/52527), [Brave #57310: falta de contexto tras restaurar ajustes](https://github.com/brave/brave-browser/issues/57310). Las asociaciones de Windows pueden ser afectadas por el sistema o políticas; no asumir que todo cambio lo hizo un navegador.

**Mejora:** conservar buscador, página inicial, tema, favoritos y preferencias de privacidad/rendimiento tras reiniciar y actualizar. Un buscador o navegador predeterminado solo cambia por elección explícita en los mecanismos admitidos. Sin recordatorio insistente para convertirse en predeterminado. Si una migración o corrección debe cambiar un valor válido, explicar qué cambió y qué puede restaurarse, sin desactivar actualizaciones de seguridad. No recopilar telemetría propia en segundo plano por defecto; distinguir servicios indispensables del motor, comprobaciones de actualizaciones y conexiones de navegación. Ofrecer diagnóstico local con exportación revisable, sin cookies, tokens o historial sensible; no afirmar «cero conexiones» sin medirlas.

**Pruebas:** PC y Android: elegir buscador y tema, reiniciar, migrar una versión de prueba y confirmar preservación; instalar sin asumir navegador predeterminado; descartar un aviso y comprobar que no vuelve sin motivo.

## 6. Bloqueador que rompe sitios o deja de proteger tras una actualización

**Observado:** [Brave #55793: filtrado y reproducción de YouTube](https://github.com/brave/brave-browser/issues/55793), [Brave #56548: interacción de reglas y service workers](https://github.com/brave/brave-browser/issues/56548) y [Brave #57992: estado de listas y anuncios](https://github.com/brave/brave-browser/issues/57992). [Guía de diagnóstico de Shields](https://github.com/brave/brave-browser/wiki/Shields-Debugging-Guide) distingue falta de bloqueo de rotura accidental de funciones legítimas. Algunos casos ya fueron corregidos. No prometer bloquear todo video publicitario ni evadir restricciones de acceso.

**Mejora:** reutilizar el bloqueador nativo ya planificado. Estado y fecha/versiones de reglas en el panel; mostrar errores de actualización con última versión válida. Control por sitio accesible sin apagar toda la protección. Si una lista verificada provoca regresión, permitir volver a la última versión válida y reportar un caso ficticio reproducible. No solicitar desactivar antivirus ni sandbox.

**Pruebas:** PB-10 con lista inválida simulada, actualización fallida y excepción por sitio; formularios y autenticación legítima en fixture, red, marcos/workers según cobertura y reproducción de video autorizada.

## 7. Descargas interrumpidas y errores difíciles de entender

**Observado:** [Edge: descarga que vuelve al inicio tras un corte](https://learn.microsoft.com/en-us/answers/questions/1506085/i-cant-resume-my-interrupted-downloading-file-it-a) y [guía de Microsoft sobre causas de fallos](https://learn.microsoft.com/en-us/troubleshoot/microsoft-edge/development/download-failures). Una interrupción puede ser red, espacio, permisos o servidor.

**Mejora:** panel de descargas con progreso, tamaño, estado (descargando, pausada, interrumpida, completada), motivo comprensible y posibilidad de reanudar cuando el motor y servidor lo permiten. La API de descarga WebView2 proporciona `CanResume`, `State` e `InterruptReason` ([documentación](https://learn.microsoft.com/en-us/dotnet/api/microsoft.web.webview2.core.corewebview2downloadoperation)). Si no admite continuar o el recurso cambió, indicar que empezará desde cero; no mezclar bytes de versiones diferentes. No presentar archivos parciales como terminados ni abrirlos automáticamente. En Android, comprobar recepción con conexión móvil y cambio de red sin duplicar descargas. No construir un gestor de descargas paralelo si la API nativa satisface los casos.

**Pruebas:** complementar PB-02 y PB-07: conexión interrumpida, respuesta que admite reanudación y otra que no, falta de espacio, cancelación explícita, nombre duplicado. Comparar bytes del archivo final con original conocido. No desactivar mecanismos de protección del sistema.

## 8. Batería y actividad después de cerrar una pestaña

**Observado:** [DuckDuckGo #6433: actividad de WebView tras cerrar la pestaña](https://github.com/duckduckgo/Android/issues/6433), [Brave #45163: uso en segundo plano](https://github.com/brave/brave-browser/issues/45163) y [Brave #55437: consumo de energía](https://github.com/brave/brave-browser/issues/55437). Son observaciones de usuarios, no una medición comparativa controlada; pueden incluir versiones y configuraciones distintas.

**Mejora:** liberar realmente vista, callbacks y recursos al cerrar una pestaña. En Android, no mantener reproducción, red o renderizado oculto sin una actividad legítima (descarga o reproducción explícita protegida); no imponer exclusiones generales del ahorro de batería. Estimar el impacto en reposo mediante medición de procesos y red, no por el tamaño del APK.

**Pruebas:** PB-11 y PB-12 con una página de video controlada, cerrar la pestaña, comprobar que cesan las solicitudes propias de esa página; distinguir descargas activas y excepciones. Comparar reposo en pantalla apagada con mismo dispositivo y condición de red.

## 9. Prioridades de producto a mantener

- **Obligatorias antes del primer uso cotidiano:** calidad/eficiencia verificable, compatibilidad, interfaz sin promociones, controles de memoria comprensibles, bloqueo nativo con excepciones, persistencia confiable de sesión normal, permisos/privacidad y recuperación de fallos.
- **Después de la base, antes de recomendar como reemplazo general:** importación/exportación de favoritos, diagnóstico local claro, restauración masiva perezosa, reanudación de descargas cuando sea soportada y comportamiento móvil/batería probado.
- **No ampliar alcance:** no construir sincronización, IA, wallet, servicio de VPN ni sistema de contraseñas para responder a quejas que ya se resuelven con mejor diseño. Usar únicamente los casos y funciones existentes; las tareas concretas se incorporan a los lotes ya definidos en README. No duplicar motores.

**Conclusión:** la ventaja potencial de Prisma Browser no es una marca nueva ni prometer cero consumo de RAM. Es dar al usuario control real sobre qué páginas están activas, preservar su trabajo y sus preferencias, mantener una interfaz limpia y demostrar que reduce el coste sin sacrificar compatibilidad. No se han ejecutado pruebas ni implementado estas mejoras.
