-- ============================================================
-- ESCALA — CATEGORIAS DE ESCALA (SETORES), PADRÕES
-- PERSONALIZÁVEIS E TURNO DIURNO/NOTURNO
--
-- Pensado para cliente hospitalar: categorias como
-- "Enfermeiros e Técnicos de Enfermagem", "Recepção" e
-- "Farmácia", cada funcionário com turno diurno/noturno e
-- padrões 5x2, 6x1, 6x2, 12x36, 12x42, 12x44 ou
-- personalizado.
--
-- Seguro rodar com o sistema em uso e seguro rodar de novo
-- (idempotente): só cria o que ainda não existe e não apaga
-- nem altera nenhum dado atual. Enquanto este SQL não for
-- rodado, o painel continua funcionando exatamente como hoje
-- (ele detecta a ausência das tabelas/colunas e esconde os
-- recursos novos, mostrando um aviso).
--
-- Pré-requisito: o sql/multi-empresa.sql já rodado (tabela
-- empresas, funções minha_empresa() e is_super_admin() e o
-- gatilho preencher_empresa()).
-- ============================================================

-- 1) Tabela de categorias de escala (setores), por empresa.
--    Ex.: Enfermeiros e Técnicos de Enfermagem, Recepção,
--    Farmácia — criadas pelo botão de modelo no painel ou
--    manualmente, com nome e cor livres.
create table if not exists public.categorias_escala (
  id uuid primary key default gen_random_uuid(),
  empresa_id uuid references public.empresas(id),
  nome text not null,
  cor text,
  ativo boolean not null default true,
  created_at timestamptz not null default now()
);

create index if not exists idx_categorias_escala_empresa
  on public.categorias_escala (empresa_id);

-- Se o front-end não mandar a empresa, usa a do usuário logado
-- (mesmo gatilho das outras tabelas de dados).
drop trigger if exists trg_empresa on public.categorias_escala;
create trigger trg_empresa before insert on public.categorias_escala
  for each row execute function public.preencher_empresa();

-- 2) Isolamento por empresa no banco (mesmo padrão do
--    multi-empresa.sql): cada usuário só acessa as categorias
--    da própria empresa; o SuperAdmin acessa todas.
--    Sem acesso anônimo: o app do funcionário não lê categorias
--    (a view funcionarios_publico fica intocada de propósito).
alter table public.categorias_escala enable row level security;
drop policy if exists empresa_isolada on public.categorias_escala;
create policy empresa_isolada on public.categorias_escala
  for all to authenticated
  using (public.is_super_admin() or empresa_id = public.minha_empresa())
  with check (public.is_super_admin() or empresa_id = public.minha_empresa());

grant select, insert, update, delete on public.categorias_escala to authenticated;
revoke all on public.categorias_escala from anon;

-- 3) Funcionário: categoria, turno, horário e âncora do ciclo.
--    - categoria_id: setor do funcionário (ao excluir a
--      categoria, o funcionário fica "sem categoria", sem
--      perder o cadastro);
--    - turno: 'diurno' ou 'noturno' (vazio = usa o da escala);
--    - hora_inicio / hora_fim: horário do plantão
--      (ex.: 07:00–19:00 diurno, 19:00–07:00 noturno);
--    - data_inicio_ciclo: primeiro dia de trabalho do ciclo
--      DESTA pessoa — é a âncora da alternância do 12x36,
--      12x42, 12x44, rodízio etc. (vazio = usa o ciclo da
--      escala ou a data de admissão).
alter table public.funcionarios
  add column if not exists categoria_id uuid
    references public.categorias_escala(id) on delete set null;
alter table public.funcionarios add column if not exists turno text;
alter table public.funcionarios add column if not exists hora_inicio time;
alter table public.funcionarios add column if not exists hora_fim time;
alter table public.funcionarios add column if not exists data_inicio_ciclo date;

create index if not exists idx_funcionarios_categoria
  on public.funcionarios (categoria_id);

-- Turno só aceita diurno/noturno (ou vazio).
do $$
begin
  if not exists (
    select 1 from pg_constraint
    where conname = 'funcionarios_turno_check'
      and conrelid = 'public.funcionarios'::regclass
  ) then
    alter table public.funcionarios
      add constraint funcionarios_turno_check
      check (turno is null or turno in ('diurno', 'noturno'));
  end if;
end $$;

-- 4) Escala (padrão): horas do plantão/descanso, ciclo
--    personalizado e turno padrão.
--    - horas_trabalho: horas de cada plantão/dia trabalhado
--      (12 nas escalas 12x*, 8 nas demais) — é o multiplicador
--      das horas nos relatórios;
--    - horas_descanso: descanso entre plantões (36, 42 ou 44
--      nas escalas 12x36, 12x42 e 12x44);
--    - dias_ciclo_trabalho / dias_ciclo_folga: ciclo do padrão
--      personalizado (ex.: 4 dias de trabalho x 2 de folga);
--    - turno: turno padrão da escala ('diurno'/'noturno'),
--      que o funcionário pode sobrescrever no cadastro dele.
--    A coluna tipo já é texto livre, então os novos valores
--    '12x42', '12x44' e 'personalizado' cabem sem alteração
--    (o 5x2 continua gravado como tipo '5x2' + modo
--    'fixa'/'rodizio', como já era).
alter table public.escalas add column if not exists horas_trabalho numeric;
alter table public.escalas add column if not exists horas_descanso numeric;
alter table public.escalas add column if not exists dias_ciclo_trabalho int;
alter table public.escalas add column if not exists dias_ciclo_folga int;
alter table public.escalas add column if not exists turno text;

do $$
begin
  if not exists (
    select 1 from pg_constraint
    where conname = 'escalas_turno_check'
      and conrelid = 'public.escalas'::regclass
  ) then
    alter table public.escalas
      add constraint escalas_turno_check
      check (turno is null or turno in ('diurno', 'noturno'));
  end if;
end $$;

-- ============================================================
-- Pronto. Depois de rodar este SQL, recarregue o painel:
-- Menu > Categorias de escala (botão de modelo hospitalar),
-- Menu > Escalas / Padrões (12x36, 12x42, 12x44, 5x2...) e
-- no cadastro de cada funcionário escolha categoria, escala,
-- turno, horário e o início do ciclo.
-- ============================================================
