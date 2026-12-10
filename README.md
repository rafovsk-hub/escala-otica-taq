# Escala Ótica Taq — Escala de Funcionários

Aplicativo de escala de funcionários 5x2 híbrida (folga fixa e rodízio), com cadastro de funcionários, cadastro separado de escalas, grade mensal, relatórios, ocorrências e anotações.

## Versões neste repositório

- `admin/index.html` — PWA do supervisor (Escala de Funcionários — Admin, versão de teste)
- `funcionario/index.html` — PWA do funcionário (Minha Escala — Funcionário, versão de teste)

## Estado atual — versão de teste

Esta é a versão de teste. Os dados ficam salvos no navegador de cada aparelho (localStorage), com 8 funcionários e 5 escalas de exemplo. O admin e o funcionário **ainda não compartilham os dados entre aparelhos**.

## Próximo passo — banco compartilhado

Para o admin e o funcionário se comunicarem em aparelhos diferentes, falta ligar os dois PWAs a um banco compartilhado (Supabase):

1. Criar um projeto no Supabase
2. Rodar o SQL com as tabelas de funcionários, escalas, folgas, ocorrências e anotações
3. Configurar na Cloudflare Pages as variáveis `SUPABASE_URL` e `SUPABASE_ANON_KEY`

## Publicação na Cloudflare Pages

- Conectar este repositório na Cloudflare Pages
- Framework: None
- Build command: (vazio)
- Output: raiz do repositório
- O admin fica em `/admin/` e o funcionário em `/funcionario/`
