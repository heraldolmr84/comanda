-- =====================================================================
-- GICOD — Gerenciamento Inteligente de Comandas Digitais
-- SCHEMA COMPLETO (PostgreSQL 13+)
-- Atualizado em: 31/12/2026
-- =====================================================================
--
-- DELTA desde a última versão (para aplicar em banco existente):
--
--   ALTER TABLE estabelecimentos
--     ADD COLUMN razao_social VARCHAR(200),
--     ADD COLUMN inscricao_estadual VARCHAR(30),
--     ADD COLUMN logo_url VARCHAR(500);
--
--   ALTER TABLE produto_variacoes
--     ADD COLUMN em_promocao BOOLEAN NOT NULL DEFAULT false,
--     ADD COLUMN tipo_promocao VARCHAR(20)
--       CHECK (tipo_promocao IN ('porcentagem', 'valor_fixo')),
--     ADD COLUMN valor_promocao NUMERIC(10,2) DEFAULT 0,
--     ADD COLUMN promo_hora_inicio TIME DEFAULT NULL,
--     ADD COLUMN promo_hora_fim TIME DEFAULT NULL;
--
-- Se preferir recriar do zero: apague o banco, crie novamente e rode o
-- script inteiro. Todas as estruturas e triggers serão recriados.
-- =====================================================================


-- ---------------------------------------------------------------------
-- 0. EXTENSÕES E FUNÇÕES UTILITÁRIAS
-- ---------------------------------------------------------------------
CREATE EXTENSION IF NOT EXISTS unaccent;
CREATE EXTENSION IF NOT EXISTS pg_trgm;
CREATE EXTENSION IF NOT EXISTS pgcrypto;

CREATE OR REPLACE FUNCTION tg_set_atualizado_em() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
  NEW.atualizado_em := now();
  RETURN NEW;
END $$;


-- ---------------------------------------------------------------------
-- 1. FUNDAÇÃO (Estabelecimentos, Usuários, Mesas)
-- ---------------------------------------------------------------------
CREATE TABLE estabelecimentos (
  id                 BIGSERIAL PRIMARY KEY,
  nome               VARCHAR(150) NOT NULL,
  razao_social       VARCHAR(200),
  cnpj               VARCHAR(18),
  inscricao_estadual VARCHAR(30),
  telefone           VARCHAR(20),
  email              VARCHAR(150),
  endereco           TEXT,
  logo_url           VARCHAR(500),
  ativo              BOOLEAN NOT NULL DEFAULT true,
  criado_em          TIMESTAMPTZ NOT NULL DEFAULT now(),
  atualizado_em      TIMESTAMPTZ NOT NULL DEFAULT now(),
  excluido_em        TIMESTAMPTZ
);
CREATE UNIQUE INDEX uq_estabelecimentos_cnpj
  ON estabelecimentos (cnpj)
  WHERE excluido_em IS NULL AND cnpj IS NOT NULL;
CREATE TRIGGER trg_estabelecimentos_upd BEFORE UPDATE ON estabelecimentos
  FOR EACH ROW EXECUTE FUNCTION tg_set_atualizado_em();

CREATE TABLE usuarios (
  id                 BIGSERIAL PRIMARY KEY,
  estabelecimento_id BIGINT NOT NULL REFERENCES estabelecimentos(id) ON DELETE CASCADE,
  nome               VARCHAR(150) NOT NULL,
  email              VARCHAR(150) NOT NULL,
  senha_hash         VARCHAR(255) NOT NULL,
  perfil             VARCHAR(20) NOT NULL DEFAULT 'garcom'
                     CHECK (perfil IN ('admin','gerente','garcom','caixa','cozinha')),
  ativo              BOOLEAN NOT NULL DEFAULT true,
  criado_em          TIMESTAMPTZ NOT NULL DEFAULT now(),
  atualizado_em      TIMESTAMPTZ NOT NULL DEFAULT now(),
  excluido_em        TIMESTAMPTZ
);
CREATE UNIQUE INDEX uq_usuarios_email_por_estab
  ON usuarios (estabelecimento_id, email) WHERE excluido_em IS NULL;
CREATE TRIGGER trg_usuarios_upd BEFORE UPDATE ON usuarios
  FOR EACH ROW EXECUTE FUNCTION tg_set_atualizado_em();

CREATE TABLE mesas (
  id                 BIGSERIAL PRIMARY KEY,
  estabelecimento_id BIGINT NOT NULL REFERENCES estabelecimentos(id) ON DELETE CASCADE,
  numero             VARCHAR(10) NOT NULL,
  descricao          VARCHAR(100),
  capacidade         SMALLINT CHECK (capacidade > 0),
  status             VARCHAR(15) NOT NULL DEFAULT 'livre'
                     CHECK (status IN ('livre','ocupada','reservada','inativa')),
  criado_em          TIMESTAMPTZ NOT NULL DEFAULT now(),
  atualizado_em      TIMESTAMPTZ NOT NULL DEFAULT now(),
  excluido_em        TIMESTAMPTZ
);
CREATE UNIQUE INDEX uq_mesas_numero_por_estab
  ON mesas (estabelecimento_id, numero) WHERE excluido_em IS NULL;
CREATE INDEX idx_mesas_estab_status
  ON mesas (estabelecimento_id, status) WHERE excluido_em IS NULL;
CREATE TRIGGER trg_mesas_upd BEFORE UPDATE ON mesas
  FOR EACH ROW EXECUTE FUNCTION tg_set_atualizado_em();


-- ---------------------------------------------------------------------
-- 2. CARDÁPIO (Categorias, Produtos, Variações, Complementos)
-- ---------------------------------------------------------------------
CREATE TABLE categorias (
  id                 BIGSERIAL PRIMARY KEY,
  estabelecimento_id BIGINT NOT NULL REFERENCES estabelecimentos(id) ON DELETE CASCADE,
  categoria_pai_id   BIGINT REFERENCES categorias(id) ON DELETE CASCADE,
  nome               VARCHAR(100) NOT NULL,
  descricao          VARCHAR(255),
  ordem              INTEGER NOT NULL DEFAULT 0,
  ativo              BOOLEAN NOT NULL DEFAULT true,
  criado_em          TIMESTAMPTZ NOT NULL DEFAULT now(),
  atualizado_em      TIMESTAMPTZ NOT NULL DEFAULT now(),
  excluido_em        TIMESTAMPTZ
);
CREATE UNIQUE INDEX uq_categorias_nome_por_estab
  ON categorias (estabelecimento_id, nome) WHERE excluido_em IS NULL;
CREATE TRIGGER trg_categorias_upd BEFORE UPDATE ON categorias
  FOR EACH ROW EXECUTE FUNCTION tg_set_atualizado_em();

CREATE TABLE produtos (
  id                 BIGSERIAL PRIMARY KEY,
  estabelecimento_id BIGINT NOT NULL REFERENCES estabelecimentos(id) ON DELETE CASCADE,
  categoria_id       BIGINT NOT NULL REFERENCES categorias(id) ON DELETE RESTRICT,
  codigo             VARCHAR(30),
  nome               VARCHAR(150) NOT NULL,
  descricao          TEXT,
  preco              NUMERIC(10,2) NOT NULL CHECK (preco >= 0),
  vende_por_peso     BOOLEAN NOT NULL DEFAULT false,
  controla_estoque   BOOLEAN NOT NULL DEFAULT false,
  estoque_atual      NUMERIC(12,3),
  tempo_preparo_min  SMALLINT CHECK (tempo_preparo_min >= 0),
  destaque           BOOLEAN NOT NULL DEFAULT false,
  ativo              BOOLEAN NOT NULL DEFAULT true,
  disponivel         BOOLEAN NOT NULL DEFAULT true,
  setor_producao     VARCHAR(20) DEFAULT 'cozinha'
                     CHECK (setor_producao IN ('cozinha','bar','direto')),
  ordem              INTEGER NOT NULL DEFAULT 0,
  imagem_url         VARCHAR(500),
  em_promocao        BOOLEAN NOT NULL DEFAULT false,
  tipo_promocao      VARCHAR(20)
                     CHECK (tipo_promocao IN ('porcentagem','valor_fixo')),
  valor_promocao     NUMERIC(10,2) DEFAULT 0,
  promo_hora_inicio  TIME DEFAULT NULL,
  promo_hora_fim     TIME DEFAULT NULL,
  criado_em          TIMESTAMPTZ NOT NULL DEFAULT now(),
  atualizado_em      TIMESTAMPTZ NOT NULL DEFAULT now(),
  excluido_em        TIMESTAMPTZ
);
CREATE UNIQUE INDEX uq_produtos_codigo_por_estab
  ON produtos (estabelecimento_id, codigo)
  WHERE excluido_em IS NULL AND codigo IS NOT NULL;
CREATE INDEX idx_produtos_nome_trgm
  ON produtos USING GIN (nome gin_trgm_ops) WHERE excluido_em IS NULL;
CREATE TRIGGER trg_produtos_upd BEFORE UPDATE ON produtos
  FOR EACH ROW EXECUTE FUNCTION tg_set_atualizado_em();

CREATE TABLE produto_variacoes (
  id                 BIGSERIAL PRIMARY KEY,
  produto_id         BIGINT NOT NULL REFERENCES produtos(id) ON DELETE CASCADE,
  nome               VARCHAR(100) NOT NULL,
  preco              NUMERIC(10,2) NOT NULL CHECK (preco >= 0),
  controla_estoque   BOOLEAN DEFAULT false,
  estoque_atual      NUMERIC(12,3) DEFAULT NULL,
  em_promocao        BOOLEAN NOT NULL DEFAULT false,
  tipo_promocao      VARCHAR(20)
                     CHECK (tipo_promocao IN ('porcentagem','valor_fixo')),
  valor_promocao     NUMERIC(10,2) DEFAULT 0,
  promo_hora_inicio  TIME DEFAULT NULL,
  promo_hora_fim     TIME DEFAULT NULL,
  ordem              INTEGER NOT NULL DEFAULT 0,
  ativo              BOOLEAN NOT NULL DEFAULT true,
  criado_em          TIMESTAMPTZ NOT NULL DEFAULT now(),
  atualizado_em      TIMESTAMPTZ NOT NULL DEFAULT now(),
  excluido_em        TIMESTAMPTZ
);
CREATE UNIQUE INDEX uq_variacoes_nome_por_produto
  ON produto_variacoes (produto_id, nome) WHERE excluido_em IS NULL;
CREATE TRIGGER trg_variacoes_upd BEFORE UPDATE ON produto_variacoes
  FOR EACH ROW EXECUTE FUNCTION tg_set_atualizado_em();

CREATE TABLE grupos_complementos (
  id                 BIGSERIAL PRIMARY KEY,
  estabelecimento_id BIGINT NOT NULL REFERENCES estabelecimentos(id) ON DELETE CASCADE,
  nome               VARCHAR(100) NOT NULL,
  descricao          VARCHAR(255),
  min_escolhas       SMALLINT NOT NULL DEFAULT 0 CHECK (min_escolhas >= 0),
  max_escolhas       SMALLINT NOT NULL DEFAULT 1 CHECK (max_escolhas >= 1),
  obrigatorio        BOOLEAN NOT NULL DEFAULT false,
  regra_calculo      VARCHAR(20) DEFAULT 'soma'
                     CHECK (regra_calculo IN ('soma','maior_valor','media')),
  ordem              INTEGER NOT NULL DEFAULT 0,
  ativo              BOOLEAN NOT NULL DEFAULT true,
  criado_em          TIMESTAMPTZ NOT NULL DEFAULT now(),
  atualizado_em      TIMESTAMPTZ NOT NULL DEFAULT now(),
  excluido_em        TIMESTAMPTZ,
  CONSTRAINT ck_grupos_min_max CHECK (min_escolhas <= max_escolhas),
  CONSTRAINT ck_grupos_obrigatorio CHECK (NOT obrigatorio OR min_escolhas >= 1)
);
CREATE TRIGGER trg_grupos_upd BEFORE UPDATE ON grupos_complementos
  FOR EACH ROW EXECUTE FUNCTION tg_set_atualizado_em();

CREATE TABLE complementos (
  id                BIGSERIAL PRIMARY KEY,
  grupo_id          BIGINT NOT NULL REFERENCES grupos_complementos(id) ON DELETE CASCADE,
  nome              VARCHAR(100) NOT NULL,
  descricao         VARCHAR(255),
  preco_adicional   NUMERIC(10,2) NOT NULL DEFAULT 0 CHECK (preco_adicional >= 0),
  ordem             INTEGER NOT NULL DEFAULT 0,
  ativo             BOOLEAN NOT NULL DEFAULT true,
  criado_em         TIMESTAMPTZ NOT NULL DEFAULT now(),
  atualizado_em     TIMESTAMPTZ NOT NULL DEFAULT now(),
  excluido_em       TIMESTAMPTZ
);
CREATE TRIGGER trg_complementos_upd BEFORE UPDATE ON complementos
  FOR EACH ROW EXECUTE FUNCTION tg_set_atualizado_em();

CREATE TABLE produto_grupos_complementos (
  produto_id           BIGINT NOT NULL REFERENCES produtos(id) ON DELETE CASCADE,
  grupo_complemento_id BIGINT NOT NULL REFERENCES grupos_complementos(id) ON DELETE CASCADE,
  ordem                INTEGER NOT NULL DEFAULT 0,
  PRIMARY KEY (produto_id, grupo_complemento_id)
);


-- ---------------------------------------------------------------------
-- 3. OPERAÇÃO E FINANCEIRO
-- ---------------------------------------------------------------------
CREATE TABLE clientes (
  id                 BIGSERIAL PRIMARY KEY,
  estabelecimento_id BIGINT NOT NULL REFERENCES estabelecimentos(id) ON DELETE CASCADE,
  nome               VARCHAR(150) NOT NULL,
  telefone           VARCHAR(20),
  cpf                VARCHAR(14),
  email              VARCHAR(150),
  observacao         TEXT,
  criado_em          TIMESTAMPTZ NOT NULL DEFAULT now(),
  atualizado_em      TIMESTAMPTZ NOT NULL DEFAULT now(),
  excluido_em        TIMESTAMPTZ
);
CREATE UNIQUE INDEX uq_clientes_cpf_por_estab
  ON clientes (estabelecimento_id, cpf)
  WHERE excluido_em IS NULL AND cpf IS NOT NULL;

CREATE TABLE comanda_contadores (
  estabelecimento_id BIGINT PRIMARY KEY REFERENCES estabelecimentos(id) ON DELETE CASCADE,
  ultimo_numero      BIGINT NOT NULL DEFAULT 0
);

CREATE TABLE sessoes_caixa (
  id                     BIGSERIAL PRIMARY KEY,
  estabelecimento_id     BIGINT NOT NULL REFERENCES estabelecimentos(id),
  usuario_abertura_id    BIGINT NOT NULL REFERENCES usuarios(id),
  usuario_fechamento_id  BIGINT REFERENCES usuarios(id),
  data_abertura          TIMESTAMPTZ NOT NULL DEFAULT now(),
  data_fechamento        TIMESTAMPTZ,
  status                 VARCHAR(20) NOT NULL DEFAULT 'aberto'
                         CHECK (status IN ('aberto','fechado')),
  valor_cover            NUMERIC(10,2) DEFAULT 0,
  aplicar_taxa           BOOLEAN DEFAULT true
);
CREATE UNIQUE INDEX uq_caixa_aberto
  ON sessoes_caixa (estabelecimento_id) WHERE status = 'aberto';

CREATE TABLE comandas (
  id                     BIGSERIAL PRIMARY KEY,
  numero                 BIGINT NOT NULL,
  estabelecimento_id     BIGINT NOT NULL REFERENCES estabelecimentos(id) ON DELETE CASCADE,
  mesa_id                BIGINT REFERENCES mesas(id) ON DELETE RESTRICT,
  cliente_id             BIGINT REFERENCES clientes(id) ON DELETE RESTRICT,
  cartao_numero          VARCHAR(20) DEFAULT NULL,
  usuario_abertura_id    BIGINT NOT NULL REFERENCES usuarios(id) ON DELETE RESTRICT,
  usuario_fechamento_id  BIGINT REFERENCES usuarios(id) ON DELETE RESTRICT,
  status                 VARCHAR(25) NOT NULL DEFAULT 'aberta'
                         CHECK (status IN ('aberta','aguardando_pagamento','fechada','cancelada')),
  subtotal               NUMERIC(10,2) NOT NULL DEFAULT 0,
  desconto               NUMERIC(10,2) NOT NULL DEFAULT 0 CHECK (desconto >= 0),
  taxa_servico           NUMERIC(10,2) NOT NULL DEFAULT 0 CHECK (taxa_servico >= 0),
  aplicar_taxa           BOOLEAN DEFAULT true,
  couvert_artistico      NUMERIC(10,2) DEFAULT 0,
  total                  NUMERIC(10,2) NOT NULL DEFAULT 0,
  observacao             TEXT,
  aberta_em              TIMESTAMPTZ NOT NULL DEFAULT now(),
  fechada_em             TIMESTAMPTZ,
  atualizado_em          TIMESTAMPTZ NOT NULL DEFAULT now(),
  excluido_em            TIMESTAMPTZ,
  CONSTRAINT ck_comandas_destino CHECK (
    mesa_id IS NOT NULL OR cliente_id IS NOT NULL OR cartao_numero IS NOT NULL
  )
);
CREATE UNIQUE INDEX uq_comandas_numero_por_estab
  ON comandas (estabelecimento_id, numero);
CREATE UNIQUE INDEX uq_comandas_mesa_ativa
  ON comandas (mesa_id)
  WHERE mesa_id IS NOT NULL AND status IN ('aberta','aguardando_pagamento');
CREATE TRIGGER trg_comandas_upd BEFORE UPDATE ON comandas
  FOR EACH ROW EXECUTE FUNCTION tg_set_atualizado_em();

CREATE TABLE comanda_itens (
  id                    BIGSERIAL PRIMARY KEY,
  comanda_id            BIGINT NOT NULL REFERENCES comandas(id) ON DELETE CASCADE,
  produto_id            BIGINT NOT NULL REFERENCES produtos(id) ON DELETE RESTRICT,
  produto_variacao_id   BIGINT REFERENCES produto_variacoes(id) ON DELETE RESTRICT,
  nome_snapshot         VARCHAR(150) NOT NULL,
  variacao_snapshot     VARCHAR(100),
  quantidade            NUMERIC(10,3) NOT NULL CHECK (quantidade > 0),
  preco_unitario        NUMERIC(10,2) NOT NULL CHECK (preco_unitario >= 0),
  desconto              NUMERIC(10,2) NOT NULL DEFAULT 0 CHECK (desconto >= 0),
  total                 NUMERIC(10,2) NOT NULL DEFAULT 0,
  status                VARCHAR(20) NOT NULL DEFAULT 'pendente'
                        CHECK (status IN ('pendente','em_preparo','pronto','entregue','cancelado')),
  identificador_comanda VARCHAR(20) DEFAULT '1',
  pago                  BOOLEAN DEFAULT false,
  observacao            TEXT,
  criado_por            BIGINT REFERENCES usuarios(id) ON DELETE RESTRICT,
  iniciado_em           TIMESTAMPTZ,
  pronto_em             TIMESTAMPTZ,
  entregue_em           TIMESTAMPTZ,
  cancelado_em          TIMESTAMPTZ,
  criado_em             TIMESTAMPTZ NOT NULL DEFAULT now(),
  atualizado_em         TIMESTAMPTZ NOT NULL DEFAULT now(),
  excluido_em           TIMESTAMPTZ
);

CREATE TABLE comanda_item_complementos (
  id               BIGSERIAL PRIMARY KEY,
  comanda_item_id  BIGINT NOT NULL REFERENCES comanda_itens(id) ON DELETE CASCADE,
  complemento_id   BIGINT NOT NULL REFERENCES complementos(id) ON DELETE RESTRICT,
  nome_snapshot    VARCHAR(100) NOT NULL,
  preco_adicional  NUMERIC(10,2) NOT NULL DEFAULT 0 CHECK (preco_adicional >= 0),
  criado_em        TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE pagamentos (
  id                    BIGSERIAL PRIMARY KEY,
  comanda_id            BIGINT NOT NULL REFERENCES comandas(id) ON DELETE RESTRICT,
  forma_pagamento       VARCHAR(20) NOT NULL
                        CHECK (forma_pagamento IN ('dinheiro','credito','debito','pix','voucher','outro')),
  valor                 NUMERIC(10,2) NOT NULL CHECK (valor > 0),
  valor_recebido        NUMERIC(10,2) NOT NULL CHECK (valor_recebido >= valor),
  troco                 NUMERIC(10,2) GENERATED ALWAYS AS (valor_recebido - valor) STORED,
  identificador_comanda VARCHAR(20) DEFAULT 'TODOS',
  autorizacao           VARCHAR(100),
  observacao            TEXT,
  status                VARCHAR(15) NOT NULL DEFAULT 'confirmado'
                        CHECK (status IN ('confirmado','cancelado')),
  registrado_por        BIGINT REFERENCES usuarios(id) ON DELETE RESTRICT,
  cancelado_por         BIGINT REFERENCES usuarios(id) ON DELETE RESTRICT,
  cancelado_em          TIMESTAMPTZ,
  motivo_cancelamento   TEXT,
  criado_em             TIMESTAMPTZ NOT NULL DEFAULT now(),
  CONSTRAINT ck_pagamentos_troco_so_dinheiro
    CHECK (valor_recebido = valor OR forma_pagamento = 'dinheiro')
);


-- ---------------------------------------------------------------------
-- 4. AUDITORIA E CONFIGURAÇÕES
-- ---------------------------------------------------------------------
CREATE TABLE eventos_comanda (
  id             BIGSERIAL PRIMARY KEY,
  comanda_id     BIGINT NOT NULL REFERENCES comandas(id) ON DELETE CASCADE,
  usuario_id     BIGINT REFERENCES usuarios(id) ON DELETE SET NULL,
  tipo_evento    VARCHAR(50) NOT NULL,
  detalhes       JSONB NOT NULL DEFAULT '{}'::jsonb,
  criado_em      TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE configuracoes_estabelecimento (
  estabelecimento_id BIGINT PRIMARY KEY REFERENCES estabelecimentos(id) ON DELETE CASCADE,
  dados              JSONB NOT NULL DEFAULT '{}'::jsonb,
  atualizado_em      TIMESTAMPTZ NOT NULL DEFAULT now()
);


-- ---------------------------------------------------------------------
-- 5. FUNÇÕES E TRIGGERS DE NEGÓCIO
-- ---------------------------------------------------------------------

-- Contador contínuo de comandas por estabelecimento (não reseta)
CREATE OR REPLACE FUNCTION tg_gerar_numero_comanda() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE v_num BIGINT;
BEGIN
  INSERT INTO comanda_contadores (estabelecimento_id, ultimo_numero)
  VALUES (NEW.estabelecimento_id, 1)
  ON CONFLICT (estabelecimento_id)
  DO UPDATE SET ultimo_numero = comanda_contadores.ultimo_numero + 1
  RETURNING ultimo_numero INTO v_num;
  NEW.numero := v_num;
  RETURN NEW;
END $$;
CREATE TRIGGER trg_comandas_numero BEFORE INSERT ON comandas
  FOR EACH ROW EXECUTE FUNCTION tg_gerar_numero_comanda();

-- Cálculo do total do item (confia no preco_unitario calculado pela tela/promoções)
CREATE OR REPLACE FUNCTION fn_recalc_item(p_item_id BIGINT) RETURNS void
LANGUAGE plpgsql AS $$
DECLARE v_total NUMERIC(10,2);
BEGIN
  IF pg_trigger_depth() > 1 THEN RETURN; END IF;

  SELECT (ci.quantidade * ci.preco_unitario) - ci.desconto
    INTO v_total
    FROM comanda_itens ci
   WHERE ci.id = p_item_id;

  UPDATE comanda_itens SET total = COALESCE(v_total, 0) WHERE id = p_item_id;
END $$;

CREATE OR REPLACE FUNCTION tg_recalc_item_self() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
  PERFORM fn_recalc_item(NEW.id);
  RETURN NEW;
END $$;
CREATE TRIGGER trg_item_recalc_self
  AFTER INSERT OR UPDATE OF quantidade, preco_unitario, desconto ON comanda_itens
  FOR EACH ROW EXECUTE FUNCTION tg_recalc_item_self();

CREATE OR REPLACE FUNCTION tg_recalc_item_via_compl() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
  PERFORM fn_recalc_item(COALESCE(NEW.comanda_item_id, OLD.comanda_item_id));
  RETURN NULL;
END $$;
CREATE TRIGGER trg_item_recalc_compl
  AFTER INSERT OR UPDATE OR DELETE ON comanda_item_complementos
  FOR EACH ROW EXECUTE FUNCTION tg_recalc_item_via_compl();

-- Cálculo do total da comanda (taxa de 10% condicional + cover - desconto)
CREATE OR REPLACE FUNCTION fn_recalc_comanda(p_comanda_id BIGINT) RETURNS void
LANGUAGE plpgsql AS $$
DECLARE
  v_subtotal      NUMERIC(10,2);
  v_desc          NUMERIC(10,2);
  v_taxa          NUMERIC(10,2);
  v_aplicar_taxa  BOOLEAN;
  v_couvert       NUMERIC(10,2);
BEGIN
  SELECT COALESCE(SUM(total), 0) INTO v_subtotal
    FROM comanda_itens
   WHERE comanda_id = p_comanda_id
     AND status <> 'cancelado'
     AND excluido_em IS NULL;

  SELECT desconto, aplicar_taxa, couvert_artistico
    INTO v_desc, v_aplicar_taxa, v_couvert
    FROM comandas WHERE id = p_comanda_id;

  IF v_aplicar_taxa = true THEN
    v_taxa := v_subtotal * 0.10;
  ELSE
    v_taxa := 0;
  END IF;

  UPDATE comandas
     SET subtotal     = v_subtotal,
         taxa_servico = v_taxa,
         total        = v_subtotal - v_desc + v_taxa + v_couvert
   WHERE id = p_comanda_id;
END $$;

CREATE OR REPLACE FUNCTION tg_recalc_comanda_via_item() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
  PERFORM fn_recalc_comanda(COALESCE(NEW.comanda_id, OLD.comanda_id));
  RETURN NULL;
END $$;
CREATE TRIGGER trg_comanda_recalc_via_item
  AFTER INSERT OR UPDATE OF total, status OR DELETE ON comanda_itens
  FOR EACH ROW EXECUTE FUNCTION tg_recalc_comanda_via_item();

CREATE OR REPLACE FUNCTION tg_recalc_comanda_self() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
  IF pg_trigger_depth() > 1 THEN RETURN NEW; END IF;
  PERFORM fn_recalc_comanda(NEW.id);
  RETURN NEW;
END $$;
CREATE TRIGGER trg_comanda_recalc_self
  AFTER UPDATE OF desconto, taxa_servico, aplicar_taxa, couvert_artistico ON comandas
  FOR EACH ROW EXECUTE FUNCTION tg_recalc_comanda_self();

-- Status automático da mesa por comanda
CREATE OR REPLACE FUNCTION tg_mesa_por_comanda() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
  IF TG_OP = 'INSERT'
     AND NEW.mesa_id IS NOT NULL
     AND NEW.status IN ('aberta','aguardando_pagamento') THEN
    UPDATE mesas SET status = 'ocupada'
     WHERE id = NEW.mesa_id AND status = 'livre';
  END IF;

  IF TG_OP = 'UPDATE'
     AND NEW.mesa_id IS NOT NULL
     AND OLD.status IN ('aberta','aguardando_pagamento')
     AND NEW.status IN ('fechada','cancelada') THEN
    IF NOT EXISTS (
      SELECT 1 FROM comandas
       WHERE mesa_id = NEW.mesa_id
         AND status IN ('aberta','aguardando_pagamento')
         AND id <> NEW.id
    ) THEN
      UPDATE mesas SET status = 'livre'
       WHERE id = NEW.mesa_id AND status = 'ocupada';
    END IF;
  END IF;

  RETURN NEW;
END $$;
CREATE TRIGGER trg_mesa_por_comanda
  AFTER INSERT OR UPDATE OF status ON comandas
  FOR EACH ROW EXECUTE FUNCTION tg_mesa_por_comanda();

-- Bloqueio de novos itens em comanda fechada
CREATE OR REPLACE FUNCTION tg_item_somente_comanda_aberta() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE v_status VARCHAR(25);
BEGIN
  SELECT status INTO v_status FROM comandas WHERE id = NEW.comanda_id;
  IF v_status NOT IN ('aberta') THEN
    RAISE EXCEPTION 'Comanda % não aceita novos itens (status=%)', NEW.comanda_id, v_status;
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER trg_item_somente_comanda_aberta BEFORE INSERT ON comanda_itens
  FOR EACH ROW EXECUTE FUNCTION tg_item_somente_comanda_aberta();

-- Validação e fechamento automático por pagamento
CREATE OR REPLACE FUNCTION tg_validar_pagamento() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE
  v_status   VARCHAR(25);
  v_total    NUMERIC(10,2);
  v_ja_pago  NUMERIC(10,2);
BEGIN
  SELECT status, total INTO v_status, v_total FROM comandas WHERE id = NEW.comanda_id;
  IF v_status NOT IN ('aberta','aguardando_pagamento') THEN
    RAISE EXCEPTION 'Comanda % não aceita pagamento (status=%)', NEW.comanda_id, v_status;
  END IF;

  IF NEW.status = 'confirmado' THEN
    SELECT COALESCE(SUM(valor), 0) INTO v_ja_pago
      FROM pagamentos
     WHERE comanda_id = NEW.comanda_id
       AND status = 'confirmado'
       AND id <> COALESCE(NEW.id, 0);

    IF v_ja_pago + NEW.valor > v_total THEN
      RAISE EXCEPTION 'Pagamento excede total: já pago=%, novo=%, total=%',
        v_ja_pago, NEW.valor, v_total;
    END IF;
  END IF;

  RETURN NEW;
END $$;
CREATE TRIGGER trg_pagamentos_validar BEFORE INSERT OR UPDATE ON pagamentos
  FOR EACH ROW EXECUTE FUNCTION tg_validar_pagamento();

CREATE OR REPLACE FUNCTION tg_fechar_comanda_auto() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE
  v_total   NUMERIC(10,2);
  v_status  VARCHAR(25);
  v_pago    NUMERIC(10,2);
BEGIN
  SELECT total, status INTO v_total, v_status FROM comandas WHERE id = NEW.comanda_id;
  IF v_status NOT IN ('aberta','aguardando_pagamento') THEN RETURN NEW; END IF;

  SELECT COALESCE(SUM(valor), 0) INTO v_pago
    FROM pagamentos
   WHERE comanda_id = NEW.comanda_id
     AND status = 'confirmado';

  IF v_pago >= v_total THEN
    UPDATE comandas
       SET status = 'fechada',
           fechada_em = now(),
           usuario_fechamento_id = NEW.registrado_por
     WHERE id = NEW.comanda_id;
  END IF;

  RETURN NEW;
END $$;
CREATE TRIGGER trg_pagamentos_fechar_auto
  AFTER INSERT OR UPDATE OF status ON pagamentos
  FOR EACH ROW EXECUTE FUNCTION tg_fechar_comanda_auto();

-- Estoque dinâmico (variação tem prioridade sobre produto pai)
CREATE OR REPLACE FUNCTION tg_validar_estoque_item() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE
  v_controla BOOLEAN;
  v_estoque  NUMERIC(12,3);
  v_nome     VARCHAR(150);
BEGIN
  IF NEW.produto_variacao_id IS NOT NULL THEN
    SELECT controla_estoque, estoque_atual, nome
      INTO v_controla, v_estoque, v_nome
      FROM produto_variacoes WHERE id = NEW.produto_variacao_id;
  ELSE
    SELECT controla_estoque, estoque_atual, nome
      INTO v_controla, v_estoque, v_nome
      FROM produtos WHERE id = NEW.produto_id;
  END IF;

  IF v_controla = true AND v_estoque < NEW.quantidade THEN
    RAISE EXCEPTION 'Estoque insuficiente para "%". Disponível: %, Solicitado: %',
      v_nome, v_estoque, NEW.quantidade;
  END IF;

  RETURN NEW;
END $$;
CREATE TRIGGER trg_validar_estoque BEFORE INSERT ON comanda_itens
  FOR EACH ROW EXECUTE FUNCTION tg_validar_estoque_item();

CREATE OR REPLACE FUNCTION tg_descontar_estoque_item() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE v_controla BOOLEAN;
BEGIN
  IF NEW.produto_variacao_id IS NOT NULL THEN
    SELECT controla_estoque INTO v_controla
      FROM produto_variacoes WHERE id = NEW.produto_variacao_id;
    IF v_controla = true THEN
      UPDATE produto_variacoes
         SET estoque_atual = estoque_atual - NEW.quantidade
       WHERE id = NEW.produto_variacao_id;
      RETURN NEW;
    END IF;
  END IF;

  SELECT controla_estoque INTO v_controla
    FROM produtos WHERE id = NEW.produto_id;
  IF v_controla = true THEN
    UPDATE produtos
       SET estoque_atual = estoque_atual - NEW.quantidade
     WHERE id = NEW.produto_id;
  END IF;

  RETURN NEW;
END $$;
CREATE TRIGGER trg_descontar_estoque AFTER INSERT ON comanda_itens
  FOR EACH ROW EXECUTE FUNCTION tg_descontar_estoque_item();

CREATE OR REPLACE FUNCTION tg_devolver_estoque_item() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE v_controla BOOLEAN;
BEGIN
  IF NEW.status = 'cancelado' AND OLD.status <> 'cancelado' THEN
    IF NEW.produto_variacao_id IS NOT NULL THEN
      SELECT controla_estoque INTO v_controla
        FROM produto_variacoes WHERE id = NEW.produto_variacao_id;
      IF v_controla = true THEN
        UPDATE produto_variacoes
           SET estoque_atual = estoque_atual + NEW.quantidade
         WHERE id = NEW.produto_variacao_id;
        RETURN NEW;
      END IF;
    END IF;

    SELECT controla_estoque INTO v_controla
      FROM produtos WHERE id = NEW.produto_id;
    IF v_controla = true THEN
      UPDATE produtos
         SET estoque_atual = estoque_atual + NEW.quantidade
       WHERE id = NEW.produto_id;
    END IF;
  END IF;

  RETURN NEW;
END $$;
CREATE TRIGGER trg_devolver_estoque AFTER UPDATE OF status ON comanda_itens
  FOR EACH ROW EXECUTE FUNCTION tg_devolver_estoque_item();

-- Funções RPC de transferência (auditoria)
CREATE OR REPLACE FUNCTION fn_transferir_item(
  p_item_id BIGINT, p_nova_comanda_id BIGINT, p_usuario_id BIGINT, p_motivo TEXT
) RETURNS void LANGUAGE plpgsql AS $$
DECLARE v_comanda_antiga BIGINT;
BEGIN
  SELECT comanda_id INTO v_comanda_antiga FROM comanda_itens WHERE id = p_item_id;
  UPDATE comanda_itens SET comanda_id = p_nova_comanda_id WHERE id = p_item_id;
  INSERT INTO eventos_comanda (comanda_id, usuario_id, tipo_evento, detalhes)
  VALUES (v_comanda_antiga, p_usuario_id, 'transferencia_item',
          jsonb_build_object('item_id', p_item_id, 'destino', p_nova_comanda_id, 'motivo', p_motivo));
END $$;

CREATE OR REPLACE FUNCTION fn_transferir_comanda_mesa(
  p_comanda_id BIGINT, p_nova_mesa_id BIGINT, p_usuario_id BIGINT, p_motivo TEXT
) RETURNS void LANGUAGE plpgsql AS $$
DECLARE v_mesa_antiga BIGINT;
BEGIN
  SELECT mesa_id INTO v_mesa_antiga FROM comandas WHERE id = p_comanda_id;
  UPDATE comandas SET mesa_id = p_nova_mesa_id WHERE id = p_comanda_id;
  INSERT INTO eventos_comanda (comanda_id, usuario_id, tipo_evento, detalhes)
  VALUES (p_comanda_id, p_usuario_id, 'transferencia_mesa',
          jsonb_build_object('mesa_antiga', v_mesa_antiga, 'mesa_nova', p_nova_mesa_id, 'motivo', p_motivo));
END $$;


-- ---------------------------------------------------------------------
-- 6. VIEWS DE RELATÓRIOS
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_fechamento_caixa_dia AS
SELECT
  c.estabelecimento_id,
  CURRENT_DATE AS data_referencia,
  COUNT(DISTINCT c.id) AS total_comandas,
  SUM(c.total)         AS faturamento_bruto,
  SUM(c.desconto)      AS total_descontos,
  SUM(c.taxa_servico)  AS total_gorjetas,
  SUM(p.valor) FILTER (WHERE p.forma_pagamento = 'dinheiro') AS pago_dinheiro,
  SUM(p.valor) FILTER (WHERE p.forma_pagamento = 'pix')      AS pago_pix,
  SUM(p.valor) FILTER (WHERE p.forma_pagamento IN ('credito','debito')) AS pago_cartao
FROM comandas c
LEFT JOIN pagamentos p ON p.comanda_id = c.id AND p.status = 'confirmado'
WHERE c.status = 'fechada' AND c.fechada_em::date = CURRENT_DATE
GROUP BY c.estabelecimento_id;

CREATE OR REPLACE VIEW vw_produtos_mais_vendidos_dia AS
SELECT
  p.estabelecimento_id,
  ci.nome_snapshot AS produto,
  SUM(ci.quantidade) AS quantidade_total,
  SUM(ci.total)      AS faturamento_total
FROM comanda_itens ci
JOIN comandas c ON c.id = ci.comanda_id
JOIN produtos p ON p.id = ci.produto_id
WHERE c.status = 'fechada'
  AND c.fechada_em::date = CURRENT_DATE
  AND ci.status <> 'cancelado'
GROUP BY p.estabelecimento_id, ci.nome_snapshot
ORDER BY quantidade_total DESC
LIMIT 10;

CREATE EXTENSION IF NOT EXISTS pgcrypto;

-- 1. Estabelecimento
INSERT INTO estabelecimentos (id, nome) VALUES (1, 'Meu Restaurante');

-- 2. Usuário Admin (Senha: admin)
INSERT INTO usuarios (id, estabelecimento_id, nome, email, senha_hash, perfil) 
VALUES (1, 1, 'Administrador', 'admin@teste.com', crypt('admin', gen_salt('bf')), 'admin');