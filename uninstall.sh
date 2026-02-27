#!/bin/bash
#
# ╔══════════════════════════════════════════════════════════════════╗
# ║        PTERODACTYL PANEL + WINGS - DESINSTALADOR                ║
# ║                    Para Ubuntu 20.04 / 22.04                   ║
# ╚══════════════════════════════════════════════════════════════════╝
#
set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BOLD='\033[1m'
NC='\033[0m'

if [[ $EUID -ne 0 ]]; then
    echo -e "${RED}Execute como root: sudo bash uninstall.sh${NC}"
    exit 1
fi

echo -e "${RED}${BOLD}"
echo "  ╔══════════════════════════════════════════════════════════╗"
echo "  ║    ATENÇÃO: Isso vai remover TUDO do Pterodactyl!       ║"
echo "  ║    Todos os servidores e dados serão PERDIDOS!           ║"
echo "  ╚══════════════════════════════════════════════════════════╝"
echo -e "${NC}"

read -rp "$(echo -e "${YELLOW}Tem certeza? Digite 'SIM REMOVER' para confirmar: ${NC}")" CONFIRM
if [[ "$CONFIRM" != "SIM REMOVER" ]]; then
    echo -e "${GREEN}Desinstalação cancelada.${NC}"
    exit 0
fi

echo -e "${YELLOW}Removendo Pterodactyl...${NC}"

# Parar serviços
systemctl stop wings 2>/dev/null || true
systemctl stop pteroq 2>/dev/null || true
systemctl disable wings 2>/dev/null || true
systemctl disable pteroq 2>/dev/null || true

# Remover serviços
rm -f /etc/systemd/system/wings.service
rm -f /etc/systemd/system/pteroq.service
systemctl daemon-reload

# Remover Wings
rm -f /usr/local/bin/wings
rm -rf /etc/pterodactyl
rm -rf /var/lib/pterodactyl

# Remover Painel
rm -rf /var/www/pterodactyl

# Remover config do Nginx
rm -f /etc/nginx/sites-available/pterodactyl.conf
rm -f /etc/nginx/sites-enabled/pterodactyl.conf
systemctl restart nginx 2>/dev/null || true

# Remover banco de dados
mysql -u root -e "DROP DATABASE IF EXISTS panel; DROP USER IF EXISTS 'pterodactyl'@'%';" 2>/dev/null || true

# Remover crontab
crontab -l 2>/dev/null | grep -v "pterodactyl" | crontab - 2>/dev/null || true

# Remover credenciais
rm -f /root/pterodactyl-credentials.txt

echo -e "${GREEN}Pterodactyl removido com sucesso!${NC}"
echo -e "${YELLOW}Nota: Docker, PHP, MariaDB, Nginx e Redis NÃO foram removidos.${NC}"
