# Agent Toolkit for AWS — configuração FREE_ONLY

Configuração informada pelo usuário: Windows, ChatGPT, perfil peos-winre, nova experiência AWS. Região selecionada us-east-2; endpoint do Agent Toolkit us-east-1. Estado: configuração documentada, autenticação e instalação local não verificadas.

## Conexão ChatGPT

Em workspace elegível, adicionar MCP personalizado em Plugins com URL https://aws-mcp.us-east-1.api.aws/mcp?oauth=initialize e OAuth. A autorização é feita pelo titular no navegador AWS; revisar escopos e habilitar inicialmente somente ferramentas de consulta, quando possível. O perfil CLI local não é transferido ao ChatGPT web. Não instalar proxy público, não copiar credenciais para GitHub, não alterar permissões IAM de membros ou migrar plano automaticamente. Se a opção MCP não estiver disponível, manter CLI local e CI sem credenciais.

## Windows PowerShell

Verificar PowerShell, uv, conexão HTTPS e AWS CLI v2 (aws --version). Se ausente, instalar uv pelo instalador oficial https://astral.sh/uv/install.ps1 e AWS CLI pelo instalador oficial https://awscli.amazonaws.com/v2/install.ps1, inspecionando o conteúdo antes de executar. Reabrir o PowerShell se necessário.

Executar individualmente:
- aws configure set region us-east-2 --profile peos-winre
- aws login --region us-east-2 --profile peos-winre
- aws sts get-caller-identity --profile peos-winre
- aws freetier get-account-plan-state --profile peos-winre --region us-east-2
- aws agent-toolkit list-available-skills --region us-east-1 --profile peos-winre

Para agentes locais compatíveis, opcionalmente executar o wizard oficial aws configure agent-toolkit --region us-east-1 --profile peos-winre (sem --yes para revisar escolhas). ChatGPT web não é configurado pela edição de arquivos locais. Se um agente local for configurado, preservar command/args/timeout/transport e outros servidores e adicionar AWS_MCP_PROXY_PROFILES=peos-winre ao env da entrada aws-mcp; reconciliar entradas existentes com o usuário. Credenciais CLI têm duração de 12 horas e renovação por até 90 dias segundo o guia. Não compartilhar saídas de identidade completas, tokens, chaves ou segredos.

## Política do projeto

A conexão não libera recursos. Terraform local.deploy=false permanece obrigatório; Packer somente validação de sintaxe, nenhum build. Sem apply, migração de plano, criação de EC2, endpoints, discos, buckets, snapshots ou recursos pagos. Antes de qualquer implantação futura, comprovar elegibilidade e obter autorização explícita. Verificar região e plano no AWS Settings > View all projects > Overview > Additional Info e Billing. Todas as operações regionais de workload devem permanecer em us-east-2. O endpoint us-east-1 do toolkit não autoriza implantação nessa região. Ferramentas MCP devem respeitar FREE_ONLY; instruções de projeto não equivalem a controle IAM.

## Referências oficiais

- https://raw.githubusercontent.com/aws/agent-toolkit-for-aws/refs/heads/main/setup-instructions/setup.md
- https://raw.githubusercontent.com/aws/agent-toolkit-for-aws/refs/heads/main/rules/aws-starter-rules.md
- https://docs.aws.amazon.com/agent-toolkit/latest/userguide/oauth-authentication.html
- https://help.openai.com/en/articles/12584461-connecting-custom-mcp-servers-in-chatgpt
