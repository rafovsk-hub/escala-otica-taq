-- ============================================================
-- ESCALA — DADOS DA EMPRESA (Configurações)
-- Adiciona CNPJ, telefone/WhatsApp e logo na tabela empresas.
-- A logo (imagem reduzida no aparelho, guardada como texto)
-- sai no cabeçalho dos relatórios e da escala impressa,
-- junto com nome, CNPJ e telefone da empresa ativa.
-- Idempotente: pode rodar mais de uma vez sem quebrar nada.
-- Não muda nenhuma política de segurança: quem grava em
-- empresas continua sendo só o SuperAdmin (policy
-- empresas_super_admin do multi-empresa.sql); os demais
-- usuários só visualizam os dados da própria empresa.
-- ============================================================

alter table public.empresas add column if not exists cnpj     text;
alter table public.empresas add column if not exists telefone text;
alter table public.empresas add column if not exists logo     text;

comment on column public.empresas.cnpj     is 'CNPJ da empresa (só números), exibido nos relatórios';
comment on column public.empresas.telefone is 'Telefone/WhatsApp da empresa (só números), exibido nos relatórios';
comment on column public.empresas.logo     is 'Logo da empresa como data URL (imagem reduzida no aparelho), exibida nos relatórios e na escala impressa';
