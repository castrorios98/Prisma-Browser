# PB-005E — Acta de evidencia: navegación BiDi no disponible (bloqueo del piloto)

**Fecha:** 2026-12-24. **Rama:** `pb-005e-bidi-session` (desde `77a0c54`, sin fusionar). **Estado:** BLOQUEADO en la puerta de navegación; piloto NO ejecutado; no se declara ahorro.

## 1. Objeto (no alcanzado)

Validar la descarte de pestañas inactivas con la extensión temporal PB-005C usando BiDi:

- `webExtension.install` del instrumento temporal.
- Piloto: 2 páginas ficticias HTTP, cargar ambas, navegar una a `page02.html#discard`, verificar el descarte de la otra y su reapertura/URL.
- Solo si pasa el piloto: 3 corridas comparables de 15 páginas realmente cargadas, 14 inactivas descartadas y 1 activa conservada, con métricas y controles de protección.

No se alcanzó la navegación, por tanto ni el piloto de 2 pestañas ni las 3 corridas se ejecutaron.

## 2. Entorno verificado

- Firefox ESR **153.9.0esr** (única instalación; no se instaló nada).
- PowerShell 7 y `System.Net.WebSockets.ClientWebSocket`; cliente BiDi propio (sin Selenium/Node).
- Perfil temporal de ensayo nuevo y no personal, con `devtools.debugger.remote-enabled=true` y `devtools.debugger.prompt-connection=false`; puerto vinculado a loopback (`127.0.0.1`).
- Servidor HTTP local ficticio en `127.0.0.1:18080` con `page01.html`/`page02.html` (respondía 200 OK).
- Extensión MV2 temporal id `pb005c-test@prisma-browser.local` (permiso `tabs`, sin `host_permissions`), montada vía `webExtension.install`.

## 3. Lo que sí funcionó (evidencia)

- WebSocket 101 en `ws://127.0.0.1:<puerto>/session` (la raíz no hacía upgrade; es la corrección respecto a PB-005D).
- `session.new` → success (`browserVersion=153.9.0`, `moz:profile` del perfil temporal).
- `browsingContext.create` con `type=tab` → success (contexto).
- `script.evaluate` de `window.location.href` → success (devolvía `about:blank`).
- `webExtension.install` con `extensionData` base64 → success (`{"extension":"pb005c-test@prisma-browser.local"}`).

## 4. Puerta que falló: navegación

| Comando | Parámetros | Resultado observado |
|---|---|---|
| `navigating.navigate` | `url=http://localhost:18080/page01.html`, `context`, `wait=complete` | error `unknown command: navigating.navigate` |
| `browsingContext.create` | `type=tab`, `url=.../page01.html`, `wait=complete` | success, pero URL `about:blank` y título vacío |
| `browsingContext.create` | `type=tab`, `url=https://example.com`, `wait=complete` | success, pero URL `about:blank` y título vacío |
| `session.close` | `session=<id>` | error `unknown command: session.close` |
| WebDriver clásico HTTP | `POST/GET /session`, `/session/{id}/url` | error `The handshake request must use GET method` (el puerto solo acepta WebSocket en `/session`) |

Conclusiones:

- `navigating.navigate` no está implementado en esta compilación, aunque `browsingContext.create` y `script.evaluate` sí lo están.
- `browsingContext.create` con `url` no carga la página (queda `about:blank`), ni en localhost ni en un dominio externo.
- No hay forma de cargar una página real en un contexto BiDi en este entorno, y `session.close` tampoco está disponible.

## 5. Evidencia cruda (despersonalizada)

`%TEMP%\kilo\pb005e\evidence\`

- `diag-ver.log` — navegador Firefox 153.9.0; `navigating.navigate` y `session.close` como `unknown command`.
- `diag-navegar.log` — `create` con `url`+`wait=complete` contra `localhost:18080` → `about:blank`.
- `diag-example2.log` — `create` con `url`+`wait=complete` contra `https://example.com` → `about:blank`.
- `diag-wd.log` — WebDriver clásico HTTP no expuesto.
- `diag-createurl.log`, `diag-example.log`, `diag-filesection.log`, `diag-url.log` — transitorios.
- `piloto-http.log` — flujo con 2 pestañas y `webExtension.install` exitoso; ambas quedaron `about:blank` tras navegar.

Scripts: `diag-*.ps1`, `piloto-http.ps1` (cliente BiDi, sin dependencias). Session IDs y rutas de perfil se omiten en este acta; los logs crudos permanecen en el directorio temporal de ensayo.

## 6. Limpieza

- Instancia temporal de Firefox cerrada; sin listeners en los puertos usados.
- Perfiles temporales de ensayo fuera del repositorio (no personales); la extensión temporal solo en esos perfiles, nunca en el personal.
- Sin credenciales, sin perfil personal y sin datos personales en este documento ni en el repo.

## 7. Conclusión: NO-GO (piloto en este entorno)

**NO-GO** para el piloto de descarte con BiDi en Firefox ESR 153.9.0: la navegación no está disponible, así que no se pueden cargar páginas ni disparar `#discard`. No se ejecutó el piloto de 2 pestañas ni las 3 corridas de 15. No se afirma ahorro de memoria ni se declara el 30% sin demostración.

## 8. Escalado

- Bug reportable a Mozilla (Bugzilla, componente Firefox/BiDi): `navigating.navigate` y `session.close` como `unknown command` en Firefox 153.9.0 ESR vía `/session`, y `browsingContext.create` con `url`/`wait` no cargando (`about:blank`), mientras otros comandos BiDi funcionan.
- Para desbloquear sin instalar nada: una compilación de Firefox que navegue por BiDi (verificar antes de contar). Alternativas: autorización expresa para probar la lógica MV2 en Chrome/Edge ya instalado (cambia de navegador) o para cargar la extensión manualmente (`about:debugging`) y reintentar solo el piloto.
- No se envió reporte externo (sin autorización/cuenta); este acta es la base para escalar.

## 9. Restricciones cumplidas

Sin installs, perfiles personales, reinicios, cambios de seguridad, builds Firefox, gastos, merges ni despliegues. Rama sin fusión; no hay cambios de código (solo este acta, sin commit salvo autorización).

## 10. Errata y resultado posterior (2026-12-24)

**Corrección de protocolo (error de este acta, no de Firefox):** `navigating.navigate` y `session.close` no son comandos válidos de WebDriver BiDi; el acta anterior usó nombres inválidos. Los comandos correctos son `browsingContext.navigate` (params `context`, `url`, `wait`) y `session.end` (params vacíos). `browsingContext.create` no admite `url`/`wait`: solo `type` (p. ej. `tab`). `webExtension.uninstall` usa el parámetro `extension` (no `extensionId`). Los fixtures usan URI `file:///`.

**Resultado posterior:** con el protocolo correcto, el piloto de 2 pestañas pasó (descarte de la inactiva confirmado por `browsingContext.getTree` sin el contexto y `navigate` → `no such frame`; reapertura funcional por nuevo contexto a `page01.html`, verificado). El ensayo 3×15 quedó parcial: 1 corrida con 15/15 cargadas, 14 descartadas (1 restante) y métricas estables, pero la reapertura falló por cierre de WebSocket y no se completaron 3 corridas. Detalle en `PB-005E-RESULTADOS-BIDI-SESSION.md`. Este acta se conserva como evidencia histórica del intento con comandos inválidos.
