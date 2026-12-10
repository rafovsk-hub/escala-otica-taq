-- Escala Ótica Taq — Supabase (Postgres)
-- Rodar no Supabase: SQL Editor > New query > colar tudo > Run
-- Projeto novo, conta nova do Rafael (2026-12-10). Tabelas da Escala.
-- ids em texto para manter os mesmos ids do front (sc1, e1...) e do seed.

create table if not exists public.escalas (
  id text primary key,
  nome text not null,
  tipo text not null,
  modo text not null default 'fixa',
  entrada text,
  saida text,
  intervalo_min integer not null default 60,
  dias_trabalho jsonb not null default '[]'::jsonb,
  dias_folga jsonb not null default '[]'::jsonb,
  ciclo_inicio text,
  folgas_extras_mes integer not null default 0,
  observacao text not null default '',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.funcionarios (
  id text primary key,
  nome text not null,
  cpf text,
  rg text,
  cargo text,
  setor text,
  telefone text,
  email text,
  admissao text,
  situacao text not null default 'ativo',
  observacao text not null default '',
  escala_id text references public.escalas(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index if not exists idx_funcionarios_escala on public.funcionarios(escala_id);
create index if not exists idx_funcionarios_nome on public.funcionarios(nome);

create table if not exists public.marcacoes (
  id text primary key,
  funcionario_id text not null references public.funcionarios(id) on delete cascade,
  data text not null,
  tipo text not null,
  motivo text not null default '',
  observacao text not null default '',
  created_at timestamptz not null default now(),
  unique(funcionario_id, data, tipo)
);
create index if not exists idx_marcacoes_func_data on public.marcacoes(funcionario_id, data);

create table if not exists public.ocorrencias (
  id text primary key,
  funcionario_id text not null references public.funcionarios(id) on delete cascade,
  tipo text not null,
  data text not null,
  hora text,
  motivo text not null default '',
  observacao text not null default '',
  created_at timestamptz not null default now()
);
create index if not exists idx_ocorrencias_func_data on public.ocorrencias(funcionario_id, data);

create table if not exists public.anotacoes (
  id text primary key,
  funcionario_id text not null references public.funcionarios(id) on delete cascade,
  categoria text not null default 'geral',
  texto text not null,
  data text not null default (current_date::text),
  created_at timestamptz not null default now()
);
create index if not exists idx_anotacoes_func on public.anotacoes(funcionario_id);

-- RLS ligado, com acesso liberado para teste (fase de teste, sem login ainda).
-- ANTES DE USAR COM DADOS REAIS, trocar por políticas restritas:
-- só o supervisor escreve, funcionário só lê a própria escala.
alter table public.escalas enable row level security;
alter table public.funcionarios enable row level security;
alter table public.marcacoes enable row level security;
alter table public.ocorrencias enable row level security;
alter table public.anotacoes enable row level security;

drop policy if exists "teste_liberado" on public.escalas;
drop policy if exists "teste_liberado" on public.funcionarios;
drop policy if exists "teste_liberado" on public.marcacoes;
drop policy if exists "teste_liberado" on public.ocorrencias;
drop policy if exists "teste_liberado" on public.anotacoes;

create policy "teste_liberado" on public.escalas for all using (true) with check (true);
create policy "teste_liberado" on public.funcionarios for all using (true) with check (true);
create policy "teste_liberado" on public.marcacoes for all using (true) with check (true);
create policy "teste_liberado" on public.ocorrencias for all using (true) with check (true);
create policy "teste_liberado" on public.anotacoes for all using (true) with check (true);

-- Sem o GRANT abaixo o PostgREST devolve 401 / permission denied,
-- mesmo com a política liberada: a role anon precisa do privilégio na tabela.
grant select, insert, update, delete on public.escalas to anon, authenticated;
grant select, insert, update, delete on public.funcionarios to anon, authenticated;
grant select, insert, update, delete on public.marcacoes to anon, authenticated;
grant select, insert, update, delete on public.ocorrencias to anon, authenticated;
grant select, insert, update, delete on public.anotacoes to anon, authenticated;
