-- ============================================================
-- ESCALA MULTI-EMPRESA
-- Cria a tabela empresas, vincula todos os dados atuais a uma
-- empresa "Ótica" e isola os dados por empresa no banco (RLS).
-- Seguro rodar com o sistema em uso: o front-end antigo continua
-- funcionando (um gatilho preenche a empresa automaticamente).
-- ============================================================

-- 1) Tabela de empresas
create table if not exists public.empresas (
  id uuid primary key default gen_random_uuid(),
  nome text not null,
  slug text not null unique,
  ativo boolean not null default true,
  criado_em timestamptz not null default now()
);

-- 2) Empresa atual (ótica) — os dados que já existem são dela
insert into public.empresas (nome, slug)
values ('Ótica', 'otica')
on conflict (slug) do nothing;

-- 3) Coluna empresa_id em todas as tabelas de dados e usuários
alter table public.usuarios       add column if not exists empresa_id uuid references public.empresas(id);
alter table public.funcionarios   add column if not exists empresa_id uuid references public.empresas(id);
alter table public.escalas        add column if not exists empresa_id uuid references public.empresas(id);
alter table public.marcacoes      add column if not exists empresa_id uuid references public.empresas(id);
alter table public.ocorrencias    add column if not exists empresa_id uuid references public.empresas(id);
alter table public.anotacoes      add column if not exists empresa_id uuid references public.empresas(id);
alter table public.cargos         add column if not exists empresa_id uuid references public.empresas(id);
alter table public.tipos_ocorrencia add column if not exists empresa_id uuid references public.empresas(id);

-- 4) Tudo que já existe passa a ser da Ótica
update public.usuarios        set empresa_id = (select id from public.empresas where slug = 'otica') where empresa_id is null;
update public.funcionarios    set empresa_id = (select id from public.empresas where slug = 'otica') where empresa_id is null;
update public.escalas         set empresa_id = (select id from public.empresas where slug = 'otica') where empresa_id is null;
update public.marcacoes       set empresa_id = (select id from public.empresas where slug = 'otica') where empresa_id is null;
update public.ocorrencias     set empresa_id = (select id from public.empresas where slug = 'otica') where empresa_id is null;
update public.anotacoes       set empresa_id = (select id from public.empresas where slug = 'otica') where empresa_id is null;
update public.cargos          set empresa_id = (select id from public.empresas where slug = 'otica') where empresa_id is null;
update public.tipos_ocorrencia set empresa_id = (select id from public.empresas where slug = 'otica') where empresa_id is null;

-- 5) Função: empresa do usuário logado (null se não for membro ativo)
create or replace function public.minha_empresa()
returns uuid
language sql stable security definer set search_path = public
as $$
  select empresa_id from public.usuarios
  where id = auth.uid() and ativo = true
$$;

-- 6) Gatilho: se o front-end não mandar a empresa, usa a do usuário
create or replace function public.preencher_empresa()
returns trigger
language plpgsql security definer set search_path = public
as $$
begin
  if new.empresa_id is null then
    new.empresa_id := public.minha_empresa();
  end if;
  return new;
end;
$$;

drop trigger if exists trg_empresa on public.funcionarios;
create trigger trg_empresa before insert on public.funcionarios
  for each row execute function public.preencher_empresa();
drop trigger if exists trg_empresa on public.escalas;
create trigger trg_empresa before insert on public.escalas
  for each row execute function public.preencher_empresa();
drop trigger if exists trg_empresa on public.marcacoes;
create trigger trg_empresa before insert on public.marcacoes
  for each row execute function public.preencher_empresa();
drop trigger if exists trg_empresa on public.ocorrencias;
create trigger trg_empresa before insert on public.ocorrencias
  for each row execute function public.preencher_empresa();
drop trigger if exists trg_empresa on public.anotacoes;
create trigger trg_empresa before insert on public.anotacoes
  for each row execute function public.preencher_empresa();
drop trigger if exists trg_empresa on public.cargos;
create trigger trg_empresa before insert on public.cargos
  for each row execute function public.preencher_empresa();
drop trigger if exists trg_empresa on public.tipos_ocorrencia;
create trigger trg_empresa before insert on public.tipos_ocorrencia
  for each row execute function public.preencher_empresa();

-- 7) Isolamento no banco: cada usuário só acessa a própria empresa
--    (SuperAdmin acessa todas, para poder administrar)
alter table public.empresas enable row level security;
drop policy if exists empresas_leitura_publica on public.empresas;
create policy empresas_leitura_publica on public.empresas
  for select to anon using (ativo = true);
drop policy if exists empresas_membros on public.empresas;
create policy empresas_membros on public.empresas
  for select to authenticated
  using (public.is_super_admin() or id = public.minha_empresa());
drop policy if exists empresas_super_admin on public.empresas;
create policy empresas_super_admin on public.empresas
  for all to authenticated
  using (public.is_super_admin())
  with check (public.is_super_admin());

-- Tabelas de dados: troca a política antiga "membros" pela isolada
do $$
declare t text;
begin
  foreach t in array array['funcionarios','escalas','marcacoes','ocorrencias','anotacoes','cargos','tipos_ocorrencia']
  loop
    execute format('drop policy if exists membros on public.%I', t);
    execute format('drop policy if exists empresa_isolada on public.%I', t);
    execute format(
      'create policy empresa_isolada on public.%I for all to authenticated '
      || 'using (public.is_super_admin() or empresa_id = public.minha_empresa()) '
      || 'with check (public.is_super_admin() or empresa_id = public.minha_empresa())', t);
  end loop;
end $$;

-- Usuários: cada um vê a si mesmo; gerentes veem os da própria
-- empresa; SuperAdmin vê todos. Ninguém muda de empresa sozinho.
drop policy if exists usuarios_select on public.usuarios;
create policy usuarios_select on public.usuarios
  for select to authenticated
  using (id = auth.uid() or public.is_super_admin()
         or empresa_id = public.minha_empresa());
drop policy if exists usuarios_insert on public.usuarios;
create policy usuarios_insert on public.usuarios
  for insert to authenticated
  with check (public.is_super_admin()
              or empresa_id = public.minha_empresa()
              or not exists (select 1 from public.usuarios));
drop policy if exists usuarios_update on public.usuarios;
create policy usuarios_update on public.usuarios
  for update to authenticated
  using (id = auth.uid() or public.is_super_admin()
         or empresa_id = public.minha_empresa())
  with check (public.is_super_admin()
              or empresa_id = public.minha_empresa());

-- 8) View pública do app do funcionário, agora com a empresa
create or replace view public.funcionarios_publico as
  select id, nome, cargo, escala_id, situacao, empresa_id
  from public.funcionarios;
grant select on public.funcionarios_publico to anon, authenticated;
grant select on public.empresas to anon, authenticated;

-- Correção 2026-12-11: liberar gravação na tabela empresas
-- (o RLS continua restringindo: só SuperAdmin cria/edita)
grant select, insert, update, delete on public.empresas to authenticated;
