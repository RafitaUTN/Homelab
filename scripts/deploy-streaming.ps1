# deploy-streaming.ps1
# Despliega los servicios Threadfin + Jellyfin en la VM homelab
# Ejecutar desde PowerShell como administrador (o al menos con acceso a Vagrant)

$ErrorActionPreference = "Stop"
$VM_IP = "192.168.10.100"
$PROJECT_DIR = "C:\Users\rafad\Music\Red_segura\homelab"

Write-Host "=== Despliegue de Streaming IPTV ===" -ForegroundColor Cyan
Write-Host ""

# 1. Verificar que la M3U existe
$m3uDest = Join-Path $PROJECT_DIR "configs\threadfin\tv.m3u8"
if (-not (Test-Path $m3uDest)) {
    $m3uSource = "d:\Descargas\tv.m3u8"
    if (Test-Path $m3uSource) {
        Write-Host "[*] Copiando M3U a configs/threadfin/..." -ForegroundColor Yellow
        Copy-Item -LiteralPath $m3uSource -Destination $m3uDest -Force
    } else {
        Write-Host "[!] No se encontró el archivo M3U en d:\Descargas\tv.m3u8" -ForegroundColor Red
        Write-Host "    Copia manual al archivo: $m3uDest"
    }
}

# 2. Verificar que Vagrant está disponible
$vagrantPath = Get-Command vagrant -ErrorAction SilentlyContinue
if (-not $vagrantPath) {
    Write-Host "[!] Vagrant no encontrado. Los archivos están actualizados localmente." -ForegroundColor Yellow
    Write-Host "    Para desplegar manualmente en la VM:"
    Write-Host "    1. vagrant ssh"
    Write-Host "    2. cd /opt/homelab"
    Write-Host "    3. sudo cp /vagrant/docker-compose.yml ."
    Write-Host "    4. sudo cp -r /vagrant/configs/* ./configs/"
    Write-Host "    5. sudo docker compose down && sudo docker compose up -d"
    exit 0
}

# 3. Detectar si la VM está corriendo
$vmStatus = & vagrant status --machine-readable 2>$null | Select-String "state,running"
if (-not $vmStatus) {
    Write-Host "[*] La VM no está corriendo. Ejecutando vagrant up..." -ForegroundColor Yellow
    & vagrant up
} else {
    Write-Host "[*] VM está corriendo. Actualizando servicios..." -ForegroundColor Green
    # Sincronizar archivos vía rsync (Vagrant synced folder)
    & vagrant rsync
    
    # Ejecutar provision del paso 05 (services) para redeploy
    Write-Host "[*] Re-desplegando servicios..." -ForegroundColor Yellow
    & vagrant provision --provision-with 05-services
}

Write-Host ""
Write-Host "=== Despliegue completado ===" -ForegroundColor Cyan
Write-Host ""
Write-Host "Ahora debes configurar NPM y los servicios:"
Write-Host "  1. NPM:     ssh vagrant@192.168.10.100 'bash /vagrant/scripts/add-streaming-proxies.sh'"
Write-Host "  2. Threadfin: http://192.168.10.100:34400 (config playlist con /home/threadfin/data/playlists/tv.m3u8)"
Write-Host "  3. Jellyfin:  http://192.168.10.100:8096 (wizard inicial + agregar IPTV URL de Threadfin)"
Write-Host ""
Write-Host "Ver estado: ssh vagrant@192.168.10.100 'docker ps | findstr -E \"threadfin|jellyfin\"'"
