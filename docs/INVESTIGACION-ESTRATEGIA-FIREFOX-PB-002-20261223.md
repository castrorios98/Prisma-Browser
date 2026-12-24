# PB-002 — Estrategia ligera de desarrollo y mantenimiento de Prisma Browser sobre Firefox

**Fecha:** 23 de diciembre de 2026. **Base:** rama `pb-001-motor-windows`. **Estado:** investigación documental, sin implementación ni mediciones propias.

## 1. Conclusión breve

- **Ruta recomendada:** partir de **Firefox ESR** (Extended Support Release) y mantener el menor número posible de parches propios, principalmente marca, configuración y política de pestañas/bloqueo.
- **No usar Artifact Builds para distribuir** un navegador independiente; sirven para desarrollo y cambios de interfaz, no para un producto final con marca propia.
- **Primer prototipo:** Firefox ESR con marca Prisma Browser, perfil limpio, pestañas a demanda, descarga conservadora y medición contra Firefox original, Chrome, Edge y Brave.

## 2. Firefox Artifact Builds

Mozilla documenta los *artifact builds* como una forma de construir Firefox descargando binarios precompilados y compilando solo los cambios de código fuente. Permiten iterar rápidamente en JavaScript, HTML, CSS y algunos componentes, pero tienen límites importantes:

- No eliminan la necesidad de la infraestructura de build de Mozilla.
- No son una base adecuada para distribuir un navegador con marca propia, porque dependen de binarios precompilados de Mozilla y de su configuración de compilación.
- No permiten cambios profundos del motor sin compilar componentes nativos.
- Son útiles para prototipado, pruebas de interfaz y validación de cambios menores.

Decisión para Prisma Browser: usar artifact builds solo durante el desarrollo. La versión distribuible debe compilarse desde el código fuente de Firefox ESR con los parches propios documentados.

## 3. Proyectos derivados de Firefox reutilizables

Se deben estudiar como referencia, no copiar completos:

- **LibreWolf:** enfoque de privacidad y configuración endurecida. Reutilizable: políticas, preferencias y documentación de endurecimiento.
- **Waterfox:** navegador independiente basado en Firefox. Reutilizable: estrategia de marca y mantenimiento de parches.
- **Zen Browser / Floorp:** ideas de organización de pestañas e interfaz. Reutilizable: patrones visuales y de UX, no código completo.
- **Firefox ESR:** base principal por su ciclo de actualizaciones de seguridad y menor ritmo de cambios.

Componentes reutilizables sin copiar navegadores completos:

- Configuración por políticas (`policies.json`).
- Preferencias endurecidas y documentadas.
- Scripts de build y empaquetado.
- Patrones de interfaz minimalista.
- Extensiones WebExtension para bloqueo adicional.

## 4. Simplificación de interfaz y memoria

Prisma Browser debe mantener la interfaz mínima ya definida en el README. Sobre Firefox, eso implica:

- Desactivar funciones no esenciales mediante políticas y preferencias, no mediante eliminación de código cuando sea posible.
- Evitar servicios en segundo plano, sincronización, cuentas, recomendaciones, noticias y funciones promocionales.
- Crear vistas de pestaña solo cuando se visitan.
- Descargar pestañas inactivas de forma conservadora, con protección de audio, descarga, llamada y trabajo no guardado.
- No precargar todas las pestañas restauradas.
- Mantener la aceleración gráfica activada por defecto.
- Medir el impacto real en CPU/RAM; no desactivar protecciones para mejorar cifras.

## 5. Bloqueador nativo sobre Gecko

No duplicar mecanismos. Opciones:

1. **Protección de seguimiento integrada de Firefox (ETP):** ya incluye listas de bloqueo y puede configurarse. Es la base mínima.
2. **WebExtension integrada:** puede añadir reglas adicionales sin instalación por el usuario. Útil para bloqueo cosmético y excepciones por sitio.
3. **adblock-rust:** candidato para un motor nativo compartido entre Windows y Android, pero requiere integración y medición de coste.

Decisión: comenzar con ETP configurado y documentado. Evaluar adblock-rust solo si ETP no cubre los casos PB-10 o si el coste medido es aceptable. No instalar uBlock Origin ni duplicar arquitecturas de bloqueo.

## 6. Requisitos de almacenamiento, RAM, compilación y mantenimiento

### Desarrollo

- El código fuente de Firefox requiere decenas de gigabytes de disco y una máquina potente.
- La compilación completa puede tardar horas; los artifact builds reducen ese tiempo durante el desarrollo.
- Se necesitan herramientas de build de Mozilla, espacio para cachés y un perfil de prueba.

### Navegador terminado

- La RAM objetivo sigue siendo 150–300 MB en escenario ligero, con al menos 30% menos memoria que la mejor referencia en varias pestañas inactivas, si se demuestra.
- El instalador no mide RAM; solo se valora el consumo real en ejecución.
- Firefox original debe incluirse como referencia en las pruebas.

### Mantenimiento

- Usar Firefox ESR reduce el ritmo de cambios y facilita la aplicación de parches de seguridad.
- Cada actualización de seguridad debe integrarse y probarse antes de distribuir.
- No mantener un fork completo con cambios profundos; mantener parches pequeños y documentados.

## 7. Marca propia y licencias

- Firefox es MPL-2.0: permite modificar y distribuir, pero exige proporcionar el código fuente de los archivos modificados y conservar avisos de licencia.
- No usar el nombre ni el logo de Mozilla/Firefox para el producto final.
- Aplicar marca propia mediante configuración oficial de Mozilla (`confvars.sh`, iconos, nombres de aplicación) cuando sea posible, en lugar de renombrar manualmente archivos.
- Documentar todas las dependencias y sus licencias.
- No implicar respaldo de Mozilla.

## 8. Ruta de implementación y primer prototipo

1. Crear un perfil limpio de Firefox ESR.
2. Aplicar marca Prisma Browser y configuración mínima.
3. Desactivar funciones no esenciales mediante políticas/preferencias.
4. Implementar pestañas a demanda y descarga conservadora con advertencias.
5. Integrar ETP configurado.
6. Medir contra Firefox original, Chrome, Edge y Brave con el protocolo PB-01 a PB-12.
7. Solo si las mediciones son favorables, evaluar adblock-rust.

### Primer prototipo reducido

- Una ventana.
- Barra de dirección y búsqueda.
- Pestañas limitadas.
- Suspensión/descarga explícita.
- Restauración perezosa.
- Indicador de memoria total.
- Modo ligero.

No incluir extensiones instalables por el usuario, sincronización, cuentas ni integración con Prisma AI en el primer prototipo.

## 9. Riesgos

1. **Mantenimiento de parches:** incluso pocos parches pueden generar conflictos en cada ESR.
2. **Marca y licencias:** errores en atribución o uso de marca pueden bloquear la distribución.
3. **Compilación:** la infraestructura necesaria es pesada y puede ser un obstáculo para un equipo pequeño.
4. **Compatibilidad:** desactivar funciones por preferencias puede romper sitios si no se prueba.
5. **Medición:** sin comparación real contra Firefox original no se puede afirmar ahorro.

No se han descargado motores ni ejecutado pruebas. Esta investigación no autoriza instalación, programación, fusión ni despliegue.

## 10. Revisión técnica de PB-002 (23 de diciembre de 2026)

Entrega original `d47eb71`: investigación documental, no motor aprobado ni rendimiento probado. Se conserva Firefox ESR como candidato de prototipo con parches mínimos. La elección debe compararse con Firefox estable si existe una regresión relevante de compatibilidad o seguridad. El ciclo ESR reduce cambios mayores, pero no dispensa integrar los parches de seguridad y planificar la migración a la siguiente ESR antes del fin de soporte: https://support.mozilla.org/en-US/kb/firefox-esr-release-cycle.

ETP protege de rastreadores y no equivale a un bloqueador general de publicidad. Puede utilizarse en la referencia inicial, pero el requisito del propietario de bloquear anuncios de forma integrada sigue siendo obligatorio para el navegador de uso diario. Comparar ETP solo con ETP más una integración publicitaria local mantenida, cubrir anuncios no rastreadores, filtros cosméticos y excepciones por sitio, y no duplicar trabajo de filtrado. Validar el caso PB-10 con el protocolo existente; elegir entre motor nativo y extensión integrada (sin instalación manual) según evidencia, no por preferencia abstracta. Fuente: https://support.mozilla.org/en-US/kb/trackers-and-scripts-firefox-blocks-enhanced-track.

Los Artifact Builds reducen tiempo de compilación para ciertos cambios, pero requieren fuentes y artefactos compatibles (https://source.firefox.dev/docs/contributing/build/artifact_builds.html). No se confirma que cumplan los requisitos de distribución, identidad ni actualización; reservarlos para pruebas autorizadas, sin exigir su descarga para la primera medición.

Próximo paso propuesto: comparar Firefox oficial sin modificar y un perfil temporal aislado con ajustes reversibles y verificados, sin alterar el perfil de uso diario ni compilar. Medir las mismas páginas y estados de pestaña; distinguir ahorro atribuible a preferencias, descarga de pestañas y bloqueo. Si una simple configuración ya logra el objetivo, no justificar un fork pesado sin ventajas adicionales. Cualquier instalación o descarga queda sujeta a autorización y comprobación de disco y memoria. No desactivar seguridad ni tocar aplicaciones ajenas.

La rama original PB-002 partió de `ba36efe`, antes de las dos actualizaciones documentales de revisión de PB-001. Se recupera su contenido documental y el índice completo en esta rama sin fusión. No se modifica main.
