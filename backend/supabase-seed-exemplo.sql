-- Seed de exemplo (opcional, só para teste). Rodar DEPOIS do supabase-schema.sql.
insert into public.escalas (id, nome, tipo, modo, entrada, saida, intervalo_min, dias_trabalho, dias_folga, ciclo_inicio, folgas_extras_mes, observacao) values
('sc1','Loja - 5x2 Fixo Manhã','5x2','fixa','08:00','16:24',60,'[1,2,3,4,5]'::jsonb,'[0,6]'::jsonb,'2026-12-07',1,''),
('sc2','Produção - 5x2 Rodízio','5x2','rodizio','07:00','15:24',60,'[]'::jsonb,'[]'::jsonb,'2026-12-09',1,''),
('sc3','Atendimento - 5x2 Rodízio Tarde','5x2','rodizio','09:00','17:24',60,'[]'::jsonb,'[]'::jsonb,'2026-12-08',2,''),
('sc4','Manutenção - 6x2','6x2','fixa','07:00','15:00',60,'[]'::jsonb,'[]'::jsonb,null,1,''),
('sc5','Segurança - 12x36 Noite','12x36','fixa','18:00','06:00',60,'[]'::jsonb,'[]'::jsonb,null,0,'')
on conflict (id) do nothing;

insert into public.funcionarios (id, nome, cpf, rg, cargo, setor, telefone, email, admissao, situacao, observacao, escala_id) values
('e1','Ana Clara Ribeiro Santos','','','Vendedora','Loja','','','2026-01-06','ativo','','sc1'),
('e2','Bruno Henrique Almeida Costa','','','Operador','Produção','','','2026-02-03','ativo','','sc2'),
('e3','Carla Fernanda Oliveira Lima','','','Atendente','Atendimento','','','2026-03-10','ativo','','sc3'),
('e4','Diego Martins Ferreira','','','Técnico','Manutenção','','','2026-04-01','ativo','','sc4'),
('e5','Eduarda Souza Carvalho','','','Vendedora','Loja','','','2026-05-12','ativo','','sc1'),
('e6','Felipe Augusto Rocha Mendes','','','Operador','Produção','','','2026-06-02','ativo','','sc2'),
('e7','Gabriela Nunes Pereira','','','Atendente','Atendimento','','','2026-07-07','ativo','','sc3'),
('e8','Henrique Barbosa Teixeira','','','Vigilante','Segurança','','','2026-08-04','ativo','','sc5')
on conflict (id) do nothing;
