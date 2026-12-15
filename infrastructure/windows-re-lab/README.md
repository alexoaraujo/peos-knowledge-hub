# Windows Reverse Engineering Lab — Azure

Infraestrutura declarativa para um laboratório Windows persistente e isolado.

## Modo vigente — FREE_ONLY

O laboratório usa GitHub Actions padrão como ambiente principal, sujeito à franquia do repositório. A Azure é candidata apenas para uma VM interativa elegível. O Terraform legado abaixo está integralmente bloqueado (local.deploy=false), mesmo com a frase de autorização anterior. Nenhum build Packer ou provisionamento Azure é permitido. Consulte [FREE_ONLY](docs/FREE_ONLY.md) e [perfil de elegibilidade](policies/free-only.json). As seções seguintes descrevem a topologia histórica paga, mantida somente para validação e não autorizada.

## Decisões históricas (inativas)

- Azure; Windows Server 2022 Datacenter Azure Edition.
- VM persistente com OS disk e disco separado para evidências.
- Administração via Azure Bastion Basic.
- Região inicial: brazilsouth; confirmar disponibilidade e preço antes da implantação.
- A VM não recebe IP público. O Bastion Basic tem seu próprio IP público Standard e é cobrado.

## Segurança e custo — bloqueio ativo

Nenhum recurso Azure é criado por este PR ou pelos workflows. O Terraform mantém todos os recursos com count zero independentemente das variáveis de aprovação; a frase histórica não libera mais o provisionamento.

O workflow não faz login na Azure, não recebe OIDC, não executa terraform plan/apply nem packer build. Executa somente testes locais, formatação, init de providers/plugins e validação.

## Rede

| Sub-rede | CIDR | Uso |
| --- | --- | --- |
| AzureBastionSubnet | 10.42.0.0/26 | Bastion |
| snet-vm | 10.42.1.0/24 | VM Windows |
| snet-packer | 10.42.2.0/24 | Build Packer privado |
| snet-runner | 10.42.3.0/24 | Runner self-hosted futuro |

VNet: 10.42.0.0/16. TCP/3389 na subnet da VM é permitido somente do AzureBastionSubnet. Tráfego lateral de entrada é negado. TCP/5986 na subnet Packer é permitido somente do CIDR reservado ao runner. Egress para Internet é negado por padrão. A subnet do Bastion não recebe o NSG de workload.

## Componentes

- terraform/: Resource Groups, VNet, subnets, NSGs, Bastion, VM e discos.
- packer/: imagem Windows Server 2022 generalizada; builder em VNet existente sem IP público.
- scripts/: baseline Windows, Sysprep e validação independente.
- policies/: matriz de controles e definição Azure Policy não atribuída.

## Versões

Terraform 1.17.3; AzureRM 5.15.0; Packer 1.16.3; Packer Azure plugin 2.6.4.

## Validação sem Azure

A partir de infrastructure/windows-re-lab:
1. python3 scripts/validate_isolation.py
2. python3 -m unittest discover -s tests -v
3. terraform -chdir=terraform fmt -check -recursive
4. terraform -chdir=terraform init -backend=false -input=false
5. terraform -chdir=terraform validate; terraform -chdir=terraform test
6. cd packer; packer init -upgrade=false .; packer fmt -check -recursive .; packer validate windows-server-2022.pkr.hcl

Esses comandos não autenticam na Azure nem criam recursos.

## Antes de provisionar (requer autorização separada)

1. Escolher identidade Azure de menor privilégio e confirmar subscription, quota, região e SKUs.
2. Configurar backend remoto seguro com criptografia, RBAC e locking.
3. Injetar a senha por secret manager; não salvar em tfvars.
4. Revisar custo de VM/Windows, discos, Bastion/IP, imagem, snapshots e tráfego.
5. Revisar o plano Terraform manualmente e somente então obter autorização para apply.

A senha administrativa pode permanecer recuperável no state Terraform; sensitive apenas oculta a saída. Não versione nem compartilhe state local.

## Packer

O build requer a VNet/subnet Packer provisionada e um runner self-hosted na VNet, na subnet snet-runner. O builder usa Azure CLI auth, um Resource Group temporário dedicado e private_virtual_network_with_public_ip=false. Publica exclusivamente na Azure Compute Gallery (Gen2, TrustedLaunchSupported), sem Managed Image intermediária. O build pode gerar custos de VM temporária, Key Vault temporário, discos e imagem. Não executar sem autorização.

## Preparação operacional

Consulte [o runbook de pré-provisionamento](docs/PRE_PROVISIONING.md). Backend remoto, identidade, runner e publicação de imagem dependem de autorização separada; os exemplos não são ativados por CI.

## Persistência e limitações

- O provider está configurado para não excluir o OS disk quando a VM for removida; Resource Groups, VM e disco de evidências têm prevent_destroy.
- Snapshots/backup agendado não estão incluídos; exigem política de retenção e orçamento próprios.
- Egress bloqueado pode impedir Windows Update/downloads; planejar espelho interno ou saída controlada.
- O runner privado Packer ainda não foi provisionado.
- Ferramentas como Ghidra, WinDbg, x32dbg, Process Monitor e API Monitor não são baixadas nesta fase; adicioná-las depois com versão, hash, licença e origem verificadas.
- A definição Azure Policy de NIC sem IP público é apenas artefato de revisão; não é atribuída automaticamente.
- Nenhum custo foi estimado sem subscription, região e SKU finais.
