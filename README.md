# Escala Ótica Taq — Escala de Funcionários

Aplicativo de escala de funcionários 5x2 híbrida (folga fixa e rodízio), com cadastro de funcionários, cadastro separado de escalas, grade mensal, relatórios, ocorrências e anotações.

## Como funciona agora (recomeço limpo, 2026-12-10)

- **Hospedagem:** Cloudflare Pages, conectada ao GitHub — cada push na `main` deploya sozinho.
- **Banco compartilhado:** Supabase (projeto `escala-otica-taq`, conta nova do Rafael).
- **Front-end:** `admin/index.html` e `funcionario/index.html` leem/escrevem direto no Supabase via REST. Não usam mais localStorage para os dados (só o funcionário lembra o nome escolhido no aparelho).
- **Sem dados de exemplo:** as tabelas começam vazias. O admin cadastra escalas e funcionários de verdade.

## Arquivos

- `admin/index.html` — PWA do supervisor
- `funcionario/index.html` — PWA do funcionário (só leitura, vê a própria escala)
- `backend/supabase-schema.sql` — tabelas + RLS de teste + GRANT para anon/authenticated (rodar no SQL Editor do Supabase)
- `backend/supabase-seed-exemplo.sql` — dados de exemplo, OPCIONAL, só para teste (não rodado no banco atual)

## Passo a passo — Cloudflare Pages

1. Cloudflare > Workers & Pages > Create application > **Pages** > **Connect to Git**
2. Conta GitHub `rafovsk-hub`, repositório `rafovsk-hub/escala-otica-taq`
3. Production branch: `main`
4. Framework preset: **None**
5. Build command: (vazio)
6. Build output directory: (vazio, raiz)
7. Save and Deploy
8. Admin em `https://SEU-SITE.pages.dev/admin/` e funcionário em `https://SEU-SITE.pages.dev/funcionario/`

Depois disso, cada push na `main` aparece sozinho em Deployments, com origem Git.

## Passo a passo — Supabase (já feito no banco atual)

1. New Project `escala-otica-taq` (conta nova)
2. SQL Editor > rodar `backend/supabase-schema.sql` (cria escalas, funcionarios, marcacoes, ocorrencias, anotacoes, com RLS de teste e GRANT)
3. Opcional, só para teste: rodar `backend/supabase-seed-exemplo.sql`
4. Settings > API: Project URL + publishable key (a publishable já está embutida no código dos dois PWAs)

## Atenção — antes de usar com dados reais

A política RLS atual é de teste (acesso liberado para anon). Antes de colocar funcionários reais, trocar por políticas restritas: só o supervisor escreve, funcionário só lê a própria escala. E o campo `min` (minutos) das ocorrências não tem coluna no Supabase — ele é perdido ao salvar; `hora`, `motivo` e observação são preservados.

## Arquivos antigos (não usados mais)

Os arquivos do D1 (`backend/d1-*.sql`) e o código do Worker (`src/`, `wrangler.toml`, `functions/`) foram removidos do repositório. O D1 e o Worker foram apagados na Cloudflare.
