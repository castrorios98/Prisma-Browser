# PB-003 — Validación de ahorro de recursos con Firefox antes de desarrollar Prisma Browser

**Fecha:** 24 de diciembre de 2026. **Base:** rama `pb-002-estrategia-firefox`. **Estado:** bloqueado para ejecución por ausencia de Firefox; procedimiento documentado y pendiente.

## 1. Bloqueo detectado

Se comprobó en este equipo que Firefox no está instalado:

- `where.exe firefox`: no encontrado.
- `C:\Program Files\Mozilla Firefox\firefox.exe`: no existe.
- `C:\Program Files (x86)\Mozilla Firefox\firefox.exe`: no existe.

Por lo tanto, no se realizaron mediciones. No se descargó Firefox ni su código fuente, conforme a las restricciones de la tarea. Para continuar se requiere autorización explícita para instalar Firefox o disponer de un equipo de prueba con Firefox instalado.

## 2. Preferencias oficiales candidatas a evaluar

Solo se consideran preferencias documentadas y reversibles. No se desactiva seguridad, aislamiento, HTTPS ni actualizaciones.

Candidatas a medir en un perfil temporal aislado:

- `browser.tabs.unloadOnLowMemory`: descarga pestañas inactivas bajo presión de memoria.
- `dom.ipc.processCount`: controla procesos de contenido; reducirlo puede ahorrar RAM, pero puede afectar estabilidad y aislamiento.
- `media.autoplay.default`: evita reproducción automática no solicitada.
- `extensions.pocket.enabled`: desactiva Pocket si está presente en la versión evaluada.
- `browser.newtabpage.enabled`: desactiva página de nueva pestaña con contenido remoto.
- `datareporting.healthreport.uploadEnabled`: desactiva envío de informes de salud si aplica.
- `toolkit.telemetry.enabled`: desactiva telemetría si aplica.
- `browser.sessionstore.restore_on_demand`: restaura pestañas bajo demanda.
- `browser.sessionstore.max_tabs_undo`: limita historial de pestañas cerradas.

Toda preferencia debe validarse contra la versión exacta de Firefox instalada, porque nombres y valores pueden cambiar entre versiones.

## 3. Perfiles de prueba

- Perfil A: Firefox con configuración original.
- Perfil B: Firefox con configuración optimizada.
- Ambos deben ser temporales y aislados; no se modifica el perfil personal del usuario.
- Usar `firefox -Profile <ruta> -no-remote` para evitar mezclar instancias.

## 4. Procedimiento de medición pendiente

### 4.1 Entorno

- Registrar versión de Firefox, versión de Windows, CPU/GPU, memoria disponible al inicio, escala de pantalla y conectividad.
- No cerrar programas del usuario ni vaciar cachés globales.
- Tres repeticiones por caso; registrar mediana y rango.

### 4.2 Casos

- Inicio frío con una página local ligera.
- 1, 5 y 15 pestañas equivalentes, primero visitadas y luego inactivas.
- Pestaña con formulario no guardado, audio/video y descarga lenta.
- Descarga explícita de una pestaña y retorno a ella.
- 20 ciclos de apertura/recorrido/cierre/reapertura.
- Cierre de la última ventana y verificación de procesos propios.

### 4.3 Métricas

- Memoria privada y residente por proceso, etiquetadas en MiB.
- Todos los procesos propios: principal, contenido, GPU, red y servicios.
- CPU en reposo y carga.
- Tiempo de arranque.
- Latencia de retorno a una pestaña descargada.
- Procesos vivos tras el cierre.
- RAM disponible del sistema.

No sumar memoria compartida como si fuera privada. No usar el tamaño del instalador como proxy de RAM.

### 4.4 Validación funcional

- Navegación normal en sitios de referencia.
- Formularios no guardados.
- Reproducción de audio/video.
- Descargas, incluyendo reanudación si el motor lo admite.
- Restauración perezosa de sesión.
- Navegación privada y aislamiento.

Una página que no carga no cuenta como mejora de eficiencia.

## 5. Criterio de aceptación

Solo se conservan los cambios que:

- Reduzcan memoria o CPU de forma medible y reproducible.
- No rompan navegación, formularios, reproducción, descargas ni restauración.
- No desactiven seguridad ni aislamiento.
- Mantengan una experiencia usable.

## 6. Recomendación para el primer prototipo

Mientras no existan mediciones reales:

- No afirmar ahorro frente a Firefox original.
- Mantener Firefox ESR como base candidata.
- Ejecutar primero las pruebas en un equipo autorizado con Firefox instalado.
- Documentar por separado configuración implementada, pruebas simuladas, pruebas reales y características no verificadas.

No se han instalado dependencias ni descargado motores. Esta tarea queda pendiente hasta contar con Firefox instalado y autorización para las pruebas.

## 7. Revisión de la entrega (23 de diciembre, hora de Costa Rica)

Original `98f9cb1`. Las búsquedas documentadas no encontraron Firefox en PATH ni en las ubicaciones habituales de instalación; no descartan copias portátiles o instalaciones por usuario. No existen mediciones ni evidencia de ahorro. La fecha original se conserva (en UTC ya es 24 de diciembre).

Antes de probar, verificar si hay una instalación alternativa y optar por Firefox ESR oficial de versión soportada, con autorización expresa solo para descargar/instalar el navegador (no el código fuente) y perfiles temporales separados. Registrar versión, recursos disponibles y detener si la prueba afecta al trabajo del usuario. No importar sus datos ni cambiar navegador predeterminado; no reiniciar ni cerrar aplicaciones ajenas.

Excluir la reducción de procesos de contenido (`dom.ipc.processCount`) del primer ensayo. Mantener Fission, sandbox, aislamiento por sitio, actualizaciones y aceleración gráfica intactos. Verificar las preferencias contra el código/documentación de la versión exacta; una preferencia inexistente, ignorada o ya activa por defecto no es una optimización demostrada. Medir el efecto de descarga/restauración por separado y registrar diferencias de contenido. No confundir diagnósticos de memoria manuales con comportamiento estable del navegador. Referencia: https://support.mozilla.org/en-US/kb/firefox-uses-too-much-memory-or-cpu-resources.

Esta entrega sigue bloqueada hasta autorización y disponibilidad de Firefox. No se fusiona ni despliega. La base original de la rama no incluyó la revisión posterior de PB-002; consultar el índice actualizado y conservar las decisiones de ambas revisiones. La decisión Android del widget único está en main, independiente de este ensayo Windows.
