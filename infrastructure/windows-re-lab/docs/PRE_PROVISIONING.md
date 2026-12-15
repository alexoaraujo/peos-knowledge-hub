# P0 — preparação operacional sem provisionamento

Estado vigente: FREE_ONLY. Este documento descreve opções históricas de infraestrutura paga, inativas. O perfil FREE_ONLY prevalece; não criar backend, runner, galeria ou recursos desta topologia. Consulte FREE_ONLY.md. Estado de execução: PLAN_ONLY. Nenhuma autenticação Azure, criação de recurso, registro de runner ou execução de build nesta etapa. O merge de código não equivale a autorização financeira.

## 1. Estado Terraform

Usar uma conta Storage GPv2 exclusiva (já existente e aprovada, ou criada posteriormente sob autorização), container privado, HTTPS obrigatório, TLS 1.2+, acesso anônimo e Shared Key desativados, versionamento de blobs, soft delete de blobs e containers (retenção inicial de 30 dias), criptografia em repouso, auditoria e rede privada por Private Endpoint/DNS. Não armazenar binários nem evidências no container de state. Azure Blob fornece locking nativo por lease. Manter a conta fora do RG do laboratório; proteger contra exclusão. Validar DNS e alcance do endpoint privado a partir do executor autorizado antes de migrar estado.

Os arquivos terraform/backend.tf.example e terraform/backend.hcl.example são modelos inativos. Somente depois de autorização e verificação dos recursos existentes, copiar para backend.tf e backend.hcl em uma cópia operacional privada, substituir nomes, autenticar via Azure CLI com MFA e Entra ID, executar init com backend-config=backend.hcl. Se houver estado anterior, revisar e fazer backup criptografado antes de migrar com init -migrate-state. Não usar access keys, SAS, tokens ou senhas nos arquivos de configuração. Não versionar state, planos ou configurações locais. Não misturar estados de subscriptions/ambientes. A senha da VM poderá constar no state; acesso ao blob equivale a acesso a segredos.

## 2. Identidade e RBAC

| Identidade | Escopo | Permissão proposta |
| --- | --- | --- |
| Operador de state | container exclusivo | Storage Blob Data Contributor; Reader apenas se necessário para descoberta do endpoint |
| Operador Terraform | RGs dedicados preexistentes | Contributor restrito aos RGs; nenhuma atribuição de papéis; recursos iniciais de RG/import e bootstrap por administrador separado |
| Identidade Packer | RG temporário | Contributor restrito ao RG de build; ajustar para custom role depois de observar operações necessárias |
| Identidade Packer | subnet de build / galeria | leitura da VNet e join de subnet restrito; publicação/leitura de versões da definição de imagem; sem Owner |
| Operador Bastion | recursos de sessão | Reader na VM, NIC e Bastion e credencial Windows separada; revisar requisitos de login escolhido |

As permissões são proposta para revisão e não foram concedidas. Registrar providers necessários por operador autorizado; evitar auto-registro amplo no executor. Não conceder identidade de deploy ao runner que executa binários em análise. OIDC para automação futura exigiria ambiente protegido e subject específico de branch/environment; nenhum OIDC ou credencial Azure no workflow atual.

## 3. Runner privado Packer

A subnet snet-runner (10.42.3.0/24) é reservada. Usar host Linux dedicado, sem IP público e sem workload de análise. Não registrar runner persistente em repositório público: qualquer automação futura deve usar repositório privado de operação, runner efêmero e grupo restrito, apenas código revisado. Nunca executar pull_request ou código de terceiros nesse runner. Preferir execução manual por operador em host privado inicialmente.

Permitir saída HTTPS exclusivamente via proxy/firewall com allowlist de endpoints de Azure, identidade, releases HashiCorp e, se necessário, GitHub Actions; DNS controlado. Permitir runner -> snet-packer TCP/5986; negar acesso runner -> snet-vm; negar ingress não solicitado. Não criar NAT, firewall, runner ou Private Endpoint automaticamente. A rota de saída e a NSG dedicada do runner ainda precisam de IaC revisada e teste de conectividade antes de ativação; a subnet reservada não constitui runner seguro operacional. Nenhuma credencial ou registration token no código.

## 4. Imagem e evidência

A galeria gal_winre_lab e definição winre-windows-server-2022 são declaradas no Terraform, condicionadas ao gate existente. A definição é generalizada, Gen2, TrustedLaunchSupported. O Packer publica versão explícita (major.minor.patch), uma réplica na região aprovada, excluída de latest. Nunca usar Managed Image diretamente com Secure Boot/vTPM. Após autorização, confirmar SKU/versão Marketplace Gen2, região e RGs; substituir gallery_subscription_id (GUID fictício por padrão), gallery_region e gallery_image_version por valores aprovados. Registrar versão de origem e hash do manifesto. Validar a definição e ID da versão, boot, NLA, Defender e isolamento em Azure antes de usar custom_image_id. A VM possui prevent_destroy: alterar imagem de VM existente exigirá migração ou substituição autorizada, não remover a proteção automaticamente.

## 5. Gate de passagem

- [ ] Definir subscription, tenant, região e teto de custo.
- [ ] Aprovar bootstrap do state e identidade/escopos.
- [ ] Verificar plano real e aprovação para recursos Azure.
- [ ] Projetar/testar rede de runner e saída controlada.
- [ ] Aprovar build Packer separado e publicar versão de galeria.
- [ ] Validar boot, acesso Bastion e retenção de evidências.
- [ ] Definir snapshots/retention e procedimento de restauração.

Documentação técnica: https://developer.hashicorp.com/terraform/language/backend/azurerm ; https://learn.microsoft.com/en-us/azure/virtual-machines/trusted-launch ; https://developer.hashicorp.com/packer/integrations/hashicorp/azure/latest/components/builder/arm
