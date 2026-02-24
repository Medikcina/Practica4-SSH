# ---------------------------------------------------
# SCRIPT PARA INSTALAR Y CONFIGURAR OPENSSH SERVER
# ---------------------------------------------------

# 1. Verificar si se ejecuta como Administrador
$identidad = [Security.Principal.WindowsIdentity]::GetCurrent()
$principal = New-Object Security.Principal.WindowsPrincipal($identidad)
if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Write-Host "[ERROR] Debes ejecutar este script como ADMINISTRADOR." -ForegroundColor Red
    Start-Sleep -Seconds 5
    exit
}

Write-Host "--- INSTALACION DE OPENSSH SERVER ---" -ForegroundColor Cyan

# 2. Instalar OpenSSH Server
Write-Host "[INFO] Verificando estado de OpenSSH Server..." -ForegroundColor Yellow
$sshInstalado = Get-WindowsCapability -Online | Where-Object Name -like 'OpenSSH.Server*'

if ($sshInstalado.State -ne 'Installed') {
    Write-Host "[INFO] Instalando OpenSSH Server. Esto puede tomar un momento..." -ForegroundColor Yellow
    Add-WindowsCapability -Online -Name OpenSSH.Server~~~~0.0.1.0
    Write-Host "[OK] OpenSSH Server instalado correctamente." -ForegroundColor Green
} else {
    Write-Host "[OK] OpenSSH Server ya estaba instalado." -ForegroundColor Green
}

# 3. Iniciar el servicio y configurarlo para que arranque automáticamente
Write-Host "[INFO] Configurando el servicio SSH (sshd)..." -ForegroundColor Yellow
Start-Service sshd
Set-Service -Name sshd -StartupType 'Automatic'
Write-Host "[OK] Servicio sshd iniciado y configurado en automatico." -ForegroundColor Green

# 4. Verificar y habilitar la regla del Firewall para el puerto 22
Write-Host "[INFO] Verificando reglas del Firewall para el puerto 22..." -ForegroundColor Yellow
if (-not (Get-NetFirewallRule -Name "OpenSSH-Server-In-TCP" -ErrorAction SilentlyContinue)) {
    New-NetFirewallRule -Name 'OpenSSH-Server-In-TCP' -DisplayName 'OpenSSH Server (sshd)' -Enabled True -Direction Inbound -Protocol TCP -Action Allow -LocalPort 22
    Write-Host "[OK] Regla de Firewall creada y habilitada." -ForegroundColor Green
} else {
    Set-NetFirewallRule -Name "OpenSSH-Server-In-TCP" -Enabled True
    Write-Host "[OK] La regla de Firewall ya existia y esta habilitada." -ForegroundColor Green
}

# Mostrar la IP del servidor para que el usuario sepa a dónde conectarse
$ip = (Get-NetIPAddress -AddressFamily IPv4 | Where-Object InterfaceAlias -notmatch 'Loopback').IPAddress -join ", "
Write-Host "`n[OK] ¡Todo listo! Puedes conectarte desde tu Windows 10." -ForegroundColor Green
Write-Host "Usa el siguiente comando en el CMD o PowerShell de tu Windows 10:" -ForegroundColor Cyan
Write-Host "ssh Administrador@$ip" -ForegroundColor White

Write-Host "`nPresiona Enter para salir..."
Read-Host