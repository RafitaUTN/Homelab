# Homelab

Servidor doméstico automatizado con Ubuntu Server 24.04 LTS, Docker y servicios
auto-gestionados.

## Índice

- [Arquitectura](#arquitectura)
- [Topología de red](#topología-de-red)
- [Servicios](#servicios)
- [Puertos](#puertos)
- [IPs y red](#ips-y-red)
- [Volúmenes](#volúmenes)
- [Requisitos](#requisitos)
- [Despliegue](#despliegue)
- [Administración](#administración)
- [Nivel 3 - Proxy y Dashboard](#nivel-3---proxy-y-dashboard)
- [Seguridad](#seguridad)
- [Respaldos](#respaldos)
- [Actualizaciones](#actualizaciones)
- [Agregar nuevos servicios](#agregar-nuevos-servicios)
- [Convertir AdGuard Home en DNS principal](#convertir-adguard-home-en-dns-principal)
- [Solución de problemas](#solución-de-problemas)

---

## Arquitectura

```
┌─────────────────────────────────────────────────────────────┐
│                      Laptop (Host)                          │
│  ┌──────────────────────────────────────────────────────┐   │
│  │  VirtualBox                                          │   │
│  │  ┌────────────────────────────────────────────────┐  │   │
│  │  │  Ubuntu Server 24.04 LTS (VM)                  │  │   │
│  │  │  IP: 192.168.10.100                             │  │   │
│  │  │  2 CPU · 4 GB RAM · 40 GB Disk                  │  │   │
│  │  │                                                 │  │   │
│  │  │  ┌──────────────────────────────────────────┐   │  │   │
│  │  │  │  Docker                                  │   │  │   │
│  │  │  │  ┌────────┐ ┌──────────┐ ┌────────┐     │   │  │   │
│  │  │  │  │AdGuard │ │ Portainer│ │ Grafana│     │   │  │   │
│  │  │  │  │  Home   │ │          │ │        │     │   │  │   │
│  │  │  │  └────────┘ └──────────┘ └────────┘     │   │  │   │
│  │  │  │  ┌──────────┐ ┌──────────┐              │   │  │   │
│  │  │  │  │Uptime    │ │ WireGuard│              │   │  │   │
│  │  │  │  │  Kuma    │ │   VPN    │              │   │  │   │
│  │  │  │  └──────────┘ └──────────┘              │   │  │   │
│  │  │  │  ┌──────────┐ ┌──────────┐              │   │  │   │
│  │  │  │  │Nginx PM  │ │ Homepage │              │   │  │   │
│  │  │  │  └──────────┘ └──────────┘              │   │  │   │
│  │  │  └──────────────────────────────────────────┘   │  │   │
│  │  └────────────────────────────────────────────────┘  │   │
│  └──────────────────────────────────────────────────────┘   │
│                                                             │
│  Adaptador 1: NAT (Internet vía host)                       │
│  Adaptador 2: Bridged (192.168.10.100)                      │
└─────────────────────────────────────────────────────────────┘
```

### Principios aplicados

| Principio | Aplicación |
|-----------|-----------|
| **KISS** | Scripts simples y enfocados en una sola tarea |
| **DRY** | Variables de entorno en `.env`, reutilización de configuración |
| **IaC** | Infraestructura 100% automatizada via Vagrant + scripts |
| **Seguridad por capas** | UFW + SSH hardening + Fail2ban + usuarios no-root |

---

## Topología de red

```
Internet
   │
   ▼ Fibra óptica
┌──────────────┐
│  Coopelesca  │
│  (ISP)       │
└──────┬───────┘
       │
┌──────────────┐    192.168.1.254
│ Nokia G-1426G│◄──── Puerto LAN
│ (Router ISP) │
└──────┬───────┘
       │
┌──────────────┐
│ Linksys E2500│
│ (Router pers)│
└──────┬───────┘
       │ 192.168.10.0/24
       │
┌──────────────┐
│   Laptop     │
│   (Host)     │
└──────┬───────┘
       │
┌──────────────┐
│ VirtualBox   │
└──────┬───────┘
       │
┌──────────────┐    192.168.10.100
│ Ubuntu Server│◄──── IP fija
└──────┬───────┘
       │
┌──────────────┐
│   Docker     │
│  Contenedores│
└──────────────┘
```

---

## Servicios

| Servicio | Versión | Propósito |
|----------|---------|-----------|
| **AdGuard Home** | latest | DNS sinkhole, bloqueo de anuncios a nivel de red, DHCP |
| **Portainer** | latest | Gestión visual de Docker |
| **Grafana** | latest | Visualización de métricas y dashboards |
| **Uptime Kuma** | latest | Monitoreo de uptime de servicios |
| **WireGuard** | latest | VPN segura para acceso remoto |
| **Nginx Proxy Manager** | latest | Proxy reverso con SSL para acceso por dominio |
| **Homepage** | latest | Dashboard central de servicios |

---

## Puertos

| Puerto | Protocolo | Servicio | Acceso |
|--------|-----------|----------|--------|
| 22 | TCP | SSH | LAN + Vagrant NAT |
| 53 | TCP/UDP | AdGuard Home DNS | LAN |
| 67 | UDP | AdGuard Home DHCP | LAN |
| 853 | TCP | AdGuard Home DoT | LAN |
| 8080 | TCP | AdGuard Home Web UI | LAN |
| 3000 | TCP | Grafana | LAN |
| 3001 | TCP | Uptime Kuma | LAN |
| 9443 | TCP | Portainer HTTPS | LAN |
| 8000 | TCP | Portainer Agent | LAN |
| 80 | TCP | Nginx Proxy Manager (HTTP) | LAN |
| 81 | TCP | Nginx Proxy Manager (Admin UI) | LAN |
| 443 | TCP | Nginx Proxy Manager (HTTPS) | LAN |
| 3002 | TCP | Homepage Dashboard | LAN |
| 51820 | UDP | WireGuard | WAN (requiere port forwarding) |

---

## IPs y red

| Elemento | Valor |
|----------|-------|
| VM Hostname | homelab |
| IP VM | 192.168.10.100/24 |
| Gateway | 192.168.10.1 |
| DNS inicial | 192.168.10.1 |
| DNS final | 192.168.10.100 (AdGuard Home) |
| Red LAN | 192.168.10.0/24 |
| Red Docker | 172.20.0.0/16 |

### IPs internas de contenedores (red Docker)

| Contenedor | IP Docker |
|------------|-----------|
| AdGuard Home | 172.20.0.10 |
| Portainer | 172.20.0.20 |
| Grafana | 172.20.0.30 |
| Uptime Kuma | 172.20.0.40 |
| WireGuard | 172.20.0.50 |
| Nginx Proxy Manager | 172.20.0.70 |
| Homepage | 172.20.0.71 |

---

## Volúmenes

```tree
volumes/
├── adguard/          # Configuración y datos de AdGuard Home
│   ├── work/         # Datos de trabajo (filtros, logs, estadísticas)
│   └── conf/         # Archivos de configuración
├── grafana/          # Base de datos, plugins, dashboards de Grafana
├── portainer/        # Base de datos de Portainer
├── uptime-kuma/      # Datos de Uptime Kuma
├── nginx-proxy-manager/
│   ├── data/         # Base de datos SQLite de NPM
│   └── letsencrypt/  # Certificados SSL
└── wireguard/        # Configuración generada de WireGuard + clientes
```

---

## Requisitos

- **VirtualBox** 7.0+
- **Vagrant** 2.3+
- **Git** (opcional)
- **CPU** con virtualización habilitada (VT-x/AMD-V)
- **RAM**: mínimo 8 GB (4 GB para la VM)
- **Disco**: mínimo 20 GB libres

---

## Despliegue

### 1. Clonar o copiar el proyecto

```bash
git clone <repo-url> homelab
cd homelab
```

### 2. (Opcional) Editar variables de entorno

```bash
cp .env.example .env
nano .env
```

### 3. Iniciar la máquina virtual

```bash
vagrant up
```

### 4. Verificar el estado

```bash
vagrant ssh -c "docker ps --format 'table {{.Names}}\t{{.Status}}'"
```

### 5. Acceder a los servicios

| Servicio | URL por IP | URL por dominio |
|----------|-----------|-----------------|
| Homepage | http://192.168.10.100:3002 | https://homelab.home |
| Nginx Proxy Manager | http://192.168.10.100:81 | — |
| Grafana | http://192.168.10.100:3000 | https://grafana.home |
| Portainer | https://192.168.10.100:9443 | https://portainer.home |
| AdGuard Home | http://192.168.10.100:8080 | https://adguard.home |
| Uptime Kuma | http://192.168.10.100:3001 | https://uptime.home |
| Prometheus | http://192.168.10.100:9090 | https://prometheus.home |

> Los dominios `.home` requieren que tu PC use AdGuard Home como DNS (192.168.10.100). Si no, usa las URLs por IP.

---

## Administración

### Conectar por SSH

```bash
vagrant ssh
```

### Ver logs de un servicio

```bash
docker compose -f /opt/homelab/docker-compose.yml logs -f <servicio>
```

### Detener todos los servicios

```bash
vagrant ssh -c "cd /opt/homelab && docker compose down"
```

### Reiniciar todos los servicios

```bash
vagrant ssh -c "cd /opt/homelab && docker compose restart"
```

### Reiniciar un servicio específico

```bash
vagrant ssh -c "cd /opt/homelab && docker compose restart <servicio>"
```

### Detener la máquina virtual

```bash
vagrant halt
```

### Destruir la máquina virtual (cuidado: borra todo)

```bash
vagrant destroy
```

---

## Nivel 3 - Proxy y Dashboard

### Nginx Proxy Manager

Proxy reverso que permite acceder a los servicios por dominio en vez de puerto:

| URL | Destino |
|-----|---------|
| `https://homelab.home` | Homepage dashboard |
| `https://grafana.home` | Grafana (172.20.0.30:3000) |
| `https://portainer.home` | Portainer (172.20.0.20:9443) |
| `https://adguard.home` | AdGuard Home (172.20.0.10:80) |
| `https://uptime.home` | Uptime Kuma (172.20.0.40:3001) |
| `https://prometheus.home` | Prometheus (172.20.0.60:9090) |

**Admin UI**: http://192.168.10.100:81 (creds: `admin@example.com` / `changeme`)

### Homepage

Dashboard central con widgets de estado para todos los servicios. Muestra en vivo el estado de cada contenedor Docker.

**Config**: `configs/homepage/` — editá los YAML y se recargan automáticamente.

### DNS Rewrites

Para que los dominios `.home` resuelvan, agregá en AdGuard Home:
**Filtros DNS → Reescrituras DNS → `*.home` → `192.168.10.100`**

O configurá cada subdominio individualmente.

---

## Seguridad

### Firewall (UFW)

- Política por defecto: denegar todo el tráfico entrante
- SSH permitido solo desde 192.168.10.0/24 y 10.0.2.0/24
- Puertos de servicios permitidos solo desde LAN
- WireGuard requiere descomentar la regla cuando el puerto esté abierto

```bash
# Ver reglas activas
sudo ufw status verbose

# Habilitar WireGuard (cuando el puerto esté forwardeado)
sudo ufw allow from any to any port 51820 proto udp comment 'WireGuard'
```

### SSH

- Autenticación solo por llaves (password deshabilitado)
- Root login deshabilitado
- Solo el usuario `vagrant` puede acceder por SSH

### Fail2ban

- Configurado para SSH (3 intentos → baneo por 1 hora)
- Ignora redes internas (192.168.10.0/24, 10.0.2.0/24)

---

## Respaldos

### Crear un backup manual

```bash
vagrant ssh -c "sudo /opt/homelab/scripts/backup.sh"
```

### Restaurar un backup

```bash
vagrant ssh -c "sudo /opt/homelab/scripts/restore.sh /opt/homelab/backups/homelab-backup-<fecha>.tar.gz"
```

### Automatizar backups (cron)

```bash
vagrant ssh
sudo crontab -e
# Agregar:
# 0 3 * * * /opt/homelab/scripts/backup.sh > /dev/null 2>&1
```

Los backups se almacenan en `backups/`. Se conservan solo los últimos 7.

---

## Actualizaciones

### Actualizar imágenes Docker

```bash
vagrant ssh -c "cd /opt/homelab && docker compose pull && docker compose up -d"
```

### Actualizar el sistema

```bash
vagrant ssh
sudo apt update && sudo apt upgrade -y
sudo reboot
```

### Actualizar Vagrant box

```bash
vagrant box update
```

---

## Agregar nuevos servicios

1. Editar `docker-compose.yml` y agregar el nuevo servicio
2. Crear directorios si requiere volúmenes persistentes
3. Si requiere config custom, crearla en `configs/<servicio>/`
4. Agregar reglas de firewall en `scripts/03-security.sh`
5. Ejecutar:

```bash
vagrant ssh -c "cd /opt/homelab && docker compose up -d"
```

### Servicios recomendados para expandir

- **Prometheus** + **Node Exporter** (métricas del sistema)
- **Traefik** (reverse proxy con SSL automático)
- **Nginx Proxy Manager** (ya incluido - proxy reverso con SSL)
- **Home Assistant** (automatización del hogar)
- **Gitea** (Git self-hosted)
- **Nextcloud** (almacenamiento en la nube)
- **Vaultwarden** (gestor de contraseñas)

---

## Convertir AdGuard Home en DNS principal

### Paso 1: Configuración inicial de AdGuard Home

1. Abrir http://192.168.10.100:8080
2. Seguir el asistente de configuración inicial
3. **Web UI**: puerto `80` (se mapea a `8080` externamente)
4. **DNS**: puerto `53`
5. Crear usuario admin con contraseña segura

### Paso 2: Cambiar DNS en Linksys E2500

1. Abrir http://192.168.10.1 en un navegador
2. Ir a **Administration > Management** (o similar)
3. Deshabilitar `DNS Proxy` si existe
4. Ir a **Setup > Basic Setup**
5. En **Network Setup > DHCP Server**
   - **Static DNS 1**: `192.168.10.100`
   - **Static DNS 2**: `8.8.8.8` (fallback)
6. Guardar (Save Settings)

### Paso 3: Cambiar DNS del router ISP (Nokia G-1426G-A)

Para evitar que el router ISP sobrescriba DNS:
- Acceder al Nokia G-1426G-A en http://192.168.1.254
- Buscar configuración de DNS y apuntar a 192.168.10.100
- O deshabilitar DHCP del ISP router y dejar solo el Linksys

### Verificación

```bash
# Desde cualquier dispositivo en la red
nslookup google.com
# Debe responder: Server: 192.168.10.100
```

> ⚠️ **Advertencia**: Si AdGuard Home falla, el DNS dejará de funcionar
> temporalmente. Configurar `8.8.8.8` como DNS secundario en el router
> ayuda como fallback mientras se estabiliza.

---

## Solución de problemas

### La VM no obtiene IP 192.168.10.100

```bash
vagrant ssh
ip addr show
# Verificar que la interfaz bridged (enp0s8) tenga la IP correcta
# Si no, revisar Netplan:
sudo netplan apply
```

### Los contenedores no inician

```bash
vagrant ssh -c "cd /opt/homelab && docker compose logs <servicio>"
```

### Error de permisos de Docker

```bash
vagrant ssh
sudo usermod -aG docker $USER
# Cerrar sesión y volver a entrar
```

### AdGuard Home no responde en puerto 53

Posible conflicto con `systemd-resolved`:

```bash
vagrant ssh
sudo systemctl stop systemd-resolved
sudo systemctl disable systemd-resolved
sudo systemctl mask systemd-resolved
```

### WireGuard no arranca

```bash
vagrant ssh
# Verificar módulo del kernel
lsmod | grep wireguard
# Si no está cargado:
sudo modprobe wireguard
```

---

## Estructura del proyecto

```tree
homelab/
├── Vagrantfile                 # Configuración de la MV VirtualBox
├── docker-compose.yml          # Orquestación de contenedores
├── .env                        # Variables de entorno (secretos)
├── .gitignore                  # Archivos ignorados por git
├── README.md                   # Esta documentación
├── scripts/
│   ├── 01-system.sh            # Preparación del sistema
│   ├── 02-network.sh           # Configuración de red (Netplan)
│   ├── 03-security.sh          # Hardening de seguridad
│   ├── 04-docker.sh            # Instalación de Docker
│   ├── 05-services.sh          # Despliegue de servicios
│   ├── 06-verify.sh            # Verificación post-instalación
│   ├── backup.sh               # Script de respaldo
│   └── restore.sh              # Script de restauración
├── configs/
│   ├── adguard/                # Config AdGuard Home
│   ├── grafana/
│   │   └── provisioning/       # Datasources y dashboards automáticos
│   ├── homepage/               # Config Homepage (services.yaml, settings.yaml)
│   ├── portainer/              # Config Portainer
│   ├── uptime-kuma/            # Config Uptime Kuma
│   └── wireguard/              # Config WireGuard
├── volumes/                    # Datos persistentes (gitignored)
│   ├── adguard/
│   ├── grafana/
│   ├── nginx-proxy-manager/
│   │   ├── data/
│   │   └── letsencrypt/
│   ├── portainer/
│   ├── uptime-kuma/
│   └── wireguard/
├── backups/                    # Respaldos (gitignored)
├── logs/                       # Logs (gitignored)
└── docs/                       # Documentación adicional
```

---

## Licencia

MIT
