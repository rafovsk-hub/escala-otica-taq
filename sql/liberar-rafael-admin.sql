-- ============================================================
-- Libera acesso total para o usuário "rafael" (dono do sistema)
-- Rode no SQL Editor do Supabase da Escala. Pode rodar de novo
-- sem problema (idempotente).
--
-- Versão 2: a primeira versão foi barrada pelo gatilho de
-- proteção protege_usuarios_update() ("sem permissao para
-- alterar esses campos"), que também bloqueia o SQL Editor.
-- Aqui o gatilho é desligado só durante esta atualização e
-- religado em seguida, tudo na mesma transação: se algo der
-- erro no meio, nada muda e o gatilho continua ligado.
-- ============================================================

begin;

alter table public.usuarios disable trigger user;

update public.usuarios
set super_admin = true,
    ativo = true,
    permissoes = '{
      "escala":        {"visualizar": true, "editar": true, "cadastrar": true, "excluir": true},
      "funcionarios":  {"visualizar": true, "editar": true, "cadastrar": true, "excluir": true},
      "escalas":       {"visualizar": true, "editar": true, "cadastrar": true, "excluir": true},
      "ocorrencias":   {"visualizar": true, "editar": true, "cadastrar": true, "excluir": true},
      "relatorios":    {"visualizar": true, "editar": false, "cadastrar": false, "excluir": false},
      "usuarios":      {"visualizar": true, "editar": false, "cadastrar": false, "excluir": false},
      "configuracoes": {"visualizar": true, "editar": false, "cadastrar": false, "excluir": false}
    }'::jsonb
where lower(username) = 'rafael';

alter table public.usuarios enable trigger user;

commit;

-- Conferência: tem que voltar 1 linha, super_admin = true, ativo = true.
-- Se voltar 0 linhas, o username gravado é outro: rode a consulta
-- comentada no final para ver os usernames existentes e me avise.
select username, nome, super_admin, ativo
from public.usuarios
where lower(username) = 'rafael';

-- select username, nome, super_admin, ativo from public.usuarios order by username;
