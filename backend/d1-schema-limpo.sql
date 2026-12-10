CREATE TABLE IF NOT EXISTS escalas (
  id TEXT PRIMARY KEY,
  nome TEXT NOT NULL,
  tipo TEXT NOT NULL,
  modo TEXT NOT NULL DEFAULT 'fixa',
  entrada TEXT,
  saida TEXT,
  intervalo_min INTEGER NOT NULL DEFAULT 60,
  dias_trabalho TEXT NOT NULL DEFAULT '[]',
  dias_folga TEXT NOT NULL DEFAULT '[]',
  ciclo_inicio TEXT,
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
  admissao TEXT,
  situacao TEXT NOT NULL DEFAULT 'ativo',
  observacao TEXT NOT NULL DEFAULT '',
  escala_id TEXT REFERENCES escalas(id),
  created_at TEXT NOT NULL DEFAULT (datetime('now')),
  updated_at TEXT NOT NULL DEFAULT (datetime('now'))
);
CREATE INDEX IF NOT EXISTS idx_funcionarios_escala ON funcionarios(escala_id);
CREATE INDEX IF NOT EXISTS idx_funcionarios_nome ON funcionarios(nome);
CREATE TABLE IF NOT EXISTS marcacoes (
  id TEXT PRIMARY KEY,
  funcionario_id TEXT NOT NULL REFERENCES funcionarios(id),
  data TEXT NOT NULL,
  tipo TEXT NOT NULL,
  motivo TEXT NOT NULL DEFAULT '',
  observacao TEXT NOT NULL DEFAULT '',
  created_at TEXT NOT NULL DEFAULT (datetime('now')),
  UNIQUE(funcionario_id, data, tipo)
);
CREATE INDEX IF NOT EXISTS idx_marcacoes_func_data ON marcacoes(funcionario_id, data);
CREATE TABLE IF NOT EXISTS ocorrencias (
  id TEXT PRIMARY KEY,
  funcionario_id TEXT NOT NULL REFERENCES funcionarios(id),
  tipo TEXT NOT NULL,
  data TEXT NOT NULL,
  hora TEXT,
  motivo TEXT NOT NULL DEFAULT '',
  observacao TEXT NOT NULL DEFAULT '',
  created_at TEXT NOT NULL DEFAULT (datetime('now'))
);
CREATE INDEX IF NOT EXISTS idx_ocorrencias_func_data ON ocorrencias(funcionario_id, data);
CREATE TABLE IF NOT EXISTS anotacoes (
  id TEXT PRIMARY KEY,
  funcionario_id TEXT NOT NULL REFERENCES funcionarios(id),
  categoria TEXT NOT NULL DEFAULT 'geral',
  texto TEXT NOT NULL,
  data TEXT NOT NULL DEFAULT (date('now')),
  created_at TEXT NOT NULL DEFAULT (datetime('now'))
);
CREATE INDEX IF NOT EXISTS idx_anotacoes_func ON anotacoes(funcionario_id);
