#!/bin/bash

# =========================
# COLORES
# =========================
RED='\033[0;31m'
GREEN='\033[0;32m'
CYAN='\033[0;36m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo -e "${CYAN}==========================================${NC}"
echo -e "${CYAN}      CONFIGURACIÓN DE SERVIDOR SSH       ${NC}"
echo -e "${CYAN}==========================================${NC}"

# 1. Verificar Root
if [ "$EUID" -ne 0 ]; then
  echo -e "${RED}✘ Por favor, ejecuta este script como root (ej. sudo ./setup-ssh.sh)${NC}"
  exit 1
fi

# 2. Instalar OpenSSH Server
echo -e "\n${YELLOW}>> Verificando instalación de OpenSSH Server...${NC}"
if ! dpkg -l | grep -q openssh-server; then
    echo -e "${CYAN} Instalando openssh-server...${NC}"
    apt-get update -y > /dev/null 2>&1
    apt-get install openssh-server -y > /dev/null 2>&1
    echo -e "${GREEN}✔ OpenSSH Server instalado correctamente.${NC}"
else
    echo -e "${GREEN}✔ OpenSSH Server ya estaba instalado.${NC}"
fi

# 3. Habilitar y arrancar el servicio
echo -e "\n${YELLOW}>> Configurando el servicio SSH...${NC}"
systemctl enable ssh > /dev/null 2>&1
systemctl start ssh
if systemctl is-active --quiet ssh; then
    echo -e "${GREEN}✔ Servicio SSH activo y configurado para arranque automático.${NC}"
else
    echo -e "${RED}✘ Error al arrancar el servicio SSH.${NC}"
fi

# 4. Configurar Firewall (UFW) si está instalado y activo
if command -v ufw > /dev/null 2>&1; then
    if ufw status | grep -q "Status: active"; then
        echo -e "\n${YELLOW}>> Configurando Firewall (UFW)...${NC}"
        ufw allow ssh > /dev/null 2>&1
        echo -e "${GREEN}✔ Puerto 22 (SSH) permitido en el firewall.${NC}"
    fi
fi

# 5. Mostrar la IP para la conexión
echo -e "\n${YELLOW}>> Información de Conexión${NC}"
# Extrae la primera IP válida que no sea la de localhost (127.0.0.1)
IP_ACTUAL=$(ip -4 addr show | grep -oP '(?<=inet\s)\d+(\.\d+){3}' | grep -v '127.0.0.1' | head -n1)

echo -e "${CYAN}Tu servidor está listo para recibir conexiones.${NC}"
echo -e "Desde tu máquina cliente, abre la terminal y ejecuta:"
echo -e "${GREEN}ssh tu_usuario@$IP_ACTUAL${NC}"
echo -e "\n${CYAN}Nota:${NC} Cambia 'tu_usuario' por tu nombre de usuario real (no root) en este servidor Debian."
echo -e "${CYAN}==========================================${NC}"