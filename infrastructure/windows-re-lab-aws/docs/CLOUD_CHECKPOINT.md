# Checkpoint — AWS_ONLY / CLOUD_ONLY / FREE_ONLY

Data: 2026-12-15. A variante anterior de outro provedor foi retirada do escopo; PR #46 fechado sem merge. O acervo histórico de conhecimento PEOS permanece intacto. PR #47 é a única implementação ativa do laboratório, sem recursos provisionados.

| Evidência | Resultado | Escopo |
| --- | --- | --- |
| PEOS commit 00c53af9019b2ab9ff57f2dcd33b210ecb956b97, run 49552693689, job 152570907262 | PASS | CLI 2.43.3, perfil temporário sem credenciais, schema do comando Toolkit, proxy 2.0.1 --help, três hashes Git de fontes oficiais |
| PEOS run 49552693345 | PASS | Terraform mock, Packer sintaxe, política |
| Sorteio commit 3ac370297fffdf27425ebe71e1a1ff766c9caeee, run 49552858600, job 152571499929 | PASS | x32dbg/WinDbg/Procmon/LocalDB provisionados; angr carregamento estático de 3 PE originais; Unicorn EAX=42 |
| Sorteio artifact 16885452979 | Publicado | 1777 bytes; digest informado pelo GitHub SHA256 87ce2366be79b0f5ee7526284a4950d635f1c14866f8604a5f2385b91f611f27; ZIP não reextraído nesta revisão |
| Sorteio runtime-observation | SKIPPED | nenhum original executado pelo workflow de validação |

Fontes: https://github.com/alexoaraujo/peos-knowledge-hub/actions/runs/49552693689 ; https://github.com/alexoaraujo/peos-knowledge-hub/actions/runs/49552693345 ; https://github.com/alexoaraujo/sorteio/actions/runs/49552858600

## Gate seguinte

BLOCKED_AUTH: OAuth remoto somente leitura ou identidade federada dedicada e revisada, se suportada pela conta/projeto AWS. Não criar IAM/OIDC nem habilitar credenciais nesta etapa. Verificar estado FREE/ACTIVE, expiração, créditos e medidores reais antes de qualquer plano de implantação. Runners padrão públicos são descartáveis; não equivalem a uma VM persistente. Não enviar banco dbBingo ou segredos a repositório público. A execução de binários, restauração SQL, confirmação do receptor COM e equivalência VB6 não estão certificadas por esses testes.
