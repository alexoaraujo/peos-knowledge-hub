# Agent Toolkit for AWS — execução em nuvem FREE_ONLY

Decisão vigente: AWS como único provedor de infraestrutura; nenhuma instalação no computador do usuário. Ambiente GitHub Actions padrão Windows, ChatGPT Work em nuvem quando disponível, projeto AWS na nova experiência, região us-east-2, perfil CLI peos-winre. Serviço do Toolkit us-east-1.

## Separação dos ambientes

- PEOS Knowledge Hub: preparação, validação do Toolkit, regras, IaC e documentação.
- Sorteio Decompiler: análise autorizada em runners Windows descartáveis, sem identidade AWS de implantação.
- AWS: projeto de destino, nenhuma VM ou recurso provisionado. A elegibilidade Free Tier e a autenticação ainda não estão comprovadas.

O repositório PEOS é público; o workflow utiliza apenas código e documentação públicos, não executa binários Sorteio, não publica dados de conta nem transfere credenciais entre repositórios. Não alterar a visibilidade de repositórios nem publicar dados privados para obter franquia gratuita.

## Validação do ambiente GitHub

O workflow .github/workflows/windows-re-lab-aws-toolkit-cloud.yml verifica CLI v2 e uv, instala a CLI oficial assinada quando o comando Toolkit está ausente, prepara perfil temporário sem credenciais e valida a interface do comando list-available-skills por --generate-cli-skeleton input (sem chamada API). Baixa as três referências públicas da revisão fixada do repositório AWS e confere seus hashes Git. Testa o executável do proxy MCP na versão 2.0.1 por --help, sem abrir sessão MCP. O perfil e os arquivos ficam na pasta temporária do runner. Não há upload de artefatos nem cache de credenciais.

A configuração de exemplo MCP está em config/aws-mcp.cloud.example.json, inativa. O teste não executa o wizard interativo aws configure agent-toolkit e não comprova instalação de Skills em um cliente ChatGPT, login, STS, catálogo autenticado ou acesso à conta. O script histórico Test-PeosAws.ps1 permanece no Git apenas para rastreabilidade e não deve ser usado no computador do usuário.

## Resultado comprovado

O preflight do commit 00c53af passou no [run 49552693689](https://github.com/alexoaraujo/peos-knowledge-hub/actions/runs/49552693689): CLI 2.43.3, proxy 2.0.1 por --help e três hashes Git de fontes AWS. Consulte [checkpoint](CLOUD_CHECKPOINT.md). Nenhuma chamada autenticada foi realizada.

## ChatGPT Work em nuvem

Se houver suporte e autorização, conexão MCP remota por OAuth com https://aws-mcp.us-east-1.api.aws/mcp?oauth=initialize. O titular autentica no navegador oficial AWS, seleciona o projeto existente e confirma as permissões. Exigir restrição efetiva de leitura; sem isso, não conectar. Um workflow GitHub não instala um plugin no ChatGPT nem transfere perfil CLI entre ambientes. A sessão CLI interativa prevista no guia oficial tem validade de 12 horas, renovável por até 90 dias; não transportar seus tokens para runners.

## Próxima fase: acesso autenticado somente leitura

Caso o projeto AWS ofereça IAM/OIDC, preparar papel de consulta com trust restrito ao repositório e branch protegida ou environment aprovado, conferir o formato efetivo do subject (inclusive IDs imutáveis se aplicável) e audience sts.amazonaws.com. Revisar permissões necessárias para Free Tier, STS e Toolkit; não conceder AdministratorAccess, ações de criação, mudança de plano ou IAM de membros. OIDC ainda não está configurado, nenhum id-token: write no CI atual. Não copiar chaves, tokens, sessões pessoais ou segredos para GitHub. Nenhum workflow PR deve receber identidade AWS. Se a nova experiência não permitir papel federado, manter o acesso remoto OAuth somente consulta ou operação manual pelo console em nuvem.

Após autorização e comprovação de restrição de leitura, verificar identidade sem publicar identificadores, estado FREE/ACTIVE, expiração, saldo, franquias (Free Tier é global em us-east-1) e catálogo Toolkit em us-east-1; verificar região do projeto em AWS Settings. Não tratar crédito temporário como garantia de custo zero. Não habilitar nenhum recurso AWS antes da autorização explícita.

## Referências

- https://raw.githubusercontent.com/aws/agent-toolkit-for-aws/417c8c2819a906255211f65317a225418c7c700f/setup-instructions/setup.md
- https://raw.githubusercontent.com/aws/agent-toolkit-for-aws/417c8c2819a906255211f65317a225418c7c700f/rules/aws-starter-rules.md
- https://docs.aws.amazon.com/agent-toolkit/latest/userguide/getting-started-aws-mcp-server.html
- https://docs.github.com/en/actions/how-tos/secure-your-work/security-harden-deployments/oidc-in-aws
