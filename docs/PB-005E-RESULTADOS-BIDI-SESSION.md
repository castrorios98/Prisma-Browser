# PB-005E — Resultados: descarte de pestañas con protocolo BiDi correcto

**Fecha:** 2026-12-24. **Rama:** `pb-005e-bidi-session` (desde `77a0c54`, sin fusión). **Estado:** piloto de 2 pestañas **PASS**; ensayo 3×15 **parcial** (1 corrida completa hasta métricas; reapertura y 3 corridas no completadas por cierre de WebSocket). No se declara ahorro ni 30%.

## 1. Corrección de protocolo (error previo, no de Firefox)

El intento anterior usó comandos inválidos de BiDi. Corrección:

| Incorrecto | Correcto | Params |
|---|---|---|
| `navigating.navigate` | `browsingContext.navigate` | `context`, `url`, `wait` |
| `session.close` | `session.end` | vacío (`{}`) |
| `browsingContext.create` con `url`/`wait` | `browsingContext.create` | solo `type` (p. ej. `tab`) |
| `webExtension.uninstall` con `extensionId` | `webExtension.uninstall` | `extension` |

Fixtures: URI `file:///<fixtures>/page01.html` (p. ej. `%USERPROFILE%\AppData\Local\Temp\kilo\pb005d\fixtures\page01.html`). La extensión se revisó antes de instalar: permiso `tabs`, sin `host_permissions`, sin `discardAllInactive`; el trigger `#discard` descarta las inactivas del alcance (1 en el piloto de 2; 14 en la corrida de 15).

## 2. Piloto de 2 pestañas — PASS (run5, perfil17/19887)

Secuencia observada (resumen; JSON crudo en `evidence\piloto-file5.log`):

- `session.new` OK (Firefox 153.9.0).
- `webExtension.install` OK (`pb005c-test@prisma-browser.local`).
- `browsingContext.create` ×2 OK (sin `url`/`wait`).
- `browsingContext.navigate` ctx1 → page01 OK; verificación `window.location.href`, `document.title`, `innerText` OK.
- `browsingContext.navigate` ctx2 → page01 OK.
- `browsingContext.navigate` ctx2 → `page02.html#discard` OK (trigger).
- `browsingContext.getTree` → solo ctx2; **ctx1 ausente**.
- `browsingContext.navigate` ctx1 → error exacto `no such frame` / `Browsing Context with id ... not found` (el contexto descartado ya no existe).
- Reapertura: `browsingContext.create` nuevo ctx3 → `browsingContext.navigate` ctx3 → page01 OK; URL/título/texto verificados. Nota: la reapertura en BiDi requiere un nuevo contexto; el contexto descartado no se reutiliza.
- `webExtension.uninstall` OK (parámetro `extension`); `session.end` OK (`{}`).

**Veredicto del piloto 2: PASS** para descarte de la inactiva y reapertura funcional.

## 3. Ensayo 3×15 — parcial (run1, perfil18/19888)

Corrida 1:

- 15 `browsingContext.create` OK; 15 `browsingContext.navigate` a page01 OK; verificación 15/15 URL.
- Antes del descarte: memoria privada ≈205 MB, CPU ≈5.9 s.
- Trigger: ctx15 → `page02.html#discard`; `getTree` → 1 contexto restante (esperado 1); 14 inactivas descartadas.
- 30 s: priv ≈205 MB, CPU ≈10 s. 120 s: priv ≈205 MB, CPU ≈11.2 s.
- Reapertura (14 nuevos contextos → page01): **falló** por cierre de WebSocket: `La parte remota cerró la conexión WebSocket sin completar el protocolo de cierre.` El `finally` no pudo desinstalar/cerrar (misma causa).

No se completaron las 3 corridas ni la reapertura masiva. No se declaran resultados de 3 corridas ni ahorro; requiere reintento con conexión más estable (o ejecución por corrida con reconexión).

## 4. Evidencia y limitaciones

- Logs crudos (despersonalizados en el repo): `%TEMP%\kilo\pb005e\evidence\piloto-file5.log`, `ensaio-15.log` (temporales; no se incluyen session IDs).
- Scripts: `scripts\pb-005e\piloto-file.ps1`, `ensaio-15.ps1`; fixtures ficticios en `scripts\pb-005e\fixtures\`.
- Limitaciones: la reapertura de un contexto descartado requiere nuevo contexto (no hay reuso en BiDi); el ensayo 15 quedó incompleto por cierre de WS. Los fixtures simples no ejercitan controles de audio/formulario/descarga.

## 5. Conclusión y siguientes pasos

- Piloto 2: PASS (descarte + reapertura funcional).
- Ensayo 15: parcial; no se declaran 3 corridas ni ahorro. Siguiente: reintentar el ensayo 15 con reconexión/por corrida y, si pasa, consolidar las 3 corridas.
- Restricciones: sin installs de software, perfiles personales, reinicios, cambios de seguridad, builds, gastos, merges ni despliegues. Rama sin fusión; commit/push de la entrega de ensayo autorizado.
