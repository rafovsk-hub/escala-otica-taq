-- ============================================================
-- Libera acesso total para o usuário "rafael" (dono do sistema)
-- Rode no SQL Editor do Supabase da Escala. Pode rodar de novo
-- sem problema (idempotente).
--
-- Por quê: a linha do rafael em public.usuarios estava sem
-- super_admin / com permissões parciais, então ele não via tudo
-- liberado e não conseguia cadastrar usuários nem editar as
-- permissões dos outros. O painel já trata o login "rafael"
-- como ADMIN sempre; este SQL acerta também o banco, que é
-- quem manda nas gravações (RLS).
-- ============================================================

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

-- Conferência: tem que voltar 1 linha, super_admin = true, ativo = true.
-- Se voltar 0 linhas, o username gravado é outro: rode a consulta
-- abaixo para ver os usernames existentes e me avise.
select username, nome, super_admin, ativo
from public.usuarios
where lower(username) = 'rafael';

-- select username, nome, super_admin, ativo from public.usuarios order by username;
