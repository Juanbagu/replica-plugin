# Guía: contratar el servidor (VPS) y el dominio — paso a paso

Pensada para hacerlo sin conocimientos técnicos. Al final tendrás un servidor
donde desplegaremos Traccar (juntos). **Coste**: ~5 €/mes el servidor + ~10 €/año
el dominio.

> Resumen de lo que vas a hacer:
> **A)** alquilar un servidor pequeño → **B)** apuntar un dominio a él →
> **C)** poner un cortafuegos → **D)** instalar Docker → **E)** desplegar (juntos).

---

## Parte A — Crear el servidor (recomendado: Hetzner Cloud, en la UE)
1. Entra en **https://console.hetzner.cloud** y crea una cuenta (puede pedirte
   verificar identidad; es normal).
2. Crea un **proyecto** (ponle de nombre, p. ej., "Rastreo").
3. Pulsa **Add Server** y elige:
   - **Location**: Alemania o Finlandia (UE → mejor para RGPD).
   - **Image**: **Ubuntu 24.04**.
   - **Type**: **CX22** (2 vCPU, 4 GB) — de sobra para empezar.
   - **SSH Key**: lo ideal (ver nota abajo). Si no sabes, puedes empezar con
     contraseña y luego la aseguramos.
   - Deja el resto por defecto y pulsa **Create & Buy**.
4. Cuando se cree, **anota la IP pública** (algo como `203.0.113.45`).

> **Alternativas** si prefieres: DigitalOcean (más caro, muy fácil) o Contabo
> (muy barato). Cualquiera con Ubuntu y Docker sirve.

### Nota SSH (acceso seguro al servidor)
- En tu ordenador, crea una llave una sola vez:
  ```bash
  ssh-keygen -t ed25519
  ```
  Copia el contenido de `~/.ssh/id_ed25519.pub` y pégalo en Hetzner (Add SSH Key).
- Entrar al servidor luego será: `ssh root@LA_IP`.

---

## Parte B — El dominio y el DNS
1. Compra un dominio en un registrador (Namecheap, IONOS, Dynadot…) o usa uno
   que ya tengas. Coste ~10 €/año.
2. En el panel de DNS del dominio, crea un **registro tipo A**:
   - **Nombre/Host**: `rastreo` (quedará `rastreo.tudominio.com`).
   - **Valor/Apunta a**: la **IP** del servidor de la Parte A.
3. Guarda. El DNS puede tardar unos minutos en propagarse.

---

## Parte C — Cortafuegos (seguridad: solo lo imprescindible)
En Hetzner, crea un **Firewall** (gratis) y aplícalo al servidor con estas reglas
de entrada (Inbound), todas TCP:
- **22** (SSH) — ideal: solo desde **tu IP**.
- **80** y **443** (web/HTTPS).
- **5001, 5013, 5023, 5027** (puertos de los GPS).
- **Todo lo demás: cerrado.**

---

## Parte D — Instalar Docker en el servidor
Conéctate (`ssh root@LA_IP`) y ejecuta:
```bash
curl -fsSL https://get.docker.com | sh
docker --version
```

---

## Parte E — Desplegar Traccar (lo hacemos juntos)
Cuando llegues aquí, me avisas y seguimos los pasos de **README.md** de esta
carpeta (copiar `.env`, poner tu dominio y una contraseña, `docker compose up -d`)
y hago la **comprobación de seguridad en vivo**.

---

## Checklist de seguridad (repasar al final)
- [ ] Entras al servidor por **SSH con llave** (no contraseña).
- [ ] **Cortafuegos** activo, solo puertos necesarios.
- [ ] Traccar por **HTTPS** (Caddy) — nunca por IP pelada.
- [ ] **Registro desactivado** en Traccar (solo tú creas usuarios).
- [ ] **2FA** en tu cuenta de administrador.
- [ ] Contraseñas largas y únicas (servidor, base de datos, tu usuario).
