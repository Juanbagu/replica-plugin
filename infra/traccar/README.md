# Servidor Traccar del piloto — despliegue y seguridad

Guía para levantar el servidor que recibe los GPS, **asegurado** desde el primer
momento. Pensado para un VPS pequeño (recomendado **Hetzner CX22**, ~4-5 €/mes, UE).

## Qué incluye
- **Traccar 6.14.5** (recibe los dispositivos + API/WebSocket para la app).
- **MariaDB** (base de datos, sin exponer a internet).
- **Caddy** (HTTPS automático con tu dominio).

## Requisitos previos
1. Un **VPS** con Docker y Docker Compose instalados (Ubuntu 22.04/24.04 vale).
2. Un **dominio** (p. ej. `rastreo.tu-dominio.com`) con un registro **DNS tipo A**
   apuntando a la **IP del VPS**.
3. La SIM del GPS con **datos** (y PIN quitado o conocido).

## Pasos
```bash
# 1) En el servidor, dentro de esta carpeta:
cp .env.example .env
#    edita .env y pon tu DOMAIN y una DB_PASSWORD larga:
#    openssl rand -base64 32   (para generar la contraseña)

# 2) Levantar todo:
docker compose up -d

# 3) Ver que arranca y los logs:
docker compose ps
docker compose logs -f traccar
```
Cuando Caddy tenga el certificado, entra en `https://TU_DOMINIO`.

## Asegurar el acceso (IMPORTANTE — "solo quien yo autorice")
> 2ª comprobación de seguridad: repasar esta lista **al desplegar**.

1. **Crea tu usuario** la primera vez (será admin/superusuario). Usa una
   **contraseña larga y única**.
2. En **Configuración → Servidor**, **desactiva el registro** ("Registration").
   A partir de ahí **nadie puede crearse cuenta solo**: solo tú (superusuario)
   creas usuarios y les asignas dispositivos y permisos.
3. Mantén **HTTPS** siempre (Caddy ya lo hace). Nunca entres por HTTP/IP pelada.
4. Activa **verificación en 2 pasos (2FA)** en tu cuenta de admin.
5. **Firewall del VPS**: abre solo
   - `443` (web/app) y `80` (solo para el certificado),
   - los **puertos de dispositivos** que uses (5001/5013/5023/5027…).
   - **Cierra** todo lo demás. **No** expongas `8082` ni `3306`.
6. **Actualiza** Traccar cuando salga versión nueva (parches de seguridad).
7. Copias de seguridad de la base de datos (volumen `db-data`).

## Dar de alta un dispositivo
1. Configura el GPS con la **guía por modelo** (APN + SERVER con tu dominio y el
   puerto de su protocolo). Los SMS exactos están en la app (pantalla "Alta de
   dispositivo").
2. En Traccar: **+ Dispositivo** → pon el **IMEI** (identificador del aparato).
3. Cuando el GPS reporte, aparece en el mapa **en tiempo real**.

## Seguimiento por Claude (para detectar fallos)
Para que yo pueda revisar el dispositivo y buscar mejoras necesito, cuando el
servidor esté en marcha:
- Un **token de API de solo lectura** (se pide de forma segura, no por el chat).
- Permiso de red para alcanzar tu dominio desde mi entorno.
Con eso reviso **posiciones, eventos y estado** de forma periódica y te informo.
No es una vigilancia 24/7 en vivo: son comprobaciones programadas + avisos.

## Notas
- Los protocolos de estos GPS viajan en **texto plano** por TCP (limitación del
  propio hardware barato); por eso es clave el firewall y no exponer de más.
- Para el piloto vale este montaje; para escalar a muchos clientes, en fase 2 se
  añade la capa multi-cliente y ajustes de rendimiento.
