# ---------------------------------------------------
# GESTOR UNIFICADO PRINCIPAL
# ---------------------------------------------------

# Importar los modulos en orden 
. .\Utilidades.ps1
. .\DHCP.ps1
. .\DNS.ps1

# Verificacion de seguridad inicial
Verificar-Admin

# Bucle del Menu Principal
while ($true) {
    Clear-Host
    Write-Host "--- GESTOR UNIFICADO (WINDOWS SERVER) ---" -ForegroundColor Cyan
    Write-Host "1. DHCP`n2. DNS`n3. Estado`n4. Estado del Sistema`n5. Salir"
    $op = Read-Host "Opcion"
    switch ($op) {
        "1" { SubMenu-DHCP }
        "2" { SubMenu-DNS }
        "3" { Verificar-Estado-Servicio }
        "4" { Mostrar-Estado-Sistema }
        "5" { exit }
    }
}
