Docker Multi-Environment Manager

CLI em Bash para gerenciamento de múltiplos ambientes Docker Compose em um único servidor.

A ferramenta fornece um menu interativo no terminal que permite executar operações de deploy, rebuild, monitoramento e manutenção em vários projetos Docker de forma padronizada.

Projetado para ambientes Linux que hospedam vários serviços em containers e precisam de uma maneira simples de administrar todos eles.

Motivação

Em servidores que executam vários projetos Docker, é comum encontrar estruturas como:

/opt/services
├── billing-api
│   └── docker-compose.production.yml
│
├── analytics-service
│   └── docker-compose.production.yml
│
├── gateway
│   └── docker-compose.yml
│
└── notification-worker
    └── docker-compose.production.yml

Gerenciar cada ambiente manualmente exige executar comandos repetitivos:

cd /opt/services/billing-api
docker compose pull
docker compose up -d

cd /opt/services/analytics-service
docker compose build
docker compose up -d

Com vários projetos ativos, isso se torna:

repetitivo

difícil de manter

sujeito a erros operacionais

difícil de monitorar

Este projeto resolve esse problema centralizando o controle dos ambientes.

Principais Funcionalidades
Descoberta automática de ambientes

O sistema analisa automaticamente um diretório base configurado e encontra projetos que possuem:

docker-compose.yml
docker-compose.production.yml

Novos projetos são detectados automaticamente sem necessidade de alterar manualmente arquivos de configuração.

Interface interativa

A ferramenta utiliza whiptail para criar um menu simples no terminal.

Seleção de ambiente
Select environment

billing-api
analytics-service
gateway
notification-worker
all
Seleção de ação
Select action

status
deploy
refresh
build
restart
stop
containers
ips
logs
backup
seed
Ações disponíveis
Status

Mostra o estado dos containers do ambiente selecionado.

Exemplo:

SERVICE        STATUS      PORTS
api            running     3000/tcp
database       running     5432/tcp
worker         running     -
Deploy

Executa o deploy padrão do ambiente:

docker compose pull
docker compose up -d --build
Refresh (rebuild completo)

Executa uma atualização completa do ambiente:

docker stop <containers>
docker compose build --pull
docker compose up -d --force-recreate

Esse processo garante que os containers sejam recriados com imagens atualizadas.

Containers

Lista os containers relacionados ao ambiente selecionado.

Exemplo:

CONTAINER                        IMAGE                 STATUS
billing-api-app-1                app:latest            running
billing-api-db-1                 postgres:15           running
billing-api-nginx-1              nginx:stable          running
IPs dos containers

Mostra os IPs internos da rede Docker.

Útil para depuração de comunicação entre containers.

Exemplo:

CONTAINER                         IP
billing-api-app-1                 172.18.0.4
billing-api-db-1                  172.18.0.5
billing-api-nginx-1               172.18.0.6

Se o ambiente all for selecionado, todos os containers do host são exibidos.

Logs

Permite visualizar logs em tempo real:

docker compose logs -f
Backup automático

Antes de executar operações críticas, o sistema pode criar backup do arquivo .env.

Exemplo de backup gerado:

backups/billing-api_env_2026-03-09_10-30-22.bak
Execução de seeders

Para aplicações que possuem seeders de banco de dados, o sistema pode executar scripts dentro do container da aplicação.

Exemplo:

docker exec api-container node database/seeders/main.js
Estrutura do projeto
docker-multi-environment-manager
│
├── deploy.sh
├── menu.sh
├── sync-config.sh
├── deploy.conf
│
├── logs
└── backups
Descrição dos arquivos

menu.sh

Interface interativa para selecionar ambiente e ação.

deploy.sh

Script principal responsável por executar as operações Docker.

sync-config.sh

Analisa automaticamente o diretório base e atualiza a configuração de ambientes.

deploy.conf

Arquivo gerado automaticamente contendo os ambientes disponíveis.

Tecnologias utilizadas

Bash

Docker

Docker Compose

Whiptail

Linux CLI

Instalação

Clone o repositório:

git clone https://github.com/your-user/docker-multi-environment-manager.git

Entre na pasta do projeto:

cd docker-multi-environment-manager

Dê permissão de execução aos scripts:

chmod +x *.sh
Uso

Executar menu interativo:

./menu.sh

Executar diretamente pela linha de comando:

./deploy.sh <environment> <action>

Exemplo:

./deploy.sh billing-api refresh
Exemplo de ambiente suportado
/opt/services
├── billing-api
│   └── docker-compose.production.yml
│
├── analytics-service
│   └── docker-compose.production.yml
│
└── gateway
    └── docker-compose.yml

Todos os projetos com arquivos compose são detectados automaticamente.
