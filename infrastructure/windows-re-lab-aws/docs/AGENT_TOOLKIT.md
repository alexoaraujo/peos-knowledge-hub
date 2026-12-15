# Agent Toolkit for AWS — configuração FREE_ONLY

Configuração informada pelo usuário: Windows, ChatGPT, perfil peos-winre, nova experiência AWS. Região selecionada us-east-2; endpoint do Agent Toolkit us-east-1. Estado: configuração documentada, autenticação e instalação local não verificadas.

## Conexão ChatGPT

Em workspace elegível, adicionar MCP personalizado em Plugins com URL https://aws-mcp.us-east-1.api.aws/mcp?oauth=initialize e OAuth. A autorização é feita pelo titular no navegador AWS; revisar escopos e habilitar inicialmente somente ferramentas de consulta, quando possível. O perfil CLI local não é transferido ao ChatGPT web. Não instalar proxy público, não copiar credenciais para GitHub, não alterar permissões IAM de membros ou migrar plano automaticamente. Se a opção MCP não estiver disponível, manter CLI local e CI sem credenciais.

## Checkpoint da PR #47 em 15 de dezembro de 2026

No commit ff89f626b6161ffb9aa50d4e898d2870d6d13cdc, os seis workflows passaram, incluindo [validação do laboratório](https://github.com/alexoaraujo/peos-knowledge-hub/actions/runs/49533844394). Para a mudança atual, consultar [checks da PR](https://github.com/alexoaraujo/peos-knowledge-hub/pull/47/checks). A CI analisa a sintaxe do script sem executá-lo. O ambiente de preparação foi Linux. Windows, login, STS, plano, franquias, instalação de Skills e OAuth continuam sem evidência local.

Na raiz da branch feat/windows-re-lab-aws, revisar o [script](../scripts/Test-PeosAws.ps1) e executar em processo separado para isolar o ambiente.

```powershell
powershell.exe -NoProfile -File .\infrastructure\windows-re-lab-aws\scripts\Test-PeosAws.ps1
```

O script instala uv se ausente e usa o MSI oficial assinado se faltar CLI v2. Se uma CLI v2 antiga não reconhecer login ou agent-toolkit, atualizar pelo [instalador oficial](https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html) e repetir. Selecionar o projeto existente durante o login. Conferir a região em AWS Settings. O script grava a região no perfil local. STS valida a sessão, sem confirmar sozinho o projeto pretendido. O [serviço global Free Tier](https://docs.aws.amazon.com/aws-cost-management/latest/APIReference/) usa us-east-1. Exigir FREE e ACTIVE. Revisar validade, créditos e consumo no terminal. Zero linhas, erro ou franquia ausente deixam a cobertura indeterminada. Bloqueio de implantação permanente nesta etapa.

O arquivo local %LOCALAPPDATA%\PEOS-AWS-*.json registra horário UTC, versão CLI quando disponível, STS, plano, quantidade de linhas de consumo e resposta do catálogo. Em falha, usar o último passo concluído para diagnóstico. Não publicar transcrições. API_OK apenas confirma resposta do catálogo. O script não altera outros clientes. Para ChatGPT Work, exigir suporte a MCP remoto, OAuth e restrição efetiva de leitura antes da conexão. Sem essas garantias, manter MCP desconectado. Após conexão autorizada, validar a listagem de ferramentas e a leitura de uma Skill sem executar ações de infraestrutura.

## Windows PowerShell

Verificar PowerShell, uv, conexão HTTPS e AWS CLI v2 (aws --version). Se ausente, instalar uv pelo instalador oficial https://astral.sh/uv/install.ps1 e AWS CLI pelo instalador oficial https://awscli.amazonaws.com/v2/install.ps1, inspecionando o conteúdo antes de executar. Reabrir o PowerShell se necessário.

Executar individualmente:
- aws configure set region us-east-2 --profile peos-winre
- aws login --region us-east-2 --profile peos-winre
- aws sts get-caller-identity --profile peos-winre
- aws freetier get-account-plan-state --profile peos-winre --region us-east-1
- aws freetier get-free-tier-usage --profile peos-winre --region us-east-1
- aws agent-toolkit list-available-skills --region us-east-1 --profile peos-winre

Para agentes locais compatíveis, opcionalmente executar o wizard oficial aws configure agent-toolkit --region us-east-1 --profile peos-winre (sem --yes para revisar escolhas). ChatGPT web não é configurado pela edição de arquivos locais. Se um agente local for configurado, preservar command/args/timeout/transport e outros servidores e adicionar AWS_MCP_PROXY_PROFILES=peos-winre ao env da entrada aws-mcp; reconciliar entradas existentes com o usuário. Credenciais CLI têm duração de 12 horas e renovação por até 90 dias segundo o guia. Não compartilhar saídas de identidade completas, tokens, chaves ou segredos.

## Política do projeto

A conexão não libera recursos. Terraform local.deploy=false permanece obrigatório; Packer somente validação de sintaxe, nenhum build. Sem apply, migração de plano, criação de EC2, endpoints, discos, buckets, snapshots ou recursos pagos. Antes de qualquer implantação futura, comprovar elegibilidade e obter autorização explícita. Verificar região e plano no AWS Settings > View all projects > Overview > Additional Info e Billing. Todas as operações regionais de workload devem permanecer em us-east-2. O endpoint us-east-1 do toolkit não autoriza implantação nessa região. Ferramentas MCP devem respeitar FREE_ONLY; instruções de projeto não equivalem a controle IAM.

## Referências oficiais

- https://raw.githubusercontent.com/aws/agent-toolkit-for-aws/refs/heads/main/setup-instructions/setup.md
- https://raw.githubusercontent.com/aws/agent-toolkit-for-aws/refs/heads/main/rules/aws-starter-rules.md
- https://docs.aws.amazon.com/agent-toolkit/latest/userguide/oauth-authentication.html
- https://help.openai.com/en/articles/12584461-connecting-custom-mcp-servers-in-chatgpt
