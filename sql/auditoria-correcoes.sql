-- ============================================================
-- Auditoria 2026-12-14 — correções de banco
-- Rode no SQL Editor do Supabase da Escala. Idempotente.
--
-- O que corrige:
-- 1) App do funcionário abria vazio: anon não lia `escalas`
--    (sem policy pública). Nascem views públicas enxutas:
--    empresas_publico (sem CNPJ/telefone/logo),
--    escalas_publico (sem observação), marcacoes_publico
--    (sem motivo/observação) e funcionarios_publico ganha
--    categoria/turno/horário/primeiro plantão, só ativos.
--    Depois disso, anon perde leitura direta de
--    empresas/escalas/marcacoes.
-- 2) Logs forjáveis: gatilho força username/nome/empresa de
--    quem está logado; leitura dos logs só do login rafael.
-- 3) Administrador: vale a matriz (usuarios cadastrar+editar),
--    não só o rótulo _perfil; casts seguros.
-- 4) Empresas (criar/editar/dados): só o login rafael.
-- 5) Lista de usuários via API: só quem tem usuarios/visualizar
--    (ou Administrador/SuperAdmin), além da própria linha.
-- ============================================================

begin;

-- ---------- 1) Views públicas do app do funcionário ----------
create or replace view public.empresas_publico as
  select id, nome, slug, ativo, criado_em
  from public.empresas
  where ativo = true;
grant select on public.empresas_publico to anon, authenticated;

create or replace view public.escalas_publico as
  select id, nome, tipo, modo, dias_trabalho, dias_folga,
         ciclo_inicio, entrada, saida, intervalo_min,
         horas_trabalho, horas_descanso,
         dias_ciclo_trabalho, dias_ciclo_folga, turno, empresa_id
  from public.escalas;
grant select on public.escalas_publico to anon, authenticated;

create or replace view public.marcacoes_publico as
  select id, funcionario_id, data, tipo, empresa_id
  from public.marcacoes;
grant select on public.marcacoes_publico to anon, authenticated;

-- Mantém as colunas antigas na mesma ordem e acrescenta no fim.
create or replace view public.funcionarios_publico as
  select f.id, f.nome, f.cargo, f.escala_id, f.situacao, f.empresa_id,
         f.setor, f.turno, f.hora_inicio, f.hora_fim, f.data_inicio_ciclo,
         c.nome as categoria_nome
  from public.funcionarios f
  left join public.categorias_escala c on c.id = f.categoria_id
  where f.situacao is null or f.situacao = 'ativo';
grant select on public.funcionarios_publico to anon, authenticated;

-- Anon não lê mais as tabelas cruas (só as views enxutas).
drop policy if exists empresas_leitura_publica on public.empresas;
revoke select on public.empresas from anon;
revoke select on public.escalas from anon;
revoke select on public.marcacoes from anon;

-- ---------- 2) Logs: identidade forçada + leitura só rafael ----------
create or replace function public.is_rafael()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.usuarios u
    where u.id = auth.uid()
      and lower(u.username) = 'rafael'
      and u.ativo is not false
  );
$$;

create or replace function public.logs_forcar_identidade()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  u record;
begin
  select username, nome, empresa_id into u
  from public.usuarios
  where id = auth.uid() and ativo is not false;
  if not found then
    raise exception 'sem permissao para gravar logs';
  end if;
  new.usuario_id := auth.uid();
  new.username := u.username;
  new.nome := coalesce(u.nome, u.username);
  if new.empresa_id is null then
    new.empresa_id := u.empresa_id;
  end if;
  return new;
end;
$$;

drop trigger if exists logs_forcar_identidade_trg on public.logs_sistema;
create trigger logs_forcar_identidade_trg
  before insert on public.logs_sistema
  for each row execute function public.logs_forcar_identidade();

drop policy if exists logs_sistema_select on public.logs_sistema;
create policy logs_sistema_select on public.logs_sistema
  for select to authenticated
  using (public.is_rafael());

-- ---------- 3) Administrador pela matriz, casts seguros ----------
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
      and lower(u.username) <> 'rafael'
      and (u.permissoes -> 'usuarios' ->> 'cadastrar') = 'true'
      and (u.permissoes -> 'usuarios' ->> 'editar') = 'true'
  );
$$;

create or replace function public.perms_tem_configuracoes(p jsonb)
returns boolean
language sql
immutable
as $$
  select (p -> 'configuracoes' ->> 'visualizar') = 'true'
      or (p -> 'configuracoes' ->> 'editar') = 'true'
      or (p -> 'configuracoes' ->> 'cadastrar') = 'true'
      or (p -> 'configuracoes' ->> 'excluir') = 'true';
$$;

-- ---------- 4) Empresas: criar/editar só o rafael ----------
drop policy if exists empresas_super_admin on public.empresas;
create policy empresas_super_admin on public.empresas
  for all to authenticated
  using (public.is_rafael())
  with check (public.is_rafael());

-- ---------- 5) Quem pode listar usuários via API ----------
create or replace function public.pode_ver_usuarios()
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
      and (
        coalesce(u.super_admin, false)
        or lower(u.username) = 'rafael'
        or (u.permissoes -> 'usuarios' ->> 'visualizar') = 'true'
        or (u.permissoes ->> 'gerenciar_usuarios') = 'true'
      )
  );
$$;

drop policy if exists usuarios_select on public.usuarios;
create policy usuarios_select on public.usuarios
  for select to authenticated
  using (
    id = auth.uid()
    or public.is_super_admin()
    or (public.pode_ver_usuarios() and empresa_id = public.minha_empresa())
  );

commit;

-- Conferência rápida (opcional): as 4 views devem existir.
select table_name
from information_schema.views
where table_schema = 'public'
  and table_name in ('empresas_publico','escalas_publico',
                     'marcacoes_publico','funcionarios_publico')
order by table_name;
