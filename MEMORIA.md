# Memoria del Proyecto Homelab

## Descripción General

Servidor Homelab automatizado con Vagrant + VirtualBox corriendo Ubuntu Server 24.04, Docker y 11 servicios integrados. Todo el despliegue se realiza con un solo comando: `vagrant up`.

---

## Especificaciones de la MV

| Recurso | Valor |
|---|---|
| CPU | 2 vCores |
| RAM | 4096 MB |
| Disco | 40 GB (LVM extendido) |
| Red NAT | 10.0.2.0/24 (salida a internet) |
| Red Bridge | 192.168.10.100/24 (acceso desde la red local) |
| Ruta por defecto | NAT (metric 100) → Bridge (metric 200) |
| Sistema | Ubuntu 24.04 LTS (bento/ubuntu-24.04) |
| Almacenamiento | VMDK separado en SATA Controller (port 1) |

---

## Stack de Servicios

### 1. AdGuard Home
- **Imagen**: adguard/adguardhome:latest
- **IP Docker**: 172.20.0.10
- **Puerto Web**: `http://192.168.10.100:8080`
- **Puerto Setup**: `http://192.168.10.100:3003` (solo primer inicio)
- **Puertos**: 53/TCP+UDP (DNS), 67/UDP (DHCP), 853/TCP (DoT)
- **Función**: Bloqueo de anuncios a nivel de red, servidor DNS, DHCP
- **Estado**: Configurado, usuario `rafa` creado

### 2. Portainer
- **Imagen**: portainer/portainer-ce:latest
- **IP Docker**: 172.20.0.20
- **Puerto**: `https://192.168.10.100:9443`
- **Función**: Panel de administración visual de Docker
- **Flags**: `--no-setup-token` (sin token de configuración)
- **Estado**: Creado, esperando usuario admin

### 3. Grafana
- **Imagen**: grafana/grafana:latest
- **IP Docker**: 172.20.0.30
- **Puerto**: `http://192.168.10.100:3000`
- **Credenciales**: `admin` / `Ch4ng3Th1s!`
- **Función**: Visualización de métricas con dashboards
- **Fuente de datos**: Prometheus (pre-configurado)
- **Dashboard**: "Node Exporter - Homelab" (pre-cargado)
- **Volumen**: `grafana-data` (named volume, persistente)

### 4. Uptime Kuma
- **Imagen**: louislam/uptime-kuma:latest
- **IP Docker**: 172.20.0.40
- **Puerto**: `http://192.168.10.100:3001`
- **Función**: Monitorización de disponibilidad de servicios
- **Estado**: Creado, esperando configuración de monitores

### 5. WireGuard
- **Imagen**: lscr.io/linuxserver/wireguard:latest
- **IP Docker**: 172.20.0.50
- **Puerto VPN**: UDP 51820
- **Red VPN**: 10.13.13.0/24
- **Peer 1**: 10.13.13.2
- **DNS VPN**: 192.168.10.100 (AdGuard)
- **Función**: VPN para acceso remoto seguro a la red local
- **Estado**: 1 peer generado, esperando conexión de cliente

### 6. Prometheus
- **Imagen**: prom/prometheus:latest
- **IP Docker**: 172.20.0.60
- **Puerto**: `http://192.168.10.100:9090`
- **Función**: Almacenamiento y consulta de métricas
- **Scrape**: Node Exporter cada 15s

### 7. Node Exporter
- **Imagen**: prom/node-exporter:latest
- **IP Docker**: 172.20.0.61
- **Puerto**: `http://192.168.10.100:9100/metrics`
- **Función**: Exponer métricas del sistema (CPU, RAM, disco, red)

### 8. Nginx Proxy Manager
- **Imagen**: jc21/nginx-proxy-manager:latest
- **IP Docker**: 172.20.0.70
- **Puerto Admin**: `http://192.168.10.100:81`
- **Puertos Proxy**: 80 (HTTP → HTTPS), 443 (HTTPS)
- **Credenciales por defecto**: `admin@example.com` / `changeme`
- **Función**: Proxy reverso con SSL para acceder por dominios en vez de puertos
- **Dominios configurados**:
  - `https://grafana.home` → Grafana
  - `https://portainer.home` → Portainer
  - `https://adguard.home` → AdGuard Home
  - `https://uptime.home` → Uptime Kuma
  - `https://prometheus.home` → Prometheus
  - `https://homelab.home` → Homepage
  - `https://threadfin.home` → Threadfin
  - `https://jellyfin.home` → Jellyfin
  - `https://radarr.home` → Radarr
  - `https://sonarr.home` → Sonarr
  - `https://prowlarr.home` → Prowlarr
  - `https://jellyseerr.home` → Jellyseerr
  - `https://qbittorrent.home` → qBittorrent
- **Volumen**: `./volumes/nginx-proxy-manager/` (data + letsencrypt)

### 9. Homepage
- **Imagen**: ghcr.io/gethomepage/homepage:latest
- **IP Docker**: 172.20.0.71
- **Puerto**: `http://192.168.10.100:3002` → `https://homelab.home`
- **Función**: Dashboard central con acceso a todos los servicios
- **Config**: `./configs/homepage/` (services.yaml, settings.yaml, docker.yaml, bookmarks.yaml)
- **Widget Docker**: Muestra estado de todos los contenedores en vivo

### 10. Threadfin
- **Imagen**: ghcr.io/threadfin/threadfin:latest
- **IP Docker**: 172.20.0.80
- **Puerto**: `http://192.168.10.100:34400`
- **Función**: Proxy M3U - transforma listas IPTV en streams accesibles via Jellyfin o cualquier player
- **Config**: `./volumes/threadfin/` (datos persistidos), `./configs/threadfin/tv.m3u8` (lista M3U)
- **Estado**: Creado, requiere configuración inicial vía web UI

### 11. Jellyfin
- **Imagen**: lscr.io/linuxserver/jellyfin:latest
- **IP Docker**: 172.20.0.81
- **Puerto**: `http://192.168.10.100:8096`
- **Función**: Servidor multimedia con clientes nativos en cualquier dispositivo + transcodificación
- **Volumen**: `./volumes/jellyfin/config`, `./volumes/jellyfin/cache`
- **Clientes**: Web, Android TV, iOS, Smart TV (LG/Samsung/Sony), Roku, Fire TV, Kodi, VLC
- **Estado**: Configurado y funcionando

### 12. FlareSolverr
- **Imagen**: ghcr.io/flaresolverr/flaresolverr:latest
- **IP Docker**: 172.20.0.85
- **Puerto**: `http://192.168.10.100:8191`
- **Función**: Bypass de Cloudflare para indexadores públicos (TPB, 1337x, etc.)
- **API**: `http://172.20.0.85:8191/v1`
- **Estado**: Instalado, no requiere configuración

### 13. qBittorrent
- **Imagen**: lscr.io/linuxserver/qbittorrent:latest
- **IP Docker**: 172.20.0.90
- **Puerto Web UI**: `http://192.168.10.100:8085` → `https://qbittorrent.home`
- **Puerto Torrent**: 56881 (TCP+UDP)
- **Función**: Cliente de torrents que descarga el contenido solicitado
- **Volumen**: `./volumes/qbittorrent/config`, `./volumes/downloads/`
- **Credenciales**: `admin` / `maniako4.20`
- **Ruta de guardado**: `/downloads/torrents/`
- **Categorías**: `radarr` → `/downloads/torrents/radarr/`, `sonarr` → `/downloads/torrents/sonarr/`
- **Estado**: Configurado, API funcional

### 14. Radarr
- **Imagen**: lscr.io/linuxserver/radarr:latest
- **IP Docker**: 172.20.0.91
- **Puerto**: `http://192.168.10.100:7878` → `https://radarr.home`
- **Función**: Automatización de descarga y organización de películas
- **API Key**: `af8235e473494ba583d18f518bcaf424`
- **Volumen**: `./volumes/radarr`, `./volumes/downloads`, `./volumes/jellyfin/media`
- **Root Folder**: `/media/movies`
- **Download Client**: qBittorrent (`172.20.0.90:8080`, categoría `radarr`)
- **Indexers**: TPB (Prowlarr), YTS (Prowlarr) — Torznab via Prowlarr API
- **Estado**: Configurado, ⚠️ download client muestra `downloadClientUnavailable` (bug con qB v5.2.3)

### 15. Sonarr
- **Imagen**: lscr.io/linuxserver/sonarr:latest
- **IP Docker**: 172.20.0.92
- **Puerto**: `http://192.168.10.100:8989` → `https://sonarr.home`
- **Función**: Automatización de descarga y organización de series
- **API Key**: `c57ed32334994c549a6736f434ed6731`
- **Volumen**: `./volumes/sonarr`, `./volumes/downloads`, `./volumes/jellyfin/media`
- **Root Folder**: `/media/tv`
- **Download Client**: qBittorrent (`172.20.0.90:8080`, categoría `sonarr`)
- **Indexers**: TPB (Prowlarr) — Torznab via Prowlarr API
- **Estado**: Configurado

### 16. Prowlarr
- **Imagen**: lscr.io/linuxserver/prowlarr:latest
- **IP Docker**: 172.20.0.93
- **Puerto**: `http://192.168.10.100:9696` → `https://prowlarr.home`
- **Función**: Gestor de indexadores (conecta Radarr/Sonarr con trackers públicos)
- **API Key**: `7c9c75aadeb448d7b5a807c799018d69`
- **Volumen**: `./volumes/prowlarr`
- **Indexadores configurados**: The Pirate Bay (Cardigann), LimeTorrents (Cardigann), YTS (Cardigann)
- **Apps conectadas**: Radarr, Sonarr
- **FlareSolverr**: Disponible en `http://172.20.0.85:8191` (no configurado a nivel de proxy en Prowlarr)
- **Estado**: Configurado

### 17. Jellyseerr
- **Imagen**: fallenbagel/jellyseerr:latest
- **IP Docker**: 172.20.0.94
- **Puerto**: `http://192.168.10.100:5055` → `https://jellyseerr.home`
- **Función**: Interfaz de descubrimiento y solicitud de contenido (similar a Overseerr)
- **Volumen**: `./volumes/jellyseerr`
- **Integraciones**: Jellyfin (`172.20.0.81:8096`), Radarr, Sonarr
- **Estado**: Configurado y funcional

---

## Arquitectura de Red

```
Internet ←→ Router (192.168.10.1)
               │
               ├── Host Windows 11 (192.168.10.130)
               │
               └── VM Homelab (192.168.10.100)
                     │
                     ├── eth0 NAT (10.0.2.15) → Salida a internet
                     │
                     ├── eth1 Bridge (192.168.10.100) → Red local
                     │
                     └── docker0 / br-homelab-net
                           │
                            ├── AdGuard     172.20.0.10
                            ├── Portainer   172.20.0.20
                            ├── Grafana     172.20.0.30
                            ├── Uptime Kuma 172.20.0.40
                            ├── WireGuard   172.20.0.50
                            ├── Prometheus  172.20.0.60
                            ├── Node Exp.   172.20.0.61
                            ├── Nginx PM    172.20.0.70
                            ├── Homepage    172.20.0.71
                ├── Threadfin   172.20.0.80
                ├── Jellyfin    172.20.0.81
                ├── FlareSolverr 172.20.0.85
                ├── qBittorrent 172.20.0.90
                ├── Radarr      172.20.0.91
                ├── Sonarr      172.20.0.92
                ├── Prowlarr    172.20.0.93
                └── Jellyseerr  172.20.0.94
```

---

## Estructura de Archivos

```
homelab/
├── Vagrantfile                    # Configuración de la MV
├── docker-compose.yml             # Todos los servicios Docker
├── .env                           # Variables de entorno (secretos)
├── .gitignore
├── MEMORIA.md                     # Este documento
├── README.md
│
├── scripts/
│   ├── 01-system.sh               # Disco LVM, paquetes base
│   ├── 02-network.sh              # Netplan IP estática
│   ├── 03-security.sh             # UFW, SSH hardening, Fail2ban
│   ├── 04-docker.sh               # Docker Engine + Compose + Buildx
│   │                               # Incluye fix GODEBUG=netdns=cgo
│   ├── 05-services.sh             # Copia archivos, crea red, despliega
│   ├── 06-verify.sh               # Verificación de salud
│   ├── backup.sh                  # Backup de volúmenes y configs
│   ├── restore.sh                 # Restauración desde backup
│   ├── configure-all.sh           # Configuración completa de qB, Prowlarr, Radarr, Sonarr
│   ├── setup-jellyfin-libraries2.sh # Creación de bibliotecas en Jellyfin
│   ├── diagnose.sh                # Diagnóstico de estado del stack multimedia
│   ├── reconfigure.sh             # Reconfiguración de download clients y root folders
│   ├── reconfigure2.py            # Reconfiguración vía Python API
│   ├── reconfigure3.py            # Corrección de campos (priority, appProfileId, etc.)
│   ├── prowlarr_apps.py           # Configuración de apps en Prowlarr
│   ├── prowlarr_apps2.py          # Corrección de endpoint /applications
│   ├── add_indexers.py            # Agregar indexers Torznab a Radarr/Sonarr
│   ├── check_*                    # Scripts de verificación y diagnóstico
│   ├── clean*                     # Scripts de limpieza y reintento
│   └── test_*                     # Scripts de prueba de conectividad
│
├── configs/
│   ├── adguard/AdGuardHome.yaml   # Config de AdGuard
│   ├── grafana/
│   │   ├── dashboards/
│   │   │   └── node_exporter.json # Dashboard para Grafana
│   │   └── provisioning/
│   │       ├── datasources/
│   │       │   └── datasources.yaml  # Prometheus datasource
│   │       └── dashboards/
│   │           └── dashboards.yaml    # Provider de dashboards
│   ├── homepage/                   # Config del dashboard Homepage
│   │   ├── services.yaml          # Definición de servicios
│   │   ├── settings.yaml          # Tema, idioma, columnas
│   │   ├── docker.yaml            # Conexión a Docker socket
│   │   └── bookmarks.yaml         # Accesos directos
│   ├── portainer/
│   ├── threadfin/
│   │   └── tv.m3u8                # Lista M3U para Threadfin
│   ├── uptime-kuma/
│   └── wireguard/server.conf
│
├── volumes/                       # Datos persistentes (bind mounts)
│   ├── adguard/
│   ├── downloads/                 # Descargas de torrents (incoming)
│   ├── jellyfin/
│   │   ├── cache/
│   │   ├── config/
│   │   └── media/                 # Películas, series, IPTV
│   │       ├── movies/            # Organizado por Radarr
│   │       └── tv/                # Organizado por Sonarr
│   ├── jellyseerr/                # Config de Jellyseerr
│   ├── nginx-proxy-manager/
│   │   ├── data/                  # Base de datos SQLite de NPM
│   │   └── letsencrypt/           # Certificados SSL
│   ├── portainer/
│   ├── prowlarr/                  # Config de Prowlarr
│   ├── qbittorrent/
│   │   └── config/                # Config de qBittorrent
│   ├── radarr/                    # Config de Radarr
│   ├── sonarr/                    # Config de Sonarr
│   ├── threadfin/
│   ├── uptime-kuma/
│   └── wireguard/
│
├── logs/
└── backups/
```

---

## Problemas Resueltos

### 1. Go DNS Resolver en VirtualBox NAT
- **Síntoma**: Docker no podía resolver nombres DNS (`i/o timeout`)
- **Causa**: El resolver DNS de Go usa UDP con EDNS0, causa fragmentación en NAT de VirtualBox
- **Solución**: `GODEBUG=netdns=cgo` en el daemon de Docker (`/etc/systemd/system/docker.service.d/env.conf`) y en la variable de entorno del contenedor Grafana

### 2. Permisos de Grafana en carpeta compartida
- **Síntoma**: Grafana no podía escribir en `/var/lib/grafana` (Permission denied)
- **Causa**: Carpeta compartida de VirtualBox montada como root, Grafana corre como UID 472
- **Solución**: Cambiar de bind mount a named volume Docker (`grafana-data`)

### 3. Puerto de AdGuard después del setup
- **Síntoma**: AdGuard funcionaba en el primer inicio pero dejaba de responder tras el setup
- **Causa**: El setup wizard usa puerto 3000; tras la configuración, el panel se mueve al puerto 80
- **Solución**: Mapear `8080:80` para uso normal y `3003:3000` para futuros reseteos

### 4. Healthcheck de Uptime Kuma
- **Síntoma**: El healthcheck fallaba con `MODULE_NOT_FOUND`
- **Causa**: La ruta `server/healthcheck.js` no existe en la versión actual de la imagen
- **Solución**: Cambiar a `curl -f http://localhost:3001`

### 5. Grafana no iniciaba por plugins
- **Síntoma**: Grafana se reiniciaba en bucle
- **Causa**: `GF_INSTALL_PLUGINS` intentaba descargar plugins pero el DNS del contenedor fallaba
- **Solución**: Eliminar `GF_INSTALL_PLUGINS` y forzar `GODEBUG=netdns=cgo`

### 6. DNS bloqueado por Tailscale dentro de la VM
- **Síntoma**: `nslookup radarr.home` fallaba; `resolvectl` mostraba Tailscale como DNS
- **Causa**: Tailscale habilitó `accept-dns=true`, sobrescribiendo `/etc/resolv.conf` con `nameserver 100.100.100.100`
- **Solución**: `tailscale set --accept-dns=false` + netplan DNS a `192.168.10.100` (AdGuard)

### 7. Radarr/Sonarr perdían configuración tras reinicio
- **Síntoma**: Download clients, indexers y root folders desaparecían
- **Causa**: Los contenedores de Radarr/Sonarr se reiniciaron (posiblemente por migración de DB) y la configuración no persistió correctamente
- **Solución**: Reconfigurar desde cero vía API (`/api/v3/downloadclient`, `/api/v3/rootfolder`, `/api/v3/indexer`)

### 8. Indexadores públicos no funcionaban como Torznab
- **Síntoma**: Prowlarr no podía conectar con 1337x/TPB; errores 403/404
- **Causa**: Se agregaron como implementación "Torznab" con URLs incorrectas; estos sitios no tienen API Torznab nativa
- **Solución**: Usar implementación "Cardigann" con la definición YAML correcta (`definitionFile: 1337x`, `definitionFile: thepiratebay`, etc.)

### 9. Radarr no envía descargas a qBittorrent (PENDIENTE)
- **Síntoma**: El queue muestra `downloadClientUnavailable` aunque el cliente esté configurado
- **Causa**: La queue entry se creó cuando no había download client; Radarr no reintenta automáticamente. Además, qBittorrent v5.2.3 requiere cookie-based auth que Radarr no maneja correctamente en algunos casos
- **Solución parcial**: Agregar el magnet manualmente a qBittorrent funciona; falta diagnosticar por qué Radarr no puede hacerlo
- **Estado**: ⚠️ Pendiente de resolver

---

## Comandos Útiles

```bash
# Iniciar la MV
vagrant up

# Conectarse por SSH
vagrant ssh

# Ver estado de todos los contenedores
docker ps -a

# Ver logs de un servicio
docker logs <container>

# Ver configuración de WireGuard para el cliente
docker exec wireguard sh -c 'cat /config/peer1/peer1.conf'

# Mostrar conexiones activas de WireGuard
docker exec wireguard wg show

# Verificar health checks
bash /vagrant/scripts/06-verify.sh

# Hacer backup
bash /vagrant/scripts/backup.sh

# Restaurar backup
bash /vagrant/scripts/restore.sh

# Detener la MV
vagrant halt

# Destruir la MV (borra todo)
vagrant destroy
```

---

## Flujo de Datos

```
Usuario (navegador/cliente VPN)
       │
       ├── https://homelab.home ─→ Homepage (dashboard central)
       │
       ├── https://*.home ─→ Nginx Proxy Manager (proxy reverso)
       │      │
       │      ├── https://grafana.home    → Grafana  → Prometheus → Node Exporter
       │      │                                                  (CPU, RAM, disco)
       │      ├── https://portainer.home  → Portainer → Docker Socket (gestión)
        │      ├── https://uptime.home     → Uptime Kuma (ping a servicios)
        │      ├── https://adguard.home    → AdGuard (DNS, bloqueo anuncios)
        │      ├── https://prometheus.home → Prometheus
        │         ├── https://threadfin.home  → Threadfin → Stream IPTV
        │         ├── https://jellyfin.home   → Jellyfin  → Threadfin (IPTV)
        │         │                                         → Multimedia local
        │         │                                         → Descargas automatizadas
        │         ├── https://radarr.home     → Radarr (gestión películas)
        │         ├── https://sonarr.home     → Sonarr (gestión series)
        │         ├── https://prowlarr.home   → Prowlarr (indexadores)
        │         └── https://jellyseerr.home → Jellyseerr (solicitudes)
        │
        ├── http://192.168.10.100:81       → Admin UI de NPM
        │
        ├── http://192.168.10.100:34400    → Threadfin Admin
        ├── http://192.168.10.100:8096     → Jellyfin Web
        ├── http://192.168.10.100:7878     → Radarr Web
        ├── http://192.168.10.100:8989     → Sonarr Web
        ├── http://192.168.10.100:9696     → Prowlarr Web
        ├── http://192.168.10.100:5055     → Jellyseerr Web
        ├── http://192.168.10.100:8085     → qBittorrent Web
        │
        └── udp://192.168.10.100:51820    → WireGuard → VPN tunelizada
                  (Cliente WireGuard externo → red local)

```

---

## Notas Técnicas

- **Los contenedores NO se conectan entre sí automáticamente**. Portainer usa el socket de Docker, Prometheus está pre-configurado para scrapear Node Exporter, y Grafana ya tiene Prometheus como datasource. Pero Uptime Kuma requiere añadir monitores manualmente y Grafana necesita dashboards adicionales si se desean.
- **Los volúmenes nombrados** (grafana-data, prometheus-data) se crean automáticamente con `docker compose up` y persisten aunque se borren los contenedores.
- **Las carpetas compartidas** (volumes/) se usan para servicios que necesitan intercambiar archivos con el host o mantener configuraciones editables (AdGuard, Portainer, Uptime Kuma, WireGuard, NPM).
- **UFW** permite tráfico solo desde las redes 192.168.10.0/24 y 10.0.2.0/24 más las redes Docker internas.
- **SSH** solo con clave pública, deshabilitado por contraseña.
- **Los dominios `.home` solo son accesibles si tu PC/cliente usa AdGuard como DNS**. Si no, usa las IPs directas.

---

## Nivel 3 - Proxy y Dashboard

### DNS Rewrites (AdGuard Home)

Para que `https://grafana.home`, `https://portainer.home`, etc. funcionen:

1. Ve a AdGuard Home → **Filtros DNS** → **Reescrituras DNS**
2. Añade una reescritura:
   - **Dominio**: `*.home`
   - **Respuesta**: `192.168.10.100`
3. Alternativamente, añade cada subdominio individualmente:
   - `grafana.home` → `192.168.10.100`
   - `portainer.home` → `192.168.10.100`
   - `adguard.home` → `192.168.10.100`
   - `uptime.home` → `192.168.10.100`
   - `prometheus.home` → `192.168.10.100`
   - `homelab.home` → `192.168.10.100`
   - `threadfin.home` → `192.168.10.100`
   - `jellyfin.home` → `192.168.10.100`

> **Nota**: Si tu router no apunta a AdGuard como DNS, configura manualmente el DNS en tu PC a `192.168.10.100`.

> ⚠️ **Problema conocido**: Tailscale dentro de la VM sobrescribe `/etc/resolv.conf` si `accept-dns=true`. Solución: `tailscale set --accept-dns=false` y configurar netplan con `192.168.10.100` como DNS.

### Configuración Inicial de Nginx Proxy Manager

1. Accede a `http://192.168.10.100:81`
2. Login por defecto: `admin@example.com` / `changeme`
3. Cambia el email y contraseña
4. Añade cada proxy:
   - **Domain**: `grafana.home` → **Scheme**: `http` → **IP**: `172.20.0.30` → **Port**: `3000`
   - **Domain**: `portainer.home` → **Scheme**: `https` → **IP**: `172.20.0.20` → **Port**: `9443`
   - **Domain**: `adguard.home` → **Scheme**: `http` → **IP**: `172.20.0.10` → **Port**: `80`
   - **Domain**: `uptime.home` → **Scheme**: `http` → **IP**: `172.20.0.40` → **Port**: `3001`
   - **Domain**: `prometheus.home` → **Scheme**: `http` → **IP**: `172.20.0.60` → **Port**: `9090`
   - **Domain**: `homelab.home` → **Scheme**: `http` → **IP**: `172.20.0.71` → **Port**: `3002`
5. Activa **Block Common Exploits** y **Websocket Support** en cada proxy
6. Para SSL: usa **Let's Encrypt** (requiere puerto 80 accesible desde internet) o genera certificados **Self-Signed** para uso local

### Homepage

Homepage es un dashboard que muestra todos los servicios con widgets de estado en vivo. Usa el socket de Docker para mostrar el estado de cada contenedor (running/healthy/stopped).

#### Configuración

Los archivos de configuración están en `configs/homepage/` y se recargan automáticamente al guardarlos (sin reiniciar el contenedor):

| Archivo | Propósito | Formato |
|---------|-----------|---------|
| `services.yaml` | Define los grupos y servicios del dashboard | YAML |
| `settings.yaml` | Tema, idioma, columnas, título | YAML |
| `docker.yaml` | Configura la integración con Docker | YAML |
| `bookmarks.yaml` | Accesos directos a enlaces externos | YAML |

**Estructura de `services.yaml`:**

```yaml
---
- Infrastructure:
    - AdGuard Home:
        icon: adguard-home
        href: https://adguard.home
        description: DNS sinkhole y bloqueo de anuncios
        server: my-docker
        container: adguard
```

- `icon`: nombre del icono (ver [Homepage icons](https://github.com/gethomepage/homepage/blob/main/docs/icons.md))
- `server`: nombre del host Docker definido en `docker.yaml`
- `container`: nombre del contenedor a monitorear

**Estructura de `settings.yaml`:**

```yaml
---
title: Homelab
theme: dark
color: slate
columns: 3
showStats: true
language: es
```

**Estructura de `docker.yaml`:**

```yaml
---
my-docker:
  host: /var/run/docker.sock
```

**Estructura de `bookmarks.yaml`:**

```yaml
---
- Red:
    - Router:
        - abbr: RT
          href: http://192.168.10.1
          description: Linksys E2500
```

#### Widgets Disponibles

Cada servicio puede mostrar widgets adicionales. Ejemplos:

```yaml
- Grafana:
    icon: grafana
    href: https://grafana.home
    description: Métricas y dashboards
    server: my-docker
    container: grafana
    widget:
      type: grafana
      url: http://172.20.0.30:3000
      username: admin
      password: ${GRAFANA_ADMIN_PASSWORD}
```

Los widgets disponibles incluyen: `docker`, `ping`, `siteMonitor`, `grafana`, `portainer`, `prometheus`, `adguard`, `uptimekuma`.

#### Solución de problemas

- **Homepage muestra grupos por defecto ("My First Group")**: Revisá que `services.yaml` tenga el formato YAML correcto (espacios, no tabs). Verificá los logs con `docker logs homepage`.
- **Error 500**: Generalmente permisos de escritura en `configs/homepage/logs/`. Asegurate que el directorio `logs/` exista.
- **Widgets no cargan**: Verificá que la URL del widget sea accesible desde el contenedor Homepage (usá IPs Docker como `172.20.0.30` en vez de localhost).

### SSL con mkcert

Para generar certificados SSL locales de confianza para todos los servicios:

```bash
# Desde la VM
ssh vagrant@192.168.10.100
sudo apt install -y libnss3-tools curl
curl -sL https://github.com/FiloSottile/mkcert/releases/latest/download/mkcert-v1.4.4-linux-amd64 -o /usr/local/bin/mkcert
sudo chmod +x /usr/local/bin/mkcert
mkcert -install
mkcert adguard.home grafana.home portainer.home uptime.home prometheus.home homelab.home threadfin.home jellyfin.home "*.home"
```

Los certificados generados (`*.pem`) se pueden copiar al contenido de los Custom Certificates en NPM.

**En NPM:**
1. SSL Certificates → Add SSL Certificate → Custom Certificate
2. **Certificate Key**: contenido del archivo `*-key.pem`
3. **Certificate**: contenido del archivo `*.pem`
4. **Intermediate Certificate**: vacío
5. En cada Proxy Host → pestaña SSL → seleccionar el certificado + Force SSL

### Comandos Útiles (Nivel 3)

```bash
# Ver logs de NPM
docker logs nginx-proxy-manager

# Ver logs de Homepage
docker logs homepage

# Verificar configuración DNS desde la VM
nslookup grafana.home 192.168.10.100

# Ver configuración de NPM (base de datos SQLite)
docker exec nginx-proxy-manager sqlite3 /data/database.sqlite "SELECT id,domain_name,forward_scheme,forward_host,forward_port FROM proxy_host;"

# Recargar Homepage forzadamente
docker exec homepage s6-svc -h /var/run/s6/services/homepage

# Test rápido de todos los servicios
bash /vagrant/scripts/test-nivel3.sh
```

---

## Nivel 4 - Streaming IPTV

### Threadfin - Proxy M3U

Threadfin transforma listas M3U en streams optimizados para Jellyfin y otros clientes.

#### Configuración Inicial

1. Accede a `http://192.168.10.100:34400` (o `https://threadfin.home` si configuraste NPM)
2. Configura una cuenta de admin en el primer inicio
3. Ve a **Playlists** → **Add Playlist**:
   - **Name**: `TV`
   - **File/URL**: `/home/threadfin/data/playlists/tv.m3u8`
   - **Auto Update**: activado (periodo: 6 horas)
4. Guarda la playlist
5. Ve a **M3U Parser** → mapea los grupos/canales que quieras habilitar
6. Threadfin genera una URL de salida tipo `http://172.20.0.80:34400/threadfin/api/playlist.m3u`

### Jellyfin - Servidor Multimedia

Jellyfin es el frontend que organiza los streams de Threadfin + contenido local con transcodificación.

#### Configuración Inicial

1. Accede a `http://192.168.10.100:8096` (o `https://jellyfin.home` si configuraste NPM)
2. Crea el usuario admin y completa el wizard
3. Agrega la biblioteca **IPTV**:
   - **Tipo**: TV / IPTV
   - **URL M3U**: (la URL de Threadfin, ej: `http://172.20.0.80:34400/threadfin/api/playlist.m3u`)
4. (Opcional) Agrega una **Guía de Programación (EPG)** XMLTV si tienes una
5. Agrega bibliotecas para contenido local desde `/media` (montado en `./volumes/jellyfin/media/`)

#### Transcodificación (Hardware)

Si el CPU tiene Intel QuickSync (la VM usa el CPU del host):
- Ve a **Dashboard** → **Playback**
- Activa **Hardware acceleration** → **Video Acceleration API (VA API)**
- Selecciona el dispositivo `/dev/dri`

> **Nota**: En VirtualBox la aceleración por hardware no está disponible; Jellyfin usará transcodificación por software (CPU). Si el CPU es moderno, puede manejar 1-2 streams 1080p sin problema.

### Acceso desde Dispositivos

Todos los clientes pueden usar:
- **Web**: `https://jellyfin.home`
- **App móvil**: Jellyfin app (iOS/Android)
- **Smart TV**: App Jellyfin (LG/Samsung/Sony/Roku/Fire TV)
- **Kodi**: Addon Jellyfin
- **VLC/IPTV Smarters**: URL de lista M3U de Threadfin

### Configuración en NPM

Añadir en Nginx Proxy Manager:

| Dominio | Scheme | IP Docker | Puerto | SSL |
|---------|--------|-----------|--------|-----|
| `threadfin.home` | http | 172.20.0.80 | 34400 | HomeLab Local |
| `jellyfin.home` | http | 172.20.0.81 | 8096 | HomeLab Local |

### Archivos Importantes

- `configs/threadfin/tv.m3u8`: Lista M3U (editable) — se monta como read-only en `/home/threadfin/data/playlists/
- `volumes/threadfin/`: Datos de Threadfin (base de datos, config, logs)
- `volumes/jellyfin/media/`: Contenido multimedia local (películas, series)
- `volumes/jellyfin/config/`: Configuración de Jellyfin
- `volumes/jellyfin/cache/`: Caché de metadatos y transcodificación

### Comandos Útiles (Nivel 4)

```bash
# Ver logs de Threadfin
docker logs threadfin

# Ver logs de Jellyfin
docker logs jellyfin

# Ver URL de salida de Threadfin
docker exec threadfin cat /home/threadfin/data/threadfin.conf | grep output

# Probar que Threadfin responde
curl -s http://172.20.0.80:34400/ | head -5

# Probar acceso a Jellyfin
curl -s http://172.20.0.81:8096/ | head -5

# Listar contenido en media
ls -la /opt/homelab/volumes/jellyfin/media/
```

---

## Nivel 5 - Automatización Multimedia (Descarga + Streaming)

Este nivel agrega el stack completo de automatización de descargas de torrents, similar a un servicio de streaming personal. El flujo es:

```
Usuario → Jellyseerr (solicitud)
                ↓
         Radarr (películas) / Sonarr (series)
                ↓
         Prowlarr (búsqueda en indexadores públicos)
                ↓
         FlareSolverr (bypass Cloudflare)
                ↓
         qBittorrent (descarga del torrent)
                ↓
         Organización automática en /media/
                ↓
         Jellyfin (streaming vía web/app)
```

> **⚠️ AVISO**: Este stack usa descarga P2P (torrents) sin VPN. Tu ISP puede ver el tráfico. Usar bajo tu propio riesgo.

### Configuración Inicial - Paso a Paso

#### 1. qBittorrent
1. Accede a `http://192.168.10.100:8085`
2. Login por defecto: `admin` / `adminadmin`
3. Ve a **Settings** → **Downloads**:
   - **Default Save Path**: `/downloads/torrents/`
   - **Keep incomplete torrents in**: `/downloads/torrents/incomplete`
4. Ve a **Settings** → **Web UI**:
   - Cambia la contraseña por defecto
5. Ve a **Settings** → **Connection**:
   - **Port used for incoming connections**: `56881`
6. Aplica los cambios

#### 2. Prowlarr
1. Accede a `http://192.168.10.100:9696`
2. Ve a **Settings** → **Indexers** → **Add Indexer**
3. Agrega indexadores públicos (con FlareSolverr):
   - `1337x`
   - `The Pirate Bay`
   - `YTS`
   - `RARBG`
   - `TorrentGalaxy`
   - Para cada uno: activa **FlareSolverr Proxy** y apunta a `http://172.20.0.85:8191`
4. Ve a **Settings** → **Apps**:
   - **Radarr**: agrega la conexión (IP: `172.20.0.91`, Puerto: `7878`, API Key: la de Radarr)
   - **Sonarr**: agrega la conexión (IP: `172.20.0.92`, Puerto: `8989`, API Key: la de Sonarr)

#### 3. Radarr
1. Accede a `http://192.168.10.100:7878`
2. Ve a **Settings** → **General**: copia la **API Key**
3. Ve a **Settings** → **Download Clients** → **Add** → **qBittorrent**:
   - **Host**: `172.20.0.90`
   - **Port**: `8080`
   - **Username**: `admin`
   - **Password**: la que configuraste en qBittorrent
   - **Category**: `radarr`
   - **Directory**: `/downloads/torrents/`
4. Ve a **Settings** → **Media Management**:
   - Activa **Rename Movies**
   - **Movie Folder**: `/media/movies/`
5. Ve a **Movies** → **Add Movies** para probar (o usa Jellyseerr)

#### 4. Sonarr
1. Accede a `http://192.168.10.100:8989`
2. Ve a **Settings** → **General**: copia la **API Key**
3. Ve a **Settings** → **Download Clients** → **Add** → **qBittorrent**:
   - **Host**: `172.20.0.90`
   - **Port**: `8080`
   - **Username**: `admin`
   - **Password**: la que configuraste en qBittorrent
   - **Category**: `sonarr`
   - **Directory**: `/downloads/torrents/`
4. Ve a **Settings** → **Media Management**:
   - Activa **Rename Episodes**
   - **Series Folder**: `/media/tv/`

#### 5. Jellyseerr
1. Accede a `http://192.168.10.100:5055`
2. Crea la cuenta de administrador en el primer inicio
3. Conecta con Jellyfin:
   - **Server URL**: `http://172.20.0.81:8096`
   - Usuario admin de Jellyfin
4. Conecta con Radarr y Sonarr (necesitas las API Keys de cada uno)
5. ¡Listo! Puedes buscar contenido desde Jellyseerr y solicitar descargas

#### 6. Jellyfin - Agregar bibliotecas locales
1. Accede a `http://192.168.10.100:8096`
2. Ve a **Dashboard** → **Libraries** → **Add Media Library**
3. Agrega:
   - **Movies**: Carpeta `/media/movies` (tipo: Movies)
   - **TV Shows**: Carpeta `/media/tv` (tipo: TV Shows)

### Configuración en NPM

Añadir en Nginx Proxy Manager:

| Dominio | Scheme | IP Docker | Puerto | SSL |
|---------|--------|-----------|--------|-----|
| `radarr.home` | http | 172.20.0.91 | 7878 | HomeLab Local |
| `sonarr.home` | http | 172.20.0.92 | 8989 | HomeLab Local |
| `prowlarr.home` | http | 172.20.0.93 | 9696 | HomeLab Local |
| `jellyseerr.home` | http | 172.20.0.94 | 5055 | HomeLab Local |
| `qbittorrent.home` | http | 172.20.0.90 | 8080 | HomeLab Local |

### Actualizar DNS Rewrites en AdGuard

Añadir en AdGuard Home → **Filtros DNS** → **Reescrituras DNS**:
- `radarr.home` → `192.168.10.100`
- `sonarr.home` → `192.168.10.100`
- `prowlarr.home` → `192.168.10.100`
- `jellyseerr.home` → `192.168.10.100`

### Flujo de Datos - Automatización

```
Usuario (navegador)
    │
    ├── https://jellyseerr.home → Busca "The Matrix"
    │       │
    │       └── Solicitud enviada a Radarr
    │               │
    │               ├── Radarr consulta Prowlarr (indexadores)
    │               │       │
    │               │       └── Prowlarr busca en 1337x, TPB, etc.
    │               │               │
    │               │               └── FlareSolverr evita Cloudflare
    │               │
    │               ├── Radarr envía descarga a qBittorrent
    │               │       │
    │               │       └── qBittorrent descarga el torrent
    │               │               │
    │               │               └── Archivo → /downloads/torrents/
    │               │
    │               ├── Radarr importa y renombra
    │               │       │
    │               │       └── Película → /media/movies/The Matrix (1999)/
    │               │
    │               └── Jellyfin detecta nuevo contenido
    │                       │
    │                       └── Disponible en https://jellyfin.home
    │
    └── Usuario abre Jellyfin → ¡Ya puede ver la película!
```

### Archivos Importantes (Nivel 5)

- `volumes/downloads/`: Descargas temporales de torrents
- `volumes/jellyfin/media/movies/`: Películas organizadas por Radarr
- `volumes/jellyfin/media/tv/`: Series organizadas por Sonarr
- `volumes/qbittorrent/config/`: Configuración de qBittorrent
- `volumes/radarr/`: Configuración de Radarr
- `volumes/sonarr/`: Configuración de Sonarr
- `volumes/prowlarr/`: Configuración de Prowlarr
- `volumes/jellyseerr/`: Configuración de Jellyseerr

### Comandos Útiles (Nivel 5)

```bash
# Ver logs de qBittorrent
docker logs qbittorrent

# Ver logs de Radarr
docker logs radarr

# Ver logs de Sonarr
docker logs sonarr

# Ver logs de Prowlarr
docker logs prowlarr

# Ver logs de Jellyseerr
docker logs jellyseerr

# Ver logs de FlareSolverr
docker logs flaresolverr

# Ver estado de todas las descargas en qBittorrent
docker exec qbittorrent curl -s http://localhost:8080/api/v2/torrents/info | python3 -m json.tool

# Ver API Key de Radarr
docker exec radarr cat /config/config.xml | grep ApiKey

# Ver API Key de Sonarr
docker exec sonarr cat /config/config.xml | grep ApiKey

# Forzar actualización de biblioteca en Jellyfin
docker exec jellyfin curl -s -X POST http://localhost:8096/Library/Refresh

# Ver espacio usado por descargas
du -sh /opt/homelab/volumes/downloads/

# Ver contenido organizado
ls -la /opt/homelab/volumes/jellyfin/media/movies/
ls -la /opt/homelab/volumes/jellyfin/media/tv/
```
