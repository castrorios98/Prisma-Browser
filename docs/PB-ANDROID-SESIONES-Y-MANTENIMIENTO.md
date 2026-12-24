# PB · Android: sesiones que realmente liberan memoria y mantenimiento del motor

Fecha: 24 de diciembre de 2026. Complementa PB-002 y el requisito Android/tablet; investigación documental, no código, prototipo ni pruebas.

## 1. No confundir ocultar una pestaña con liberar memoria

La documentación de [GeckoView](https://mozilla.github.io/geckoview/javadoc/mozilla-central/org/mozilla/geckoview/GeckoView.html) explica que separar la vista de su sesión no termina la sesión: la aplicación decide cuándo cerrar. La API [GeckoSession](https://mozilla.github.io/geckoview/javadoc/mozilla-central/org/mozilla/geckoview/GeckoSession.html) permite marcarla inactiva, recibir estado guardado y restaurarlo. Solo se restaura lo que el engine haya serializado (p. ej. historial, posición, zoom, ciertos formularios). Verificar las firmas en GeckoView Stable seleccionado; estas fuentes siguen el desarrollo central y no garantizan disponibilidad de todas las funciones en cualquier versión.

Propuesta para Lote 3 (no iniciar antes de validar necesidad y alcance):

1. Un único GeckoRuntime del navegador por proceso y sesiones por pestaña; una vista activa donde sea apropiado, sin precrear todas las sesiones del historial. Si Android admite vista dividida, contabilizar todas las vistas activas.
2. Pestaña oculta: desconectar vista o marcar inactiva si procede; **no anunciar memoria liberada** sin medición. No tratar una sesión de llamada, descarga, audio o formulario no guardado como descartable automáticamente.
3. Descarga explícita: obtener prueba de estado válido y cerrar la sesión del motor reutilizando la política conceptual Windows. Conservar solo estado mínimo local autorizado, no secretos ni estado de navegación privada en disco. Si falta un estado necesario, aplazar descarte o pedir acción explícita. Marcar «descargada» únicamente después del cierre comprobado.
4. Selección posterior: abrir esa sesión y restaurar lo que exista, mostrar limitación si la web requiere recarga. Nunca crear todas las sesiones de golpe. Distinguir recuperación de estado de UI (pestaña activa, ID) y datos durables del perfil; [Android documenta](https://developer.android.com/topic/libraries/architecture/saving-states) los límites de serialización y muerte de proceso.
5. No crear un servicio de primer plano perpetuo para mantener el navegador vivo, ni una sesión Gecko para actualizar el widget de búsqueda. Widget único abre una búsqueda solo al tocarlo. Probar retorno tras rotación, tablet horizontal, pantalla dividida y muerte controlada del proceso de prueba, nunca cerrar apps personales.

### Medición verificable

[Android dumpsys](https://developer.android.com/tools/dumpsys#meminfo) distingue PSS (reparto proporcional de memoria compartida), USS y RSS; [guía de memoria](https://developer.android.com/topic/performance/memory/guide/tools-overview) explica categorías nativas, gráficas y memoria comprimida. Usar PSS total de procesos pertenecientes exclusivamente al navegador, incluir renderizadores/sandbox, y registrar memoria del sistema y swap/PSS por separado (no sumar dos veces). En Android, las métricas no equivalen directamente a memoria privada Windows. Si se autoriza depuración de una app de prueba, usar dispositivo de ensayo con fixtures locales; no root, no limpieza global de caché, no habilitar depuración en un móvil personal por defecto.

Casos: arranque frío y retorno caliente; 1/5/15 páginas equivalentes; ocultar vs cerrar sesiones y reabrir; cambiar orientación 10 veces; salir y volver; presión de memoria y restauración; widget sin tocar; bloquear anuncios vs referencia. Tres corridas comparables, informar memoria estable, p95 reapertura, fallos y procesos huérfanos; verificar que el ahorro no provenga de páginas que nunca cargaron, datos perdidos o seguridad desactivada. No prometer los objetivos Windows a Android.

## 2. La actualización segura es parte de la ligereza

PB-002 ya establece ESR con parches mínimos y mantener seguridad; se añaden condiciones concretas antes de distribuir.

- [Mozilla ciclo ESR](https://support.mozilla.org/en-US/kb/firefox-esr-release-cycle) y [gestión de actualizaciones](https://support.mozilla.org/en-US/kb/managing-firefox-updates): vigilar avisos de seguridad y preparar migración mientras hay soporte; ESR no recibe necesariamente mejoras funcionales regulares. La preferencia de una compilación por RAM no justifica retenerla fuera de soporte.
- Mantener registro de revisión upstream exacta, parches propios y dependencia/bloqueador. Cada actualización debe probar flujos esenciales sin repetir compilaciones enormes en la PC personal. Considerar infraestructura de CI únicamente tras confirmar espacio/tiempo, créditos, licencias y firma. No depender de artifacts de ensayo para distribución.
- Si se llega a una versión distribuible, canal de actualización propio con artefacto firmado/verificable, manifiesto y pruebas de interrupción, migración del perfil y rechazo de actualización no autorizada. [Mozilla documenta un servidor de actualización de ensayo](https://firefox-source-docs.mozilla.org/toolkit/mozapps/update/docs/SettingUpAnUpdateServer.html); no copiar configuraciones de prueba que rebajen verificaciones al producto. No publicar binarios hasta demostrar el mecanismo de mantenimiento; no borrar perfil ni credenciales para actualizar.
- Android utiliza su ciclo propio: [GeckoView Stable/Beta/Nightly](https://mozilla.github.io/geckoview/consumer/docs/geckoview-quick-start.html). Elegir Stable actualizado del repositorio oficial y verificar API/licencia/compatibilidad por versión; no congelar el motor móvil en el número ESR de PC. Probar actualizar APK conservando perfil normal y privacidad (no restaurar privado), con firma legítima, tamaños y RAM medidos. No distribuir con motor antiguo aunque el APK sea más pequeño.

No se seleccionó versión final, distribución ni licencia; no se ha probado liberación de memoria Android. La próxima labor Windows sigue siendo la descarga reproducible y verificación de reapertura, no mantener dos motores nuevos simultáneamente.
