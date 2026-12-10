# Escala Ótica Taq — Escala de Funcionários

Aplicativo de escala de funcionários 5x2 híbrida (folga fixa e rodízio), com cadastro de funcionários, cadastro separado de escalas, grade mensal, relatórios, ocorrências e anotações.

## Versões neste repositório

- `admin/index.html` — PWA do supervisor (Escala de Funcionários — Admin, versão de teste)
- `funcionario/index.html` — PWA do funcionário (Minha Escala — Funcionário, versão de teste)
- `backend/d1-schema.sql` — tabelas do banco Cloudflare D1
- `backend/d1-schema-limpo.sql` — mesmo schema, sem comentários (use este no Console do D1; a versão com comentários dá o erro “No SQL statements detected”)
- `backend/d1-seed-exemplo.sql` — dados de exemplo (opcional, só para teste)
- `backend/d1-seed-exemplo-limpo.sql` — mesmo seed, sem comentários
- `functions/api/[[route]].js` — API Cloudflare Pages Functions + D1 (`/api/*`)

## Estado atual

Banco compartilhado escolhido: **Cloudflare D1** (não Supabase — os 2 projetos free do Supabase do Rafael já estão ocupados por assovio-clube e Milhomil).

O front-end de teste **ainda lê/escreve no navegador de cada aparelho (localStorage)**. A API D1 já está pronta no repositório; o próximo passo de código é ligar o front-end nela. Até lá, admin e funcionário ainda não compartilham dados entre aparelhos.

## Passo a passo — Cloudflare D1 (faça no painel da Cloudflare)

### 1. Criar o banco D1
- Cloudflare Dashboard > Workers & Pages > D1 > Create
- Nome do banco: `escala-otica-taq`
- Guarde o Database ID.

### 2. Criar as tabelas
- No banco `escala-otica-taq` > Console, cole o conteúdo de `backend/d1-schema-limpo.sql` e execute. Use a versão limpa, sem comentários: a versão com comentários dá o erro “No SQL statements detected” no Console do D1.
- Opcional, só para teste: execute depois `backend/d1-seed-exemplo-limpo.sql` (8 funcionários e 5 escalas fictícias).
- Ou via terminal, com o Wrangler logado:
  - `npx wrangler d1 execute escala-otica-taq --file backend/d1-schema.sql --remote`
  - `npx wrangler d1 execute escala-otica-taq --file backend/d1-seed-exemplo.sql --remote`

### 3. Conectar o repositório no Worker (deploy automático, estilo Lovable)
- No projeto `escala-otica-taq` > **Settings > Builds > Connect**
- Conta Git: `rafovsk-hub` — repositório: `rafovsk-hub/escala-otica-taq`
- Production branch: `main`
- Build command: (vazio — não precisa de build)
- Deploy command: `npx wrangler deploy` (é o padrão)
- Root directory: (vazio — raiz do repositório)
- Salve. A partir daí, cada push na `main` dispara um build/deploy sozinho.
- Se em Settings > Builds ainda aparecer o botão **Connect**, o repositório NÃO está ligado — esse é o motivo de os pushes não deployarem. Os deploys anteriores foram manuais (Wrangler / upload no painel), nunca pelo Git.
- Para conferir: Deployments > View build history, no rodapé da aba Deployments. Um build do Git aparece lá com o commit; um deploy manual aparece como "Manually deployed" / "Wrangler".

### 4. Ligar o D1 ao Worker (binding)
- No projeto Worker > **Settings > Bindings > Add > D1 database bindings**
- Variable name: `DB`
- D1 database: `escala-otica-taq`
- Faça um novo deploy depois de adicionar o binding.
- Atenção: o binding só desbloqueia depois que o Worker tem um script deployado (`src/index.js`). Um projeto só com arquivos estáticos mostra "Bindings cannot be added to a Worker that only has static assets".

### 5. Testar a API
Depois do deploy, abra no navegador:
- `https://SEU-SITE.pages.dev/api/escalas`
- `https://SEU-SITE.pages.dev/api/funcionarios`

Com o seed de exemplo, os dois devem devolver JSON com as 5 escalas e os 8 funcionários.

## Próximo passo de código (ainda não feito)

Ligar `admin/index.html` e `funcionario/index.html` na API `/api/*`, trocando o localStorage pelo D1, mantendo o localStorage só como cache offline. E, antes de usar com dados reais, proteger a escrita do admin (Cloudflare Access ou login próprio) — hoje a API de teste não tem autenticação.
