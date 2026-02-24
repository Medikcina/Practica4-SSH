#!/bin/bash

# =========================
# COLORES (Estilo Visual)
# =========================
RED='\033[0;31m'
GREEN='\033[0;32m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
YELLOW='\033[1;33m'
NC='\033[0m' # Sin color

INET_IFACE="enp0s3"
LAN_IFACE="enp0s8" # Unificamos nombre para DHCP y DNS

# =========================
# FUNCIONES AUXILIARES
# =========================

pausa() {
    echo ""
    echo -e "${CYAN}----------------------------------------${NC}"
    read -rp " Presione [ENTER] para volver al menú..." dummy
}

header() {
    clear
    echo -e "${BLUE}==========================================${NC}"
    echo -e "${BLUE}|     ${YELLOW}ADMINISTRADOR DE SERVICIOS DE RED${BLUE}    |${NC}"
    echo -e "${BLUE}|          ${YELLOW}(DHCP + DNS BIND9)${BLUE}            |${NC}"
    echo -e "${BLUE}==========================================${NC}"
    
    # Obtener IP actual para mostrarla
    CURRENT_IP=$(ip -4 addr show $LAN_IFACE | grep -oP '(?<=inet\s)\d+(\.\d+){3}' | head -n1)
    if [[ -z "$CURRENT_IP" ]]; then CURRENT_IP="${RED}Sin Asignar${NC}"; else CURRENT_IP="${GREEN}$CURRENT_IP${NC}"; fi
    
    echo -e "${CYAN} Interfaz WAN:${NC} $INET_IFACE"
    echo -e "${CYAN} Interfaz LAN:${NC} $LAN_IFACE (IP: $CURRENT_IP)"
    echo -e "${BLUE}------------------------------------------${NC}"
}

# =========================
# VALIDACIONES Y LÓGICA
# =========================

validar_ip() {
    [[ $1 =~ ^((25[0-5]|2[0-4][0-9]|[01]?[0-9][0-9]?)\.){3}(25[0-5]|2[0-4][0-9]|[01]?[0-9][0-9]?)$ ]]
}

validar_dominio() {
    # Regex simple para dominios
    [[ $1 =~ ^([a-zA-Z0-9]((-|[a-zA-Z0-9])*[a-zA-Z0-9])?\.)+[a-zA-Z]{2,}$ ]]
}

ip_a_entero() {
    IFS=. read -r a b c d <<< "$1"
    echo $((a<<24 | b<<16 | c<<8 | d))
}

entero_a_ip() {
    echo "$(( ($1>>24)&255 )).$(( ($1>>16)&255 )).$(( ($1>>8)&255 )).$(( $1&255 ))"
}

rango_prohibido() {
    local ip_check="$1"
    if [[ "$ip_check" == "0.0.0.0" ]] || \
       [[ "$ip_check" == "127.0.0.0" ]] || \
       [[ "$ip_check" == "255.255.255.255" ]]; then
        return 0
    fi
    return 1
}

garantizar_ip_estatica() {
    echo -e "\n${YELLOW}>> Verificando IP del Servidor...${NC}"
    CURRENT_IP=$(ip -4 addr show $LAN_IFACE | grep -oP '(?<=inet\s)\d+(\.\d+){3}' | head -n1)
    
    if [[ -n "$CURRENT_IP" ]]; then
        echo -e "${GREEN} El servidor ya tiene la IP estática: $CURRENT_IP${NC}"
        SERVER_IP="$CURRENT_IP"
        return 0
    fi

    echo -e "${RED} El servidor NO tiene una IP estática configurada en $LAN_IFACE.${NC}"
    echo -e "${YELLOW}Es necesario configurar una IP para continuar.${NC}"
    echo ""
    
    while true; do
        read -rp " Ingrese IP estática para este servidor (ej. 192.168.100.1): " NEW_IP
        validar_ip "$NEW_IP" || { echo -e "${RED}IP inválida${NC}"; continue; }
        rango_prohibido "$NEW_IP" && { echo -e "${RED}IP prohibida${NC}"; continue; }
        break
    done
    
    SERVER_IP="$NEW_IP"
    
    # Configurar al vuelo
    echo -e "${CYAN} Asignando IP temporalmente para la sesión...${NC}"
    ip addr flush dev $LAN_IFACE
    ip addr add "$SERVER_IP/24" dev $LAN_IFACE
    ip link set $LAN_IFACE up
    
    # Persistencia básica (opcional, para asegurar reinicios)
    if ! grep -q "address $SERVER_IP" /etc/network/interfaces; then
        cat <<EOF > /etc/network/interfaces
auto lo
iface lo inet loopback

auto $INET_IFACE
iface $INET_IFACE inet dhcp

auto $LAN_IFACE
iface $LAN_IFACE inet static
address $SERVER_IP
netmask 255.255.255.0
EOF
        echo -e "${GREEN} Configuración de red guardada en /etc/network/interfaces${NC}"
        systemctl restart networking
    fi
}