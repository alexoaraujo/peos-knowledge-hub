# FREE_ONLY — operação sem cobrança

Data da revisão: 2026-12-15. A existência de uma Azure Free Account foi informada pelo usuário; o tipo efetivo da assinatura, o saldo e as franquias não foram inspecionados. Estado: bloqueado para provisionamento.

## Conta e verificação manual (somente leitura)

1. Acessar https://portal.azure.com/ e abrir Assinaturas. Verificar assinatura ativa, oferta Free Trial e limite de gastos ativo. Não remover o limite nem migrar para Pay-As-You-Go.
2. Em Cost Management + Billing, consultar Free services / serviços gratuitos e crédito restante. Anotar data de expiração, horas Windows VM disponíveis, medidor e região elegíveis, franquia P6 e uso acumulado. Compartilhar somente os valores e estado, nunca IDs completos, tokens ou credenciais.
3. Confirmar disponibilidade do Bastion Developer em Brazil South. Não usar implantação padrão Basic, Standard ou Premium.
4. Verificar se uma imagem oficial Windows Server 2022 Desktop Experience x64 cabe em P6 64 GiB e é compatível com o SKU e Trusted Launch. A oferta publicada não garante que todas essas condições coexistam na assinatura. Não substituir por ARM, Server Core, disco maior ou SKU pago.
5. Se a oferta exigir upgrade para continuar, interromper. Créditos de teste não equivalem a recursos intrinsecamente gratuitos; não consumir crédito em SKU não elegível. Orçamento e alertas não constituem bloqueio de consumo.

## Perfil candidato

Uma VM x86 elegível (B2ats v2/B1s; B2ts v2 somente se o medidor da assinatura confirmar), disco de sistema Premium SSD P6 até 64 GiB, sem discos extras, IP público, snapshots, Compute Gallery, build Packer, NAT, VPN, Private Endpoint ou runner Azure. Bastion Developer não usa AzureBastionSubnet dedicada; as regras antigas de RDP do Bastion Basic não podem ser reutilizadas. A rede e a imagem precisam de validação específica antes de criar qualquer modelo implantável. Não expor RDP à Internet.

A VM candidata tem RAM limitada; não é adequada para a bancada completa ou execução simultânea de SQL Server, Ghidra e depuradores. Usar GitHub Actions para carga pesada dentro da franquia; não habilitar runners maiores ou cobrança adicional. Repositórios públicos têm runners padrão gratuitos; privados dependem de cota e plano. Não publicar binários privados ou dados de negócio para obter CI grátis.

## Barreira verificável

O Terraform histórico tem local.deploy=false, constante sem opção de liberação por tfvars. O teste mock verifica todos os recursos inclusive com a frase histórica. A CI permanece sem login Azure, sem apply e sem build. Packer histórico é apenas modelo para validação estática, nunca executar build. O perfil JSON é uma declaração de requisitos, não uma infraestrutura implantável. Nenhum recurso real foi criado.

## Próxima passagem

Somente após comprovar todos os medidores e condições da conta, revisar um módulo FREE_ONLY separado, sem topologia paga, e submeter sua configuração à aprovação humana. Se não houver combinação elegível, permanecer no GitHub Actions padrão ou VM local com licença apropriada. Na expiração da oferta, interromper uso Azure; não atualizar assinatura automaticamente.

Referências: https://azure.microsoft.com/pt-br/pricing/free-services/ ; https://learn.microsoft.com/azure/bastion/bastion-sku-comparison ; https://learn.microsoft.com/en-us/azure/billing/billing-spending-limit ; https://learn.microsoft.com/en-us/azure/cost-management-billing/manage/check-free-service-usage
