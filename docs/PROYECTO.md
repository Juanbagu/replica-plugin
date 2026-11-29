# Proyecto: App de rastreo GPS con cuentas y subcuentas

> Documento vivo del proyecto. Resume decisiones, alcance y pendientes para no
> tener que releer toda la conversación. Última actualización: 2026-11-28.
> Nombre del producto: **pendiente** (placeholder actual: "GeoFleet").

---

## 1. Visión
App de rastreo GPS para gestionar dispositivos propios y de clientes, con
**cuentas y subcuentas** (cada persona con su usuario/contraseña y solo lo que
el administrador le asigne). Producto comercial pensado para **vender a muchos
clientes** (modelo SaaS multi-cliente), empezando por un **piloto**.

App de referencia: **Ruhavik** (de Gurtam / GPS-Trace). Queremos **estructura y
colores muy parecidos a Ruhavik** (verde sobre mapa), pero mejor hecho y con lo
que Ruhavik no tiene: subcuentas y panel de superusuario.

## 2. Preferencias del usuario (Juan) — IMPORTANTES
- Responder **siempre en español**.
- **No compartir ningún dato suyo** con terceros sin consultar antes.
- **Verificar la seguridad de lo que se instala al menos dos veces.**
- (Los datos personales de Juan no se guardan en el repositorio por privacidad.)

## 3. Decisiones tomadas
| Tema | Decisión |
|---|---|
| Base del servidor | **Partir de plataforma probada → Traccar** (open source, Apache 2.0) |
| Plataformas | **Android (APK) primero** + **web** (enlace para abrir desde el móvil) |
| Framework app | **Flutter** (un código → APK + web; iOS más adelante) |
| Distribución | **Privada**: Juan reparte el APK / enlace web. Sin tiendas de momento |
| iPhone | Más adelante; requiere cuenta Apple Developer (99 $/año) + TestFlight |
| Escala | SaaS multi-cliente, pero **empezamos por un piloto** |
| Multi-cliente | Traccar no aísla empresas de fábrica → **capa multi-tenant la añadimos nosotros** (fase 2) |
| Superusuario | Juan tiene panel propio para gestionar clientes, dispositivos, suscripciones y permisos |
| Cobro | Por ahora **manual** (Juan activa/caduca suscripciones desde el panel). Pasarela de pago, fase posterior |
| Hosting | Recomendado **Hetzner (~5-6 €/mes)**; dejar todo **desplegable con Docker** en cualquier sitio. **Pendiente de confirmar** |
| Nombre/marca | **Pendiente** (lo dirá Juan) |
| Tipo de dispositivo | **Balizas autónomas a batería** (asset trackers); **sin** conexión a motor/relé/bomba → sin corte remoto |

## 4. Arquitectura
```
Dispositivos GPS (SIM/GPRS)
      │   protocolos: GT06/Concox/Jimi, gps103/Coban, Teltonika, H02/LKGPS, Sinotrack...
      ▼
Servidor Traccar (TCP + API REST + WebSocket)  ──  Base de datos SQL
      │
      ▼
App Flutter (Android APK + Web)  +  Panel de superusuario
```
- El GPS **no habla con el móvil directamente**: envía al servidor por la SIM; la
  app lee el servidor.
- Tiempo real de verdad vía **WebSocket** (evita el retardo del que se quejan
  los competidores).

## 5. Seguridad de Traccar (verificado — repasar al instalar = 2ª comprobación)
- Usar **la última versión estable** (hoy **6.14.5**) y **actualizar en cuanto salga parche**. Las versiones viejas tienen CVE graves.
- **Desactivar el registro abierto** (fue la causa del RCE en Traccar 5).
- **HTTPS** detrás de proxy inverso; **usuario sin privilegios**; firewall; parchear rápido.
- CVE a tener presentes: RCE Traccar 5 (registro abierto), CVE-2025-61666 (LFI,
  corregido 6.9.0), CVE-2026-104203 (bypass auth, corregido 6.15.0),
  CVE-2026-23521 (path traversal subida de imágenes).

## 6. Funcionalidades del piloto
- **Login** con "mantener sesión" + recuperación de contraseña.
- **Mapa en vivo**: dispositivos con velocidad; **mi ubicación ("Tú")** + línea/distancia al dispositivo; "hace X s".
- **Equipos**: lista con estado, batería, **cobertura GPS (satélites) y GSM (red móvil) por separado** y **"Sin cobertura"** con hora de última señal. Cada equipo tiene un **interruptor 👁️ para mostrarlo/ocultarlo en el mapa**: solo se siguen en tiempo real los que el usuario marque (no se muestran todos por defecto).
- **Detalle**: mini-mapa con recorrido, velocidad/batería/satélites, **cobertura GPS y GSM por separado** (satélites vs. red móvil), botón **"Cómo llegar"** (abre Google Maps con navegación hasta el dispositivo), viajes del día, geocercas, compartir acceso.
- **Alta de dispositivo por modelo y operador**: eliges **modelo** + **compañía telefónica** y la app rellena el **APN automáticamente**; muestra servidor/puerto/protocolo y los **SMS exactos** a enviar (con copiar). Modelos de inicio: Concox AT4, Concox/GT06, Coban/TK103, Sinotrack, LKGPS, Teltonika. Operadores con APN: Movistar, Vodafone, Orange, Yoigo, MásMóvil, Digi, Simyo, Pepephone (a verificar por SIM/M2M). Además, **panel de configuraciones por modelo**: intervalo de subida, datos GPRS ON/OFF, GPS ON/OFF, pedir posición, cortar/restablecer corriente (relé) y reiniciar, cada uno con su **comando exacto** (plantillas a validar por modelo).
- **Alertas / push** fiables (reintento + copia por email en críticas). **Selección por baliza y por tipo**: primero se elige la baliza y luego se activa/desactiva cada aviso **para esa baliza** (cada una guarda los suyos): arranque, parada, exceso de velocidad, entra/sale de geocerca, movimiento no autorizado, batería baja, sin cobertura, SOS, en línea/fuera de línea.
- **Panel de superusuario**: resumen; por cliente → activar/caducar suscripción, añadir/quitar equipos; acceso a **Permisos y roles** y a **Compartir (enlace temporal)**.
- **Roles y permisos (el superusuario marca/desmarca con ✓)**:
  - **Superusuario (Juan)**: acceso total, no limitable.
  - **Usuario (gestor)**: ve **varias balizas**; permisos marcables uno a uno — ver ubicación, recorrido/historial, **modificar tiempos (intervalo)**, **ver emails/alertas**, **características técnicas del dispositivo**, **características técnicas del software**, geocercas, editar ficha, compartir.
  - **Usuario final**: **solo ve las balizas asignadas**, sin tocar nada.
- **Compartir con enlace temporal**: genera un enlace con **duración** (1 h / 24 h / 7 d / 30 d) para ver **solo las balizas marcadas**, con opción de **incluir o no el recorrido/historial**; caduca por sí solo.
- **Mapa por defecto: Google Maps** (con opción a OpenStreetMap), mostrando **mi ubicación actual** y las **balizas** (identificadas por matrícula). En el boceto es una representación (el visor de artefactos no incrusta mapas externos); en la app Flutter será Google Maps real (`google_maps_flutter`).
- **Ajustes**: proveedor de mapa (Google por defecto), mantener sesión, 2FA, idioma.
- **Zona horaria España (Europe/Madrid) SIEMPRE**: todas las horas (mapa, fichas, alertas) y los **históricos/reportes** se muestran en horario de España, con **cambio verano/invierno automático**. Se guarda en UTC y se convierte al mostrar (no se depende del reloj de la baliza).
- **Historial de recorrido**: **selector de fecha/hora** (día, mes, año; Desde/Hasta) con accesos rápidos (Hoy/Ayer/7 días/Mes); **recorrido dibujado en el mapa** del periodo (inicio A → fin B); **paradas marcadas** con el **tiempo parado** de cada una; **tocar una parada abre Google Maps** en ese punto. Reportes route/trips de Traccar, en horario de España, exportable. En el boceto ya está volcado el **recorrido REAL** de la prueba del AT4 (Murcia, 1,78 km, 2 paradas).
- **Frecuencia del recorrido ajustable** por dispositivo (subir/bajar: 10 s / 30 s / 1 min / 5 min) con envío del comando (`TIMER,<seg>#`). **Sugerencia automática**: la app detecta **ciudad** (propone reportar más seguido, más detalle) o **carretera** (propone espaciar y **ahorrar batería**); el usuario acepta o no.
- **Ficha de instalación por dispositivo**: acceso **"Instalación"** en cada equipo → **esquema del coche** (parachoques, salpicadero, consola, asientos, maletero y los **4 pasos de rueda**) para marcar **dónde va oculta la baliza**, **foto** de la instalación, y campos: **matrícula**, **C.P.** (hasta 6 cifras), **color**, **Nombre de OP**, **operación/cuenta**, **fecha** y **descripción**. Ayuda a localizarla para recuperarla o cambiarla.
- **La matrícula identifica la baliza**: la matrícula escrita en la ficha de instalación es el **nombre que se muestra en el mapa** y en la lista de equipos al seguir el coche.
- **Ficha técnica y estado por dispositivo** (acceso junto a "Instalación", vista de superusuario): **identificación** (matrícula, nombre, modelo, IMEI, operación, email asociado), **estado en vivo** (conexión, batería %/V, GPS satélites, GSM, última señal), **configuración actual** (intervalo de refresco, modo, APN, servidor, protocolo), **características técnicas** (tipo, red, batería, sensor, software del servidor) y **salud del dispositivo** (batería/cobertura/regularidad de reportes, según lo que reporte cada modelo). Incluye **comandos rápidos (SMS)**: elegir acción (encender/apagar GPS, encender/apagar datos, activar/quitar sensor de vibración, intervalo, pedir posición, reiniciar) y obtener el **mensaje exacto** a enviar.

### Estructura tipo Ruhavik a replicar (referencia)
- Mapa con tarjetas de unidad; **Viajes** con km por día/semana/mes; **Geocercas**
  (círculo/rectángulo/polígono, color/transparencia); **Notificaciones**
  (viajes, geocercas, alarmas, remolque; configurables: exceso de velocidad,
  batería, **"tracker sin mensajes" = sin cobertura**); **comandos remotos**.
- Ajustes de unidad en pestañas: **Común / Hardware / Notificaciones / Vista**.

## 7. Mejoras frente a la competencia (Ruhavik, TKStar, LKGPS/LKGPS2, SinoTrack, AnyTracking)
> Dato clave: TKStar, LKGPS y AnyTracking son la **misma app blanca** (`com.fw.gps.*`)
> rebautizada. El modelo que quiere Juan ya existe, pero mal hecho.

| Queja repetida | Nuestra mejora |
|---|---|
| "Offline" aunque funciona / ubicación con retraso | Estado real (sin cobertura / servidor / apagado) + tiempo real por WebSocket |
| Te bloquean / sin recuperar contraseña | Login fiable, recuperación por email, reseteo desde el panel |
| Notificaciones que no llegan | Push con reintento + copia por email + "probar notificación" |
| Anuncios intrusivos (SinoTrack) | **Cero anuncios** |
| Crashes / pantalla en blanco tras update | App estable; la web se actualiza sola |
| Sin Google Maps / mapa en blanco | Elegir Google Maps u OpenStreetMap |
| Soporte nulo / comandos incompletos | Guía de alta por modelo + soporte en español |
| El tracker muere al caducar la suscripción | Control desde panel + aviso antes de caducar |
| Consumo de batería (móvil y equipo) | Push (no app siempre abierta) + modos de reporte + aviso batería baja |
| SMS de consulta gastan saldo | Config/consultas por datos; SMS solo para el alta |
| App genérica con funciones de muchos trackers | Mostrar solo lo que soporta ese modelo |
| Datos en servidores de China (SinoTrack) | **Servidor propio en la UE + RGPD** (argumento de venta) |

## 8. Dispositivos / protocolos objetivo
Concox / GT06 / Jimi · Coban / TK103 (gps103) · Teltonika (FMBxx) · LKGPS (H02) ·
Sinotrack · tkstar, lkgps, at4 (a validar modelo por modelo en traccar.org/devices).
- Config/consultas por GPRS siempre que se pueda; **SMS solo para el alta**.

## 9. Legal / costes (pendientes de abordar)
- **RGPD**: guardar ubicación de personas/vehículos en la UE obliga a política de
  privacidad, consentimiento, contratos con clientes; geolocalizar empleados
  tiene reglas estrictas. Revisión legal antes del lanzamiento comercial.
- **Costes**: servidor ~5-12 €/mes (según nº de dispositivos) + dominio ~10 €/año;
  Apple 99 $/año (solo iPhone); Google 25 $ único (solo si se usa Play Store).
- **Marca "Traccar"** es registrada: el producto va con la marca de Juan, no "Traccar".

## 10. Estado actual
- **Boceto interactivo**: https://claude.ai/artifact/Q2sZifXfZfKnofUXwAXLLi (v4: verde Ruhavik + cobertura).
- Repo: `juanbagu/replica-plugin`, rama de trabajo `claude/epic-cori-piibr5`.
- Fase actual: **diseño/boceto validándose** + **groundwork del servidor** Traccar preparado en `infra/traccar/` (docker-compose + HTTPS + guía de seguridad), pendiente de desplegar en un VPS.

## 11. Próximos pasos (backlog)
1. [ ] Confirmar **nombre/marca** y **hosting**.
2. [ ] (Opcional boceto) añadir "probar notificación", "modos de reporte" y aviso "suscripción por caducar".
3. [ ] (Opcional boceto) afinar estructura/colores exactos de Ruhavik con captura real.
4. [~] **Traccar asegurado** con Docker: groundwork listo en `infra/traccar/`; falta **desplegar en VPS** y hacer la 2ª verificación de seguridad en vivo.
5. [ ] Base de datos de **comandos por modelo** (servidor/puerto/SMS) como dato editable.
6. [ ] App **Flutter** (pantallas del boceto) → APK + web, conectada a la API de Traccar.
7. [ ] **Panel de superusuario** (clientes, dispositivos, suscripciones, permisos).
8. [ ] Fase 2: capa multi-tenant (aislamiento entre clientes), cobro automático, iOS/TestFlight, publicación en tiendas.

## 12. Hallazgos de la prueba real (servidor demo, 28/11/2026)
Entorno de prueba: `demo.traccar.org` (Traccar v6.17.0). Cuenta de prueba creada por API
(credenciales fuera del repositorio), AT4 (IMEI …983) dado de alta como dispositivo 102455.

- **Comunicación OK de extremo a extremo**: el AT4 conectó, figura **online**, protocolo **gt06** confirmado (puerto 5023). Acceso por API y por sesión web verificados.
- **Primera señal**: **GSM OK** (rssi 4, batería 3,9 V, cargando) pero **sin fix GPS** (`valid:false`, lat/long 0,0, fixTime 1980) → el equipo habla pero aún no ve satélites (interior/parado). Valida separar cobertura GPS y GSM.
- **Mejora clave detectada**: sin fix GPS la posición llega como **0,0** (cae en el mar). La app **no** debe pintar 0,0: mostrar **última posición conocida** + "esperando señal GPS". (Al saltar de 0,0 a la posición real, Traccar calculó una "distancia" falsa de ~4.231 km → otra razón para ignorar 0,0.)
- **Primer fix GPS (al moverse)**: coords 37.99339, -1.13795 (zona Murcia), **8 satélites**. El GPS se activó al salir/moverse (confirma "GPS en reposo" cuando está quieto).
- **Hora (corregido)**: en los latidos actuales `deviceTime` == `serverTime` → el **reloj del equipo va bien** (UTC). El "desfase de ~1 h" del primer fix era una **posición antigua almacenada** (fixTime viejo), no un error de reloj. Mantener: guardar UTC, mostrar en Europe/Madrid, y en reportes vigilar fixTime caducados.
- **GPS "congelado" sin movimiento**: con `motion:false`/`ignition:false`, el AT4 **reenvía el último fix** (fixTime fijo) y no refresca el GPS aunque pase el tiempo; solo refresca al detectar **movimiento/vibración real**. App: marcar "en reposo / sin movimiento" y no pintarlo como recorrido ni como "sin cobertura". Equipo: si se quiere refresco en marcha, ajustar sensibilidad de movimiento o intervalo por SMS.
- **En marcha (coche): refresco correcto** — posiciones nuevas cada ~20 s, velocidad/rumbo reales, y **detecta paradas** (speed 0 / motion:false). Recorrido real captado por Murcia.
- **Unidades crudas de la API**: velocidad en **nudos** (×1,852 → km/h) y distancia en metros → la app muestra **km/h** y km.
- **fixTime de paquetes GPS ~1 h atrasado** (reloj GPS del equipo): para históricos y hora usar **serverTime** (UTC real) convertido a Europe/Madrid, o ajustar el GMT del equipo.
- **Sin control de motor/relé**: las balizas son **autónomas a batería**, no van conectadas a motor/relé/bomba. Aunque Traccar exponga engineStop/relé, **no se usan**. (Control remoto retirado del boceto.)
- **Geocoder desactivado** en el demo (`address:null`) → en nuestro servidor activar geocodificación para mostrar direcciones por calle.
- **Seguridad (aviso del demo)**: tiene **registro abierto** (`registration:true`) y acepta contraseñas débiles. En el nuestro: registro cerrado, política de contraseñas, 2FA (TOTP), `limitCommands`/solo-lectura por usuario, auditoría, RGPD/UE.

### Backlog de seguridad y mejoras (añadido tras la prueba)
- [ ] App: no pintar posiciones `valid:false` (usar última conocida). **Distinguir "GPS en reposo"** (parado/sin movimiento: el asset tracker apaga el GPS para ahorrar batería, `motion:false`) de **"sin cobertura GPS"** real, para no dar falsos avisos.
- [ ] Servidor: registro cerrado, política de contraseñas, bloqueo por intentos, 2FA obligatorio para admin.
- [ ] Permisos finos por usuario (ver / historial / geocercas / editar); auditoría de accesos.
- [ ] Activar geocoder (direcciones), batería en % + estado de carga, encendido on/off en la ficha.
- [ ] Panel admin: tablero de salud (offline / sin GPS / batería baja) y alta masiva por IMEI/CSV.
- [ ] Afinar frecuencia de reporte: en movimiento llega cada ~15-25 s y parado cada ~2-3,5 min; configurable por dispositivo (~10 s en vehículo enchufado, 20-30 s en batería).
- [ ] Trazado de ruta: **map-matching** ("ajustar a carretera") e interpolación para un recorrido limpio que no corte curvas a velocidad.
- [ ] Umbral de "parada" en históricos (p. ej. > 2 min cuenta como parada; semáforos no) — configurable en reportes trips/stops.

## 13. App piloto (MVP) y conclusiones de la competencia
- **APK vía CI (GitHub Actions)**: no se compila en el entorno Claude (sin SDK Android/Flutter + red limitada). El APK se genera en Actions. Código Flutter en `app/`. ✅ **APK v0.1 compilado y publicado** como Release **`pilot-latest`**: https://github.com/Juanbagu/replica-plugin/releases/tag/pilot-latest (descarga directa: `app-release.apk`, 21 MB). Se regenera solo en cada push a `app/**`.
- **MVP v0.1**: login Traccar + **mapa en vivo** (OpenStreetMap de momento; Google Maps necesita API key → se añade después) + lista de equipos + **detalle** (velocidad km/h, GPS/GSM, batería, última señal). No pinta 0,0; estado online/offline/sin-GPS claro; **sesión con token seguro**.
- **Conclusiones TrackSolid Pro / Winnes** (quejas parecidas; **Winnes = misma app blanca `com.fw.gps.*`**; **TrackSolid Pro = plataforma de fábrica del AT4**):
  - Alertas poco fiables / falsas geocercas / solo con app abierta → **push server-side** fiable + geocercas bien calculadas + "probar notificación".
  - **Historial/playback que crashea**; sin control de velocidad de reproducción → historial robusto + velocidad de reproducción.
  - Posición con retraso / "offline" días / imprecisa → tiempo real + estado claro + última posición conocida.
  - **Deslogueos** y no poder volver a entrar → sesión estable con token.
  - Pantallas que **crashean** (geocercas/historial) → robustez y manejo de errores.
  - Soporte nulo / instrucciones malas → soporte en español + guía de alta por modelo.
  - Suscripciones caras/caducidad → control transparente desde el panel.

### Backlog app
- [ ] Google Maps con API key (sustituir el OSM del MVP) como proveedor por defecto.
- [ ] "Mi ubicación" en el mapa (permiso de localización) junto a las balizas.
- [ ] Implementar en Flutter el resto de pantallas del boceto (panel, roles/permisos, instalación, ficha técnica, alertas por baliza, historial con paradas, compartir enlace).
- [ ] WebSocket de Traccar para tiempo real inmediato (en vez de sondeo cada 15 s).

## 14. PENDIENTE — Web para iPhone (dominio) — hacer más adelante
La web (`app/web`) compila y está preparada. Falta:
- [ ] **Servidor con dominio** (VPS de `infra/traccar/GUIA-VPS.md`, DNS tipo A al servidor).
- [ ] **Desplegar** con `docker compose` y validar el **Caddyfile** en el servidor (aquí no hay Docker).
- [ ] Generar la web con `scripts/build_web.sh` y copiarla a `infra/traccar/web` (se sirve en `/`).
- [ ] **Clave de Google Maps para web** (Maps JavaScript API) con restricción por **HTTP referrer** = tu dominio. La del APK (Android) no sirve en el navegador.
- [x] index.html: viewport con `viewport-fit=cover`, título y descripción de GeoFleet (hecho).
- [x] manifest.json: `id` estable, nombre y colores GeoFleet (hecho).
- [ ] Probar en **Safari (iPhone)**: login, mapa, equipos; y **Añadir a pantalla de inicio** (PWA).
- [ ] Mismo origen ya resuelto (Caddy: `/api` → Traccar, resto → web) → sin problemas de CORS.

## 15. Estado de la APK frente al boceto (auditoría, v0.4)
| Función del boceto | Estado en la APK |
|---|---|
| Login + mapa con balizas (Google Maps) | ✅ real |
| Ver/ocultar baliza en el mapa (ojo) | ✅ real |
| Mi ubicación (punto azul "Tú") | ✅ permiso pedido; punto azul de Google Maps |
| Detalle: cobertura GPS/GSM, velocidad, batería | ✅ real |
| "Cómo llegar" a Google Maps | ✅ real |
| Frecuencia del recorrido (TIMER) | ✅ envía el comando al servidor |
| Historial: día/mes/año + horas (España) | ✅ real |
| Historial: paradas con duración y enlace a Google Maps | ✅ real |
| Instalación: esquema, datos, guardar | ✅ guarda en el servidor (atributos) |
| Instalación: foto | ✅ cámara (la foto queda en el móvil, no se sube) |
| Ficha técnica + comandos (enviar) | ✅ envía al servidor |
| Alertas por baliza | ✅ notificación vinculada al equipo en el servidor |
| Panel: usuarios reales y alta de subusuario (final/gestor) | ✅ real (requiere cuenta administradora) |
| Asignar balizas al subusuario | ✅ real |
| Geocercas circulares | ✅ crear y vincular |
| Compartir: enlace temporal | ⏳ PENDIENTE (requiere backend propio con dominio) |
| 2FA y cambio de contraseña | ⏳ PENDIENTE |
| Proveedor de mapa (OSM / Google) | ⏳ solo Google en Android |
| Geocercas poligonales, dibujar en mapa | ⏳ PENDIENTE |
| Web para iPhone | ⏳ ver sección 14 |

## 16. Arreglos pendientes (auditoría de la app, ponytail-audit)
Orden de trabajo: primero instalar skills, después arreglar en este orden.

### Debe arreglarse
- [x] 1. (hecho v0.5) Login acepta `http://` → rechazar todo lo que no sea `https://`.
- [x] 2. (hecho v0.5) Contraseña guardada en el móvil (Basic auth) → guardar token de sesión de Traccar.
- [ ] 3. Peticiones sin tiempo límite → `timeout` de 15 s en un solo sitio.
- [ ] 4. "Hoy" usa la hora del móvil → usar `toMadrid(DateTime.now().toUtc())`.
- [ ] 5. Refresco pide una posición por equipo → una sola llamada `GET /api/positions`.

### Debería arreglarse
- [x] 6. (v0.8) Historial sin límite de días → máximo 31 días y dibujar 1 de cada N puntos.
- [x] 7. (v0.8) Ajustes que no hacen nada (sesión, 2FA, proveedor de mapa) → quitarlos hasta que existan.
- [ ] 8. Contraseña de subusuario de 6 caracteres → mínimo 8.
- [~] 9. (v0.8, parcial: cambio de hora, paradas, distancias) Sin tests → test del cambio de hora (marzo, octubre, invierno) y del cálculo de paradas.
- [x] 10. (v0.8) `history_screen.dart` hace cuatro trabajos → sacar cálculos a `route_math.dart`.
- [ ] 11. Dos temporizadores piden lo mismo cada 15 s → el detalle usa los datos de la pantalla principal.
- [x] 12. (v0.8) Filas de datos copiadas en tres pantallas → un solo widget `InfoRow`.
- [x] 13. (v0.8) Regla "posición válida" repetida → getter `hasFix` en `Pos`.

### Nice to have
- [x] 14. (v0.8) Campos sin uso: `Device.lastUpdate` y `Device.positionId`.
- [ ] 15. Dos guardados a la vez pueden pisarse → esperar a que termine el anterior.
- [ ] 16. Función `still` creada dentro del bucle en `_detectStops`.
- [ ] 17. Cambio de hora (marzo/octubre) mal resuelto en `fromMadrid`.

Lean estimado: unas -95 líneas. Dependencias: ninguna sobra.

## 17. Revisión de seguridad de la APK (v0.6)
Revisión estática del código y del manifiesto, y análisis de la APK compilada (desempaquetada y buscando secretos en el código compilado).

Hecho:
- Login solo https (v0.5).
- Sin contraseña guardada: token de sesión (v0.5), ahora de **7 días** (antes 30).
- Subusuarios: contraseña mínima de **8** caracteres (antes 6).
- Copia de seguridad de Android desactivada (`allowBackup=false`) y HTTP en claro bloqueado (`usesCleartextTraffic=false`).

Verificado en la APK compilada:
- No hay contraseñas ni tokens de la cuenta de prueba dentro del código compilado. Las coincidencias con "123456" son tablas de caracteres, no una contraseña.
- La clave de Maps sí va en el manifiesto. Es inevitable en Android; está limitada al paquete y a la huella SHA-1.

Riesgos que quedan:
- Traccar no permite revocar un token desde la app (DELETE devuelve 405). Un token robado vale hasta 7 días.
- La clave de Maps puede extraerse de la APK. Su uso queda limitado por las restricciones de la clave.
- El campo de servidor del login es editable: un servidor falso podría pedir la contraseña. Solo pasa si el usuario escribe otra dirección https.
- La firma de release se hace re-firmando la APK con apksigner; build.gradle sigue usando la clave de depuración.
