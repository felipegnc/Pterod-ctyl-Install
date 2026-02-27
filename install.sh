#!/bin/bash
#
# ╔══════════════════════════════════════════════════════════════════╗
# ║          PTERODACTYL PANEL + WINGS - INSTALADOR AUTOMÁTICO     ║
# ║                    Para Ubuntu 20.04 / 22.04                   ║
# ║                                                                ║
# ║  Autor: joseph Felipe                                          ║
# ║  GitHub: github.com/josephfelipe                               ║
# ╚══════════════════════════════════════════════════════════════════╝
#
set -e

# ========================== CORES ==========================
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
BOLD='\033[1m'
NC='\033[0m'

# ========================== FUNÇÕES ==========================

banner() {
    clear
    echo -e "${CYAN}"
    echo "  ╔══════════════════════════════════════════════════════════╗"
    echo "  ║       🦖 PTERODACTYL - INSTALADOR AUTOMÁTICO 🦖        ║"
    echo "  ║                Panel + Wings (v1.12.x)                  ║"
    echo "  ╚══════════════════════════════════════════════════════════╝"
    echo -e "${NC}"
}

log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[✔]${NC} $1"
}

log_warn() {
    echo -e "${YELLOW}[!]${NC} $1"
}

log_error() {
    echo -e "${RED}[✘]${NC} $1"
}

check_root() {
    if [[ $EUID -ne 0 ]]; then
        log_error "Este script precisa ser executado como root!"
        echo -e "Use: ${BOLD}sudo bash install.sh${NC}"
        exit 1
    fi
}

check_os() {
    if ! grep -qi "ubuntu" /etc/os-release; then
        log_error "Este script suporta apenas Ubuntu 20.04 / 22.04"
        exit 1
    fi
    OS_VERSION=$(grep VERSION_ID /etc/os-release | cut -d '"' -f 2)
    if [[ "$OS_VERSION" != "20.04" && "$OS_VERSION" != "22.04" ]]; then
        log_warn "Versão do Ubuntu: $OS_VERSION (recomendado: 20.04 ou 22.04)"
    fi
    log_success "Sistema operacional: Ubuntu $OS_VERSION"
}

get_user_input() {
    banner
    echo -e "${BOLD}Configure a instalação:${NC}\n"

    # Domínio ou IP
    while true; do
        read -rp "$(echo -e "${CYAN}Domínio ou IP do servidor${NC} (ex: painel.exemplo.com): ")" FQDN
        if [[ -n "$FQDN" ]]; then
            break
        fi
        log_error "O domínio/IP não pode ficar vazio."
    done

    # SSL
    USE_SSL="false"
    if [[ "$FQDN" != *"."*"."* ]] || [[ "$FQDN" =~ ^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
        log_warn "Parece ser um IP. SSL será desabilitado."
        PROTOCOL="http"
    else
        read -rp "$(echo -e "${CYAN}Deseja configurar SSL (HTTPS)?${NC} [S/n]: ")" SSL_CHOICE
        SSL_CHOICE=${SSL_CHOICE:-S}
        if [[ "$SSL_CHOICE" =~ ^[Ss]$ ]]; then
            USE_SSL="true"
            PROTOCOL="https"
        else
            PROTOCOL="http"
        fi
    fi

    # Email
    while true; do
        read -rp "$(echo -e "${CYAN}Email do administrador${NC}: ")" ADMIN_EMAIL
        if [[ "$ADMIN_EMAIL" =~ ^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$ ]]; then
            break
        fi
        log_error "Email inválido. Tente novamente."
    done

    # Usuário admin
    read -rp "$(echo -e "${CYAN}Nome de usuário do admin${NC} [admin]: ")" ADMIN_USER
    ADMIN_USER=${ADMIN_USER:-admin}

    read -rp "$(echo -e "${CYAN}Primeiro nome${NC}: ")" ADMIN_FIRST
    ADMIN_FIRST=${ADMIN_FIRST:-Admin}

    read -rp "$(echo -e "${CYAN}Sobrenome${NC}: ")" ADMIN_LAST
    ADMIN_LAST=${ADMIN_LAST:-User}

    # Senha
    while true; do
        read -srp "$(echo -e "${CYAN}Senha do admin${NC} (mín. 8 caracteres): ")" ADMIN_PASS
        echo
        if [[ ${#ADMIN_PASS} -ge 8 ]]; then
            break
        fi
        log_error "A senha deve ter pelo menos 8 caracteres."
    done

    # Senha do banco de dados
    DB_PASS=$(openssl rand -base64 24 | tr -dc 'a-zA-Z0-9' | head -c 20)

    # Timezone
    read -rp "$(echo -e "${CYAN}Timezone${NC} [America/Sao_Paulo]: ")" TIMEZONE
    TIMEZONE=${TIMEZONE:-America/Sao_Paulo}

    # O que instalar
    echo ""
    echo -e "${BOLD}O que deseja instalar?${NC}"
    echo -e "  ${GREEN}1)${NC} Painel + Wings (recomendado para servidor único)"
    echo -e "  ${GREEN}2)${NC} Apenas o Painel"
    echo -e "  ${GREEN}3)${NC} Apenas o Wings"
    read -rp "$(echo -e "${CYAN}Escolha${NC} [1]: ")" INSTALL_CHOICE
    INSTALL_CHOICE=${INSTALL_CHOICE:-1}

    echo ""
    echo -e "${BOLD}═══════════════════ RESUMO ═══════════════════${NC}"
    echo -e "  Domínio/FQDN:  ${GREEN}$FQDN${NC}"
    echo -e "  URL:           ${GREEN}${PROTOCOL}://${FQDN}${NC}"
    echo -e "  SSL:           ${GREEN}$USE_SSL${NC}"
    echo -e "  Email:         ${GREEN}$ADMIN_EMAIL${NC}"
    echo -e "  Usuário:       ${GREEN}$ADMIN_USER${NC}"
    echo -e "  Nome:          ${GREEN}$ADMIN_FIRST $ADMIN_LAST${NC}"
    echo -e "  Timezone:      ${GREEN}$TIMEZONE${NC}"
    echo -e "  Instalação:    ${GREEN}$(case $INSTALL_CHOICE in 1) echo "Painel + Wings";; 2) echo "Apenas Painel";; 3) echo "Apenas Wings";; esac)${NC}"
    echo -e "${BOLD}═══════════════════════════════════════════════${NC}"
    echo ""
    read -rp "$(echo -e "${YELLOW}Confirma? [S/n]:${NC} ")" CONFIRM
    CONFIRM=${CONFIRM:-S}
    if [[ ! "$CONFIRM" =~ ^[Ss]$ ]]; then
        log_error "Instalação cancelada."
        exit 0
    fi
}

# ========================== INSTALAÇÃO DAS DEPENDÊNCIAS ==========================

install_dependencies() {
    log_info "Atualizando sistema..."
    export DEBIAN_FRONTEND=noninteractive

    # Desabilitar prompts do needrestart
    if [ -f /etc/needrestart/needrestart.conf ]; then
        sed -i "s/#\$nrconf{restart} = 'i';/\$nrconf{restart} = 'a';/" /etc/needrestart/needrestart.conf 2>/dev/null || true
    fi

    apt update -y && apt upgrade -y
    log_success "Sistema atualizado"

    log_info "Instalando dependências básicas..."
    apt install -y software-properties-common curl apt-transport-https ca-certificates gnupg tar unzip git
    log_success "Dependências básicas instaladas"

    # PHP
    log_info "Adicionando repositório PHP..."
    add-apt-repository -y ppa:ondrej/php
    log_success "Repositório PHP adicionado"

    # MariaDB
    log_info "Adicionando repositório MariaDB..."
    curl -sS https://downloads.mariadb.com/MariaDB/mariadb_repo_setup | bash
    log_success "Repositório MariaDB adicionado"

    # Redis
    log_info "Adicionando repositório Redis..."
    curl -fsSL https://packages.redis.io/gpg | gpg --dearmor -o /usr/share/keyrings/redis-archive-keyring.gpg --yes
    echo "deb [signed-by=/usr/share/keyrings/redis-archive-keyring.gpg] https://packages.redis.io/deb $(lsb_release -cs) main" | tee /etc/apt/sources.list.d/redis.list
    log_success "Repositório Redis adicionado"

    apt update -y

    # Instalar PHP 8.3 e extensões
    log_info "Instalando PHP 8.3..."
    apt install -y php8.3 php8.3-{common,cli,gd,mysql,mbstring,bcmath,xml,fpm,curl,zip,intl}
    update-alternatives --set php /usr/bin/php8.3 2>/dev/null || true
    log_success "PHP 8.3 instalado"

    # MariaDB
    log_info "Instalando MariaDB..."
    apt install -y mariadb-server
    systemctl start mariadb
    systemctl enable mariadb
    log_success "MariaDB instalado"

    # Nginx
    log_info "Instalando Nginx..."
    apt install -y nginx
    log_success "Nginx instalado"

    # Redis
    log_info "Instalando Redis..."
    apt install -y redis-server
    systemctl start redis-server
    systemctl enable redis-server
    log_success "Redis instalado"

    # Composer
    log_info "Instalando Composer..."
    curl -sS https://getcomposer.org/installer | php -- --install-dir=/usr/local/bin --filename=composer
    log_success "Composer instalado"

    log_success "Todas as dependências foram instaladas!"
}

# ========================== BANCO DE DADOS ==========================

setup_database() {
    log_info "Configurando banco de dados..."

    mysql -u root <<EOF
CREATE DATABASE IF NOT EXISTS panel;
CREATE USER IF NOT EXISTS 'pterodactyl'@'%' IDENTIFIED BY '${DB_PASS}';
GRANT ALL PRIVILEGES ON panel.* TO 'pterodactyl'@'%' WITH GRANT OPTION;
FLUSH PRIVILEGES;
EOF

    log_success "Banco de dados configurado"
}

# ========================== PAINEL ==========================

install_panel() {
    log_info "Instalando Pterodactyl Panel..."

    mkdir -p /var/www/pterodactyl
    cd /var/www/pterodactyl

    # Baixar painel
    curl -Lo panel.tar.gz https://github.com/pterodactyl/panel/releases/latest/download/panel.tar.gz
    tar -xzvf panel.tar.gz
    chmod -R 755 storage/* bootstrap/cache/
    log_success "Arquivos do painel baixados"

    # Configurar .env
    cp .env.example .env

    COMPOSER_ALLOW_SUPERUSER=1 composer install --no-dev --optimize-autoloader --no-interaction
    php artisan key:generate --force
    log_success "Dependências do Composer instaladas"

    # Configurar ambiente
    php artisan p:environment:setup \
        --author="$ADMIN_EMAIL" \
        --url="${PROTOCOL}://${FQDN}" \
        --timezone="$TIMEZONE" \
        --cache=redis \
        --session=redis \
        --queue=redis \
        --redis-host=127.0.0.1 \
        --redis-pass= \
        --redis-port=6379 \
        --settings-ui=true \
        --telemetry=false \
        --no-interaction

    # Configurar banco de dados no .env
    sed -i "s/DB_HOST=.*/DB_HOST=127.0.0.1/" .env
    sed -i "s/DB_PORT=.*/DB_PORT=3306/" .env
    sed -i "s/DB_DATABASE=.*/DB_DATABASE=panel/" .env
    sed -i "s/DB_USERNAME=.*/DB_USERNAME=pterodactyl/" .env
    sed -i "s/DB_PASSWORD=.*/DB_PASSWORD=${DB_PASS}/" .env

    # Desabilitar reCAPTCHA
    echo "RECAPTCHA_ENABLED=false" >> .env

    log_success "Ambiente configurado"

    # Migrar banco
    php artisan migrate --seed --force
    log_success "Banco de dados migrado"

    # Criar usuário admin
    php artisan p:user:make \
        --email="$ADMIN_EMAIL" \
        --username="$ADMIN_USER" \
        --name-first="$ADMIN_FIRST" \
        --name-last="$ADMIN_LAST" \
        --password="$ADMIN_PASS" \
        --admin=1 \
        --no-interaction
    log_success "Usuário administrador criado"

    # Permissões
    chown -R www-data:www-data /var/www/pterodactyl/*

    # Crontab
    (crontab -l 2>/dev/null | grep -v "pterodactyl"; echo "* * * * * php /var/www/pterodactyl/artisan schedule:run >> /dev/null 2>&1") | crontab -

    # Queue Worker Service
    cat > /etc/systemd/system/pteroq.service <<'EOF'
[Unit]
Description=Pterodactyl Queue Worker
After=redis-server.service

[Service]
User=www-data
Group=www-data
Restart=always
ExecStart=/usr/bin/php /var/www/pterodactyl/artisan queue:work --queue=high,standard,low --sleep=3 --tries=3
StartLimitInterval=180
StartLimitBurst=30
RestartSec=5s

[Install]
WantedBy=multi-user.target
EOF

    systemctl daemon-reload
    systemctl enable pteroq.service
    systemctl start pteroq.service

    log_success "Pterodactyl Panel instalado!"
}

# ========================== NGINX ==========================

setup_nginx() {
    log_info "Configurando Nginx..."

    rm -f /etc/nginx/sites-enabled/default

    if [[ "$USE_SSL" == "true" ]]; then
        # Configuração HTTP temporária para o Certbot
        cat > /etc/nginx/sites-available/pterodactyl.conf <<NGINXEOF
server {
    listen 80;
    server_name ${FQDN};
    root /var/www/pterodactyl/public;
    index index.html index.htm index.php;
    charset utf-8;

    location / {
        try_files \$uri \$uri/ /index.php?\$query_string;
    }

    location = /favicon.ico { access_log off; log_not_found off; }
    location = /robots.txt  { access_log off; log_not_found off; }

    access_log off;
    error_log  /var/log/nginx/pterodactyl.app-error.log error;

    client_max_body_size 100m;
    client_body_timeout 120s;
    sendfile off;

    location ~ \.php\$ {
        fastcgi_split_path_info ^(.+\.php)(/.+)\$;
        fastcgi_pass unix:/run/php/php8.3-fpm.sock;
        fastcgi_index index.php;
        include fastcgi_params;
        fastcgi_param PHP_VALUE "upload_max_filesize = 100M \n post_max_size=100M";
        fastcgi_param SCRIPT_FILENAME \$document_root\$fastcgi_script_name;
        fastcgi_param HTTP_PROXY "";
        fastcgi_intercept_errors off;
        fastcgi_buffer_size 16k;
        fastcgi_buffers 4 16k;
        fastcgi_connect_timeout 300;
        fastcgi_send_timeout 300;
        fastcgi_read_timeout 300;
    }

    location ~ /\.ht {
        deny all;
    }
}
NGINXEOF

        ln -sf /etc/nginx/sites-available/pterodactyl.conf /etc/nginx/sites-enabled/pterodactyl.conf
        nginx -t && systemctl restart nginx

        # Instalar Certbot e obter SSL
        log_info "Configurando SSL com Let's Encrypt..."
        apt install -y certbot python3-certbot-nginx
        certbot --nginx -d "$FQDN" --non-interactive --agree-tos --email "$ADMIN_EMAIL" --redirect
        log_success "SSL configurado com Let's Encrypt"

    else
        # Configuração sem SSL
        cat > /etc/nginx/sites-available/pterodactyl.conf <<NGINXEOF
server {
    listen 80;
    server_name ${FQDN};
    root /var/www/pterodactyl/public;
    index index.html index.htm index.php;
    charset utf-8;

    location / {
        try_files \$uri \$uri/ /index.php?\$query_string;
    }

    location = /favicon.ico { access_log off; log_not_found off; }
    location = /robots.txt  { access_log off; log_not_found off; }

    access_log off;
    error_log  /var/log/nginx/pterodactyl.app-error.log error;

    client_max_body_size 100m;
    client_body_timeout 120s;
    sendfile off;

    location ~ \.php\$ {
        fastcgi_split_path_info ^(.+\.php)(/.+)\$;
        fastcgi_pass unix:/run/php/php8.3-fpm.sock;
        fastcgi_index index.php;
        include fastcgi_params;
        fastcgi_param PHP_VALUE "upload_max_filesize = 100M \n post_max_size=100M";
        fastcgi_param SCRIPT_FILENAME \$document_root\$fastcgi_script_name;
        fastcgi_param HTTP_PROXY "";
        fastcgi_intercept_errors off;
        fastcgi_buffer_size 16k;
        fastcgi_buffers 4 16k;
        fastcgi_connect_timeout 300;
        fastcgi_send_timeout 300;
        fastcgi_read_timeout 300;
    }

    location ~ /\.ht {
        deny all;
    }
}
NGINXEOF

        ln -sf /etc/nginx/sites-available/pterodactyl.conf /etc/nginx/sites-enabled/pterodactyl.conf
    fi

    nginx -t && systemctl restart nginx
    systemctl restart php8.3-fpm

    log_success "Nginx configurado"
}

# ========================== WINGS ==========================

install_wings() {
    log_info "Instalando Docker..."

    if ! command -v docker &> /dev/null; then
        curl -sSL https://get.docker.com/ | CHANNEL=stable bash
    fi
    systemctl enable --now docker
    log_success "Docker instalado"

    log_info "Instalando Wings..."

    mkdir -p /etc/pterodactyl
    mkdir -p /var/lib/pterodactyl/{volumes,archives,backups}

    curl -L -o /usr/local/bin/wings "https://github.com/pterodactyl/wings/releases/latest/download/wings_linux_amd64"
    chmod u+x /usr/local/bin/wings
    log_success "Wings baixado"

    # Criar serviço systemd
    cat > /etc/systemd/system/wings.service <<'EOF'
[Unit]
Description=Pterodactyl Wings Daemon
After=docker.service
Requires=docker.service
After=mysql.service

[Service]
User=root
WorkingDirectory=/etc/pterodactyl
LimitNOFILE=4096
PIDFile=/var/run/wings/daemon.pid
ExecStart=/usr/local/bin/wings
Restart=on-failure
StartLimitInterval=180
StartLimitBurst=30
RestartSec=5s

[Install]
WantedBy=multi-user.target
EOF

    systemctl daemon-reload
    systemctl enable wings
    log_success "Wings instalado e serviço configurado"
}

# ========================== RESUMO FINAL ==========================

show_summary() {
    banner
    echo -e "${GREEN}${BOLD}"
    echo "  ╔══════════════════════════════════════════════════════════╗"
    echo "  ║            INSTALAÇÃO CONCLUÍDA COM SUCESSO!            ║"
    echo "  ╚══════════════════════════════════════════════════════════╝"
    echo -e "${NC}"
    echo ""
    echo -e "  ${BOLD}Acesso ao Painel:${NC}"
    echo -e "  URL:      ${GREEN}${PROTOCOL}://${FQDN}${NC}"
    echo -e "  Email:    ${GREEN}${ADMIN_EMAIL}${NC}"
    echo -e "  Usuário:  ${GREEN}${ADMIN_USER}${NC}"
    echo -e "  Senha:    ${GREEN}(a que você definiu)${NC}"
    echo ""
    echo -e "  ${BOLD}Banco de Dados:${NC}"
    echo -e "  Host:     ${GREEN}127.0.0.1${NC}"
    echo -e "  Database: ${GREEN}panel${NC}"
    echo -e "  Usuário:  ${GREEN}pterodactyl${NC}"
    echo -e "  Senha:    ${GREEN}${DB_PASS}${NC}"
    echo ""

    if [[ "$INSTALL_CHOICE" == "1" || "$INSTALL_CHOICE" == "3" ]]; then
        echo -e "  ${BOLD}Wings (Daemon):${NC}"
        echo -e "  Status:   ${GREEN}Instalado${NC}"
        echo -e "  Config:   ${GREEN}/etc/pterodactyl/config.yml${NC}"
        echo ""
        echo -e "  ${YELLOW}PRÓXIMOS PASSOS para o Wings:${NC}"
        echo -e "  1. Acesse o painel admin: ${PROTOCOL}://${FQDN}/admin"
        echo -e "  2. Vá em ${BOLD}Locations${NC} > Crie uma location"
        echo -e "  3. Vá em ${BOLD}Nodes${NC} > Crie um node com FQDN: ${FQDN}"
        echo -e "  4. Na aba ${BOLD}Configuration${NC} do node, copie o config.yml"
        echo -e "  5. Cole em: ${BOLD}/etc/pterodactyl/config.yml${NC}"
        echo -e "  6. Execute: ${BOLD}sudo systemctl start wings${NC}"
        echo ""
    fi

    if [[ "$USE_SSL" == "true" ]]; then
        echo -e "  ${BOLD}SSL:${NC}"
        echo -e "  Certificado: ${GREEN}Let's Encrypt (renovação automática)${NC}"
        echo ""
    fi

    echo -e "  ${YELLOW}PORTAS NECESSÁRIAS (libere no firewall/security group):${NC}"
    echo -e "  80   (HTTP)"
    echo -e "  443  (HTTPS)"
    echo -e "  8080 (Wings daemon)"
    echo -e "  2022 (SFTP do Wings)"
    echo ""
    echo -e "  ${BOLD}Comandos úteis:${NC}"
    echo -e "  sudo systemctl status nginx"
    echo -e "  sudo systemctl status wings"
    echo -e "  sudo systemctl status pteroq"
    echo ""

    # Salvar credenciais em arquivo
    cat > /root/pterodactyl-credentials.txt <<CREDEOF
═══════════════════════════════════════════
  PTERODACTYL - CREDENCIAIS DE INSTALAÇÃO
═══════════════════════════════════════════

Painel URL:     ${PROTOCOL}://${FQDN}
Admin Email:    ${ADMIN_EMAIL}
Admin Usuário:  ${ADMIN_USER}
Admin Nome:     ${ADMIN_FIRST} ${ADMIN_LAST}

Banco de Dados:
  Host:         127.0.0.1
  Database:     panel
  Usuário:      pterodactyl
  Senha:        ${DB_PASS}

Wings Config:   /etc/pterodactyl/config.yml
Instalado em:   $(date)
═══════════════════════════════════════════
CREDEOF

    chmod 600 /root/pterodactyl-credentials.txt
    echo -e "  ${CYAN}Credenciais salvas em: /root/pterodactyl-credentials.txt${NC}"
    echo ""
}

# ========================== MAIN ==========================

main() {
    check_root
    check_os
    get_user_input

    banner
    echo -e "${BOLD}Iniciando instalação...${NC}\n"

    case $INSTALL_CHOICE in
        1)
            install_dependencies
            setup_database
            install_panel
            setup_nginx
            install_wings
            ;;
        2)
            install_dependencies
            setup_database
            install_panel
            setup_nginx
            ;;
        3)
            install_wings
            ;;
        *)
            log_error "Opção inválida."
            exit 1
            ;;
    esac

    show_summary
}

main "$@"
