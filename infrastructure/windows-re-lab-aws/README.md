# Windows Reverse Engineering Lab — AWS

**CLOUD_ONLY / FREE_ONLY / PLAN_ONLY.** AWS é o único provedor de infraestrutura do laboratório, sem criação de recursos, credenciais AWS, autenticação ou deploy automatizado. A assinatura AWS e a elegibilidade do Free Tier ainda não foram verificadas. O laboratório Windows do GitHub Actions continua sendo a alternativa de execução conforme a franquia do repositório.

## Agent Toolkit for AWS

Configuração aprovada: Windows, ChatGPT, perfil CLI peos-winre, nova experiência AWS, região do projeto us-east-2. Consulte [configuração e verificação](docs/AGENT_TOOLKIT.md). Execução exclusivamente em nuvem no runner padrão Windows do GitHub Actions; nenhuma instalação no computador do usuário. A conexão OAuth do ChatGPT e o acesso à conta AWS ainda não foram verificados. A instalação não autoriza operações de escrita nem custos.

## Arquitetura proposta (inativa)

- Região inicial us-east-2 (Ohio), uma AZ configurável.
- EC2 Windows Server 2022 Full Base x86_64 (Desktop Experience), t3.large candidato, EBS gp3 criptografado 64 GiB, persistente, proteção contra terminação. Escolher AMI oficial regional, validar tamanho mínimo e licença antes de qualquer uso.
- Bastion EC2 Amazon Linux 2023 t3.micro, privado, sem SSH público, com perfil SSM gerenciado. Operador usa Session Manager para encaminhar RDP ao IP privado Windows. Instância Windows sem IAM role e sem IP público.
- VPC 10.43.0.0/16: Windows, bastion, endpoints SSM, build e runner em subnets distintas. Sem IGW, NAT, EIP ou rota default. O SG Windows recebe somente TCP 3389 do SG bastion. O bastion inicia somente RDP para Windows e HTTPS para os endpoints SSM. A subnet de build aceita WinRM TLS apenas da subnet reservada ao runner.
- O SG não filtra AmazonProvidedDNS/IMDS; isso não constitui isolamento físico. Revisar DNS Firewall, credenciais, acesso e isolamento efetivo antes de executar amostras. Não há runner privado implantado.
- EBS root Windows não é excluído com a instância; o disco do bastion é descartável. Snapshots, backups, KMS próprio, S3 backend e AMI customizada são futuros e podem cobrar.

## Custos: trava absoluta nesta revisão

Terraform local.deploy=false não pode ser alterado por tfvars. Todos os recursos têm count/for_each zerados. Packer aponta para AMI inexistente por padrão e a CI verifica apenas sintaxe; não é executado build. A liberação requer mudança de código revisada e autorização explícita. Não há garantia de que dois EC2, EBS, licenciamento Windows e endpoints PrivateLink caibam na oferta gratuita. Para contas novas desde 15/07/2025, Free account plan termina após seis meses ou esgotamento dos créditos, o que ocorrer antes. Não atualizar para Paid Plan automaticamente. Créditos não equivalem a gratuidade permanente. Alertas de orçamento não são limite de consumo.

## Validação

CI usa Terraform fmt/init/validate e terraform test com mock_provider aws (sem AWS API), valida política Python e Packer init/validate -syntax-only. Não usa credenciais, OIDC, plan real, apply ou build. A configuração Packer não foi testada em uma VM: depende de AMI com EC2Launch v2, senha inicial via chave temporária, WinRM HTTPS (certificado temporário autoassinado, NTLM; verificação de certificado desativada apenas no builder privado), runner isolado na subnet prevista e validação de Sysprep e limpeza do WinRM antes de publicar AMI. Nenhuma ferramenta de terceiros é instalada nesta etapa.

## Evidências e continuidade

[Checkpoint de validação em nuvem](docs/CLOUD_CHECKPOINT.md). O ambiente de análise estática do Sorteio é operacional em runners descartáveis; autenticação AWS, equivalência funcional e VM persistente permanecem pendentes.

## Próxima fase (bloqueada)

1. Verificar tipo de conta AWS, créditos/franquias, data de expiração, região e custo de Windows, EBS, bastion e endpoints por hora. Confirmar limites e nenhuma migração paga.
2. Avaliar opção de acesso direto SSM ao Windows para reduzir custos, se a exigência de bastion dedicado puder ser revista. Ainda pode haver custos de endpoints; não há acesso Bastion gratuito garantido.
3. Confirmar AMIs oficiais, RSA pública, compatibilidade EC2Launch v2, capacidade x86, SSM Agent atual (>=3.3.40.0), IAM mínimo do operador, endpoints e rotas efetivas. Manter MFA, chaves privadas fora do Git, sem credenciais de produção. O túnel SSM não grava conteúdo RDP; auditar eventos de sessão e logs Windows.
4. Preparar estado remoto somente após autorização separada (S3 privado, criptografia, versionamento e lockfile). Backend de exemplo inativo.
5. Validar conectividade do runner Packer e segurança da imagem; nunca usar IP público para contornar conectividade. Build e snapshots consomem recursos.
6. Após autorização explícita e revisão de custos, revisar a trava de implantação; executar plano real e testar acesso RDP privado, persistência e isolamento antes de instalar ferramentas. Não executar o aplicativo original nesta fase.

Referências: https://docs.aws.amazon.com/awsaccountbilling/latest/aboutv2/free-tier-plans.html ; https://docs.aws.amazon.com/systems-manager/latest/userguide/session-manager-working-with-sessions-start.html ; https://docs.aws.amazon.com/systems-manager/latest/userguide/setup-create-vpc.html ; https://developer.hashicorp.com/packer/integrations/hashicorp/amazon/latest/components/builder/ebs
