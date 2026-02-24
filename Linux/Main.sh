#!/bin/bash

# =========================
# IMPORTAR MÓDULOS
# =========================
# Verificamos que los archivos existan antes de importarlos
for file in utilidades.sh dhcp.sh dns.sh; do
    if [ -f "./$file" ]; then
        source "./$file"
    else
        echo -e "\033[0;31m[ERROR] No se encuentra el archivo $file. Asegúrate de que todos los scripts estén en la misma carpeta.\033[0m"
        exit 1
    fi
done

# =========================
# VERIFICAR ROOT
# =========================
if [ "$EUID" -ne 0 ]; then
  echo -e "${RED}Por favor, ejecuta este script como root (sudo ./main.sh)${NC}"
  exit 1
fi

# =========================
# MENU PRINCIPAL
# =========================

while true; do
    header
    echo -e " ${YELLOW}SECCIÓN DHCP:${NC}"
    echo -e "   1) Verificar instalación DHCP"
    echo -e "   2) Instalar DHCP (Silencioso)"
    echo -e "   3) Configurar DHCP y Red (Wizard)"
    echo ""
    echo -e " ${YELLOW}SECCIÓN DNS (BIND9):${NC}"
    echo -e "   4) Verificar instalación DNS"
    echo -e "   5) Instalar DNS (Silencioso)"
    echo -e "   6) Agregar Nuevo Dominio (Zona)"
    echo -e "   7) Eliminar Dominio"
    echo -e "   8) Prueba de Resolución"
    echo ""
    echo -e "   ${RED}9) Salir${NC}"
    echo -e "${BLUE}==========================================${NC}"
    read -rp " Opción > " OPCION

    case $OPCION in
        1) verificar_dhcp ;;
        2) instalar_dhcp ;;
        3) configurar_dhcp ;;
        
        4) verificar_dns_app ;;
        5) instalar_dns ;;
        6) agregar_dominio ;;
        7) eliminar_dominio ;;
        8) prueba_resolucion ;;
        
        9) echo -e "\n${CYAN}Saliendo...${NC}"; exit 0 ;;
        *) echo -e "${RED}Opción inválida.${NC}"; sleep 1 ;;
    esac
done