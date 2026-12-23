# PB-001 — Investigación y selección del motor de Prisma Browser para Windows

**Fecha:** 23 de diciembre de 2026. **Estado:** investigación documental, sin implementación, sin mediciones propias ni descarga de motores.

## 1. Conclusión breve

- **Opción principal recomendada para Windows:** base de navegador completo sobre **Mozilla Gecko/Firefox** (código de Firefox para escritorio y GeckoView en Android), con licencia MPL-2.0.
- **Alternativa de respaldo:** **WebView2 Evergreen** con autenticación de Google resuelta mediante el navegador del sistema o la API de autenticación de Windows, solo si se demuestra que la experiencia diaria (Gmail, YouTube, etc.) es equivalente y no depende de trucos inseguros.
- **Motivo decisivo:** Google deshabilita la autenticación en WebViews integradas, incluido WebView2. Para un navegador de uso cotidiano no es aceptable depender de cambios de agente de usuario ni de automatización para iniciar sesión.

## 2. Comparación de bases tecnológicas

| Base | Tipo | Google Auth en navegación web | Suspend/descartar pestañas | Licencia | Mantenimiento de seguridad | Observación |
|---|---|---|---|---|---|---|
| WebView2 Evergreen | Motor Chromium embebido en Windows | No soportado por política de Google; requiere navegador externo/WAB | `TrySuspendAsync`, `Resume`, `MemoryUsageTargetLevel` | Propietaria redistribuible por Microsoft | Actualizaciones automáticas del runtime | Candidato de ensayo; no es navegador completo por sí solo |
| CEF / CefSharp | Framework Chromium embebido | Bloqueado por la misma política de Google para frameworks embebidos | `WasHidden`, descarte manual limitado | BSD de Chromium + licencias propias | Depende de versiones de CEF y de la app | Reserva si falla WebView2; no resuelve autenticación por sí mismo |
| Mozilla Firefox / Gecko | Navegador completo de código abierto | Soportado como navegador moderno | Descarga de pestañas por presión de memoria en Firefox | MPL-2.0 | Mozilla publica correcciones de seguridad | Mayor coste de mantenimiento, pero compatibilidad completa |
| Chromium completo / forks | Navegador completo de código abierto | Soportado como navegador moderno | Puede implementarse con APIs de Chromium | BSD de Chromium | Depende del mantenedor del fork | Esfuerzo de build y mantenimiento muy alto |
| GeckoView (Android) | Motor Firefox para Android | Soportado como navegador moderno | `setActive(false)`, `releaseSession()` | MPL-2.0 | Distribuido con la app | Base ya prevista para Android; reutilizable conceptualmente |

## 3. Google, Gmail y YouTube en WebView2

Microsoft documenta que Google ha deshabilitado la autenticación de Google en WebViews integradas, incluido WebView2, por una política de seguridad contra ataques de intermediario. Fuentes:

- Microsoft Learn, *Differences between Microsoft Edge and WebView2* (sección Google Authentication): https://learn.microsoft.com/en-us/microsoft-edge/webview2/concepts/browser-features
- MicrosoftEdge/WebView2Feedback, issue/discusión #1647 y #3828: https://github.com/MicrosoftEdge/WebView2Feedback/issues/1647
- Google Developers Blog, *Guidance to developers affected by our effort to block less secure browsers and applications* (2020): https://developers.googleblog.com/en/guidance-to-developers-affected-by-our-effort-to-block-less-secure-browser-and-applications/

Consecuencias para Prisma Browser:

1. No se puede prometer compatibilidad diaria con Gmail, YouTube, Drive ni otras páginas de Google si el navegador usa WebView2 como superficie principal.
2. Cambiar el agente de usuario para fingir ser Chrome/Edge es una solución insegura y frágil; no se usará.
3. El navegador externo o WAB es una salida válida para autenticación puntual, pero no convierte a WebView2 en un navegador completo para Google.
4. Si se mantiene WebView2 como respaldo, la prueba PB-02 debe incluir inicio de sesión legítimo en Google sin soluciones inseguras. Si falla, se descarta como motor principal.

## 4. Suspensión, descarga, bloqueo de anuncios y restauración

### 4.1 Suspensión y descarga

- **WebView2:** ofrece `TrySuspendAsync()` y `Resume()`, además de `MemoryUsageTargetLevel.Low/Normal`. Son candidatos a medir, no equivalentes entre sí. Una solicitud fallida no cuenta como pestaña suspendida.
- **CEF:** puede usar `WasHidden(true)` para reducir CPU en vistas ocultas, pero no ofrece una API directa de suspensión/descarga equivalente a WebView2. Cerrar realmente la vista es la única liberación fiable.
- **Firefox/Gecko:** Firefox implementa descarga de pestañas inactivas por presión de memoria y distingue pestaña activa, protegida, suspendida y descargada. Es una referencia técnica útil para la política de Prisma Browser.

Reglas de Prisma Browser, sin cambios respecto a los documentos existentes:

- No suspender automáticamente pestañas con audio, descarga, llamada o trabajo protegido.
- No prometer restauración exacta de formularios.
- Separar memoria suspendida de memoria descargada; medir la liberación real.
- No matar procesos externos ni mover memoria al disco solo para mejorar una cifra.

### 4.2 Bloqueo nativo de anuncios y rastreadores

Candidato principal: **adblock-rust** (MPL-2.0), motor de Brave, con bloqueo de red y filtrado cosmético. Evidencia verificable:

- Repositorio: https://github.com/brave/adblock-rust
- Brave documenta una reducción de memoria del 75% en adblock-rust mediante FlatBuffers, con ahorro aproximado de 45 MB: https://brave.com/privacy-updates/36-adblock-memory-reduction/
- Integraciones de terceros con WebView2 muestran que el filtro se instala antes de la navegación y que la cobertura real depende del adaptador: https://github.com/strivd/youtube-tv-xinput/issues/1 y https://github.com/plutonlabs/neat-adblock

Decisión: evaluar adblock-rust como biblioteca, no portar Brave completo. En Windows, usar el filtro de solicitudes de WebView2 solo si se demuestra cobertura de páginas, marcos y workers, y medir su coste.

### 4.3 Recuperación de sesión

- Guardar metadatos mínimos (URL, título, orden) de pestañas normales.
- No guardar secretos ni formularios.
- Restaurar de forma perezosa, una pestaña al seleccionarla.
- No restaurar pestañas privadas.
- Distinguir cierre normal de terminación del proceso.

## 5. Estrategia de pruebas reproducibles

No se inventan resultados. El protocolo exige medir, no estimar.

### 5.1 Entorno

- Registrar versión de Windows, motor, GPU/CPU, memoria disponible al inicio, modo energético, escala de pantalla y conectividad.
- Usar perfil limpio por navegador, misma configuración funcional y páginas controladas.
- No cerrar programas del usuario ni vaciar cachés globales.
- Tres repeticiones por caso; registrar mediana y rango.

### 5.2 Casos

- Inicio frío y segunda apertura, con una página local ligera.
- 1, 5 y 15 pestañas, primero visitadas y luego inactivas.
- Pestaña activa con editor de formulario ficticio, audio/video y descarga lenta.
- Suspensión asíncrona y retorno rápido a la misma pestaña.
- Bloqueador activado y desactivado en el mismo prototipo.
- 20 ciclos de apertura/recorrido/cierre/reapertura.
- Cierre de la última ventana y verificación de procesos propios.

### 5.3 Métricas

- Memoria privada y residente por proceso, etiquetadas correctamente.
- Todos los procesos del navegador: principal, GPU, renderizadores, red y servicios propios.
- CPU en reposo y carga.
- Tiempo de arranque y latencia de retorno a una pestaña descargada.
- Bytes transferidos cuando aplique.
- Procesos vivos tras el cierre.
- RAM disponible del sistema.

No sumar memoria compartida como si fuera privada. No usar el tamaño del instalador como proxy de RAM.

### 5.4 Comparación

Comparar contra Chrome, Edge y Brave, con Firefox si está disponible. Medir procesos completos, no solo la ventana principal. Un navegador que rompe contenido o no carga realmente una página no cuenta como más eficiente.

## 6. Reutilización entre Windows y Android

Componentes reutilizables:

- Reglas y formato compilado del bloqueador (adblock-rust).
- Listas EasyList/EasyPrivacy y su mecanismo de actualización con última versión válida.
- Modelo de datos de sesión normal (URL, título, orden), favoritos e historial.
- Criterios de medición y casos PB-01 a PB-12.
- Interfaz visual y marca (Prisma Browser).
- Políticas de privacidad, permisos y excepciones por sitio.

Componentes no reutilizables directamente:

- Motor de renderizado (WebView2 en Windows, GeckoView en Android).
- APIs de suspensión y descarga.
- Empaquetado, firma y actualización.
- Medición de memoria (Windows: memoria privada/residente; Android: PSS).

## 7. Riesgos antes de programar

1. **Google Auth en WebView2:** bloqueado por política; no se puede resolver con trucos de agente de usuario.
2. **Coste de un navegador completo:** Firefox/Chromium requieren infraestructura de build y mantenimiento de seguridad; puede ser excesivo para un equipo pequeño.
3. **Memoria real:** el ahorro debe medirse de extremo a extremo; un proceso principal pequeño no basta si los renderizadores consumen mucha RAM.
4. **Descarga de pestañas:** puede perder estado de formularios o aplicaciones; requiere advertencias y protección de pestañas.
5. **Bloqueador:** puede romper sitios; necesita excepciones, actualización segura y medición de coste.
6. **Actualizaciones:** el motor debe mantenerse actualizado; no usar versiones obsoletas para ahorrar recursos.
7. **Licencia:** todavía no se ha definido la licencia del proyecto; debe resolverse antes de distribuir.
8. **Pruebas:** sin mediciones reales no se puede afirmar superioridad frente a otros navegadores.

## 8. Recomendación final

- **Principal:** Mozilla Gecko/Firefox como base de navegador completo, reutilizando GeckoView en Android. Motivo: es gratuito, de código abierto, mantiene actualizaciones de seguridad, soporta autenticación normal en Google y ofrece un modelo de descarga de pestañas ya probado.
- **Respaldo:** WebView2 Evergreen con autenticación mediante navegador del sistema o WAB, solo si se demuestra que la experiencia diaria es equivalente y no depende de trucos inseguros.
- **Condición de salida:** si WebView2 no permite el uso legítimo de servicios esenciales, o si Firefox/Chromium resulta demasiado pesado para equipos modestos, detener la ampliación y repetir la comparación con mediciones reales antes de elegir otra base.

No se han ejecutado pruebas ni implementado nada. Esta investigación no autoriza instalación, gastos, fusión ni despliegue.

## 9. Revisión técnica de PB-001 (23 de diciembre de 2026)

Se verifica la entrega original `ba36efe`. Se acepta como investigación documental, no como decisión final de motor ni como prueba de rendimiento.

- Firefox completo pasa a ser el candidato preferente para estudiar compatibilidad. El Firefox original permite comparar su descarga de pestañas (https://support.mozilla.org/en-US/kb/unload-inactive-tabs-save-system-memory-firefox), pero eso no demuestra que un derivado de Prisma tenga menor consumo. Incluir Firefox sin modificar como referencia obligatoria además de los navegadores Chromium disponibles.
- WebView2 se mantiene únicamente como candidato experimental. La autenticación externa de una aplicación puede devolver tokens a esa aplicación, pero no proporciona por sí sola una sesión web de Google dentro de un navegador embebido. Microsoft confirma la restricción (https://learn.microsoft.com/en-us/microsoft-edge/webview2/concepts/browser-features). No se considera un respaldo apto para uso diario hasta superar la compatibilidad legítima sin transferir cookies, falsificar identidad o abrir el trabajo cotidiano en otro navegador.
- La mención de WebView2 en la sección 6 describe la alternativa evaluada, no la arquitectura preferente. El bloqueo nativo requiere estudiar una integración real con Firefox si se elige esa base; no se da por válido el adaptador WebView2 ni se descarta la protección nativa de Firefox sin comparar cobertura y coste.
- Antes de clonar o compilar: investigar el modo Artifact Build de Firefox para cambios de interfaz sin modificar el motor, sus límites para distribuir y mantener un producto, su ruta de actualizaciones y la marca/licencias. La guía oficial exige al menos 40 GB libres para el entorno de construcción (https://source.firefox.dev/docs/setup/windows_build.html); no asumir ese coste para el navegador instalado ni descargarlo todavía. No cambiar exclusiones de antivirus.
- Siguiente paso propuesto: comparar una ruta de personalización mínima sobre Firefox mantenido y la viabilidad de una versión distribuible, definir qué se puede reutilizar y el presupuesto de disco/build/actualizaciones; después medir la referencia sin modificar el código, con perfiles ficticios y permiso para cualquier instalación necesaria. Mantener los criterios de compatibilidad y memoria existentes.

Sin instalación, pruebas, programación, fusión, despliegue ni gastos en esta revisión.
