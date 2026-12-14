-- ============================================================
-- Logs completos + Administrador criando usuários
-- Rode no SQL Editor do Supabase da Escala. Pode rodar de novo
-- sem problema (idempotente).
--
-- O que este SQL faz:
-- 1) Cria public.logs_sistema (histórico de ações): todo usuário
--    logado GRAVA os próprios logs; só SuperAdmin LÊ; ninguém
--    edita nem apaga log pelo aplicativo (histórico imutável).
-- 2) Permite ao perfil Administrador criar usuários e alterar
--    permissões de outras pessoas — SEM liberar Configurações,
--    SEM criar/promover SuperAdmin e SEM mexer no rafael ou em
--    outro SuperAdmin (travas no RLS e nos gatilhos).
--
-- Retenção: os logs crescem com o uso (cada marcação da escala
-- vira um registro). Não há exclusão automática: de tempos em
-- tempos o Rafael pode limpar os antigos aqui no SQL Editor,
-- ex.: delete from public.logs_sistema
--       where criado_em < now() - interval '12 months';
-- ============================================================

-- ---------- 1) Tabela de logs ----------
create table if not exists public.logs_sistema (
  id uuid primary key default gen_random_uuid(),
  criado_em timestamptz not null default now(),
  empresa_id uuid references public.empresas(id) on delete set null,
  usuario_id uuid,
  username text,
  nome text,
  acao text not null,
  modulo text not null,
  descricao text not null,
  detalhes jsonb not null default '{}'::jsonb
);

create index if not exists logs_sistema_criado_em_idx
  on public.logs_sistema (criado_em desc);
create index if not exists logs_sistema_empresa_idx
  on public.logs_sistema (empresa_id, criado_em desc);
create index if not exists logs_sistema_username_idx
  on public.logs_sistema (username, criado_em desc);

alter table public.logs_sistema enable row level security;

revoke all on public.logs_sistema from anon;
grant select, insert on public.logs_sistema to authenticated;

-- Gravar: só os próprios logs (usuario_id = quem está logado).
drop policy if exists logs_sistema_insert on public.logs_sistema;
create policy logs_sistema_insert on public.logs_sistema
  for insert to authenticated
  with check (usuario_id = auth.uid());

-- Ler: somente SuperAdmin (o Rafael). Sem update/delete para
-- usuários do aplicativo: o histórico não pode ser adulterado.
drop policy if exists logs_sistema_select on public.logs_sistema;
create policy logs_sistema_select on public.logs_sistema
  for select to authenticated
  using (public.is_super_admin());

-- ---------- 2) Quem é Administrador (perfil) ----------
-- Administrador = permissoes._perfil = 'administrador' OU
-- usuarios.cadastrar + usuarios.editar na matriz. SuperAdmin
-- não entra aqui (ele já pode tudo pelas regras existentes).
create or replace function public.is_administrador()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.usuarios u
    where u.id = auth.uid()
      and u.ativo is not false
      and coalesce(u.super_admin, false) = false
      and (
        u.permissoes ->> '_perfil' = 'administrador'
        or (
          coalesce((u.permissoes -> 'usuarios' ->> 'cadastrar')::boolean, false)
          and coalesce((u.permissoes -> 'usuarios' ->> 'editar')::boolean, false)
        )
      )
  );
$$;

-- A linha alvo libera Configurações? (qualquer ação ligada)
create or replace function public.perms_tem_configuracoes(p jsonb)
returns boolean
language sql
immutable
as $$
  select coalesce((p -> 'configuracoes' ->> 'visualizar')::boolean, false)
      or coalesce((p -> 'configuracoes' ->> 'editar')::boolean, false)
      or coalesce((p -> 'configuracoes' ->> 'cadastrar')::boolean, false)
      or coalesce((p -> 'configuracoes' ->> 'excluir')::boolean, false);
$$;

-- ---------- 3) RLS de usuarios para o Administrador ----------
-- Políticas permissivas somam com as existentes (SuperAdmin
-- continua podendo tudo). Administrador: enxerga os usuários
-- da própria empresa, cria e altera — nunca SuperAdmin,
-- nunca com Configurações liberado, nunca fora da empresa.
drop policy if exists usuarios_administrador_select on public.usuarios;
create policy usuarios_administrador_select on public.usuarios
  for select to authenticated
  using (
    public.is_administrador()
    and empresa_id = public.minha_empresa()
  );

drop policy if exists usuarios_administrador_insert on public.usuarios;
create policy usuarios_administrador_insert on public.usuarios
  for insert to authenticated
  with check (
    public.is_administrador()
    and coalesce(super_admin, false) = false
    and not public.perms_tem_configuracoes(permissoes)
    and empresa_id = public.minha_empresa()
    and lower(username) <> 'rafael'
  );

drop policy if exists usuarios_administrador_update on public.usuarios;
create policy usuarios_administrador_update on public.usuarios
  for update to authenticated
  using (
    public.is_administrador()
    and coalesce(super_admin, false) = false
    and lower(username) <> 'rafael'
    and id <> auth.uid()
    and empresa_id = public.minha_empresa()
  )
  with check (
    public.is_administrador()
    and coalesce(super_admin, false) = false
    and not public.perms_tem_configuracoes(permissoes)
    and lower(username) <> 'rafael'
    and empresa_id = public.minha_empresa()
  );

-- ---------- 4) Gatilhos de proteção (revisados) ----------
-- protege_usuarios_update já existia e barrava até o SQL
-- Editor. Nova versão: SQL Editor/service_role passam;
-- SuperAdmin passa (com as proteções do rafael/último admin
-- no aplicativo); Administrador tem as travas duras abaixo;
-- usuário comum só altera o próprio nome.
create or replace function public.protege_usuarios_update()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  -- SQL Editor (postgres) e service_role: manutenção do dono.
  if auth.uid() is null or current_user in ('postgres', 'service_role', 'supabase_admin') then
    return new;
  end if;

  if public.is_super_admin() then
    return new;
  end if;

  if public.is_administrador() then
    if coalesce(old.super_admin, false) or lower(old.username) = 'rafael' then
      raise exception 'Administrador não pode alterar o Superadmin Rafael nem outro SuperAdmin';
    end if;
    if old.id = auth.uid() then
      raise exception 'Administrador não pode alterar as próprias permissões';
    end if;
    if coalesce(new.super_admin, false) then
      raise exception 'Administrador não pode criar nem promover SuperAdmin';
    end if;
    if public.perms_tem_configuracoes(new.permissoes) then
      raise exception 'Administrador não pode liberar o menu Configurações';
    end if;
    if new.empresa_id is distinct from old.empresa_id then
      raise exception 'Administrador só gerencia usuários da própria empresa';
    end if;
    return new;
  end if;

  -- Usuário comum: só a própria linha, sem mexer em
  -- permissões/status/empresa/username/super_admin.
  if old.id <> auth.uid()
     or new.super_admin is distinct from old.super_admin
     or new.permissoes is distinct from old.permissoes
     or new.ativo is distinct from old.ativo
     or new.empresa_id is distinct from old.empresa_id
     or new.username is distinct from old.username then
    raise exception 'sem permissao para alterar esses campos';
  end if;
  return new;
end;
$$;

drop trigger if exists trg_protege_usuarios_update on public.usuarios;
create trigger trg_protege_usuarios_update
  before update on public.usuarios
  for each row execute function public.protege_usuarios_update();

create or replace function public.protege_usuarios_insert()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if auth.uid() is null or current_user in ('postgres', 'service_role', 'supabase_admin') then
    return new;
  end if;
  if public.is_super_admin() then
    return new;
  end if;
  if public.is_administrador() then
    if coalesce(new.super_admin, false) then
      raise exception 'Administrador não pode criar SuperAdmin';
    end if;
    if public.perms_tem_configuracoes(new.permissoes) then
      raise exception 'Administrador não pode liberar o menu Configurações';
    end if;
    if lower(new.username) = 'rafael' then
      raise exception 'Nome de usuário reservado';
    end if;
    return new;
  end if;
  -- Primeiro acesso / cadastro da própria linha: sem virar
  -- SuperAdmin por conta própria (a promoção do primeiro
  -- usuário segue o fluxo que já existia no aplicativo/SQL).
  if new.id <> auth.uid() then
    raise exception 'sem permissao para criar usuários';
  end if;
  if coalesce(new.super_admin, false)
     and exists (select 1 from public.usuarios) then
    raise exception 'SuperAdmin só no primeiro acesso (tabela vazia)';
  end if;
  return new;
end;
$$;

drop trigger if exists trg_protege_usuarios_insert on public.usuarios;
create trigger trg_protege_usuarios_insert
  before insert on public.usuarios
  for each row execute function public.protege_usuarios_insert();

-- Conferência rápida (opcional): tabela criada e políticas.
select 'logs_sistema pronta' as resultado,
       (select count(*) from public.logs_sistema) as logs_existentes;
