-- Escala Ótica Taq — schema Cloudflare D1 (SQLite)
-- Banco: D1, nome sugerido: escala-otica-taq
-- Como rodar: Cloudflare Dashboard > Workers & Pages > D1 > escala-otica-taq
--   > Console, cole este arquivo e execute. Ou: wrangler d1 execute escala-otica-taq --file backend/d1-schema.sql
-- Este schema NÃO apaga dados: CREATE TABLE IF NOT EXISTS.

CREATE TABLE IF NOT EXISTS escalas (
  id TEXT PRIMARY KEY,
  nome TEXT NOT NULL,
  tipo TEXT NOT NULL, -- 5x2, 6x1, 6x2, 12x36
  modo TEXT NOT NULL DEFAULT 'fixa', -- fixa | rodizio
  entrada TEXT, -- HH:MM
  saida TEXT, -- HH:MM
  intervalo_min INTEGER NOT NULL DEFAULT 60,
  dias_trabalho TEXT NOT NULL DEFAULT '[]', -- JSON: [1,2,3,4,5]
  dias_folga TEXT NOT NULL DEFAULT '[]', -- JSON: [0,6]
  ciclo_inicio TEXT, -- YYYY-MM-DD, início do rodízio
  folgas_extras_mes INTEGER NOT NULL DEFAULT 0,
  observacao TEXT NOT NULL DEFAULT '',
  created_at TEXT NOT NULL DEFAULT (datetime('now')),
  updated_at TEXT NOT NULL DEFAULT (datetime('now'))
);

CREATE TABLE IF NOT EXISTS funcionarios (
  id TEXT PRIMARY KEY,
  nome TEXT NOT NULL,
  cpf TEXT,
  rg TEXT,
  cargo TEXT,
  setor TEXT,
  telefone TEXT,
  email TEXT,
  admissao TEXT, -- YYYY-MM-DD
  situacao TEXT NOT NULL DEFAULT 'ativo', -- ativo | afastado | desligado
  observacao TEXT NOT NULL DEFAULT '',
  escala_id TEXT REFERENCES escalas(id),
  created_at TEXT NOT NULL DEFAULT (datetime('now')),
  updated_at TEXT NOT NULL DEFAULT (datetime('now'))
);

CREATE INDEX IF NOT EXISTS idx_funcionarios_escala ON funcionarios(escala_id);
CREATE INDEX IF NOT EXISTS idx_funcionarios_nome ON funcionarios(nome);

-- Marcações por dia: folga extra, trabalho extra, férias, atestado, falta
CREATE TABLE IF NOT EXISTS marcacoes (
  id TEXT PRIMARY KEY,
  funcionario_id TEXT NOT NULL REFERENCES funcionarios(id),
  data TEXT NOT NULL, -- YYYY-MM-DD
  tipo TEXT NOT NULL, -- FOLGA_EXTRA | TRABALHO_EXTRA | FERIAS | ATESTADO | FALTA
  motivo TEXT NOT NULL DEFAULT '',
  observacao TEXT NOT NULL DEFAULT '',
  created_at TEXT NOT NULL DEFAULT (datetime('now')),
  UNIQUE(funcionario_id, data, tipo)
);

CREATE INDEX IF NOT EXISTS idx_marcacoes_func_data ON marcacoes(funcionario_id, data);

-- Ocorrências: atraso, falta, atestado, saída antecipada, chegada antecipada, hora extra, advertência
CREATE TABLE IF NOT EXISTS ocorrencias (
  id TEXT PRIMARY KEY,
  funcionario_id TEXT NOT NULL REFERENCES funcionarios(id),
  tipo TEXT NOT NULL,
  data TEXT NOT NULL, -- YYYY-MM-DD
  hora TEXT, -- HH:MM
  motivo TEXT NOT NULL DEFAULT '',
  observacao TEXT NOT NULL DEFAULT '',
  created_at TEXT NOT NULL DEFAULT (datetime('now'))
);

CREATE INDEX IF NOT EXISTS idx_ocorrencias_func_data ON ocorrencias(funcionario_id, data);

-- Anotações por funcionário: geral | desempenho | comportamento | elogio | advertencia | saude
CREATE TABLE IF NOT EXISTS anotacoes (
  id TEXT PRIMARY KEY,
  funcionario_id TEXT NOT NULL REFERENCES funcionarios(id),
  categoria TEXT NOT NULL DEFAULT 'geral',
  texto TEXT NOT NULL,
  data TEXT NOT NULL DEFAULT (date('now')),
  created_at TEXT NOT NULL DEFAULT (datetime('now'))
);

CREATE INDEX IF NOT EXISTS idx_anotacoes_func ON anotacoes(funcionario_id);
