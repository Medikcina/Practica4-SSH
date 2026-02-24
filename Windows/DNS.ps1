# ---------------------------------------------------
# MODULO DNS
# ---------------------------------------------------

function Instalar-DNS {
    Clear-Host
    Log-Aviso "--- INSTALACION DE DNS ---"
    Log-Aviso "Instalando el rol de DNS y sus herramientas..."
    
    # Instalacion limpia y nativa (No pide reinicio en un server limpio)
    Install-WindowsFeature -Name DNS -IncludeManagementTools | Out-Null
    
    # Le decimos a PowerShell que reconozca los comandos en este milisegundo
    Import-Module DnsServer -ErrorAction SilentlyContinue
    
    # Aseguramos que el motor este encendido
    Start-Service DNS -ErrorAction SilentlyContinue
    
    Log-Exito "DNS Instalado y corriendo al 100% sin necesidad de reiniciar."
    Read-Host "Enter para continuar..."
}

function Agregar-Dominio-DNS {
    Log-Aviso "--- GESTOR ABC: AGREGAR DOMINIO ---"
    $dominio = Read-Host "Nombre del dominio (ej. reprobados.com)"
    if (Get-DnsServerZone -Name $dominio -ErrorAction SilentlyContinue) { Log-Aviso "Ya existe."; return }

    $ip = Pedir-IP-Segura "IP para este dominio"
    Add-DnsServerPrimaryZone -Name $dominio -ZoneFile "$dominio.dns"
    Add-DnsServerResourceRecordA -Name "@" -ZoneName $dominio -IPv4Address $ip
    Add-DnsServerResourceRecordA -Name "ns1" -ZoneName $dominio -IPv4Address $ip
    Add-DnsServerResourceRecordCName -Name "www" -HostNameAlias "$dominio." -ZoneName $dominio
    Log-Exito "Dominio y registros creados."
    Read-Host "Enter..."
}

function Eliminar-Dominio-DNS {
    Log-Aviso "--- GESTOR ABC: ELIMINAR DOMINIO ---"
    
    # Listamos los dominios primero para que veas que puedes borrar
    $zonas = Get-DnsServerZone | Where-Object { $_.IsAutoCreated -eq $false -and $_.ZoneName -ne "TrustAnchors" }
    
    if (-not $zonas) { 
        Log-Aviso "No hay dominios activos para eliminar."
        Read-Host "Enter para continuar..."
        return 
    }
    
    Log-Aviso "Dominios disponibles:"
    foreach ($z in $zonas) { Write-Host "- $($z.ZoneName)" -ForegroundColor White }
    
    $dominio = Read-Host "`nIngresa el nombre exacto del dominio a eliminar (ej. reprobados.com)"
    if ($dominio -eq "") { return }

    if (Get-DnsServerZone -Name $dominio -ErrorAction SilentlyContinue) {
        Remove-DnsServerZone -Name $dominio -Force
        Log-Exito "Dominio $dominio y todos sus registros fueron eliminados."
    } else {
        Log-Error "Ese dominio no existe en el servidor."
    }
    Read-Host "Enter para continuar..."
}

function Listar-Dominios-DNS {
    Log-Aviso "--- DOMINIOS ACTIVOS ---"
    $zonas = Get-DnsServerZone | Where-Object { $_.IsAutoCreated -eq $false -and $_.ZoneName -ne "TrustAnchors" }
    foreach ($z in $zonas) {
        $record = Get-DnsServerResourceRecord -ZoneName $z.ZoneName -RRType A | Where-Object { $_.HostName -eq "@" } | Select-Object -First 1
        $ip = if ($record) { $record.RecordData.IPv4Address } else { "Sin IP" }
        Write-Host "$($z.ZoneName) -> $ip"
    }
    Read-Host "Enter para continuar..."
}

function SubMenu-DNS {
    while ($true) {
        Clear-Host
        Write-Host "--- SUBMENU DNS ---" -ForegroundColor Green
        Write-Host "1. Instalar DNS`n2. Agregar Dominio`n3. Listar Dominios`n4. Eliminar Dominio`n5. Desinstalar`n6. Volver"
        $op = Read-Host "Opcion"
        switch ($op) {
            "1" { Instalar-DNS }
            "2" { Agregar-Dominio-DNS }
            "3" { Listar-Dominios-DNS }
            "4" { Eliminar-Dominio-DNS }
            "5" { Uninstall-WindowsFeature DNS -Remove; Log-Exito "Desinstalado."; Read-Host "Enter..." }
            "6" { return }
        }
    }
}