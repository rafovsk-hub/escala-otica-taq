-- Escala Ótica Taq — dados de EXEMPLO para o D1 (opcional, só para teste)
-- Rode DEPOIS do backend/d1-schema.sql. Não rode em produção com funcionários reais
-- sem antes apagar estes exemplos: DELETE FROM funcionarios; DELETE FROM escalas;
-- Os CPFs/telefones/emails abaixo são fictícios, iguais aos da versão de teste.

INSERT OR IGNORE INTO escalas (id, nome, tipo, modo, entrada, saida, intervalo_min, dias_trabalho, dias_folga, ciclo_inicio, folgas_extras_mes, observacao) VALUES
('sc1', 'Loja — 5x2 Fixo Manhã', '5x2', 'fixa', '08:00', '16:24', 60, '[]', '[0,6]', '2026-12-07', 1, 'Sábado e domingo de folga fixa.'),
('sc2', 'Produção — 5x2 Rodízio', '5x2', 'rodizio', '07:00', '15:24', 60, '[]', '[]', '2026-12-07', 1, 'Folga gira em ciclo contínuo de 7 dias.'),
('sc3', 'Atendimento — 5x2 Rodízio Tarde', '5x2', 'rodizio', '09:00', '17:24', 60, '[]', '[]', '2026-12-09', 2, ''),
('sc4', 'Manutenção — 6x2', '6x2', 'rodizio', '07:00', '15:00', 60, '[]', '[]', '2026-12-08', 1, 'Plantão de manutenção.'),
('sc5', 'Segurança — 12x36 Noite', '12x36', 'rodizio', '18:00', '06:00', 60, '[]', '[]', '2026-12-07', 0, 'Turno da noite.');

INSERT OR IGNORE INTO funcionarios (id, nome, cpf, rg, cargo, setor, telefone, email, admissao, situacao, observacao, escala_id) VALUES
('e1', 'Ana Clara Ribeiro Santos', '384.215.907-22', '34.521.908-4', 'Operadora de Caixa', 'Loja', '(14) 99712-3045', 'ana.clara@empresa.com.br', '2023-03-13', 'ativo', 'Prefere atendimento no caixa 2.', 'sc1'),
('e2', 'Bruno Henrique Almeida Costa', '412.908.331-10', '41.207.556-1', 'Estoquista', 'Logística', '(14) 99680-2214', 'bruno.costa@empresa.com.br', '2022-08-01', 'ativo', '', 'sc2'),
('e3', 'Carla Fernanda Oliveira Lima', '298.447.615-38', '28.903.114-7', 'Atendente', 'Atendimento', '(14) 99845-9073', 'carla.lima@empresa.com.br', '2024-01-15', 'ativo', 'Faz faculdade à noite.', 'sc3'),
('e4', 'Diego Martins Ferreira', '356.120.884-55', '39.118.240-2', 'Auxiliar de Produção', 'Produção', '(14) 99733-6180', 'diego.ferreira@empresa.com.br', '2021-11-08', 'ativo', '', 'sc1'),
('e5', 'Eduarda Souza Carvalho', '471.663.209-91', '45.882.017-9', 'Recepcionista', 'Administrativo', '(14) 99612-7745', 'eduarda.souza@empresa.com.br', '2023-06-05', 'ativo', '', 'sc3'),
('e6', 'Felipe Augusto Rocha Mendes', '329.574.108-64', '31.664.902-5', 'Técnico de Manutenção', 'Manutenção', '(14) 99790-3358', 'felipe.rocha@empresa.com.br', '2020-02-17', 'ativo', 'Atende chamados de plantão.', 'sc4'),
('e7', 'Gabriela Nunes Pereira', '405.291.837-47', '44.019.773-3', 'Auxiliar de Limpeza', 'Limpeza', '(14) 99821-5506', 'gabriela.nunes@empresa.com.br', '2024-09-02', 'ativo', '', 'sc1'),
('e8', 'Henrique Barbosa Teixeira', '377.840.592-13', '36.552.481-0', 'Vigia Noturno', 'Segurança', '(14) 99647-8821', 'henrique.teixeira@empresa.com.br', '2019-05-20', 'ativo', 'Turno da noite.', 'sc5');
