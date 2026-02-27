# 🦖 Pterodactyl Installer - Instalador Automático

Instalador automático do **Pterodactyl Panel** + **Wings** para Ubuntu 20.04 / 22.04. Instala e configura tudo em poucos minutos com um único comando.

## O que é instalado

| Componente | Versão | Descrição |
|---|---|---|
| **Pterodactyl Panel** | v1.12.x (latest) | Painel de gerenciamento de servidores de jogos |
| **Wings** | v1.12.x (latest) | Daemon que gerencia os containers Docker |
| **PHP** | 8.3 | Runtime do painel |
| **MariaDB** | Latest | Banco de dados |
| **Nginx** | Latest | Servidor web |
| **Redis** | Latest | Cache e filas |
| **Docker** | Latest (stable) | Container runtime para o Wings |
| **Composer** | Latest | Gerenciador de dependências PHP |
| **Certbot** | Latest | Certificados SSL gratuitos (Let's Encrypt) |

## Instalação Rápida

Basta executar o comando abaixo no seu servidor Ubuntu:

```bash
bash <(curl -s https://raw.githubusercontent.com/josephfelipe/pterodactyl-installer/main/install.sh)
```

Ou, se preferir baixar primeiro:

```bash
curl -Lo install.sh https://raw.githubusercontent.com/josephfelipe/pterodactyl-installer/main/install.sh
chmod +x install.sh
sudo bash install.sh
```

## Opções de Instalação

O script oferece 3 modos de instalação:

| Opção | Descrição | Quando usar |
|---|---|---|
| **1) Painel + Wings** | Instala tudo no mesmo servidor | Servidor único (recomendado) |
| **2) Apenas Painel** | Instala somente o painel web | Quando o Wings fica em outro servidor |
| **3) Apenas Wings** | Instala somente o daemon | Servidor adicional de jogos |

## Requisitos

- **Sistema Operacional:** Ubuntu 20.04 ou 22.04 (LTS)
- **RAM mínima:** 2 GB (recomendado 4 GB+)
- **Disco mínimo:** 20 GB
- **Acesso root** (sudo)
- **Domínio** apontando para o IP do servidor (para SSL)

## Portas Necessárias

Certifique-se de que as seguintes portas estão liberadas no firewall / Security Group:

| Porta | Protocolo | Serviço |
|---|---|---|
| 80 | TCP | HTTP (Nginx) |
| 443 | TCP | HTTPS (Nginx + SSL) |
| 8080 | TCP | Wings Daemon |
| 2022 | TCP | SFTP (Wings) |

## Após a Instalação

### Configurar o Wings

Se você escolheu instalar o Wings (opção 1 ou 3), siga estes passos:

1. Acesse o painel admin: `https://seu-dominio.com/admin`
2. Vá em **Locations** e crie uma nova localização
3. Vá em **Nodes** e crie um novo node com o FQDN do servidor
4. Na aba **Configuration** do node, copie o conteúdo do `config.yml`
5. Cole no servidor em `/etc/pterodactyl/config.yml`
6. Inicie o Wings: `sudo systemctl start wings`

### Credenciais

As credenciais da instalação ficam salvas em:

```
/root/pterodactyl-credentials.txt
```

### Comandos Úteis

```bash
# Verificar status dos serviços
sudo systemctl status nginx
sudo systemctl status wings
sudo systemctl status pteroq
sudo systemctl status redis-server
sudo systemctl status mariadb

# Reiniciar serviços
sudo systemctl restart nginx
sudo systemctl restart wings
sudo systemctl restart pteroq

# Ver logs do Wings
sudo journalctl -u wings -f

# Limpar cache do painel
cd /var/www/pterodactyl
sudo php artisan config:clear
sudo php artisan cache:clear
sudo php artisan view:clear
```

## Funcionalidades do Script

- **Interativo:** Pede todas as informações necessárias antes de instalar
- **Validação:** Verifica sistema operacional, permissões e inputs
- **SSL automático:** Configura HTTPS com Let's Encrypt automaticamente
- **Seguro:** Gera senha aleatória para o banco de dados
- **Resumo:** Mostra todas as credenciais e próximos passos ao final
- **Salva credenciais:** Armazena tudo em `/root/pterodactyl-credentials.txt`

## Suporte

- [Documentação oficial do Pterodactyl](https://pterodactyl.io/panel/1.0/getting_started.html)
- [Discord do Pterodactyl](https://discord.gg/pterodactyl)

## Licença

Este projeto é distribuído sob a licença MIT. Veja o arquivo [LICENSE](LICENSE) para mais detalhes.

---

Feito com ❤️ por **joseph Felipe**
