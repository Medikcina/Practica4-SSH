#!/bin/bash

# =========================
# MÓDULO DHCP
# =========================

verificar_dhcp() {
    echo -e "\n${YELLOW}>> Estado DHCP (ISC-DHCP-SERVER)${NC}"
    if dpkg -l | grep -q isc-dhcp-server; then
        echo -e "${GREEN}✔ Instalado${NC}"
        systemctl is-active --quiet isc-dhcp-server && echo -e "Estado: ${GREEN}ACTIVO${NC}" || echo -e "Estado: ${RED}INACTIVO${NC}"
    else
        echo -e "${RED}✘ No instalado${NC}"
    fi
    pausa
}

instalar_dhcp() {
    echo -e "\n${YELLOW}>> Instalación DHCP${NC}"
    echo -e "${CYAN}   Instalando paquetes DHCP silenciosamente...${NC}"
    apt-get update -y > /dev/null 2>&1
    apt-get install isc-dhcp-server isc-dhcp-client -y > /dev/null 2>&1
    
    if dpkg -l | grep -q isc-dhcp-server; then
        echo -e "${GREEN}✔ Instalación DHCP completada.${NC}"
    else
        echo -e "${RED}✘ Error instalando DHCP.${NC}"
    fi
    pausa
}

configurar_dhcp() {
    garantizar_ip_estatica 

    echo -e "\n${YELLOW}>> Configuración del Ámbito DHCP${NC}"
    echo -e "La IP del servidor es: ${GREEN}$SERVER_IP${NC}. El rango debe coincidir con esta red."

    # Se asume red /24 basada en la IP del server
    SUBNET_PART=$(echo "$SERVER_IP" | cut -d. -f1-3)
    NETWORK_ID="$SUBNET_PART.0"

    read -rp " Nombre del ambito: " SCOPE_NAME

    while true; do
        read -rp " IP inicial del rango ($SUBNET_PART.X): " IP_INI
        validar_ip "$IP_INI" || continue
        if [[ "$IP_INI" != $SUBNET_PART* ]]; then
            echo -e "${RED}Error: La IP debe comenzar con $SUBNET_PART${NC}"
            continue
        fi
        break
    done

    while true; do
        read -rp " IP final del rango   ($SUBNET_PART.X): " IP_FIN
        validar_ip "$IP_FIN" || continue
        if [[ "$IP_FIN" != $SUBNET_PART* ]]; then
            echo -e "${RED}Error: La IP debe comenzar con $SUBNET_PART${NC}"
            continue
        fi
        break
    done

    # Gateway = Server IP por defecto
    GATEWAY="$SERVER_IP"
    read -rp " Gateway (Enter para usar $SERVER_IP): " INPUT_GW
    [[ -n "$INPUT_GW" ]] && GATEWAY="$INPUT_GW"

    # DNS = Server IP (Ya que instalaremos DNS aquí)
    DNS_SRV="$SERVER_IP"
    read -rp " DNS Server (Enter para usar $SERVER_IP): " INPUT_DNS
    [[ -n "$INPUT_DNS" ]] && DNS_SRV="$INPUT_DNS"

    cat <<EOF > /etc/dhcp/dhcpd.conf
authoritative;
default-lease-time 600;
max-lease-time 7200;

subnet $NETWORK_ID netmask 255.255.255.0 {
  range $IP_INI $IP_FIN;
  option routers $GATEWAY;
  option domain-name-servers $DNS_SRV;
}
EOF
    
    # Configurar interfaz por defecto
    sed -i 's/INTERFACESv4=""/INTERFACESv4="'$LAN_IFACE'"/g' /etc/default/isc-dhcp-server 2>/dev/null
    echo 'INTERFACESv4="'$LAN_IFACE'"' > /etc/default/isc-dhcp-server

    systemctl restart isc-dhcp-server
    echo -e "${GREEN}✔ DHCP Configurado y Reiniciado.${NC}"
    pausa
}