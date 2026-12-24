# PB-005D — Acta de evidencia: WebDriver BiDi no alcanzable (bloqueo de puerta)

**Fecha:** 2026-12-24. **Rama:** `pb-005d-bidi-descarga`. **Base:** `pb-005c-extension-descarga` @ `c7e39a8`. **Estado:** BLOQUEADO en la puerta de automatización; ensayo NO ejecutado.

## 1. Objeto del ensayo (no alcanzado)

Validar reproduciblemente la descarga de pestañas inactivas mediante WebDriver BiDi:
- `webExtension.install` / `webExtension.uninstall` del instrumento temporal (sin Selenium, Node ni dependencias; cliente WebSocket de .NET/PowerShell).
- Piloto: 2 páginas ficticias locales, cargar ambas, descartar exactamente UNA inactiva, verificar `discarded` por ID y reapertura.
- Solo si pasa el piloto: 3 corridas comparables de 15 páginas realmente cargadas, 14 inactivas descartadas y 1 activa conservada, métrica de memoria privada total y CPU a 30/120 s, latencia de reapertura, estado/URL restaurados y controles de protección (audio, formulario sin guardar, descarga).

## 2. Entorno verificado (antes de la puerta)

- Firefox ESR instalado: **153.9.0esr** (`C:\Program Files\Mozilla Firefox\firefox.exe`).
- .NET 8 y PowerShell 7.7 disponibles → `System.Net.WebSockets.ClientWebSocket` (no se instaló nada).
- Perfil de pruebas **nuevo y exclusivo** (directorio temporal de ensayo, no el perfil personal). Preferencia `devtools.debugger.remote-enabled = true` y `prompt-connection = false` en ese perfil de prueba.
- Páginas fixture locales (ficticias) creadas en el directorio de ensayo: `page01.html` … `page15.html`.
- Extensión temporal de PB-005C copiada al área de ensayo (`manifest.json` V2, permiso `tabs`, id `pb005c-test@prisma-browser.local`, `background.js` con `discard`/`query`/`discardAllInactive`). **No se instaló en Firefox.**

## 3. Alcance de seguridad verificado (antes de conectar)

- Firefox lanzado con `--remote-debugging-port=<puerto> -no-remote -profile <perfil de prueba>`.
- Puerto vinculado **únicamente a `127.0.0.1`** (loopback), comprobado con `netstat -ano`. Nunca expuesto a otras máquinas, nunca perfil personal.
- `WebDriverBiDiServer.json` del perfil de prueba confirma: `{"ws_host": "127.0.0.1", "ws_port": <puerto>}`.
- Ninguna preferencia de seguridad del sistema relajada; ninguna credencial usada.

Puertos probados: `19876`, `19877`, `19878` (uno por intento, perfil reusado y luego fresco).

## 4. Puerta que falló: conexión WebSocket BiDi

El cliente WebSocket (.NET `ClientWebSocket`) se conectó a `ws://127.0.0.1:<puerto>/` y envió el handshake de upgrade. **Resultado: el servidor devolvió HTTP 200 (página placeholder de `httpd.js`) en lugar del código 101 (Switching Protocols).**

Esto ocurrió en los tres puertos probados, con perfil reusado y con perfil fresco, y con una ventana/página abierta. No se alcanzó `session.new`, por consiguiente `webExtension.install` / `webExtension.uninstall` no pudieron ejercitarse, la extensión temporal no se instaló y el piloto de 2 pestañas no se ejecutó.

Evidencia cruda (scripts y logs de ensayo, despersonalizados): `%TEMP%\kilo\pb005d\evidence\`
- `bidi.ps1` — cliente WebDriver BiDi (PowerShell + ClientWebSocket).
- `ensayo-entorno.ps1`, `prueba-definitiva-bidi.ps1`, `diag-conexion.ps1`, `diag-raw.ps1`, `diag-ws-paths.ps1`, `diag-clientwebsocket.ps1`.
- `entorno-bidi.log`.

## 5. Limpieza

- Instancia temporal de Firefox cerrada (`background_process stop` + verificación de procesos).
- Puerto comprobado liberado: ningún listener en `<puerto>` tras el cierre (`netstat -ano`), 0 procesos `firefox`.
- La extensión temporal **nunca se instaló**, por lo que no hubo desinstalación que ejecutar.
- Perfil de prueba y scripts conservados fuera del repositorio (directorio temporal de ensayo). No se incluyen perfiles, credenciales ni datos personales en este documento ni en el commit.

## 6. Conclusión: NO-GO (camino automatizado BiDi)

**NO-GO.** La puerta de automatización WebDriver BiDi falló: `ws://127.0.0.1:<puerto>/` no hace upgrade a WebSocket (HTTP 200 en lugar de 101), por lo que `session.new` y `webExtension.install`/`uninstall` no son alcanzables en esta compilación de Firefox ESR 153.9.0 mediante `--remote-debugging-port`. Sin instalación del instrumento no es posible el piloto de descarte explícito ni las 3 corridas de 15 páginas.

### Qué haría falta para desbloquear

1. Una instancia/comp de Firefox en la que `ws://localhost:<puerto>/` efectivamente haga upgrade a WebSocket BiDi (código 101) y acepte `session.new` + `webExtension.install` (verificar antes de contar con ello, sin relajar seguridad). La compilación ESR 153.9.0 instalada expone `WebDriverBiDiServer.json` pero su `httpd.js` no acepta el upgrade WebSocket en la raíz ni en los caminos probados (`/hub`, `/socket`, `/bi-di`, `/bidi`, `/ws`, `/json/list`).
2. O bien autorización expresa para cargar la extensión temporal mediante la interfaz de `about:debugging` ("Load Temporary Add-on") operada por una persona (intervención manual, fuera del alcance automatizado de esta tarea; no se repite el bucle UI Automation/SendKeys de PB-005C). Con la extensión cargada manualmente, se podría reintentar solo el piloto de 2 pestañas y, de pasar, las 3 corridas comparables.

No se afirma ahorro de memoria ni se declara el 30% sin demostración. No se ejecutó medición de 15 páginas cargadas sin descarga.
