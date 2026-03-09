# 🚀 Docker Deployment Manager (Shell CLI)

Este conjunto de scripts em Shell fornece uma interface interativa baseada em **Whiptail** para gerenciar múltiplos ambientes Docker Compose de forma centralizada, automatizada e visual.

## 📋 Visão Geral

O sistema foi desenhado para administradores de sistemas e desenvolvedores que gerenciam diversos projetos Docker em um mesmo servidor. Em vez de navegar manualmente entre pastas e digitar comandos repetitivos, você utiliza um menu visual para realizar deploys, backups, leitura de logs e monitoramento de IPs.

## 📂 Estrutura de Arquivos

* **`menu.sh`**: Ponto de entrada principal. Gerencia a interface visual e a navegação.
* **`sync-deploy-conf.sh`**: Responsável pelo *Service Discovery*. Varre o diretório base em busca de arquivos `docker-compose.yml` e mapeia os ambientes.
* **`deploy.sh`**: O motor de execução. Contém toda a lógica dos comandos Docker, rotinas de backup e logs.
* **`deploy.conf`**: Arquivo gerado automaticamente que armazena as definições de caminhos e nomes de ambientes.

## ⚙️ Como os Scripts Trabalham Juntos

1.  O **`menu.sh`** chama o **`sync-deploy-conf.sh`** para garantir que a lista de ambientes esteja atualizada.
2.  O **`sync-deploy-conf.sh`** varre o `/home/root/deployments` e gera funções de mapeamento no `deploy.conf`.
3.  O **`menu.sh`** lê esses ambientes e apresenta ao usuário através do Whiptail.
4.  Ao escolher uma ação, o **`deploy.sh`** é acionado para executar o comando técnico correspondente.

## 🛠️ Instalação e Configuração

### 1. Clonar e Acessar
```bash
git clone <seu-repositorio> script-sh
cd script-sh
