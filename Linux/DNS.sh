#!/bin/bash

# =========================
# MÓDULO DNS (BIND9)
# =========================

verificar_dns_app() {
    echo -e "\n${YELLOW}>> Estado DNS (BIND9)${NC}"
    if dpkg -l | grep -q bind9; then
        echo -e "${GREEN}✔ Instalado${NC}"
        systemctl is-active --quiet bind9 && echo -e "Estado: ${GREEN}ACTIVO${NC}" || echo -e "Estado: ${RED}INACTIVO${NC}"
        
        echo -e "\nVerificación de Sintaxis:"
        named-checkconf
        if [ $? -eq 0 ]; then echo -e "${GREEN}✔ Sintaxis Correcta${NC}"; else echo -e "${RED}✘ Error de Sintaxis${NC}"; fi
    else
        echo -e "${RED}✘ No instalado${NC}"
    fi
    pausa
}

instalar_dns() {
    echo -e "\n${YELLOW}>> Instalación DNS (BIND9)${NC}"
    echo -e "${CYAN}   Instalando BIND9 y utilidades silenciosamente...${NC}"
    
    apt-get update -y > /dev/null 2>&1
    apt-get install bind9 bind9utils bind9-doc dnsutils -y > /dev/null 2>&1

    if dpkg -l | grep -q bind9; then
        echo -e "${GREEN}✔ Instalación DNS completada.${NC}"
        
        # Configuración base para permitir consultas de la red local
        echo -e "${CYAN}   Aplicando configuración base (options)...${NC}"
        cat <<EOF > /etc/bind/named.conf.options
options {
        directory "/var/cache/bind";
        recursion yes;
        allow-query { any; };
        dnssec-validation auto;
        listen-on-v6 { any; };
};
EOF
    else
        echo -e "${RED}✘ Error instalando DNS.${NC}"
    fi
    pausa
}

agregar_dominio() {
    garantizar_ip_estatica

    echo -e "\n${YELLOW}>> Agregar Zona (Dominio)${NC}"
    read -rp " Nombre del dominio (ej. reprobados.com): " DOMINIO
    
    if ! validar_dominio "$DOMINIO"; then
        echo -e "${RED}Formato de dominio inválido.${NC}"
        pausa
        return
    fi

    echo -e " Configurando zona para: ${GREEN}$DOMINIO${NC} apuntando a ${GREEN}$SERVER_IP${NC}"
    
    ZONE_FILE="/etc/bind/db.$DOMINIO"

    # 1. Crear archivo de zona
    cat <<EOF > "$ZONE_FILE"
\$TTL    604800
@       IN      SOA     ns1.$DOMINIO. admin.$DOMINIO. (
                              2         ; Serial
                         604800         ; Refresh
                          86400         ; Retry
                        2419200         ; Expire
                         604800 )       ; Negative Cache TTL
;
@       IN      NS      ns1.$DOMINIO.
@       IN      A       $SERVER_IP
ns1     IN      A       $SERVER_IP
www     IN      CNAME   @
EOF

    # 2. Agregar referencia a named.conf.local (Evitar duplicados)
    if grep -q "zone \"$DOMINIO\"" /etc/bind/named.conf.local; then
        echo -e "${YELLOW} La zona ya existe en la configuración. Re-escrito el archivo de zona.${NC}"
    else
        cat <<EOF >> /etc/bind/named.conf.local

zone "$DOMINIO" {
    type master;
    file "$ZONE_FILE";
};
EOF
    fi

    # 3. Reiniciar servicio
    if named-checkconf; then
        systemctl restart bind9
        echo -e "${GREEN}✔ Zona $DOMINIO agregada correctamente.${NC}"
        echo -e "  - Registro A: $DOMINIO -> $SERVER_IP"
        echo -e "  - CNAME: www.$DOMINIO -> $SERVER_IP"
    else
        echo -e "${RED}✘ Error de sintaxis en BIND. Revise los logs.${NC}"
    fi
    pausa
}

eliminar_dominio() {
    echo -e "\n${YELLOW}>> Eliminar Zona (Dominio)${NC}"
    read -rp " Nombre del dominio a eliminar: " DOMINIO
    
    if [ -f "/etc/bind/db.$DOMINIO" ]; then
        rm "/etc/bind/db.$DOMINIO"
        echo -e "${GREEN}✔ Archivo de zona eliminado.${NC}"
    else
        echo -e "${YELLOW} Archivo de zona no encontrado.${NC}"
    fi

    if grep -q "zone \"$DOMINIO\"" /etc/bind/named.conf.local; then
        # Backup
        cp /etc/bind/named.conf.local /etc/bind/named.conf.local.bak
        # Eliminar las líneas que contienen el dominio y las 3 siguientes
        sed -i "/zone \"$DOMINIO\"/,/};/d" /etc/bind/named.conf.local
        
        systemctl restart bind9
        echo -e "${GREEN}✔ Referencia eliminada de named.conf.local.${NC}"
    else
        echo -e "${YELLOW} El dominio no estaba en el archivo de configuración.${NC}"
    fi
    pausa
}

prueba_resolucion() {
    echo -e "\n${YELLOW}>> Prueba de Resolución Local${NC}"
    read -rp " Ingrese dominio a probar (ej. www.reprobados.com): " DOM_TEST
    
    echo -e "${CYAN}Consultando servidor local (127.0.0.1)...${NC}"
    nslookup "$DOM_TEST" 127.0.0.1
    
    echo -e "\n${YELLOW}NOTA IMPORTANTE PARA EL CLIENTE:${NC}"
    echo " Para que esto funcione en el cliente Windows:"
    echo " 1. El cliente debe estar en red interna."
    echo " 2. El cliente debe recibir IP por DHCP de este servidor."
    echo " 3. Verifica en el cliente con 'ipconfig /all' que el Servidor DNS sea $SERVER_IP."
    echo " 4. Haz 'ping $DOM_TEST' en el cliente."
    pausa
}