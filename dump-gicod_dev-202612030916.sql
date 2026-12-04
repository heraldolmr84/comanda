--
-- PostgreSQL database cluster dump
--

-- Started on 2026-12-03 09:22:36 -04

\restrict Ow5iF665KJGmLIEDh7jUhJruuLX8PBQa6qDN8sE4nWT0ox6GUS5CcZNkraClXvM

SET default_transaction_read_only = off;

SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;

--
-- Roles
--

CREATE ROLE postgres;
ALTER ROLE postgres WITH SUPERUSER INHERIT CREATEROLE CREATEDB LOGIN REPLICATION BYPASSRLS;

--
-- User Configurations
--








\unrestrict Ow5iF665KJGmLIEDh7jUhJruuLX8PBQa6qDN8sE4nWT0ox6GUS5CcZNkraClXvM

--
-- Databases
--

--
-- Database "template1" dump
--

\connect template1

--
-- PostgreSQL database dump
--

\restrict 6sSdb4mqVjXm8Xo81v9gRZ4Wc9Ldy7Rj0dKhZIckxJpcLNlJLFr8Ys66ALMcXtA

-- Dumped from database version 16.15 (Ubuntu 16.15-0ubuntu0.24.04.1)
-- Dumped by pg_dump version 16.15 (Ubuntu 16.15-0ubuntu0.24.04.1)

-- Started on 2026-12-03 09:22:36 -04

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

-- Completed on 2026-12-03 09:22:36 -04

--
-- PostgreSQL database dump complete
--

\unrestrict 6sSdb4mqVjXm8Xo81v9gRZ4Wc9Ldy7Rj0dKhZIckxJpcLNlJLFr8Ys66ALMcXtA

--
-- Database "almox_facom" dump
--

--
-- PostgreSQL database dump
--

\restrict MxouHE25wcuIp4NrxUoaJfek5f1WU2me8edzVNk13wwlgYnUi5dwDmscYI603Ue

-- Dumped from database version 16.15 (Ubuntu 16.15-0ubuntu0.24.04.1)
-- Dumped by pg_dump version 16.15 (Ubuntu 16.15-0ubuntu0.24.04.1)

-- Started on 2026-12-03 09:22:36 -04

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- TOC entry 3765 (class 1262 OID 16388)
-- Name: almox_facom; Type: DATABASE; Schema: -; Owner: postgres
--

CREATE DATABASE almox_facom WITH TEMPLATE = template0 ENCODING = 'UTF8' LOCALE_PROVIDER = libc LOCALE = 'pt_BR.UTF-8';


ALTER DATABASE almox_facom OWNER TO postgres;

\unrestrict MxouHE25wcuIp4NrxUoaJfek5f1WU2me8edzVNk13wwlgYnUi5dwDmscYI603Ue
\connect almox_facom
\restrict MxouHE25wcuIp4NrxUoaJfek5f1WU2me8edzVNk13wwlgYnUi5dwDmscYI603Ue

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- TOC entry 258 (class 1255 OID 16617)
-- Name: fn_atualiza_saldo(); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.fn_atualiza_saldo() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_tipo VARCHAR(10);
    v_dest INT;
    v_orig INT;
    v_row_count INT;
BEGIN
    SELECT tipo, almoxarifado_destino_id, almoxarifado_origem_id 
      INTO v_tipo, v_dest, v_orig
      FROM movimentacoes WHERE id = NEW.movimentacao_id;

    IF v_tipo = 'ENTRADA' THEN
        -- Tenta atualizar o registro existente
        UPDATE saldo_estoque
           SET quantidade = quantidade + NEW.quantidade, atualizado_em = NOW()
         WHERE produto_id = NEW.produto_id AND almoxarifado_id = v_dest
           AND lote_id IS NOT DISTINCT FROM NEW.lote_id;
        
        GET DIAGNOSTICS v_row_count = ROW_COUNT;
        
        -- Se não encontrou, insere um novo
        IF v_row_count = 0 THEN
            INSERT INTO saldo_estoque (produto_id, almoxarifado_id, lote_id, quantidade)
            VALUES (NEW.produto_id, v_dest, NEW.lote_id, NEW.quantidade);
        END IF;

    ELSIF v_tipo = 'SAIDA' THEN
        UPDATE saldo_estoque
           SET quantidade = quantidade - NEW.quantidade, atualizado_em = NOW()
         WHERE produto_id = NEW.produto_id AND almoxarifado_id = v_orig
           AND lote_id IS NOT DISTINCT FROM NEW.lote_id;
    END IF;
    RETURN NEW;
END;
$$;


ALTER FUNCTION public.fn_atualiza_saldo() OWNER TO postgres;

--
-- TOC entry 259 (class 1255 OID 16979)
-- Name: fn_auditar_alteracao(); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.fn_auditar_alteracao() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_usuario_id INT;
    v_dados JSONB;
    v_acao VARCHAR(20);
BEGIN
    BEGIN
        v_usuario_id := current_setting('app.current_user_id')::INT;
    EXCEPTION WHEN OTHERS THEN
        v_usuario_id := NULL;
    END;

    IF (TG_OP = 'DELETE') THEN
        v_acao := 'DELETE';
        v_dados := row_to_json(OLD)::JSONB;
    ELSIF (TG_OP = 'UPDATE') THEN
        v_acao := 'UPDATE';
        v_dados := jsonb_build_object('antes', row_to_json(OLD)::JSONB, 'depois', row_to_json(NEW)::JSONB);
    ELSIF (TG_OP = 'INSERT') THEN
        v_acao := 'INSERT';
        v_dados := row_to_json(NEW)::JSONB;
    END IF;

    INSERT INTO auditoria (tabela, registro_id, acao, dados, usuario_id)
    VALUES (TG_TABLE_NAME, COALESCE(NEW.id, OLD.id), v_acao, v_dados, v_usuario_id);

    RETURN NULL;
END;
$$;


ALTER FUNCTION public.fn_auditar_alteracao() OWNER TO postgres;

SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- TOC entry 228 (class 1259 OID 16461)
-- Name: almoxarifados; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.almoxarifados (
    id integer NOT NULL,
    nome character varying(100) NOT NULL,
    localizacao character varying(200),
    responsavel_id integer,
    ativo boolean DEFAULT true NOT NULL
);


ALTER TABLE public.almoxarifados OWNER TO postgres;

--
-- TOC entry 227 (class 1259 OID 16460)
-- Name: almoxarifados_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.almoxarifados_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.almoxarifados_id_seq OWNER TO postgres;

--
-- TOC entry 3766 (class 0 OID 0)
-- Dependencies: 227
-- Name: almoxarifados_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.almoxarifados_id_seq OWNED BY public.almoxarifados.id;


--
-- TOC entry 240 (class 1259 OID 16602)
-- Name: auditoria; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.auditoria (
    id bigint NOT NULL,
    tabela character varying(60) NOT NULL,
    registro_id bigint NOT NULL,
    acao character varying(20) NOT NULL,
    dados jsonb,
    usuario_id integer,
    criado_em timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


ALTER TABLE public.auditoria OWNER TO postgres;

--
-- TOC entry 239 (class 1259 OID 16601)
-- Name: auditoria_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.auditoria_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.auditoria_id_seq OWNER TO postgres;

--
-- TOC entry 3767 (class 0 OID 0)
-- Dependencies: 239
-- Name: auditoria_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.auditoria_id_seq OWNED BY public.auditoria.id;


--
-- TOC entry 250 (class 1259 OID 16724)
-- Name: backorders; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.backorders (
    id bigint NOT NULL,
    requisicao_item_id integer NOT NULL,
    produto_id integer NOT NULL,
    almoxarifado_id integer NOT NULL,
    quantidade_pendente numeric(14,3) NOT NULL,
    prioridade integer DEFAULT 0 NOT NULL,
    data_entrada_fila timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    data_previsao date,
    atendido_em timestamp without time zone,
    criado_em timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT backorders_quantidade_pendente_check CHECK ((quantidade_pendente > (0)::numeric))
);


ALTER TABLE public.backorders OWNER TO postgres;

--
-- TOC entry 249 (class 1259 OID 16723)
-- Name: backorders_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.backorders_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.backorders_id_seq OWNER TO postgres;

--
-- TOC entry 3768 (class 0 OID 0)
-- Dependencies: 249
-- Name: backorders_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.backorders_id_seq OWNED BY public.backorders.id;


--
-- TOC entry 224 (class 1259 OID 16437)
-- Name: categorias; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.categorias (
    id integer NOT NULL,
    nome character varying(100) NOT NULL,
    categoria_pai_id integer,
    ativo boolean DEFAULT true NOT NULL,
    prefixo_sku character varying(10)
);


ALTER TABLE public.categorias OWNER TO postgres;

--
-- TOC entry 223 (class 1259 OID 16436)
-- Name: categorias_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.categorias_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.categorias_id_seq OWNER TO postgres;

--
-- TOC entry 3769 (class 0 OID 0)
-- Dependencies: 223
-- Name: categorias_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.categorias_id_seq OWNED BY public.categorias.id;


--
-- TOC entry 257 (class 1259 OID 17163)
-- Name: configuracoes; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.configuracoes (
    id integer NOT NULL,
    razao_social character varying(200),
    nome_fantasia character varying(200),
    cnpj character varying(18),
    logo_path character varying(255),
    atualizado_em timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    cor_primaria character varying(7) DEFAULT '#0088B7'::character varying
);


ALTER TABLE public.configuracoes OWNER TO postgres;

--
-- TOC entry 256 (class 1259 OID 17162)
-- Name: configuracoes_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.configuracoes_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.configuracoes_id_seq OWNER TO postgres;

--
-- TOC entry 3770 (class 0 OID 0)
-- Dependencies: 256
-- Name: configuracoes_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.configuracoes_id_seq OWNED BY public.configuracoes.id;


--
-- TOC entry 220 (class 1259 OID 16415)
-- Name: departamentos; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.departamentos (
    id integer NOT NULL,
    nome character varying(100) NOT NULL,
    responsavel character varying(150),
    ativo boolean DEFAULT true NOT NULL
);


ALTER TABLE public.departamentos OWNER TO postgres;

--
-- TOC entry 251 (class 1259 OID 16816)
-- Name: departamentos_almoxarifados; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.departamentos_almoxarifados (
    departamento_id integer NOT NULL,
    almoxarifado_id integer NOT NULL
);


ALTER TABLE public.departamentos_almoxarifados OWNER TO postgres;

--
-- TOC entry 219 (class 1259 OID 16414)
-- Name: departamentos_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.departamentos_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.departamentos_id_seq OWNER TO postgres;

--
-- TOC entry 3771 (class 0 OID 0)
-- Dependencies: 219
-- Name: departamentos_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.departamentos_id_seq OWNED BY public.departamentos.id;


--
-- TOC entry 222 (class 1259 OID 16425)
-- Name: fornecedores; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.fornecedores (
    id integer NOT NULL,
    razao_social character varying(200) NOT NULL,
    nome_fantasia character varying(200),
    cnpj character varying(18),
    email character varying(150),
    telefone character varying(20),
    ativo boolean DEFAULT true NOT NULL
);


ALTER TABLE public.fornecedores OWNER TO postgres;

--
-- TOC entry 221 (class 1259 OID 16424)
-- Name: fornecedores_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.fornecedores_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.fornecedores_id_seq OWNER TO postgres;

--
-- TOC entry 3772 (class 0 OID 0)
-- Dependencies: 221
-- Name: fornecedores_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.fornecedores_id_seq OWNED BY public.fornecedores.id;


--
-- TOC entry 236 (class 1259 OID 16550)
-- Name: itens_movimentacao; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.itens_movimentacao (
    id integer NOT NULL,
    movimentacao_id integer NOT NULL,
    produto_id integer NOT NULL,
    lote_id integer,
    quantidade numeric(14,3) NOT NULL,
    valor_unitario numeric(14,2),
    observacao text,
    CONSTRAINT itens_movimentacao_quantidade_check CHECK ((quantidade > (0)::numeric))
);


ALTER TABLE public.itens_movimentacao OWNER TO postgres;

--
-- TOC entry 235 (class 1259 OID 16549)
-- Name: itens_movimentacao_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.itens_movimentacao_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.itens_movimentacao_id_seq OWNER TO postgres;

--
-- TOC entry 3773 (class 0 OID 0)
-- Dependencies: 235
-- Name: itens_movimentacao_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.itens_movimentacao_id_seq OWNED BY public.itens_movimentacao.id;


--
-- TOC entry 232 (class 1259 OID 16497)
-- Name: lotes; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.lotes (
    id integer NOT NULL,
    produto_id integer NOT NULL,
    numero_lote character varying(50) NOT NULL,
    validade date
);


ALTER TABLE public.lotes OWNER TO postgres;

--
-- TOC entry 231 (class 1259 OID 16496)
-- Name: lotes_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.lotes_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.lotes_id_seq OWNER TO postgres;

--
-- TOC entry 3774 (class 0 OID 0)
-- Dependencies: 231
-- Name: lotes_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.lotes_id_seq OWNED BY public.lotes.id;


--
-- TOC entry 234 (class 1259 OID 16511)
-- Name: movimentacoes; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.movimentacoes (
    id integer NOT NULL,
    tipo character varying(10) NOT NULL,
    subtipo character varying(30),
    data_movimentacao timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    usuario_id integer NOT NULL,
    fornecedor_id integer,
    departamento_id integer,
    almoxarifado_origem_id integer,
    almoxarifado_destino_id integer,
    documento character varying(50),
    observacao text,
    status character varying(20) DEFAULT 'CONFIRMADA'::character varying NOT NULL,
    requisicao_id integer,
    CONSTRAINT chk_almox CHECK (((((tipo)::text = 'ENTRADA'::text) AND (almoxarifado_destino_id IS NOT NULL)) OR (((tipo)::text = 'SAIDA'::text) AND (almoxarifado_origem_id IS NOT NULL)) OR ((tipo)::text = 'AJUSTE'::text))),
    CONSTRAINT movimentacoes_status_check CHECK (((status)::text = ANY ((ARRAY['RASCUNHO'::character varying, 'CONFIRMADA'::character varying, 'CANCELADA'::character varying])::text[]))),
    CONSTRAINT movimentacoes_tipo_check CHECK (((tipo)::text = ANY ((ARRAY['ENTRADA'::character varying, 'SAIDA'::character varying, 'AJUSTE'::character varying])::text[])))
);


ALTER TABLE public.movimentacoes OWNER TO postgres;

--
-- TOC entry 233 (class 1259 OID 16510)
-- Name: movimentacoes_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.movimentacoes_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.movimentacoes_id_seq OWNER TO postgres;

--
-- TOC entry 3775 (class 0 OID 0)
-- Dependencies: 233
-- Name: movimentacoes_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.movimentacoes_id_seq OWNED BY public.movimentacoes.id;


--
-- TOC entry 253 (class 1259 OID 16925)
-- Name: pedidos_compra; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.pedidos_compra (
    id integer NOT NULL,
    numero character varying(20),
    solicitante_id integer NOT NULL,
    aprovador_id integer,
    status character varying(30) DEFAULT 'RASCUNHO'::character varying NOT NULL,
    justificativa text,
    data_criacao timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    data_aprovacao timestamp without time zone,
    data_compra timestamp without time zone,
    documento_compra character varying(100),
    observacao text,
    almoxarifado_id integer,
    fornecedor_id integer,
    CONSTRAINT pedidos_compra_status_check CHECK (((status)::text = ANY ((ARRAY['RASCUNHO'::character varying, 'AGUARDANDO_APROVACAO'::character varying, 'APROVADO'::character varying, 'REJEITADO'::character varying, 'COMPRADO'::character varying, 'RECEBIDO'::character varying, 'RECEBIDO_PARCIAL'::character varying])::text[])))
);


ALTER TABLE public.pedidos_compra OWNER TO postgres;

--
-- TOC entry 252 (class 1259 OID 16924)
-- Name: pedidos_compra_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.pedidos_compra_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.pedidos_compra_id_seq OWNER TO postgres;

--
-- TOC entry 3776 (class 0 OID 0)
-- Dependencies: 252
-- Name: pedidos_compra_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.pedidos_compra_id_seq OWNED BY public.pedidos_compra.id;


--
-- TOC entry 255 (class 1259 OID 16949)
-- Name: pedidos_compra_itens; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.pedidos_compra_itens (
    id integer NOT NULL,
    pedido_id integer NOT NULL,
    produto_id integer NOT NULL,
    quantidade numeric(14,3) NOT NULL,
    valor_unitario numeric(14,2),
    quantidade_recebida numeric(14,3) DEFAULT 0 NOT NULL,
    CONSTRAINT pedidos_compra_itens_quantidade_check CHECK ((quantidade > (0)::numeric))
);


ALTER TABLE public.pedidos_compra_itens OWNER TO postgres;

--
-- TOC entry 254 (class 1259 OID 16948)
-- Name: pedidos_compra_itens_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.pedidos_compra_itens_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.pedidos_compra_itens_id_seq OWNER TO postgres;

--
-- TOC entry 3777 (class 0 OID 0)
-- Dependencies: 254
-- Name: pedidos_compra_itens_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.pedidos_compra_itens_id_seq OWNED BY public.pedidos_compra_itens.id;


--
-- TOC entry 230 (class 1259 OID 16474)
-- Name: produtos; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.produtos (
    id integer NOT NULL,
    codigo character varying(50) NOT NULL,
    codigo_barras character varying(50),
    descricao character varying(200) NOT NULL,
    categoria_id integer,
    unidade_medida_id integer NOT NULL,
    estoque_minimo numeric(14,3) DEFAULT 0,
    estoque_maximo numeric(14,3),
    controla_lote boolean DEFAULT false NOT NULL,
    ativo boolean DEFAULT true NOT NULL,
    criado_em timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    fornecedor_id integer
);


ALTER TABLE public.produtos OWNER TO postgres;

--
-- TOC entry 229 (class 1259 OID 16473)
-- Name: produtos_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.produtos_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.produtos_id_seq OWNER TO postgres;

--
-- TOC entry 3778 (class 0 OID 0)
-- Dependencies: 229
-- Name: produtos_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.produtos_id_seq OWNED BY public.produtos.id;


--
-- TOC entry 244 (class 1259 OID 16630)
-- Name: requisicoes; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.requisicoes (
    id integer NOT NULL,
    numero character varying(20) NOT NULL,
    solicitante_id integer NOT NULL,
    departamento_id integer NOT NULL,
    almoxarifado_id integer NOT NULL,
    status character varying(30) DEFAULT 'RASCUNHO'::character varying NOT NULL,
    justificativa text NOT NULL,
    prioridade character varying(10) DEFAULT 'NORMAL'::character varying NOT NULL,
    aprovador_id integer,
    data_aprovacao timestamp without time zone,
    motivo_rejeicao text,
    criado_em timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    atualizado_em timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    motivo_cancelamento text,
    CONSTRAINT requisicoes_prioridade_check CHECK (((prioridade)::text = ANY ((ARRAY['BAIXA'::character varying, 'NORMAL'::character varying, 'ALTA'::character varying, 'URGENTE'::character varying])::text[]))),
    CONSTRAINT requisicoes_status_check CHECK (((status)::text = ANY ((ARRAY['RASCUNHO'::character varying, 'AGUARDANDO_APROVACAO'::character varying, 'APROVADA'::character varying, 'REJEITADA'::character varying, 'EM_SEPARACAO'::character varying, 'AGUARDANDO_ESTOQUE'::character varying, 'ATENDIDA'::character varying, 'ATENDIDA_PARCIAL'::character varying, 'CANCELADA'::character varying])::text[])))
);


ALTER TABLE public.requisicoes OWNER TO postgres;

--
-- TOC entry 248 (class 1259 OID 16692)
-- Name: requisicoes_aprovacoes; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.requisicoes_aprovacoes (
    id bigint NOT NULL,
    requisicao_id integer NOT NULL,
    usuario_id integer NOT NULL,
    acao character varying(30) NOT NULL,
    comentario text,
    criado_em timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT requisicoes_aprovacoes_acao_check CHECK (((acao)::text = ANY ((ARRAY['ENVIOU'::character varying, 'APROVOU'::character varying, 'REJEITOU'::character varying, 'SEPAROU'::character varying, 'ATENDEU'::character varying, 'CANCELOU'::character varying])::text[])))
);


ALTER TABLE public.requisicoes_aprovacoes OWNER TO postgres;

--
-- TOC entry 247 (class 1259 OID 16691)
-- Name: requisicoes_aprovacoes_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.requisicoes_aprovacoes_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.requisicoes_aprovacoes_id_seq OWNER TO postgres;

--
-- TOC entry 3779 (class 0 OID 0)
-- Dependencies: 247
-- Name: requisicoes_aprovacoes_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.requisicoes_aprovacoes_id_seq OWNED BY public.requisicoes_aprovacoes.id;


--
-- TOC entry 243 (class 1259 OID 16629)
-- Name: requisicoes_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.requisicoes_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.requisicoes_id_seq OWNER TO postgres;

--
-- TOC entry 3780 (class 0 OID 0)
-- Dependencies: 243
-- Name: requisicoes_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.requisicoes_id_seq OWNED BY public.requisicoes.id;


--
-- TOC entry 246 (class 1259 OID 16667)
-- Name: requisicoes_itens; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.requisicoes_itens (
    id integer NOT NULL,
    requisicao_id integer NOT NULL,
    produto_id integer NOT NULL,
    quantidade_solicitada numeric(14,3) NOT NULL,
    quantidade_aprovada numeric(14,3),
    quantidade_atendida numeric(14,3) DEFAULT 0 NOT NULL,
    observacao text,
    status_item character varying(25) DEFAULT 'PENDENTE'::character varying NOT NULL,
    acao_pendente character varying(20),
    data_ultimo_atendimento timestamp without time zone,
    prioridade_backorder integer DEFAULT 0 NOT NULL,
    CONSTRAINT chk_aprovada_le_solicitada CHECK (((quantidade_aprovada IS NULL) OR (quantidade_aprovada <= quantidade_solicitada))),
    CONSTRAINT chk_atendida_le_aprovada CHECK ((quantidade_atendida <= COALESCE(quantidade_aprovada, quantidade_solicitada))),
    CONSTRAINT requisicoes_itens_acao_pendente_check CHECK (((acao_pendente)::text = ANY ((ARRAY['BACKORDER'::character varying, 'CANCELAR'::character varying, 'REJEITAR'::character varying])::text[]))),
    CONSTRAINT requisicoes_itens_quantidade_aprovada_check CHECK ((quantidade_aprovada >= (0)::numeric)),
    CONSTRAINT requisicoes_itens_quantidade_atendida_check CHECK ((quantidade_atendida >= (0)::numeric)),
    CONSTRAINT requisicoes_itens_quantidade_solicitada_check CHECK ((quantidade_solicitada > (0)::numeric)),
    CONSTRAINT requisicoes_itens_status_item_check CHECK (((status_item)::text = ANY ((ARRAY['PENDENTE'::character varying, 'EM_BACKORDER'::character varying, 'ATENDIDO'::character varying, 'CANCELADO'::character varying])::text[])))
);


ALTER TABLE public.requisicoes_itens OWNER TO postgres;

--
-- TOC entry 245 (class 1259 OID 16666)
-- Name: requisicoes_itens_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.requisicoes_itens_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.requisicoes_itens_id_seq OWNER TO postgres;

--
-- TOC entry 3781 (class 0 OID 0)
-- Dependencies: 245
-- Name: requisicoes_itens_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.requisicoes_itens_id_seq OWNED BY public.requisicoes_itens.id;


--
-- TOC entry 238 (class 1259 OID 16575)
-- Name: saldo_estoque; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.saldo_estoque (
    id integer NOT NULL,
    produto_id integer NOT NULL,
    almoxarifado_id integer NOT NULL,
    lote_id integer,
    quantidade numeric(14,3) DEFAULT 0 NOT NULL,
    atualizado_em timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    quantidade_reservada numeric(14,3) DEFAULT 0 NOT NULL,
    CONSTRAINT saldo_estoque_quantidade_check CHECK ((quantidade >= (0)::numeric)),
    CONSTRAINT saldo_estoque_quantidade_reservada_check CHECK ((quantidade_reservada >= (0)::numeric))
);


ALTER TABLE public.saldo_estoque OWNER TO postgres;

--
-- TOC entry 237 (class 1259 OID 16574)
-- Name: saldo_estoque_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.saldo_estoque_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.saldo_estoque_id_seq OWNER TO postgres;

--
-- TOC entry 3782 (class 0 OID 0)
-- Dependencies: 237
-- Name: saldo_estoque_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.saldo_estoque_id_seq OWNED BY public.saldo_estoque.id;


--
-- TOC entry 226 (class 1259 OID 16452)
-- Name: unidades_medida; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.unidades_medida (
    id integer NOT NULL,
    sigla character varying(10) NOT NULL,
    descricao character varying(50) NOT NULL
);


ALTER TABLE public.unidades_medida OWNER TO postgres;

--
-- TOC entry 225 (class 1259 OID 16451)
-- Name: unidades_medida_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.unidades_medida_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.unidades_medida_id_seq OWNER TO postgres;

--
-- TOC entry 3783 (class 0 OID 0)
-- Dependencies: 225
-- Name: unidades_medida_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.unidades_medida_id_seq OWNED BY public.unidades_medida.id;


--
-- TOC entry 218 (class 1259 OID 16400)
-- Name: usuarios; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.usuarios (
    id integer NOT NULL,
    nome character varying(150) NOT NULL,
    email character varying(150) NOT NULL,
    senha_hash character varying(255) NOT NULL,
    perfil character varying(30) DEFAULT 'OPERADOR'::character varying NOT NULL,
    ativo boolean DEFAULT true NOT NULL,
    criado_em timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    departamento_id integer,
    reset_token character varying(255),
    reset_expira_em timestamp without time zone,
    deve_trocar_senha boolean DEFAULT false NOT NULL,
    CONSTRAINT usuarios_perfil_check CHECK (((perfil)::text = ANY ((ARRAY['ADMIN'::character varying, 'ALMOXARIFE'::character varying, 'OPERADOR'::character varying, 'CONSULTA'::character varying, 'GERENTE'::character varying])::text[])))
);


ALTER TABLE public.usuarios OWNER TO postgres;

--
-- TOC entry 217 (class 1259 OID 16399)
-- Name: usuarios_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.usuarios_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.usuarios_id_seq OWNER TO postgres;

--
-- TOC entry 3784 (class 0 OID 0)
-- Dependencies: 217
-- Name: usuarios_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.usuarios_id_seq OWNED BY public.usuarios.id;


--
-- TOC entry 241 (class 1259 OID 16619)
-- Name: vw_estoque_atual; Type: VIEW; Schema: public; Owner: postgres
--

CREATE VIEW public.vw_estoque_atual AS
 SELECT p.codigo,
    p.descricao,
    a.nome AS almoxarifado,
    s.quantidade,
    p.estoque_minimo,
        CASE
            WHEN (s.quantidade <= p.estoque_minimo) THEN 'ABAIXO DO MÍNIMO'::text
            ELSE 'OK'::text
        END AS situacao
   FROM ((public.saldo_estoque s
     JOIN public.produtos p ON ((p.id = s.produto_id)))
     JOIN public.almoxarifados a ON ((a.id = s.almoxarifado_id)));


ALTER VIEW public.vw_estoque_atual OWNER TO postgres;

--
-- TOC entry 242 (class 1259 OID 16624)
-- Name: vw_extrato_movimentacoes; Type: VIEW; Schema: public; Owner: postgres
--

CREATE VIEW public.vw_extrato_movimentacoes AS
 SELECT m.id,
    m.tipo,
    m.subtipo,
    m.data_movimentacao,
    p.descricao AS produto,
    i.quantidade,
    u.nome AS usuario,
    m.documento
   FROM (((public.movimentacoes m
     JOIN public.itens_movimentacao i ON ((i.movimentacao_id = m.id)))
     JOIN public.produtos p ON ((p.id = i.produto_id)))
     JOIN public.usuarios u ON ((u.id = m.usuario_id)))
  WHERE ((m.status)::text = 'CONFIRMADA'::text);


ALTER VIEW public.vw_extrato_movimentacoes OWNER TO postgres;

--
-- TOC entry 3405 (class 2604 OID 16464)
-- Name: almoxarifados id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.almoxarifados ALTER COLUMN id SET DEFAULT nextval('public.almoxarifados_id_seq'::regclass);


--
-- TOC entry 3421 (class 2604 OID 16605)
-- Name: auditoria id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.auditoria ALTER COLUMN id SET DEFAULT nextval('public.auditoria_id_seq'::regclass);


--
-- TOC entry 3434 (class 2604 OID 16727)
-- Name: backorders id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.backorders ALTER COLUMN id SET DEFAULT nextval('public.backorders_id_seq'::regclass);


--
-- TOC entry 3402 (class 2604 OID 16440)
-- Name: categorias id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.categorias ALTER COLUMN id SET DEFAULT nextval('public.categorias_id_seq'::regclass);


--
-- TOC entry 3443 (class 2604 OID 17166)
-- Name: configuracoes id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.configuracoes ALTER COLUMN id SET DEFAULT nextval('public.configuracoes_id_seq'::regclass);


--
-- TOC entry 3398 (class 2604 OID 16418)
-- Name: departamentos id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.departamentos ALTER COLUMN id SET DEFAULT nextval('public.departamentos_id_seq'::regclass);


--
-- TOC entry 3400 (class 2604 OID 16428)
-- Name: fornecedores id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.fornecedores ALTER COLUMN id SET DEFAULT nextval('public.fornecedores_id_seq'::regclass);


--
-- TOC entry 3416 (class 2604 OID 16553)
-- Name: itens_movimentacao id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.itens_movimentacao ALTER COLUMN id SET DEFAULT nextval('public.itens_movimentacao_id_seq'::regclass);


--
-- TOC entry 3412 (class 2604 OID 16500)
-- Name: lotes id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.lotes ALTER COLUMN id SET DEFAULT nextval('public.lotes_id_seq'::regclass);


--
-- TOC entry 3413 (class 2604 OID 16514)
-- Name: movimentacoes id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.movimentacoes ALTER COLUMN id SET DEFAULT nextval('public.movimentacoes_id_seq'::regclass);


--
-- TOC entry 3438 (class 2604 OID 16928)
-- Name: pedidos_compra id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.pedidos_compra ALTER COLUMN id SET DEFAULT nextval('public.pedidos_compra_id_seq'::regclass);


--
-- TOC entry 3441 (class 2604 OID 16952)
-- Name: pedidos_compra_itens id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.pedidos_compra_itens ALTER COLUMN id SET DEFAULT nextval('public.pedidos_compra_itens_id_seq'::regclass);


--
-- TOC entry 3407 (class 2604 OID 16477)
-- Name: produtos id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.produtos ALTER COLUMN id SET DEFAULT nextval('public.produtos_id_seq'::regclass);


--
-- TOC entry 3423 (class 2604 OID 16633)
-- Name: requisicoes id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.requisicoes ALTER COLUMN id SET DEFAULT nextval('public.requisicoes_id_seq'::regclass);


--
-- TOC entry 3432 (class 2604 OID 16695)
-- Name: requisicoes_aprovacoes id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.requisicoes_aprovacoes ALTER COLUMN id SET DEFAULT nextval('public.requisicoes_aprovacoes_id_seq'::regclass);


--
-- TOC entry 3428 (class 2604 OID 16670)
-- Name: requisicoes_itens id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.requisicoes_itens ALTER COLUMN id SET DEFAULT nextval('public.requisicoes_itens_id_seq'::regclass);


--
-- TOC entry 3417 (class 2604 OID 16578)
-- Name: saldo_estoque id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.saldo_estoque ALTER COLUMN id SET DEFAULT nextval('public.saldo_estoque_id_seq'::regclass);


--
-- TOC entry 3404 (class 2604 OID 16455)
-- Name: unidades_medida id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.unidades_medida ALTER COLUMN id SET DEFAULT nextval('public.unidades_medida_id_seq'::regclass);


--
-- TOC entry 3393 (class 2604 OID 16403)
-- Name: usuarios id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.usuarios ALTER COLUMN id SET DEFAULT nextval('public.usuarios_id_seq'::regclass);


--
-- TOC entry 3732 (class 0 OID 16461)
-- Dependencies: 228
-- Data for Name: almoxarifados; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.almoxarifados (id, nome, localizacao, responsavel_id, ativo) FROM stdin;
1	Almoxarifado Central	Térreo - Bloco A	\N	t
2	Almoxarifado Docentes	Bloco B - Sala 12	\N	t
\.


--
-- TOC entry 3744 (class 0 OID 16602)
-- Dependencies: 240
-- Data for Name: auditoria; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.auditoria (id, tabela, registro_id, acao, dados, usuario_id, criado_em) FROM stdin;
1	usuarios	1	INSERT	{"id": 1, "nome": "Administrador", "ativo": true, "email": "admin@ufms.br", "perfil": "ADMIN", "criado_em": "2026-11-24T14:23:06.462734", "senha_hash": "$2y$10$92IXUNpkjO0rOQ5byMi.Ye4oKoEa3Ro9llC/.og/at2.uheWG/igi", "reset_token": null, "departamento_id": 1, "reset_expira_em": null, "deve_trocar_senha": false}	\N	2026-11-24 14:23:06.462734
2	usuarios	1	UPDATE	{"antes": {"id": 1, "nome": "Administrador", "ativo": true, "email": "admin@ufms.br", "perfil": "ADMIN", "criado_em": "2026-11-24T14:23:06.462734", "senha_hash": "$2y$10$92IXUNpkjO0rOQ5byMi.Ye4oKoEa3Ro9llC/.og/at2.uheWG/igi", "reset_token": null, "departamento_id": 1, "reset_expira_em": null, "deve_trocar_senha": false}, "depois": {"id": 1, "nome": "Administrador", "ativo": true, "email": "admin@ufms.br", "perfil": "ADMIN", "criado_em": "2026-11-24T14:23:06.462734", "senha_hash": "$2y$10$b0Y3.0MXfDV9n/Op0QsIzOiUfFyHomgpK8.HAaAvTItas0zjtT/b6", "reset_token": null, "departamento_id": 1, "reset_expira_em": null, "deve_trocar_senha": false}}	1	2026-11-24 14:23:58.114625
3	usuarios	2	INSERT	{"id": 2, "nome": "almoxarife@teste.com", "ativo": true, "email": "almxarife@teste.com", "perfil": "ALMOXARIFE", "criado_em": "2026-11-26T13:48:10.322183", "senha_hash": "$2y$10$WGP1IGNlEE06DSCGoQvQ7ulbYKRuTc3zAq98mForocX1C21KagbM2", "reset_token": null, "departamento_id": null, "reset_expira_em": null, "deve_trocar_senha": false}	1	2026-11-26 13:48:10.322183
4	usuarios	2	UPDATE	{"antes": {"id": 2, "nome": "almoxarife@teste.com", "ativo": true, "email": "almxarife@teste.com", "perfil": "ALMOXARIFE", "criado_em": "2026-11-26T13:48:10.322183", "senha_hash": "$2y$10$WGP1IGNlEE06DSCGoQvQ7ulbYKRuTc3zAq98mForocX1C21KagbM2", "reset_token": null, "departamento_id": null, "reset_expira_em": null, "deve_trocar_senha": false}, "depois": {"id": 2, "nome": "almoxarife@teste.com", "ativo": true, "email": "almxarife@teste.com", "perfil": "ALMOXARIFE", "criado_em": "2026-11-26T13:48:10.322183", "senha_hash": "$2y$10$WGP1IGNlEE06DSCGoQvQ7ulbYKRuTc3zAq98mForocX1C21KagbM2", "reset_token": null, "departamento_id": 1, "reset_expira_em": null, "deve_trocar_senha": false}}	1	2026-11-26 13:51:02.766802
5	usuarios	3	INSERT	{"id": 3, "nome": "Gerente", "ativo": true, "email": "gerencia@email.com", "perfil": "GERENTE", "criado_em": "2026-11-26T13:51:56.301597", "senha_hash": "$2y$10$sfeq65eSyftGFxfdPmWJR.yTfjZV77Kj0sx7PJOIn.Cy.AZkWcp52", "reset_token": null, "departamento_id": 6, "reset_expira_em": null, "deve_trocar_senha": true}	1	2026-11-26 13:51:56.301597
6	usuarios	3	UPDATE	{"antes": {"id": 3, "nome": "Gerente", "ativo": true, "email": "gerencia@email.com", "perfil": "GERENTE", "criado_em": "2026-11-26T13:51:56.301597", "senha_hash": "$2y$10$sfeq65eSyftGFxfdPmWJR.yTfjZV77Kj0sx7PJOIn.Cy.AZkWcp52", "reset_token": null, "departamento_id": 6, "reset_expira_em": null, "deve_trocar_senha": true}, "depois": {"id": 3, "nome": "Gerente", "ativo": true, "email": "gerencia@email.com", "perfil": "GERENTE", "criado_em": "2026-11-26T13:51:56.301597", "senha_hash": "$2y$10$bn8Z7zTe6nLZr0V1yrfTxO//z0L2H7TdAa14er5ZdNf2vWnashEzq", "reset_token": null, "departamento_id": 6, "reset_expira_em": null, "deve_trocar_senha": false}}	3	2026-11-26 13:52:33.761797
7	usuarios	2	UPDATE	{"antes": {"id": 2, "nome": "almoxarife@teste.com", "ativo": true, "email": "almxarife@teste.com", "perfil": "ALMOXARIFE", "criado_em": "2026-11-26T13:48:10.322183", "senha_hash": "$2y$10$WGP1IGNlEE06DSCGoQvQ7ulbYKRuTc3zAq98mForocX1C21KagbM2", "reset_token": null, "departamento_id": 1, "reset_expira_em": null, "deve_trocar_senha": false}, "depois": {"id": 2, "nome": "Almoxarife", "ativo": true, "email": "almoxarife@teste.com", "perfil": "ALMOXARIFE", "criado_em": "2026-11-26T13:48:10.322183", "senha_hash": "$2y$10$WGP1IGNlEE06DSCGoQvQ7ulbYKRuTc3zAq98mForocX1C21KagbM2", "reset_token": null, "departamento_id": 1, "reset_expira_em": null, "deve_trocar_senha": false}}	1	2026-11-26 13:59:10.829247
8	usuarios	4	INSERT	{"id": 4, "nome": "Operador Geral", "ativo": true, "email": "operador@email.com", "perfil": "OPERADOR", "criado_em": "2026-11-26T14:00:01.138911", "senha_hash": "$2y$10$5F8dQYn2DschqFd0A61y0OkcXu2IouSJgRjqTdmeeP9oVQBTXpaQy", "reset_token": null, "departamento_id": 4, "reset_expira_em": null, "deve_trocar_senha": false}	1	2026-11-26 14:00:01.138911
9	usuarios	5	INSERT	{"id": 5, "nome": "Operador Docentes", "ativo": true, "email": "operador2@email.com", "perfil": "OPERADOR", "criado_em": "2026-11-26T14:00:22.91615", "senha_hash": "$2y$10$sYIJrznMyWurpgmNlBEjs.Ky1fRchA4sWY1nL.C2Hjok1eVN.49je", "reset_token": null, "departamento_id": 5, "reset_expira_em": null, "deve_trocar_senha": false}	1	2026-11-26 14:00:22.91615
12	movimentacoes	3	INSERT	{"id": 3, "tipo": "ENTRADA", "status": "CONFIRMADA", "subtipo": "IMPORTACAO", "documento": "NF-IMPORT", "observacao": "Carga inicial de produtos via CSV", "usuario_id": 1, "fornecedor_id": null, "requisicao_id": null, "departamento_id": null, "data_movimentacao": "2026-11-26T14:07:18.628231", "almoxarifado_origem_id": null, "almoxarifado_destino_id": 1}	\N	2026-11-26 14:07:18.628231
13	produtos	1	INSERT	{"id": 1, "ativo": true, "codigo": "ALI-26-001", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Café em pó torrado e moído (Pacote 500g)", "categoria_id": 7, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:07:18.628231
14	produtos	2	INSERT	{"id": 2, "ativo": true, "codigo": "ALI-26-002", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Açúcar refinado (Pacote 1kg)", "categoria_id": 7, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 3}	\N	2026-11-26 14:07:18.628231
15	produtos	3	INSERT	{"id": 3, "ativo": true, "codigo": "ALI-26-003", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Água mineral sem gás (Garrafa 500ml - Fardo c/12)", "categoria_id": 7, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:07:18.628231
16	produtos	4	INSERT	{"id": 4, "ativo": true, "codigo": "ALI-26-004", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Copo descartável para café (100ml)", "categoria_id": 7, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:07:18.628231
17	produtos	5	INSERT	{"id": 5, "ativo": true, "codigo": "ALI-26-005", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Leite integral UHT (Caixa 1L)", "categoria_id": 7, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 4}	\N	2026-11-26 14:07:18.628231
18	produtos	6	INSERT	{"id": 6, "ativo": true, "codigo": "ALI-26-006", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Biscoito cream cracker (Pacote 400g)", "categoria_id": 7, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:07:18.628231
19	produtos	7	INSERT	{"id": 7, "ativo": true, "codigo": "ALI-26-007", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Suco de fruta concentrado (Garrafa 1L)", "categoria_id": 7, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 4}	\N	2026-11-26 14:07:18.628231
20	produtos	8	INSERT	{"id": 8, "ativo": true, "codigo": "ALI-26-008", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Achocolatado em pó (Lata 400g)", "categoria_id": 7, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:07:18.628231
21	produtos	9	INSERT	{"id": 9, "ativo": true, "codigo": "ALI-26-009", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Chá em sachê (Caixa c/25)", "categoria_id": 7, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:07:18.628231
22	produtos	10	INSERT	{"id": 10, "ativo": true, "codigo": "ALI-26-010", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Adoçante líquido (Frasco 100ml)", "categoria_id": 7, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:07:18.628231
23	produtos	11	INSERT	{"id": 11, "ativo": true, "codigo": "ALI-26-011", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Prato descartável de papel (Pacote c/10)", "categoria_id": 7, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:07:18.628231
24	produtos	12	INSERT	{"id": 12, "ativo": true, "codigo": "ALI-26-012", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Guardanapo de papel (Pacote c/50)", "categoria_id": 7, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:07:18.628231
25	produtos	13	INSERT	{"id": 13, "ativo": true, "codigo": "ALI-26-013", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Sal refinado iodado (Pacote 1kg)", "categoria_id": 7, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 3}	\N	2026-11-26 14:07:18.628231
26	produtos	14	INSERT	{"id": 14, "ativo": true, "codigo": "ALI-26-014", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Óleo de soja (Frasco 900ml)", "categoria_id": 7, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:07:18.628231
27	produtos	15	INSERT	{"id": 15, "ativo": true, "codigo": "ALI-26-015", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Arroz branco tipo 1 (Pacote 5kg)", "categoria_id": 7, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 3}	\N	2026-11-26 14:07:18.628231
28	produtos	16	INSERT	{"id": 16, "ativo": true, "codigo": "ALI-26-016", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Feijão carioca (Pacote 1kg)", "categoria_id": 7, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 3}	\N	2026-11-26 14:07:18.628231
29	produtos	17	INSERT	{"id": 17, "ativo": true, "codigo": "ALI-26-017", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Bolo de pote individual (Unidade)", "categoria_id": 7, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:07:18.628231
30	produtos	18	INSERT	{"id": 18, "ativo": true, "codigo": "ALI-26-018", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Água tônica (Lata 350ml)", "categoria_id": 7, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:07:18.628231
31	produtos	19	INSERT	{"id": 19, "ativo": true, "codigo": "ALI-26-019", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Refrigerante de cola (Garrafa 2L)", "categoria_id": 7, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:07:18.628231
32	produtos	20	INSERT	{"id": 20, "ativo": true, "codigo": "ALI-26-020", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Mix de castanhas (Pacote 200g)", "categoria_id": 7, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:07:18.628231
33	produtos	21	INSERT	{"id": 21, "ativo": true, "codigo": "INF-26-001", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Mouse óptico USB", "categoria_id": 4, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:07:18.628231
34	produtos	22	INSERT	{"id": 22, "ativo": true, "codigo": "INF-26-002", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Teclado ABNT2 USB", "categoria_id": 4, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:07:18.628231
35	produtos	23	INSERT	{"id": 23, "ativo": true, "codigo": "INF-26-003", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Monitor LED 21.5\\"", "categoria_id": 4, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:07:18.628231
36	produtos	24	INSERT	{"id": 24, "ativo": true, "codigo": "INF-26-004", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Cabo HDMI 2.0 (2 metros)", "categoria_id": 4, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:07:18.628231
37	produtos	25	INSERT	{"id": 25, "ativo": true, "codigo": "INF-26-005", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Pen Drive 32GB", "categoria_id": 4, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:07:18.628231
38	produtos	26	INSERT	{"id": 26, "ativo": true, "codigo": "INF-26-006", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Cartucho de tinta preta (Impressora Jato)", "categoria_id": 4, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:07:18.628231
39	produtos	27	INSERT	{"id": 27, "ativo": true, "codigo": "INF-26-007", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Cartucho de tinta colorida (Impressora Jato)", "categoria_id": 4, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:07:18.628231
40	produtos	28	INSERT	{"id": 28, "ativo": true, "codigo": "INF-26-008", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Toner para impressora laser (Preto)", "categoria_id": 4, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:07:18.628231
41	produtos	29	INSERT	{"id": 29, "ativo": true, "codigo": "INF-26-009", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "HD Externo 1TB", "categoria_id": 4, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:07:18.628231
42	produtos	30	INSERT	{"id": 30, "ativo": true, "codigo": "INF-26-010", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Webcam Full HD 1080p", "categoria_id": 4, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:07:18.628231
43	produtos	31	INSERT	{"id": 31, "ativo": true, "codigo": "INF-26-011", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Fone de ouvido com microfone (Headset)", "categoria_id": 4, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:07:18.628231
44	produtos	32	INSERT	{"id": 32, "ativo": true, "codigo": "INF-26-012", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Cabo de rede Cat6 (Rolo 100m)", "categoria_id": 4, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 5}	\N	2026-11-26 14:07:18.628231
45	produtos	33	INSERT	{"id": 33, "ativo": true, "codigo": "INF-26-013", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Mousepad ergonômico", "categoria_id": 4, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:07:18.628231
46	produtos	34	INSERT	{"id": 34, "ativo": true, "codigo": "INF-26-014", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Adaptador Wi-Fi USB", "categoria_id": 4, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:07:18.628231
47	produtos	35	INSERT	{"id": 35, "ativo": true, "codigo": "INF-26-015", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Estabilizador 300VA", "categoria_id": 4, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:07:18.628231
48	produtos	36	INSERT	{"id": 36, "ativo": true, "codigo": "LIM-26-001", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Detergente líquido neutro (Frasco 500ml)", "categoria_id": 3, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:07:18.628231
49	produtos	37	INSERT	{"id": 37, "ativo": true, "codigo": "LIM-26-002", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Desinfetante lavanda (Galão 2L)", "categoria_id": 3, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 4}	\N	2026-11-26 14:07:18.628231
50	produtos	38	INSERT	{"id": 38, "ativo": true, "codigo": "LIM-26-003", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Álcool etílico 70% (Frasco 1L)", "categoria_id": 3, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 4}	\N	2026-11-26 14:07:18.628231
51	produtos	39	INSERT	{"id": 39, "ativo": true, "codigo": "LIM-26-004", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Papel toalha interfolha (Pacote c/1000)", "categoria_id": 3, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:07:18.628231
52	produtos	40	INSERT	{"id": 40, "ativo": true, "codigo": "LIM-26-005", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Sabonete líquido para mãos (Galão 5L)", "categoria_id": 3, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 4}	\N	2026-11-26 14:07:18.628231
53	produtos	41	INSERT	{"id": 41, "ativo": true, "codigo": "LIM-26-006", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Saco de lixo 100L (Pacote c/100)", "categoria_id": 3, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:07:18.628231
54	produtos	42	INSERT	{"id": 42, "ativo": true, "codigo": "LIM-26-007", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Vassoura de nylon (Cabo de madeira)", "categoria_id": 3, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:07:18.628231
55	produtos	43	INSERT	{"id": 43, "ativo": true, "codigo": "LIM-26-008", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Rodo de alumínio 40cm", "categoria_id": 3, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:07:18.628231
56	produtos	44	INSERT	{"id": 44, "ativo": true, "codigo": "LIM-26-009", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Água sanitária (Galão 2L)", "categoria_id": 3, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 4}	\N	2026-11-26 14:07:18.628231
57	produtos	45	INSERT	{"id": 45, "ativo": true, "codigo": "LIM-26-010", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Esponja multiuso dupla face (Pacote c/10)", "categoria_id": 3, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:07:18.628231
58	produtos	46	INSERT	{"id": 46, "ativo": true, "codigo": "LIM-26-011", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Limpador de vidros (Frasco 500ml)", "categoria_id": 3, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:07:18.628231
59	produtos	47	INSERT	{"id": 47, "ativo": true, "codigo": "LIM-26-012", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Cera líquida para piso (Galão 5L)", "categoria_id": 3, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 4}	\N	2026-11-26 14:07:18.628231
60	produtos	48	INSERT	{"id": 48, "ativo": true, "codigo": "LIM-26-013", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Luva de látex descartável (Caixa c/100)", "categoria_id": 3, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:07:18.628231
61	produtos	49	INSERT	{"id": 49, "ativo": true, "codigo": "LIM-26-014", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Pano de microfibra multiuso (Pacote c/5)", "categoria_id": 3, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:07:18.628231
62	produtos	50	INSERT	{"id": 50, "ativo": true, "codigo": "LIM-26-015", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Odorizador de ambiente aerossol (300ml)", "categoria_id": 3, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:07:18.628231
63	produtos	51	INSERT	{"id": 51, "ativo": true, "codigo": "ESC-26-001", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Caneta esferográfica azul", "categoria_id": 1, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:07:18.628231
64	produtos	52	INSERT	{"id": 52, "ativo": true, "codigo": "ESC-26-002", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Caneta esferográfica preta", "categoria_id": 1, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:07:18.628231
65	produtos	53	INSERT	{"id": 53, "ativo": true, "codigo": "ESC-26-003", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Lápis preto HB", "categoria_id": 1, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:07:18.628231
66	produtos	54	INSERT	{"id": 54, "ativo": true, "codigo": "ESC-26-004", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Borracha branca escolar", "categoria_id": 1, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:07:18.628231
67	produtos	55	INSERT	{"id": 55, "ativo": true, "codigo": "ESC-26-005", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Grampeador de mesa 26/6", "categoria_id": 1, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:07:18.628231
68	produtos	56	INSERT	{"id": 56, "ativo": true, "codigo": "ESC-26-006", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Clips para papel 2/0 (Caixa 500g)", "categoria_id": 1, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:07:18.628231
69	produtos	57	INSERT	{"id": 57, "ativo": true, "codigo": "ESC-26-007", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Pasta suspensa com haste (Pacote c/10)", "categoria_id": 1, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:07:18.628231
70	produtos	58	INSERT	{"id": 58, "ativo": true, "codigo": "ESC-26-008", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Marcador de texto amarelo", "categoria_id": 1, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:07:18.628231
71	produtos	59	INSERT	{"id": 59, "ativo": true, "codigo": "ESC-26-009", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Fita adesiva transparente (Rolo 45x50)", "categoria_id": 1, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:07:18.628231
72	produtos	60	INSERT	{"id": 60, "ativo": true, "codigo": "ESC-26-010", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Cola em bastão (Tubete 20g)", "categoria_id": 1, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:07:18.628231
73	produtos	61	INSERT	{"id": 61, "ativo": true, "codigo": "ESC-26-011", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Tesoura sem ponta 21cm", "categoria_id": 1, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:07:18.628231
74	produtos	62	INSERT	{"id": 62, "ativo": true, "codigo": "ESC-26-012", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Perfurador de papel 2 furos", "categoria_id": 1, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:07:18.628231
75	produtos	63	INSERT	{"id": 63, "ativo": true, "codigo": "ESC-26-013", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Extrator de grampos", "categoria_id": 1, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:07:18.628231
76	produtos	64	INSERT	{"id": 64, "ativo": true, "codigo": "ESC-26-014", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Envelope pardo ofício (Pacote c/50)", "categoria_id": 1, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:07:18.628231
77	produtos	65	INSERT	{"id": 65, "ativo": true, "codigo": "ESC-26-015", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Bloco autoadesivo (Post-it) 76x76mm", "categoria_id": 1, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:07:18.628231
78	produtos	66	INSERT	{"id": 66, "ativo": true, "codigo": "ELE-26-001", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Lâmpada LED 9W (Luz Branca)", "categoria_id": 11, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:07:18.628231
79	produtos	67	INSERT	{"id": 67, "ativo": true, "codigo": "ELE-26-002", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Lâmpada LED 9W (Luz Fria)", "categoria_id": 11, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:07:18.628231
80	produtos	68	INSERT	{"id": 68, "ativo": true, "codigo": "ELE-26-003", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Fiação cabo flexível 2,5mm (Rolo 100m)", "categoria_id": 11, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 5}	\N	2026-11-26 14:07:18.628231
81	produtos	69	INSERT	{"id": 69, "ativo": true, "codigo": "ELE-26-004", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Tomada padrão 2P+T 10A", "categoria_id": 11, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:07:18.628231
82	produtos	70	INSERT	{"id": 70, "ativo": true, "codigo": "ELE-26-005", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Interruptor simples 10A", "categoria_id": 11, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:07:18.628231
83	produtos	71	INSERT	{"id": 71, "ativo": true, "codigo": "ELE-26-006", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Fita isolante antichama (Rolo 20m)", "categoria_id": 11, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:07:18.628231
84	produtos	72	INSERT	{"id": 72, "ativo": true, "codigo": "ELE-26-007", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Extensão elétrica 5 tomadas (5m)", "categoria_id": 11, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:07:18.628231
85	produtos	73	INSERT	{"id": 73, "ativo": true, "codigo": "ELE-26-008", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Disjuntor monopolar 20A", "categoria_id": 11, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:07:18.628231
86	produtos	74	INSERT	{"id": 74, "ativo": true, "codigo": "ELE-26-009", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Reator eletrônico para lâmpada fluorescente", "categoria_id": 11, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:07:18.628231
87	produtos	75	INSERT	{"id": 75, "ativo": true, "codigo": "ELE-26-010", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Fita veda rosca (Rolo 18mm x 10m)", "categoria_id": 11, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:07:18.628231
88	produtos	76	INSERT	{"id": 76, "ativo": true, "codigo": "PAP-26-001", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Papel sulfite A4 branco 75g (Resma 500 folhas)", "categoria_id": 12, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 6}	\N	2026-11-26 14:07:18.628231
89	produtos	77	INSERT	{"id": 77, "ativo": true, "codigo": "PAP-26-002", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Papel sulfite A3 branco 75g (Resma 500 folhas)", "categoria_id": 12, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 6}	\N	2026-11-26 14:07:18.628231
90	produtos	78	INSERT	{"id": 78, "ativo": true, "codigo": "PAP-26-003", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Cartolina branca (Unidade)", "categoria_id": 12, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:07:18.628231
91	produtos	79	INSERT	{"id": 79, "ativo": true, "codigo": "PAP-26-004", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Cartolina colorida (Pacote c/10)", "categoria_id": 12, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:07:18.628231
92	produtos	80	INSERT	{"id": 80, "ativo": true, "codigo": "PAP-26-005", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Caderno universitário 10 matérias", "categoria_id": 12, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:07:18.628231
93	produtos	81	INSERT	{"id": 81, "ativo": true, "codigo": "PAP-26-006", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Bloco de notas pautado A5", "categoria_id": 12, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:07:18.628231
94	produtos	82	INSERT	{"id": 82, "ativo": true, "codigo": "PAP-26-007", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Pincel para quadro branco (Preto)", "categoria_id": 12, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:07:18.628231
95	produtos	83	INSERT	{"id": 83, "ativo": true, "codigo": "PAP-26-008", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Pincel para quadro branco (Azul)", "categoria_id": 12, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:07:18.628231
96	produtos	84	INSERT	{"id": 84, "ativo": true, "codigo": "PAP-26-009", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Apagador para quadro branco", "categoria_id": 12, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:07:18.628231
97	produtos	85	INSERT	{"id": 85, "ativo": true, "codigo": "PAP-26-010", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Papel pardo para embrulho (Rolo)", "categoria_id": 12, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 5}	\N	2026-11-26 14:07:18.628231
98	produtos	86	INSERT	{"id": 86, "ativo": true, "codigo": "PAP-26-011", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Papel cartão fosco (Pacote c/50)", "categoria_id": 12, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:07:18.628231
99	produtos	87	INSERT	{"id": 87, "ativo": true, "codigo": "PAP-26-012", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Fita adesiva colorida para demarcação", "categoria_id": 12, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:07:18.628231
100	produtos	88	INSERT	{"id": 88, "ativo": true, "codigo": "PAP-26-013", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Prancheta porta-documentos A4", "categoria_id": 12, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:07:18.628231
101	produtos	89	INSERT	{"id": 89, "ativo": true, "codigo": "PAP-26-014", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Papel fotográfico glossy A4 (Pacote c/20)", "categoria_id": 12, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:07:18.628231
102	produtos	90	INSERT	{"id": 90, "ativo": true, "codigo": "PAP-26-015", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Etiqueta adesiva Pimaco (Caixa c/100 folhas)", "categoria_id": 12, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:07:18.628231
103	produtos	91	INSERT	{"id": 91, "ativo": true, "codigo": "MAN-26-001", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Parafuso chipboard 4x40mm (Caixa 100g)", "categoria_id": 2, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 3}	\N	2026-11-26 14:07:18.628231
104	produtos	92	INSERT	{"id": 92, "ativo": true, "codigo": "MAN-26-002", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Prego de aço 18x27 (Caixa 1kg)", "categoria_id": 2, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 3}	\N	2026-11-26 14:07:18.628231
105	produtos	93	INSERT	{"id": 93, "ativo": true, "codigo": "MAN-26-003", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Fechadura de porta externa (Mecânica)", "categoria_id": 2, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:07:18.628231
106	produtos	94	INSERT	{"id": 94, "ativo": true, "codigo": "MAN-26-004", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Dobradiça de aço inoxidável 3\\" (Par)", "categoria_id": 2, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:07:18.628231
107	produtos	95	INSERT	{"id": 95, "ativo": true, "codigo": "MAN-26-005", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Tinta acrílica para parede (Branco Neve - 18L)", "categoria_id": 2, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 4}	\N	2026-11-26 14:07:18.628231
108	produtos	96	INSERT	{"id": 96, "ativo": true, "codigo": "MAN-26-006", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Broxa para pintura 5\\"", "categoria_id": 2, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:07:18.628231
109	produtos	97	INSERT	{"id": 97, "ativo": true, "codigo": "MAN-26-007", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Fita métrica de aço 5m", "categoria_id": 2, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:07:18.628231
110	produtos	98	INSERT	{"id": 98, "ativo": true, "codigo": "MAN-26-008", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Silicone vedante incolor (Tubo 300ml)", "categoria_id": 2, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:07:18.628231
111	produtos	99	INSERT	{"id": 99, "ativo": true, "codigo": "MAN-26-009", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Chave de fenda combinada (Kit c/5)", "categoria_id": 2, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:07:18.628231
112	produtos	100	INSERT	{"id": 100, "ativo": true, "codigo": "MAN-26-010", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Fita veda calha (Rolo 10cm x 10m)", "categoria_id": 2, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 5}	\N	2026-11-26 14:07:18.628231
113	movimentacoes	3	DELETE	{"id": 3, "tipo": "ENTRADA", "status": "CONFIRMADA", "subtipo": "IMPORTACAO", "documento": "NF-IMPORT", "observacao": "Carga inicial de produtos via CSV", "usuario_id": 1, "fornecedor_id": null, "requisicao_id": null, "departamento_id": null, "data_movimentacao": "2026-11-26T14:07:18.628231", "almoxarifado_origem_id": null, "almoxarifado_destino_id": 1}	\N	2026-11-26 14:17:20.784174
114	produtos	87	DELETE	{"id": 87, "ativo": true, "codigo": "PAP-26-012", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Fita adesiva colorida para demarcação", "categoria_id": 12, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:17:20.784174
115	produtos	71	DELETE	{"id": 71, "ativo": true, "codigo": "ELE-26-006", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Fita isolante antichama (Rolo 20m)", "categoria_id": 11, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:17:20.784174
116	produtos	68	DELETE	{"id": 68, "ativo": true, "codigo": "ELE-26-003", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Fiação cabo flexível 2,5mm (Rolo 100m)", "categoria_id": 11, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 5}	\N	2026-11-26 14:17:20.784174
117	produtos	51	DELETE	{"id": 51, "ativo": true, "codigo": "ESC-26-001", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Caneta esferográfica azul", "categoria_id": 1, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:17:20.784174
118	produtos	80	DELETE	{"id": 80, "ativo": true, "codigo": "PAP-26-005", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Caderno universitário 10 matérias", "categoria_id": 12, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:17:20.784174
119	produtos	70	DELETE	{"id": 70, "ativo": true, "codigo": "ELE-26-005", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Interruptor simples 10A", "categoria_id": 11, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:17:20.784174
120	produtos	52	DELETE	{"id": 52, "ativo": true, "codigo": "ESC-26-002", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Caneta esferográfica preta", "categoria_id": 1, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:17:20.784174
121	produtos	84	DELETE	{"id": 84, "ativo": true, "codigo": "PAP-26-009", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Apagador para quadro branco", "categoria_id": 12, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:17:20.784174
122	produtos	92	DELETE	{"id": 92, "ativo": true, "codigo": "MAN-26-002", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Prego de aço 18x27 (Caixa 1kg)", "categoria_id": 2, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 3}	\N	2026-11-26 14:17:20.784174
123	produtos	69	DELETE	{"id": 69, "ativo": true, "codigo": "ELE-26-004", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Tomada padrão 2P+T 10A", "categoria_id": 11, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:17:20.784174
124	produtos	60	DELETE	{"id": 60, "ativo": true, "codigo": "ESC-26-010", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Cola em bastão (Tubete 20g)", "categoria_id": 1, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:17:20.784174
125	produtos	97	DELETE	{"id": 97, "ativo": true, "codigo": "MAN-26-007", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Fita métrica de aço 5m", "categoria_id": 2, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:17:20.784174
126	produtos	22	DELETE	{"id": 22, "ativo": true, "codigo": "INF-26-002", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Teclado ABNT2 USB", "categoria_id": 4, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:17:20.784174
127	produtos	59	DELETE	{"id": 59, "ativo": true, "codigo": "ESC-26-009", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Fita adesiva transparente (Rolo 45x50)", "categoria_id": 1, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:17:20.784174
128	produtos	65	DELETE	{"id": 65, "ativo": true, "codigo": "ESC-26-015", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Bloco autoadesivo (Post-it) 76x76mm", "categoria_id": 1, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:17:20.784174
129	produtos	98	DELETE	{"id": 98, "ativo": true, "codigo": "MAN-26-008", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Silicone vedante incolor (Tubo 300ml)", "categoria_id": 2, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:17:20.784174
130	produtos	73	DELETE	{"id": 73, "ativo": true, "codigo": "ELE-26-008", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Disjuntor monopolar 20A", "categoria_id": 11, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:17:20.784174
131	produtos	44	DELETE	{"id": 44, "ativo": true, "codigo": "LIM-26-009", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Água sanitária (Galão 2L)", "categoria_id": 3, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 4}	\N	2026-11-26 14:17:20.784174
132	produtos	11	DELETE	{"id": 11, "ativo": true, "codigo": "ALI-26-011", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Prato descartável de papel (Pacote c/10)", "categoria_id": 7, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:17:20.784174
133	produtos	42	DELETE	{"id": 42, "ativo": true, "codigo": "LIM-26-007", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Vassoura de nylon (Cabo de madeira)", "categoria_id": 3, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:17:20.784174
134	produtos	88	DELETE	{"id": 88, "ativo": true, "codigo": "PAP-26-013", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Prancheta porta-documentos A4", "categoria_id": 12, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:17:20.784174
135	produtos	82	DELETE	{"id": 82, "ativo": true, "codigo": "PAP-26-007", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Pincel para quadro branco (Preto)", "categoria_id": 12, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:17:20.784174
136	produtos	40	DELETE	{"id": 40, "ativo": true, "codigo": "LIM-26-005", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Sabonete líquido para mãos (Galão 5L)", "categoria_id": 3, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 4}	\N	2026-11-26 14:17:20.784174
137	produtos	43	DELETE	{"id": 43, "ativo": true, "codigo": "LIM-26-008", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Rodo de alumínio 40cm", "categoria_id": 3, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:17:20.784174
138	produtos	9	DELETE	{"id": 9, "ativo": true, "codigo": "ALI-26-009", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Chá em sachê (Caixa c/25)", "categoria_id": 7, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:17:20.784174
139	produtos	15	DELETE	{"id": 15, "ativo": true, "codigo": "ALI-26-015", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Arroz branco tipo 1 (Pacote 5kg)", "categoria_id": 7, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 3}	\N	2026-11-26 14:17:20.784174
140	produtos	79	DELETE	{"id": 79, "ativo": true, "codigo": "PAP-26-004", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Cartolina colorida (Pacote c/10)", "categoria_id": 12, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:17:20.784174
141	produtos	48	DELETE	{"id": 48, "ativo": true, "codigo": "LIM-26-013", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Luva de látex descartável (Caixa c/100)", "categoria_id": 3, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:17:20.784174
142	produtos	26	DELETE	{"id": 26, "ativo": true, "codigo": "INF-26-006", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Cartucho de tinta preta (Impressora Jato)", "categoria_id": 4, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:17:20.784174
143	produtos	85	DELETE	{"id": 85, "ativo": true, "codigo": "PAP-26-010", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Papel pardo para embrulho (Rolo)", "categoria_id": 12, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 5}	\N	2026-11-26 14:17:20.784174
144	produtos	72	DELETE	{"id": 72, "ativo": true, "codigo": "ELE-26-007", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Extensão elétrica 5 tomadas (5m)", "categoria_id": 11, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:17:20.784174
145	produtos	95	DELETE	{"id": 95, "ativo": true, "codigo": "MAN-26-005", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Tinta acrílica para parede (Branco Neve - 18L)", "categoria_id": 2, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 4}	\N	2026-11-26 14:17:20.784174
146	produtos	57	DELETE	{"id": 57, "ativo": true, "codigo": "ESC-26-007", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Pasta suspensa com haste (Pacote c/10)", "categoria_id": 1, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:17:20.784174
147	produtos	81	DELETE	{"id": 81, "ativo": true, "codigo": "PAP-26-006", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Bloco de notas pautado A5", "categoria_id": 12, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:17:20.784174
148	produtos	61	DELETE	{"id": 61, "ativo": true, "codigo": "ESC-26-011", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Tesoura sem ponta 21cm", "categoria_id": 1, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:17:20.784174
149	produtos	19	DELETE	{"id": 19, "ativo": true, "codigo": "ALI-26-019", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Refrigerante de cola (Garrafa 2L)", "categoria_id": 7, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:17:20.784174
150	produtos	77	DELETE	{"id": 77, "ativo": true, "codigo": "PAP-26-002", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Papel sulfite A3 branco 75g (Resma 500 folhas)", "categoria_id": 12, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 6}	\N	2026-11-26 14:17:20.784174
151	produtos	30	DELETE	{"id": 30, "ativo": true, "codigo": "INF-26-010", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Webcam Full HD 1080p", "categoria_id": 4, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:17:20.784174
152	produtos	21	DELETE	{"id": 21, "ativo": true, "codigo": "INF-26-001", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Mouse óptico USB", "categoria_id": 4, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:17:20.784174
153	produtos	3	DELETE	{"id": 3, "ativo": true, "codigo": "ALI-26-003", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Água mineral sem gás (Garrafa 500ml - Fardo c/12)", "categoria_id": 7, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:17:20.784174
154	produtos	17	DELETE	{"id": 17, "ativo": true, "codigo": "ALI-26-017", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Bolo de pote individual (Unidade)", "categoria_id": 7, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:17:20.784174
155	produtos	37	DELETE	{"id": 37, "ativo": true, "codigo": "LIM-26-002", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Desinfetante lavanda (Galão 2L)", "categoria_id": 3, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 4}	\N	2026-11-26 14:17:20.784174
156	produtos	28	DELETE	{"id": 28, "ativo": true, "codigo": "INF-26-008", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Toner para impressora laser (Preto)", "categoria_id": 4, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:17:20.784174
157	produtos	5	DELETE	{"id": 5, "ativo": true, "codigo": "ALI-26-005", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Leite integral UHT (Caixa 1L)", "categoria_id": 7, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 4}	\N	2026-11-26 14:17:20.784174
158	produtos	56	DELETE	{"id": 56, "ativo": true, "codigo": "ESC-26-006", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Clips para papel 2/0 (Caixa 500g)", "categoria_id": 1, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:17:20.784174
159	produtos	91	DELETE	{"id": 91, "ativo": true, "codigo": "MAN-26-001", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Parafuso chipboard 4x40mm (Caixa 100g)", "categoria_id": 2, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 3}	\N	2026-11-26 14:17:20.784174
160	produtos	74	DELETE	{"id": 74, "ativo": true, "codigo": "ELE-26-009", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Reator eletrônico para lâmpada fluorescente", "categoria_id": 11, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:17:20.784174
161	produtos	54	DELETE	{"id": 54, "ativo": true, "codigo": "ESC-26-004", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Borracha branca escolar", "categoria_id": 1, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:17:20.784174
162	produtos	29	DELETE	{"id": 29, "ativo": true, "codigo": "INF-26-009", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "HD Externo 1TB", "categoria_id": 4, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:17:20.784174
163	produtos	4	DELETE	{"id": 4, "ativo": true, "codigo": "ALI-26-004", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Copo descartável para café (100ml)", "categoria_id": 7, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:17:20.784174
164	produtos	34	DELETE	{"id": 34, "ativo": true, "codigo": "INF-26-014", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Adaptador Wi-Fi USB", "categoria_id": 4, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:17:20.784174
165	produtos	96	DELETE	{"id": 96, "ativo": true, "codigo": "MAN-26-006", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Broxa para pintura 5\\"", "categoria_id": 2, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:17:20.784174
166	produtos	83	DELETE	{"id": 83, "ativo": true, "codigo": "PAP-26-008", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Pincel para quadro branco (Azul)", "categoria_id": 12, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:17:20.784174
167	produtos	67	DELETE	{"id": 67, "ativo": true, "codigo": "ELE-26-002", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Lâmpada LED 9W (Luz Fria)", "categoria_id": 11, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:17:20.784174
168	produtos	63	DELETE	{"id": 63, "ativo": true, "codigo": "ESC-26-013", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Extrator de grampos", "categoria_id": 1, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:17:20.784174
169	produtos	90	DELETE	{"id": 90, "ativo": true, "codigo": "PAP-26-015", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Etiqueta adesiva Pimaco (Caixa c/100 folhas)", "categoria_id": 12, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:17:20.784174
170	produtos	10	DELETE	{"id": 10, "ativo": true, "codigo": "ALI-26-010", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Adoçante líquido (Frasco 100ml)", "categoria_id": 7, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:17:20.784174
171	produtos	35	DELETE	{"id": 35, "ativo": true, "codigo": "INF-26-015", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Estabilizador 300VA", "categoria_id": 4, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:17:20.784174
172	produtos	45	DELETE	{"id": 45, "ativo": true, "codigo": "LIM-26-010", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Esponja multiuso dupla face (Pacote c/10)", "categoria_id": 3, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:17:20.784174
173	produtos	6	DELETE	{"id": 6, "ativo": true, "codigo": "ALI-26-006", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Biscoito cream cracker (Pacote 400g)", "categoria_id": 7, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:17:20.784174
174	produtos	86	DELETE	{"id": 86, "ativo": true, "codigo": "PAP-26-011", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Papel cartão fosco (Pacote c/50)", "categoria_id": 12, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:17:20.784174
175	produtos	39	DELETE	{"id": 39, "ativo": true, "codigo": "LIM-26-004", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Papel toalha interfolha (Pacote c/1000)", "categoria_id": 3, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:17:20.784174
176	produtos	93	DELETE	{"id": 93, "ativo": true, "codigo": "MAN-26-003", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Fechadura de porta externa (Mecânica)", "categoria_id": 2, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:17:20.784174
177	produtos	89	DELETE	{"id": 89, "ativo": true, "codigo": "PAP-26-014", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Papel fotográfico glossy A4 (Pacote c/20)", "categoria_id": 12, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:17:20.784174
178	produtos	36	DELETE	{"id": 36, "ativo": true, "codigo": "LIM-26-001", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Detergente líquido neutro (Frasco 500ml)", "categoria_id": 3, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:17:20.784174
179	produtos	31	DELETE	{"id": 31, "ativo": true, "codigo": "INF-26-011", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Fone de ouvido com microfone (Headset)", "categoria_id": 4, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:17:20.784174
180	produtos	50	DELETE	{"id": 50, "ativo": true, "codigo": "LIM-26-015", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Odorizador de ambiente aerossol (300ml)", "categoria_id": 3, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:17:20.784174
181	produtos	14	DELETE	{"id": 14, "ativo": true, "codigo": "ALI-26-014", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Óleo de soja (Frasco 900ml)", "categoria_id": 7, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:17:20.784174
182	produtos	66	DELETE	{"id": 66, "ativo": true, "codigo": "ELE-26-001", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Lâmpada LED 9W (Luz Branca)", "categoria_id": 11, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:17:20.784174
183	produtos	13	DELETE	{"id": 13, "ativo": true, "codigo": "ALI-26-013", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Sal refinado iodado (Pacote 1kg)", "categoria_id": 7, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 3}	\N	2026-11-26 14:17:20.784174
184	produtos	2	DELETE	{"id": 2, "ativo": true, "codigo": "ALI-26-002", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Açúcar refinado (Pacote 1kg)", "categoria_id": 7, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 3}	\N	2026-11-26 14:17:20.784174
185	produtos	16	DELETE	{"id": 16, "ativo": true, "codigo": "ALI-26-016", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Feijão carioca (Pacote 1kg)", "categoria_id": 7, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 3}	\N	2026-11-26 14:17:20.784174
186	produtos	62	DELETE	{"id": 62, "ativo": true, "codigo": "ESC-26-012", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Perfurador de papel 2 furos", "categoria_id": 1, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:17:20.784174
187	produtos	75	DELETE	{"id": 75, "ativo": true, "codigo": "ELE-26-010", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Fita veda rosca (Rolo 18mm x 10m)", "categoria_id": 11, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:17:20.784174
188	produtos	99	DELETE	{"id": 99, "ativo": true, "codigo": "MAN-26-009", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Chave de fenda combinada (Kit c/5)", "categoria_id": 2, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:17:20.784174
189	produtos	41	DELETE	{"id": 41, "ativo": true, "codigo": "LIM-26-006", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Saco de lixo 100L (Pacote c/100)", "categoria_id": 3, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:17:20.784174
190	produtos	46	DELETE	{"id": 46, "ativo": true, "codigo": "LIM-26-011", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Limpador de vidros (Frasco 500ml)", "categoria_id": 3, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:17:20.784174
191	produtos	53	DELETE	{"id": 53, "ativo": true, "codigo": "ESC-26-003", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Lápis preto HB", "categoria_id": 1, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:17:20.784174
192	produtos	32	DELETE	{"id": 32, "ativo": true, "codigo": "INF-26-012", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Cabo de rede Cat6 (Rolo 100m)", "categoria_id": 4, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 5}	\N	2026-11-26 14:17:20.784174
193	produtos	7	DELETE	{"id": 7, "ativo": true, "codigo": "ALI-26-007", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Suco de fruta concentrado (Garrafa 1L)", "categoria_id": 7, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 4}	\N	2026-11-26 14:17:20.784174
194	produtos	100	DELETE	{"id": 100, "ativo": true, "codigo": "MAN-26-010", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Fita veda calha (Rolo 10cm x 10m)", "categoria_id": 2, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 5}	\N	2026-11-26 14:17:20.784174
195	produtos	38	DELETE	{"id": 38, "ativo": true, "codigo": "LIM-26-003", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Álcool etílico 70% (Frasco 1L)", "categoria_id": 3, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 4}	\N	2026-11-26 14:17:20.784174
196	produtos	12	DELETE	{"id": 12, "ativo": true, "codigo": "ALI-26-012", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Guardanapo de papel (Pacote c/50)", "categoria_id": 7, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:17:20.784174
197	produtos	78	DELETE	{"id": 78, "ativo": true, "codigo": "PAP-26-003", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Cartolina branca (Unidade)", "categoria_id": 12, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:17:20.784174
198	produtos	24	DELETE	{"id": 24, "ativo": true, "codigo": "INF-26-004", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Cabo HDMI 2.0 (2 metros)", "categoria_id": 4, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:17:20.784174
199	produtos	25	DELETE	{"id": 25, "ativo": true, "codigo": "INF-26-005", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Pen Drive 32GB", "categoria_id": 4, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:17:20.784174
200	produtos	94	DELETE	{"id": 94, "ativo": true, "codigo": "MAN-26-004", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Dobradiça de aço inoxidável 3\\" (Par)", "categoria_id": 2, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:17:20.784174
201	produtos	49	DELETE	{"id": 49, "ativo": true, "codigo": "LIM-26-014", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Pano de microfibra multiuso (Pacote c/5)", "categoria_id": 3, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:17:20.784174
202	produtos	47	DELETE	{"id": 47, "ativo": true, "codigo": "LIM-26-012", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Cera líquida para piso (Galão 5L)", "categoria_id": 3, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 4}	\N	2026-11-26 14:17:20.784174
203	produtos	20	DELETE	{"id": 20, "ativo": true, "codigo": "ALI-26-020", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Mix de castanhas (Pacote 200g)", "categoria_id": 7, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:17:20.784174
204	produtos	33	DELETE	{"id": 33, "ativo": true, "codigo": "INF-26-013", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Mousepad ergonômico", "categoria_id": 4, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:17:20.784174
205	produtos	1	DELETE	{"id": 1, "ativo": true, "codigo": "ALI-26-001", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Café em pó torrado e moído (Pacote 500g)", "categoria_id": 7, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:17:20.784174
206	produtos	76	DELETE	{"id": 76, "ativo": true, "codigo": "PAP-26-001", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Papel sulfite A4 branco 75g (Resma 500 folhas)", "categoria_id": 12, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 6}	\N	2026-11-26 14:17:20.784174
207	produtos	18	DELETE	{"id": 18, "ativo": true, "codigo": "ALI-26-018", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Água tônica (Lata 350ml)", "categoria_id": 7, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:17:20.784174
208	produtos	64	DELETE	{"id": 64, "ativo": true, "codigo": "ESC-26-014", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Envelope pardo ofício (Pacote c/50)", "categoria_id": 1, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:17:20.784174
209	produtos	55	DELETE	{"id": 55, "ativo": true, "codigo": "ESC-26-005", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Grampeador de mesa 26/6", "categoria_id": 1, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:17:20.784174
210	produtos	27	DELETE	{"id": 27, "ativo": true, "codigo": "INF-26-007", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Cartucho de tinta colorida (Impressora Jato)", "categoria_id": 4, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:17:20.784174
211	produtos	23	DELETE	{"id": 23, "ativo": true, "codigo": "INF-26-003", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Monitor LED 21.5\\"", "categoria_id": 4, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:17:20.784174
212	produtos	58	DELETE	{"id": 58, "ativo": true, "codigo": "ESC-26-008", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Marcador de texto amarelo", "categoria_id": 1, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:17:20.784174
213	produtos	8	DELETE	{"id": 8, "ativo": true, "codigo": "ALI-26-008", "criado_em": "2026-11-26T14:07:18.628231", "descricao": "Achocolatado em pó (Lata 400g)", "categoria_id": 7, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:17:20.784174
214	movimentacoes	4	INSERT	{"id": 4, "tipo": "ENTRADA", "status": "CONFIRMADA", "subtipo": "IMPORTACAO", "documento": "NF-IMPORT", "observacao": "Carga inicial via CSV", "usuario_id": 1, "fornecedor_id": null, "requisicao_id": null, "departamento_id": null, "data_movimentacao": "2026-11-26T14:18:18.562325", "almoxarifado_origem_id": null, "almoxarifado_destino_id": 1}	\N	2026-11-26 14:18:18.562325
215	produtos	101	INSERT	{"id": 101, "ativo": true, "codigo": "ALI-26-001", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Café em pó torrado e moído (Pacote 500g)", "categoria_id": 7, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:18:18.562325
216	produtos	102	INSERT	{"id": 102, "ativo": true, "codigo": "ALI-26-002", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Açúcar refinado (Pacote 1kg)", "categoria_id": 7, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 3}	\N	2026-11-26 14:18:18.562325
217	produtos	103	INSERT	{"id": 103, "ativo": true, "codigo": "ALI-26-003", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Água mineral sem gás (Garrafa 500ml - Fardo c/12)", "categoria_id": 7, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:18:18.562325
218	produtos	104	INSERT	{"id": 104, "ativo": true, "codigo": "ALI-26-004", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Copo descartável para café (100ml)", "categoria_id": 7, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:18:18.562325
219	produtos	105	INSERT	{"id": 105, "ativo": true, "codigo": "ALI-26-005", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Leite integral UHT (Caixa 1L)", "categoria_id": 7, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 4}	\N	2026-11-26 14:18:18.562325
220	produtos	106	INSERT	{"id": 106, "ativo": true, "codigo": "ALI-26-006", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Biscoito cream cracker (Pacote 400g)", "categoria_id": 7, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:18:18.562325
221	produtos	107	INSERT	{"id": 107, "ativo": true, "codigo": "ALI-26-007", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Suco de fruta concentrado (Garrafa 1L)", "categoria_id": 7, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 4}	\N	2026-11-26 14:18:18.562325
222	produtos	108	INSERT	{"id": 108, "ativo": true, "codigo": "ALI-26-008", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Achocolatado em pó (Lata 400g)", "categoria_id": 7, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:18:18.562325
223	produtos	109	INSERT	{"id": 109, "ativo": true, "codigo": "ALI-26-009", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Chá em sachê (Caixa c/25)", "categoria_id": 7, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:18:18.562325
224	produtos	110	INSERT	{"id": 110, "ativo": true, "codigo": "ALI-26-010", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Adoçante líquido (Frasco 100ml)", "categoria_id": 7, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:18:18.562325
225	produtos	111	INSERT	{"id": 111, "ativo": true, "codigo": "ALI-26-011", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Prato descartável de papel (Pacote c/10)", "categoria_id": 7, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:18:18.562325
226	produtos	112	INSERT	{"id": 112, "ativo": true, "codigo": "ALI-26-012", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Guardanapo de papel (Pacote c/50)", "categoria_id": 7, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:18:18.562325
227	produtos	113	INSERT	{"id": 113, "ativo": true, "codigo": "ALI-26-013", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Sal refinado iodado (Pacote 1kg)", "categoria_id": 7, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 3}	\N	2026-11-26 14:18:18.562325
228	produtos	114	INSERT	{"id": 114, "ativo": true, "codigo": "ALI-26-014", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Óleo de soja (Frasco 900ml)", "categoria_id": 7, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:18:18.562325
229	produtos	115	INSERT	{"id": 115, "ativo": true, "codigo": "ALI-26-015", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Arroz branco tipo 1 (Pacote 5kg)", "categoria_id": 7, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 3}	\N	2026-11-26 14:18:18.562325
230	produtos	116	INSERT	{"id": 116, "ativo": true, "codigo": "ALI-26-016", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Feijão carioca (Pacote 1kg)", "categoria_id": 7, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 3}	\N	2026-11-26 14:18:18.562325
231	produtos	117	INSERT	{"id": 117, "ativo": true, "codigo": "ALI-26-017", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Bolo de pote individual (Unidade)", "categoria_id": 7, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:18:18.562325
232	produtos	118	INSERT	{"id": 118, "ativo": true, "codigo": "ALI-26-018", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Água tônica (Lata 350ml)", "categoria_id": 7, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:18:18.562325
233	produtos	119	INSERT	{"id": 119, "ativo": true, "codigo": "ALI-26-019", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Refrigerante de cola (Garrafa 2L)", "categoria_id": 7, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:18:18.562325
234	produtos	120	INSERT	{"id": 120, "ativo": true, "codigo": "ALI-26-020", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Mix de castanhas (Pacote 200g)", "categoria_id": 7, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:18:18.562325
235	produtos	121	INSERT	{"id": 121, "ativo": true, "codigo": "INF-26-001", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Mouse óptico USB", "categoria_id": 4, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:18:18.562325
236	produtos	122	INSERT	{"id": 122, "ativo": true, "codigo": "INF-26-002", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Teclado ABNT2 USB", "categoria_id": 4, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:18:18.562325
237	produtos	123	INSERT	{"id": 123, "ativo": true, "codigo": "INF-26-003", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Monitor LED 21.5\\"", "categoria_id": 4, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:18:18.562325
238	produtos	124	INSERT	{"id": 124, "ativo": true, "codigo": "INF-26-004", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Cabo HDMI 2.0 (2 metros)", "categoria_id": 4, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:18:18.562325
239	produtos	125	INSERT	{"id": 125, "ativo": true, "codigo": "INF-26-005", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Pen Drive 32GB", "categoria_id": 4, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:18:18.562325
240	produtos	126	INSERT	{"id": 126, "ativo": true, "codigo": "INF-26-006", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Cartucho de tinta preta (Impressora Jato)", "categoria_id": 4, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:18:18.562325
241	produtos	127	INSERT	{"id": 127, "ativo": true, "codigo": "INF-26-007", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Cartucho de tinta colorida (Impressora Jato)", "categoria_id": 4, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:18:18.562325
242	produtos	128	INSERT	{"id": 128, "ativo": true, "codigo": "INF-26-008", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Toner para impressora laser (Preto)", "categoria_id": 4, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:18:18.562325
243	produtos	129	INSERT	{"id": 129, "ativo": true, "codigo": "INF-26-009", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "HD Externo 1TB", "categoria_id": 4, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:18:18.562325
244	produtos	130	INSERT	{"id": 130, "ativo": true, "codigo": "INF-26-010", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Webcam Full HD 1080p", "categoria_id": 4, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:18:18.562325
245	produtos	131	INSERT	{"id": 131, "ativo": true, "codigo": "INF-26-011", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Fone de ouvido com microfone (Headset)", "categoria_id": 4, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:18:18.562325
246	produtos	132	INSERT	{"id": 132, "ativo": true, "codigo": "INF-26-012", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Cabo de rede Cat6 (Rolo 100m)", "categoria_id": 4, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 5}	\N	2026-11-26 14:18:18.562325
247	produtos	133	INSERT	{"id": 133, "ativo": true, "codigo": "INF-26-013", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Mousepad ergonômico", "categoria_id": 4, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:18:18.562325
248	produtos	134	INSERT	{"id": 134, "ativo": true, "codigo": "INF-26-014", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Adaptador Wi-Fi USB", "categoria_id": 4, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:18:18.562325
249	produtos	135	INSERT	{"id": 135, "ativo": true, "codigo": "INF-26-015", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Estabilizador 300VA", "categoria_id": 4, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:18:18.562325
250	produtos	136	INSERT	{"id": 136, "ativo": true, "codigo": "LIM-26-001", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Detergente líquido neutro (Frasco 500ml)", "categoria_id": 3, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:18:18.562325
251	produtos	137	INSERT	{"id": 137, "ativo": true, "codigo": "LIM-26-002", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Desinfetante lavanda (Galão 2L)", "categoria_id": 3, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 4}	\N	2026-11-26 14:18:18.562325
252	produtos	138	INSERT	{"id": 138, "ativo": true, "codigo": "LIM-26-003", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Álcool etílico 70% (Frasco 1L)", "categoria_id": 3, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 4}	\N	2026-11-26 14:18:18.562325
253	produtos	139	INSERT	{"id": 139, "ativo": true, "codigo": "LIM-26-004", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Papel toalha interfolha (Pacote c/1000)", "categoria_id": 3, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:18:18.562325
254	produtos	140	INSERT	{"id": 140, "ativo": true, "codigo": "LIM-26-005", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Sabonete líquido para mãos (Galão 5L)", "categoria_id": 3, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 4}	\N	2026-11-26 14:18:18.562325
255	produtos	141	INSERT	{"id": 141, "ativo": true, "codigo": "LIM-26-006", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Saco de lixo 100L (Pacote c/100)", "categoria_id": 3, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:18:18.562325
256	produtos	142	INSERT	{"id": 142, "ativo": true, "codigo": "LIM-26-007", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Vassoura de nylon (Cabo de madeira)", "categoria_id": 3, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:18:18.562325
257	produtos	143	INSERT	{"id": 143, "ativo": true, "codigo": "LIM-26-008", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Rodo de alumínio 40cm", "categoria_id": 3, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:18:18.562325
258	produtos	144	INSERT	{"id": 144, "ativo": true, "codigo": "LIM-26-009", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Água sanitária (Galão 2L)", "categoria_id": 3, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 4}	\N	2026-11-26 14:18:18.562325
259	produtos	145	INSERT	{"id": 145, "ativo": true, "codigo": "LIM-26-010", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Esponja multiuso dupla face (Pacote c/10)", "categoria_id": 3, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:18:18.562325
260	produtos	146	INSERT	{"id": 146, "ativo": true, "codigo": "LIM-26-011", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Limpador de vidros (Frasco 500ml)", "categoria_id": 3, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:18:18.562325
261	produtos	147	INSERT	{"id": 147, "ativo": true, "codigo": "LIM-26-012", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Cera líquida para piso (Galão 5L)", "categoria_id": 3, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 4}	\N	2026-11-26 14:18:18.562325
262	produtos	148	INSERT	{"id": 148, "ativo": true, "codigo": "LIM-26-013", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Luva de látex descartável (Caixa c/100)", "categoria_id": 3, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:18:18.562325
263	produtos	149	INSERT	{"id": 149, "ativo": true, "codigo": "LIM-26-014", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Pano de microfibra multiuso (Pacote c/5)", "categoria_id": 3, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:18:18.562325
264	produtos	150	INSERT	{"id": 150, "ativo": true, "codigo": "LIM-26-015", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Odorizador de ambiente aerossol (300ml)", "categoria_id": 3, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:18:18.562325
265	produtos	151	INSERT	{"id": 151, "ativo": true, "codigo": "ESC-26-001", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Caneta esferográfica azul", "categoria_id": 1, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:18:18.562325
266	produtos	152	INSERT	{"id": 152, "ativo": true, "codigo": "ESC-26-002", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Caneta esferográfica preta", "categoria_id": 1, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:18:18.562325
267	produtos	153	INSERT	{"id": 153, "ativo": true, "codigo": "ESC-26-003", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Lápis preto HB", "categoria_id": 1, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:18:18.562325
268	produtos	154	INSERT	{"id": 154, "ativo": true, "codigo": "ESC-26-004", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Borracha branca escolar", "categoria_id": 1, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:18:18.562325
269	produtos	155	INSERT	{"id": 155, "ativo": true, "codigo": "ESC-26-005", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Grampeador de mesa 26/6", "categoria_id": 1, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:18:18.562325
270	produtos	156	INSERT	{"id": 156, "ativo": true, "codigo": "ESC-26-006", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Clips para papel 2/0 (Caixa 500g)", "categoria_id": 1, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:18:18.562325
271	produtos	157	INSERT	{"id": 157, "ativo": true, "codigo": "ESC-26-007", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Pasta suspensa com haste (Pacote c/10)", "categoria_id": 1, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:18:18.562325
272	produtos	158	INSERT	{"id": 158, "ativo": true, "codigo": "ESC-26-008", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Marcador de texto amarelo", "categoria_id": 1, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:18:18.562325
273	produtos	159	INSERT	{"id": 159, "ativo": true, "codigo": "ESC-26-009", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Fita adesiva transparente (Rolo 45x50)", "categoria_id": 1, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:18:18.562325
274	produtos	160	INSERT	{"id": 160, "ativo": true, "codigo": "ESC-26-010", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Cola em bastão (Tubete 20g)", "categoria_id": 1, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:18:18.562325
275	produtos	161	INSERT	{"id": 161, "ativo": true, "codigo": "ESC-26-011", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Tesoura sem ponta 21cm", "categoria_id": 1, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:18:18.562325
276	produtos	162	INSERT	{"id": 162, "ativo": true, "codigo": "ESC-26-012", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Perfurador de papel 2 furos", "categoria_id": 1, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:18:18.562325
277	produtos	163	INSERT	{"id": 163, "ativo": true, "codigo": "ESC-26-013", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Extrator de grampos", "categoria_id": 1, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:18:18.562325
278	produtos	164	INSERT	{"id": 164, "ativo": true, "codigo": "ESC-26-014", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Envelope pardo ofício (Pacote c/50)", "categoria_id": 1, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:18:18.562325
279	produtos	165	INSERT	{"id": 165, "ativo": true, "codigo": "ESC-26-015", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Bloco autoadesivo (Post-it) 76x76mm", "categoria_id": 1, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:18:18.562325
280	produtos	166	INSERT	{"id": 166, "ativo": true, "codigo": "ELE-26-001", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Lâmpada LED 9W (Luz Branca)", "categoria_id": 11, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:18:18.562325
281	produtos	167	INSERT	{"id": 167, "ativo": true, "codigo": "ELE-26-002", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Lâmpada LED 9W (Luz Fria)", "categoria_id": 11, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:18:18.562325
282	produtos	168	INSERT	{"id": 168, "ativo": true, "codigo": "ELE-26-003", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Fiação cabo flexível 2,5mm (Rolo 100m)", "categoria_id": 11, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 5}	\N	2026-11-26 14:18:18.562325
283	produtos	169	INSERT	{"id": 169, "ativo": true, "codigo": "ELE-26-004", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Tomada padrão 2P+T 10A", "categoria_id": 11, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:18:18.562325
284	produtos	170	INSERT	{"id": 170, "ativo": true, "codigo": "ELE-26-005", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Interruptor simples 10A", "categoria_id": 11, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:18:18.562325
285	produtos	171	INSERT	{"id": 171, "ativo": true, "codigo": "ELE-26-006", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Fita isolante antichama (Rolo 20m)", "categoria_id": 11, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:18:18.562325
286	produtos	172	INSERT	{"id": 172, "ativo": true, "codigo": "ELE-26-007", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Extensão elétrica 5 tomadas (5m)", "categoria_id": 11, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:18:18.562325
287	produtos	173	INSERT	{"id": 173, "ativo": true, "codigo": "ELE-26-008", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Disjuntor monopolar 20A", "categoria_id": 11, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:18:18.562325
288	produtos	174	INSERT	{"id": 174, "ativo": true, "codigo": "ELE-26-009", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Reator eletrônico para lâmpada fluorescente", "categoria_id": 11, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:18:18.562325
289	produtos	175	INSERT	{"id": 175, "ativo": true, "codigo": "ELE-26-010", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Fita veda rosca (Rolo 18mm x 10m)", "categoria_id": 11, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:18:18.562325
290	produtos	176	INSERT	{"id": 176, "ativo": true, "codigo": "PAP-26-001", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Papel sulfite A4 branco 75g (Resma 500 folhas)", "categoria_id": 12, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 6}	\N	2026-11-26 14:18:18.562325
291	produtos	177	INSERT	{"id": 177, "ativo": true, "codigo": "PAP-26-002", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Papel sulfite A3 branco 75g (Resma 500 folhas)", "categoria_id": 12, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 6}	\N	2026-11-26 14:18:18.562325
292	produtos	178	INSERT	{"id": 178, "ativo": true, "codigo": "PAP-26-003", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Cartolina branca (Unidade)", "categoria_id": 12, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:18:18.562325
293	produtos	179	INSERT	{"id": 179, "ativo": true, "codigo": "PAP-26-004", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Cartolina colorida (Pacote c/10)", "categoria_id": 12, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:18:18.562325
294	produtos	180	INSERT	{"id": 180, "ativo": true, "codigo": "PAP-26-005", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Caderno universitário 10 matérias", "categoria_id": 12, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:18:18.562325
295	produtos	181	INSERT	{"id": 181, "ativo": true, "codigo": "PAP-26-006", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Bloco de notas pautado A5", "categoria_id": 12, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:18:18.562325
296	produtos	182	INSERT	{"id": 182, "ativo": true, "codigo": "PAP-26-007", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Pincel para quadro branco (Preto)", "categoria_id": 12, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:18:18.562325
297	produtos	183	INSERT	{"id": 183, "ativo": true, "codigo": "PAP-26-008", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Pincel para quadro branco (Azul)", "categoria_id": 12, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:18:18.562325
298	produtos	184	INSERT	{"id": 184, "ativo": true, "codigo": "PAP-26-009", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Apagador para quadro branco", "categoria_id": 12, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:18:18.562325
299	produtos	185	INSERT	{"id": 185, "ativo": true, "codigo": "PAP-26-010", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Papel pardo para embrulho (Rolo)", "categoria_id": 12, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 5}	\N	2026-11-26 14:18:18.562325
300	produtos	186	INSERT	{"id": 186, "ativo": true, "codigo": "PAP-26-011", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Papel cartão fosco (Pacote c/50)", "categoria_id": 12, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:18:18.562325
301	produtos	187	INSERT	{"id": 187, "ativo": true, "codigo": "PAP-26-012", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Fita adesiva colorida para demarcação", "categoria_id": 12, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:18:18.562325
302	produtos	188	INSERT	{"id": 188, "ativo": true, "codigo": "PAP-26-013", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Prancheta porta-documentos A4", "categoria_id": 12, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:18:18.562325
303	produtos	189	INSERT	{"id": 189, "ativo": true, "codigo": "PAP-26-014", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Papel fotográfico glossy A4 (Pacote c/20)", "categoria_id": 12, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:18:18.562325
304	produtos	190	INSERT	{"id": 190, "ativo": true, "codigo": "PAP-26-015", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Etiqueta adesiva Pimaco (Caixa c/100 folhas)", "categoria_id": 12, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:18:18.562325
305	produtos	191	INSERT	{"id": 191, "ativo": true, "codigo": "MAN-26-001", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Parafuso chipboard 4x40mm (Caixa 100g)", "categoria_id": 2, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 3}	\N	2026-11-26 14:18:18.562325
306	produtos	192	INSERT	{"id": 192, "ativo": true, "codigo": "MAN-26-002", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Prego de aço 18x27 (Caixa 1kg)", "categoria_id": 2, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 3}	\N	2026-11-26 14:18:18.562325
307	produtos	193	INSERT	{"id": 193, "ativo": true, "codigo": "MAN-26-003", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Fechadura de porta externa (Mecânica)", "categoria_id": 2, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:18:18.562325
308	produtos	194	INSERT	{"id": 194, "ativo": true, "codigo": "MAN-26-004", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Dobradiça de aço inoxidável 3\\" (Par)", "categoria_id": 2, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:18:18.562325
309	produtos	195	INSERT	{"id": 195, "ativo": true, "codigo": "MAN-26-005", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Tinta acrílica para parede (Branco Neve - 18L)", "categoria_id": 2, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 4}	\N	2026-11-26 14:18:18.562325
310	produtos	196	INSERT	{"id": 196, "ativo": true, "codigo": "MAN-26-006", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Broxa para pintura 5\\"", "categoria_id": 2, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:18:18.562325
311	produtos	197	INSERT	{"id": 197, "ativo": true, "codigo": "MAN-26-007", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Fita métrica de aço 5m", "categoria_id": 2, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 1}	\N	2026-11-26 14:18:18.562325
312	produtos	198	INSERT	{"id": 198, "ativo": true, "codigo": "MAN-26-008", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Silicone vedante incolor (Tubo 300ml)", "categoria_id": 2, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:18:18.562325
313	produtos	199	INSERT	{"id": 199, "ativo": true, "codigo": "MAN-26-009", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Chave de fenda combinada (Kit c/5)", "categoria_id": 2, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}	\N	2026-11-26 14:18:18.562325
314	produtos	200	INSERT	{"id": 200, "ativo": true, "codigo": "MAN-26-010", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Fita veda calha (Rolo 10cm x 10m)", "categoria_id": 2, "codigo_barras": null, "controla_lote": false, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 5}	\N	2026-11-26 14:18:18.562325
315	requisicoes	1	INSERT	{"id": 1, "numero": "REQ-0001", "status": "RASCUNHO", "criado_em": "2026-11-26T14:22:48.103367", "prioridade": "NORMAL", "aprovador_id": null, "atualizado_em": "2026-11-26T14:22:48.103367", "justificativa": "Solicitação para a Copa do 1 andar.", "data_aprovacao": null, "solicitante_id": 4, "almoxarifado_id": 1, "departamento_id": 4, "motivo_rejeicao": null, "motivo_cancelamento": null}	4	2026-11-26 14:22:48.103367
316	requisicoes	1	UPDATE	{"antes": {"id": 1, "numero": "REQ-0001", "status": "RASCUNHO", "criado_em": "2026-11-26T14:22:48.103367", "prioridade": "NORMAL", "aprovador_id": null, "atualizado_em": "2026-11-26T14:22:48.103367", "justificativa": "Solicitação para a Copa do 1 andar.", "data_aprovacao": null, "solicitante_id": 4, "almoxarifado_id": 1, "departamento_id": 4, "motivo_rejeicao": null, "motivo_cancelamento": null}, "depois": {"id": 1, "numero": "REQ-0001", "status": "AGUARDANDO_APROVACAO", "criado_em": "2026-11-26T14:22:48.103367", "prioridade": "NORMAL", "aprovador_id": null, "atualizado_em": "2026-11-26T14:22:48.103367", "justificativa": "Solicitação para a Copa do 1 andar.", "data_aprovacao": null, "solicitante_id": 4, "almoxarifado_id": 1, "departamento_id": 4, "motivo_rejeicao": null, "motivo_cancelamento": null}}	4	2026-11-26 14:23:10.976955
317	requisicoes	1	UPDATE	{"antes": {"id": 1, "numero": "REQ-0001", "status": "AGUARDANDO_APROVACAO", "criado_em": "2026-11-26T14:22:48.103367", "prioridade": "NORMAL", "aprovador_id": null, "atualizado_em": "2026-11-26T14:22:48.103367", "justificativa": "Solicitação para a Copa do 1 andar.", "data_aprovacao": null, "solicitante_id": 4, "almoxarifado_id": 1, "departamento_id": 4, "motivo_rejeicao": null, "motivo_cancelamento": null}, "depois": {"id": 1, "numero": "REQ-0001", "status": "APROVADA", "criado_em": "2026-11-26T14:22:48.103367", "prioridade": "NORMAL", "aprovador_id": 2, "atualizado_em": "2026-11-26T14:22:48.103367", "justificativa": "Solicitação para a Copa do 1 andar.", "data_aprovacao": "2026-11-26T14:23:59.303283", "solicitante_id": 4, "almoxarifado_id": 1, "departamento_id": 4, "motivo_rejeicao": null, "motivo_cancelamento": null}}	2	2026-11-26 14:23:59.303283
318	movimentacoes	5	INSERT	{"id": 5, "tipo": "SAIDA", "status": "CONFIRMADA", "subtipo": "REQUISICAO", "documento": null, "observacao": "Atendimento da REQ-0001", "usuario_id": 2, "fornecedor_id": null, "requisicao_id": 1, "departamento_id": 4, "data_movimentacao": "2026-11-26T14:25:28.875049", "almoxarifado_origem_id": 1, "almoxarifado_destino_id": null}	2	2026-11-26 14:25:28.875049
319	requisicoes	1	UPDATE	{"antes": {"id": 1, "numero": "REQ-0001", "status": "APROVADA", "criado_em": "2026-11-26T14:22:48.103367", "prioridade": "NORMAL", "aprovador_id": 2, "atualizado_em": "2026-11-26T14:22:48.103367", "justificativa": "Solicitação para a Copa do 1 andar.", "data_aprovacao": "2026-11-26T14:23:59.303283", "solicitante_id": 4, "almoxarifado_id": 1, "departamento_id": 4, "motivo_rejeicao": null, "motivo_cancelamento": null}, "depois": {"id": 1, "numero": "REQ-0001", "status": "ATENDIDA", "criado_em": "2026-11-26T14:22:48.103367", "prioridade": "NORMAL", "aprovador_id": 2, "atualizado_em": "2026-11-26T14:22:48.103367", "justificativa": "Solicitação para a Copa do 1 andar.", "data_aprovacao": "2026-11-26T14:23:59.303283", "solicitante_id": 4, "almoxarifado_id": 1, "departamento_id": 4, "motivo_rejeicao": null, "motivo_cancelamento": null}}	2	2026-11-26 14:25:28.875049
320	requisicoes	2	INSERT	{"id": 2, "numero": "REQ-0002", "status": "RASCUNHO", "criado_em": "2026-11-26T14:28:10.330377", "prioridade": "ALTA", "aprovador_id": null, "atualizado_em": "2026-11-26T14:28:10.330377", "justificativa": "Colocar nas mesas da sala de professores.", "data_aprovacao": null, "solicitante_id": 4, "almoxarifado_id": 1, "departamento_id": 4, "motivo_rejeicao": null, "motivo_cancelamento": null}	4	2026-11-26 14:28:10.330377
321	requisicoes	2	UPDATE	{"antes": {"id": 2, "numero": "REQ-0002", "status": "RASCUNHO", "criado_em": "2026-11-26T14:28:10.330377", "prioridade": "ALTA", "aprovador_id": null, "atualizado_em": "2026-11-26T14:28:10.330377", "justificativa": "Colocar nas mesas da sala de professores.", "data_aprovacao": null, "solicitante_id": 4, "almoxarifado_id": 1, "departamento_id": 4, "motivo_rejeicao": null, "motivo_cancelamento": null}, "depois": {"id": 2, "numero": "REQ-0002", "status": "AGUARDANDO_APROVACAO", "criado_em": "2026-11-26T14:28:10.330377", "prioridade": "ALTA", "aprovador_id": null, "atualizado_em": "2026-11-26T14:28:10.330377", "justificativa": "Colocar nas mesas da sala de professores.", "data_aprovacao": null, "solicitante_id": 4, "almoxarifado_id": 1, "departamento_id": 4, "motivo_rejeicao": null, "motivo_cancelamento": null}}	4	2026-11-26 14:28:13.685476
322	requisicoes	2	UPDATE	{"antes": {"id": 2, "numero": "REQ-0002", "status": "AGUARDANDO_APROVACAO", "criado_em": "2026-11-26T14:28:10.330377", "prioridade": "ALTA", "aprovador_id": null, "atualizado_em": "2026-11-26T14:28:10.330377", "justificativa": "Colocar nas mesas da sala de professores.", "data_aprovacao": null, "solicitante_id": 4, "almoxarifado_id": 1, "departamento_id": 4, "motivo_rejeicao": null, "motivo_cancelamento": null}, "depois": {"id": 2, "numero": "REQ-0002", "status": "APROVADA", "criado_em": "2026-11-26T14:28:10.330377", "prioridade": "ALTA", "aprovador_id": 2, "atualizado_em": "2026-11-26T14:28:10.330377", "justificativa": "Colocar nas mesas da sala de professores.", "data_aprovacao": "2026-11-26T14:28:45.301062", "solicitante_id": 4, "almoxarifado_id": 1, "departamento_id": 4, "motivo_rejeicao": null, "motivo_cancelamento": null}}	2	2026-11-26 14:28:45.301062
323	movimentacoes	6	INSERT	{"id": 6, "tipo": "SAIDA", "status": "CONFIRMADA", "subtipo": "REQUISICAO", "documento": null, "observacao": "Atendimento da REQ-0002", "usuario_id": 2, "fornecedor_id": null, "requisicao_id": 2, "departamento_id": 4, "data_movimentacao": "2026-11-26T14:36:16.345344", "almoxarifado_origem_id": 1, "almoxarifado_destino_id": null}	2	2026-11-26 14:36:16.345344
324	requisicoes	2	UPDATE	{"antes": {"id": 2, "numero": "REQ-0002", "status": "APROVADA", "criado_em": "2026-11-26T14:28:10.330377", "prioridade": "ALTA", "aprovador_id": 2, "atualizado_em": "2026-11-26T14:28:10.330377", "justificativa": "Colocar nas mesas da sala de professores.", "data_aprovacao": "2026-11-26T14:28:45.301062", "solicitante_id": 4, "almoxarifado_id": 1, "departamento_id": 4, "motivo_rejeicao": null, "motivo_cancelamento": null}, "depois": {"id": 2, "numero": "REQ-0002", "status": "ATENDIDA", "criado_em": "2026-11-26T14:28:10.330377", "prioridade": "ALTA", "aprovador_id": 2, "atualizado_em": "2026-11-26T14:28:10.330377", "justificativa": "Colocar nas mesas da sala de professores.", "data_aprovacao": "2026-11-26T14:28:45.301062", "solicitante_id": 4, "almoxarifado_id": 1, "departamento_id": 4, "motivo_rejeicao": null, "motivo_cancelamento": null}}	2	2026-11-26 14:36:16.345344
325	produtos	104	UPDATE	{"antes": {"id": 104, "ativo": true, "codigo": "ALI-26-004", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Copo descartável para café (100ml)", "categoria_id": 7, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 0.000, "unidade_medida_id": 2}, "depois": {"id": 104, "ativo": true, "codigo": "ALI-26-004", "criado_em": "2026-11-26T14:18:18.562325", "descricao": "Copo descartável para café (100ml)", "categoria_id": 7, "codigo_barras": null, "controla_lote": true, "fornecedor_id": null, "estoque_maximo": null, "estoque_minimo": 5.000, "unidade_medida_id": 2}}	3	2026-11-26 14:39:11.317576
326	requisicoes	3	INSERT	{"id": 3, "numero": "REQ-0003", "status": "RASCUNHO", "criado_em": "2026-11-26T14:40:41.195046", "prioridade": "URGENTE", "aprovador_id": null, "atualizado_em": "2026-11-26T14:40:41.195046", "justificativa": "Evento de Final do ano.", "data_aprovacao": null, "solicitante_id": 4, "almoxarifado_id": 1, "departamento_id": 4, "motivo_rejeicao": null, "motivo_cancelamento": null}	4	2026-11-26 14:40:41.195046
327	requisicoes	3	UPDATE	{"antes": {"id": 3, "numero": "REQ-0003", "status": "RASCUNHO", "criado_em": "2026-11-26T14:40:41.195046", "prioridade": "URGENTE", "aprovador_id": null, "atualizado_em": "2026-11-26T14:40:41.195046", "justificativa": "Evento de Final do ano.", "data_aprovacao": null, "solicitante_id": 4, "almoxarifado_id": 1, "departamento_id": 4, "motivo_rejeicao": null, "motivo_cancelamento": null}, "depois": {"id": 3, "numero": "REQ-0003", "status": "AGUARDANDO_APROVACAO", "criado_em": "2026-11-26T14:40:41.195046", "prioridade": "URGENTE", "aprovador_id": null, "atualizado_em": "2026-11-26T14:40:41.195046", "justificativa": "Evento de Final do ano.", "data_aprovacao": null, "solicitante_id": 4, "almoxarifado_id": 1, "departamento_id": 4, "motivo_rejeicao": null, "motivo_cancelamento": null}}	4	2026-11-26 14:40:44.399511
328	requisicoes	3	UPDATE	{"antes": {"id": 3, "numero": "REQ-0003", "status": "AGUARDANDO_APROVACAO", "criado_em": "2026-11-26T14:40:41.195046", "prioridade": "URGENTE", "aprovador_id": null, "atualizado_em": "2026-11-26T14:40:41.195046", "justificativa": "Evento de Final do ano.", "data_aprovacao": null, "solicitante_id": 4, "almoxarifado_id": 1, "departamento_id": 4, "motivo_rejeicao": null, "motivo_cancelamento": null}, "depois": {"id": 3, "numero": "REQ-0003", "status": "APROVADA", "criado_em": "2026-11-26T14:40:41.195046", "prioridade": "URGENTE", "aprovador_id": 2, "atualizado_em": "2026-11-26T14:40:41.195046", "justificativa": "Evento de Final do ano.", "data_aprovacao": "2026-11-26T14:41:04.09196", "solicitante_id": 4, "almoxarifado_id": 1, "departamento_id": 4, "motivo_rejeicao": null, "motivo_cancelamento": null}}	2	2026-11-26 14:41:04.09196
329	movimentacoes	7	INSERT	{"id": 7, "tipo": "SAIDA", "status": "CONFIRMADA", "subtipo": "REQUISICAO", "documento": null, "observacao": "Atendimento da REQ-0003", "usuario_id": 2, "fornecedor_id": null, "requisicao_id": 3, "departamento_id": 4, "data_movimentacao": "2026-11-26T14:41:08.554577", "almoxarifado_origem_id": 1, "almoxarifado_destino_id": null}	2	2026-11-26 14:41:08.554577
330	requisicoes	3	UPDATE	{"antes": {"id": 3, "numero": "REQ-0003", "status": "APROVADA", "criado_em": "2026-11-26T14:40:41.195046", "prioridade": "URGENTE", "aprovador_id": 2, "atualizado_em": "2026-11-26T14:40:41.195046", "justificativa": "Evento de Final do ano.", "data_aprovacao": "2026-11-26T14:41:04.09196", "solicitante_id": 4, "almoxarifado_id": 1, "departamento_id": 4, "motivo_rejeicao": null, "motivo_cancelamento": null}, "depois": {"id": 3, "numero": "REQ-0003", "status": "ATENDIDA", "criado_em": "2026-11-26T14:40:41.195046", "prioridade": "URGENTE", "aprovador_id": 2, "atualizado_em": "2026-11-26T14:40:41.195046", "justificativa": "Evento de Final do ano.", "data_aprovacao": "2026-11-26T14:41:04.09196", "solicitante_id": 4, "almoxarifado_id": 1, "departamento_id": 4, "motivo_rejeicao": null, "motivo_cancelamento": null}}	2	2026-11-26 14:41:08.554577
331	pedidos_compra	1	INSERT	{"id": 1, "numero": "PC-0001", "status": "RASCUNHO", "observacao": null, "data_compra": null, "aprovador_id": null, "data_criacao": "2026-11-26T14:42:37.135655", "fornecedor_id": null, "justificativa": "A Copa está sem copos descartáveis que foram utilizados no evento.", "data_aprovacao": null, "solicitante_id": 2, "almoxarifado_id": null, "documento_compra": null}	2	2026-11-26 14:42:37.135655
332	pedidos_compra	1	UPDATE	{"antes": {"id": 1, "numero": "PC-0001", "status": "RASCUNHO", "observacao": null, "data_compra": null, "aprovador_id": null, "data_criacao": "2026-11-26T14:42:37.135655", "fornecedor_id": null, "justificativa": "A Copa está sem copos descartáveis que foram utilizados no evento.", "data_aprovacao": null, "solicitante_id": 2, "almoxarifado_id": null, "documento_compra": null}, "depois": {"id": 1, "numero": "PC-0001", "status": "AGUARDANDO_APROVACAO", "observacao": null, "data_compra": null, "aprovador_id": null, "data_criacao": "2026-11-26T14:42:37.135655", "fornecedor_id": null, "justificativa": "A Copa está sem copos descartáveis que foram utilizados no evento.", "data_aprovacao": null, "solicitante_id": 2, "almoxarifado_id": null, "documento_compra": null}}	2	2026-11-26 14:42:41.919408
333	pedidos_compra	1	UPDATE	{"antes": {"id": 1, "numero": "PC-0001", "status": "AGUARDANDO_APROVACAO", "observacao": null, "data_compra": null, "aprovador_id": null, "data_criacao": "2026-11-26T14:42:37.135655", "fornecedor_id": null, "justificativa": "A Copa está sem copos descartáveis que foram utilizados no evento.", "data_aprovacao": null, "solicitante_id": 2, "almoxarifado_id": null, "documento_compra": null}, "depois": {"id": 1, "numero": "PC-0001", "status": "APROVADO", "observacao": null, "data_compra": null, "aprovador_id": 3, "data_criacao": "2026-11-26T14:42:37.135655", "fornecedor_id": null, "justificativa": "A Copa está sem copos descartáveis que foram utilizados no evento.", "data_aprovacao": "2026-11-26T14:43:00.463668", "solicitante_id": 2, "almoxarifado_id": null, "documento_compra": null}}	3	2026-11-26 14:43:00.463668
334	pedidos_compra	1	UPDATE	{"antes": {"id": 1, "numero": "PC-0001", "status": "APROVADO", "observacao": null, "data_compra": null, "aprovador_id": 3, "data_criacao": "2026-11-26T14:42:37.135655", "fornecedor_id": null, "justificativa": "A Copa está sem copos descartáveis que foram utilizados no evento.", "data_aprovacao": "2026-11-26T14:43:00.463668", "solicitante_id": 2, "almoxarifado_id": null, "documento_compra": null}, "depois": {"id": 1, "numero": "PC-0001", "status": "COMPRADO", "observacao": null, "data_compra": "2026-11-26T14:45:13.18855", "aprovador_id": 3, "data_criacao": "2026-11-26T14:42:37.135655", "fornecedor_id": null, "justificativa": "A Copa está sem copos descartáveis que foram utilizados no evento.", "data_aprovacao": "2026-11-26T14:43:00.463668", "solicitante_id": 2, "almoxarifado_id": null, "documento_compra": "142536"}}	2	2026-11-26 14:45:13.18855
335	pedidos_compra	1	UPDATE	{"antes": {"id": 1, "numero": "PC-0001", "status": "COMPRADO", "observacao": null, "data_compra": "2026-11-26T14:45:13.18855", "aprovador_id": 3, "data_criacao": "2026-11-26T14:42:37.135655", "fornecedor_id": null, "justificativa": "A Copa está sem copos descartáveis que foram utilizados no evento.", "data_aprovacao": "2026-11-26T14:43:00.463668", "solicitante_id": 2, "almoxarifado_id": null, "documento_compra": "142536"}, "depois": {"id": 1, "numero": "PC-0001", "status": "COMPRADO", "observacao": null, "data_compra": "2026-11-26T14:45:13.18855", "aprovador_id": 3, "data_criacao": "2026-11-26T14:42:37.135655", "fornecedor_id": 16, "justificativa": "A Copa está sem copos descartáveis que foram utilizados no evento.", "data_aprovacao": "2026-11-26T14:43:00.463668", "solicitante_id": 2, "almoxarifado_id": 1, "documento_compra": "142536"}}	2	2026-11-26 14:48:41.294378
336	movimentacoes	8	INSERT	{"id": 8, "tipo": "ENTRADA", "status": "CONFIRMADA", "subtipo": "COMPRA", "documento": "142536", "observacao": "Recebimento do Pedido de Compra PC-0001", "usuario_id": 2, "fornecedor_id": 16, "requisicao_id": null, "departamento_id": null, "data_movimentacao": "2026-11-26T14:48:41.294378", "almoxarifado_origem_id": null, "almoxarifado_destino_id": 1}	2	2026-11-26 14:48:41.294378
337	pedidos_compra	1	UPDATE	{"antes": {"id": 1, "numero": "PC-0001", "status": "COMPRADO", "observacao": null, "data_compra": "2026-11-26T14:45:13.18855", "aprovador_id": 3, "data_criacao": "2026-11-26T14:42:37.135655", "fornecedor_id": 16, "justificativa": "A Copa está sem copos descartáveis que foram utilizados no evento.", "data_aprovacao": "2026-11-26T14:43:00.463668", "solicitante_id": 2, "almoxarifado_id": 1, "documento_compra": "142536"}, "depois": {"id": 1, "numero": "PC-0001", "status": "RECEBIDO", "observacao": null, "data_compra": "2026-11-26T14:45:13.18855", "aprovador_id": 3, "data_criacao": "2026-11-26T14:42:37.135655", "fornecedor_id": 16, "justificativa": "A Copa está sem copos descartáveis que foram utilizados no evento.", "data_aprovacao": "2026-11-26T14:43:00.463668", "solicitante_id": 2, "almoxarifado_id": 1, "documento_compra": "142536"}}	2	2026-11-26 14:48:41.294378
338	usuarios	2	UPDATE	{"antes": {"id": 2, "nome": "Almoxarife", "ativo": true, "email": "almoxarife@teste.com", "perfil": "ALMOXARIFE", "criado_em": "2026-11-26T13:48:10.322183", "senha_hash": "$2y$10$WGP1IGNlEE06DSCGoQvQ7ulbYKRuTc3zAq98mForocX1C21KagbM2", "reset_token": null, "departamento_id": 1, "reset_expira_em": null, "deve_trocar_senha": false}, "depois": {"id": 2, "nome": "Almoxarife", "ativo": true, "email": "almoxarife@teste.com", "perfil": "ALMOXARIFE", "criado_em": "2026-11-26T13:48:10.322183", "senha_hash": "$2y$10$eF7pAwN/yX8wYKKd1pU7Quj8ZWWfbjb/GmqooJIZTAMMGC/L6xKWa", "reset_token": null, "departamento_id": 1, "reset_expira_em": null, "deve_trocar_senha": false}}	1	2026-11-26 15:37:29.131518
\.


--
-- TOC entry 3752 (class 0 OID 16724)
-- Dependencies: 250
-- Data for Name: backorders; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.backorders (id, requisicao_item_id, produto_id, almoxarifado_id, quantidade_pendente, prioridade, data_entrada_fila, data_previsao, atendido_em, criado_em) FROM stdin;
\.


--
-- TOC entry 3728 (class 0 OID 16437)
-- Dependencies: 224
-- Data for Name: categorias; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.categorias (id, nome, categoria_pai_id, ativo, prefixo_sku) FROM stdin;
5	Elétrica	\N	t	ELE
6	Alimentos	\N	t	ALI
7	Alimentício	\N	t	ALI
4	Informática	\N	t	INF
3	Limpeza	\N	t	LIM
1	Material de Escritório	\N	t	ESC
11	Material Elétrico	\N	t	ELE
12	Papelaria	\N	t	PAP
2	Peças de Manutenção	\N	t	MAN
\.


--
-- TOC entry 3759 (class 0 OID 17163)
-- Dependencies: 257
-- Data for Name: configuracoes; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.configuracoes (id, razao_social, nome_fantasia, cnpj, logo_path, atualizado_em, cor_primaria) FROM stdin;
1	Alexandre de Moraes Gomblan Consultoria LTDA	STAF Consultoria Empresarial		uploads/logos/logo_6b088bb1071b1.png	2026-11-24 14:38:15.570914	#009600
\.


--
-- TOC entry 3724 (class 0 OID 16415)
-- Dependencies: 220
-- Data for Name: departamentos; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.departamentos (id, nome, responsavel, ativo) FROM stdin;
1	Administração Geral	\N	t
2	Manutenção	\N	t
3	TI	\N	t
4	Secretaria Acadêmica	\N	t
5	Sala de Professores	\N	t
6	Direção	\N	t
\.


--
-- TOC entry 3753 (class 0 OID 16816)
-- Dependencies: 251
-- Data for Name: departamentos_almoxarifados; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.departamentos_almoxarifados (departamento_id, almoxarifado_id) FROM stdin;
1	1
1	2
4	1
5	2
6	1
6	2
\.


--
-- TOC entry 3726 (class 0 OID 16425)
-- Dependencies: 222
-- Data for Name: fornecedores; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.fornecedores (id, razao_social, nome_fantasia, cnpj, email, telefone, ativo) FROM stdin;
16	Distribuidora Alimentos Silva	\N	\N	\N	\N	t
17	Atacadão das Bebidas	\N	\N	\N	\N	t
18	Padaria Universitária	\N	\N	\N	\N	t
19	TechInfo Distribuidora	\N	\N	\N	\N	t
20	MegaHardware S.A.	\N	\N	\N	\N	t
21	CleanMax Distribuidora	\N	\N	\N	\N	t
22	Higiene Total	\N	\N	\N	\N	t
23	Papelaria Central	\N	\N	\N	\N	t
24	Office Supply Brasil	\N	\N	\N	\N	t
25	Elétrica Luz S.A.	\N	\N	\N	\N	t
26	EletroMateriais Ltda	\N	\N	\N	\N	t
27	Distribuidora de Papéis	\N	\N	\N	\N	t
28	Papelaria Universitária	\N	\N	\N	\N	t
29	Ferragens e Peças Ltda	\N	\N	\N	\N	t
30	Manutenção Predial S.A.	\N	\N	\N	\N	t
\.


--
-- TOC entry 3740 (class 0 OID 16550)
-- Dependencies: 236
-- Data for Name: itens_movimentacao; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.itens_movimentacao (id, movimentacao_id, produto_id, lote_id, quantidade, valor_unitario, observacao) FROM stdin;
101	4	101	46	50.000	40.54	\N
102	4	102	47	50.000	36.39	\N
103	4	103	48	50.000	16.71	\N
104	4	104	49	50.000	53.86	\N
105	4	105	50	50.000	52.23	\N
106	4	106	51	50.000	37.25	\N
107	4	107	52	50.000	25.31	\N
108	4	108	53	50.000	17.16	\N
109	4	109	54	50.000	54.24	\N
110	4	110	55	50.000	19.58	\N
111	4	111	56	50.000	33.98	\N
112	4	112	57	50.000	33.41	\N
113	4	113	58	50.000	10.70	\N
114	4	114	59	50.000	55.48	\N
115	4	115	60	50.000	17.45	\N
116	4	116	61	50.000	57.67	\N
117	4	117	62	50.000	24.09	\N
118	4	118	63	50.000	59.09	\N
119	4	119	64	50.000	16.30	\N
120	4	120	65	50.000	17.06	\N
121	4	121	\N	50.000	18.63	\N
122	4	122	\N	50.000	58.36	\N
123	4	123	\N	50.000	47.04	\N
124	4	124	\N	50.000	42.69	\N
125	4	125	\N	50.000	45.96	\N
126	4	126	66	50.000	37.28	\N
127	4	127	67	50.000	37.61	\N
128	4	128	68	50.000	39.42	\N
129	4	129	\N	50.000	14.60	\N
130	4	130	\N	50.000	48.09	\N
131	4	131	\N	50.000	10.88	\N
132	4	132	\N	50.000	10.33	\N
133	4	133	\N	50.000	54.96	\N
134	4	134	\N	50.000	39.33	\N
135	4	135	\N	50.000	24.86	\N
136	4	136	69	50.000	40.69	\N
137	4	137	70	50.000	23.65	\N
138	4	138	71	50.000	27.41	\N
139	4	139	72	50.000	28.77	\N
140	4	140	73	50.000	46.30	\N
141	4	141	74	50.000	37.50	\N
142	4	142	\N	50.000	40.38	\N
143	4	143	\N	50.000	48.74	\N
144	4	144	75	50.000	47.18	\N
145	4	145	76	50.000	22.45	\N
146	4	146	77	50.000	41.29	\N
147	4	147	78	50.000	29.66	\N
148	4	148	79	50.000	43.79	\N
149	4	149	\N	50.000	49.18	\N
150	4	150	80	50.000	41.49	\N
151	4	151	\N	50.000	49.94	\N
152	4	152	\N	50.000	26.95	\N
153	4	153	\N	50.000	22.04	\N
154	4	154	\N	50.000	24.29	\N
155	4	155	\N	50.000	28.23	\N
156	4	156	\N	50.000	21.01	\N
157	4	157	\N	50.000	16.84	\N
158	4	158	81	50.000	28.60	\N
159	4	159	82	50.000	32.18	\N
160	4	160	83	50.000	27.28	\N
161	4	161	\N	50.000	31.01	\N
162	4	162	\N	50.000	38.67	\N
163	4	163	\N	50.000	16.63	\N
164	4	164	\N	50.000	18.81	\N
165	4	165	84	50.000	27.80	\N
166	4	166	\N	50.000	59.18	\N
167	4	167	\N	50.000	10.56	\N
168	4	168	\N	50.000	12.23	\N
169	4	169	\N	50.000	54.66	\N
170	4	170	\N	50.000	21.03	\N
171	4	171	85	50.000	11.70	\N
172	4	172	\N	50.000	49.62	\N
173	4	173	\N	50.000	56.52	\N
174	4	174	\N	50.000	53.00	\N
175	4	175	\N	50.000	26.90	\N
176	4	176	\N	50.000	22.81	\N
177	4	177	\N	50.000	44.17	\N
178	4	178	\N	50.000	50.00	\N
179	4	179	\N	50.000	42.37	\N
180	4	180	\N	50.000	46.28	\N
181	4	181	\N	50.000	52.90	\N
182	4	182	86	50.000	13.07	\N
183	4	183	87	50.000	50.33	\N
184	4	184	\N	50.000	19.15	\N
185	4	185	\N	50.000	39.53	\N
186	4	186	\N	50.000	30.11	\N
187	4	187	\N	50.000	41.68	\N
188	4	188	\N	50.000	23.21	\N
189	4	189	88	50.000	57.98	\N
190	4	190	\N	50.000	42.34	\N
191	4	191	\N	50.000	25.06	\N
192	4	192	\N	50.000	29.10	\N
193	4	193	\N	50.000	36.86	\N
194	4	194	\N	50.000	43.12	\N
195	4	195	89	50.000	25.88	\N
196	4	196	\N	50.000	42.93	\N
197	4	197	\N	50.000	59.23	\N
198	4	198	90	50.000	21.03	\N
199	4	199	\N	50.000	38.92	\N
200	4	200	\N	50.000	40.09	\N
201	5	101	46	10.000	\N	\N
202	5	102	47	5.000	\N	\N
203	5	106	51	5.000	\N	\N
204	6	151	\N	10.000	\N	\N
205	6	152	\N	10.000	\N	\N
206	7	104	49	50.000	\N	\N
207	8	104	91	100.000	\N	\N
\.


--
-- TOC entry 3736 (class 0 OID 16497)
-- Dependencies: 232
-- Data for Name: lotes; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.lotes (id, produto_id, numero_lote, validade) FROM stdin;
46	101	L-4512A	2028-05-26
47	102	L-2231B	2028-05-26
48	103	L-8842C	2028-05-26
49	104	L-1120F	2028-05-26
50	105	L-9087D	2028-05-26
51	106	L-3345E	2028-05-26
52	107	L-5561G	2028-05-26
53	108	L-7712H	2028-05-26
54	109	L-6612I	2028-05-26
55	110	L-4432J	2028-05-26
56	111	L-1298K	2028-05-26
57	112	L-8854L	2028-05-26
58	113	L-2209M	2028-05-26
59	114	L-9911N	2028-05-26
60	115	L-1102O	2028-05-26
61	116	L-7734P	2028-05-26
62	117	L-3322Q	2028-05-26
63	118	L-4411R	2028-05-26
64	119	L-5566S	2028-05-26
65	120	L-2288T	2028-05-26
66	126	L-INK-09	2028-05-26
67	127	L-INK-10	2028-05-26
68	128	L-TNR-44	2028-05-26
69	136	L-CL-112	2028-05-26
70	137	L-CL-445	2028-05-26
71	138	L-CL-778	2028-05-26
72	139	L-CL-990	2028-05-26
73	140	L-CL-331	2028-05-26
74	141	L-CL-223	2028-05-26
75	144	L-CL-556	2028-05-26
76	145	L-CL-887	2028-05-26
77	146	L-CL-441	2028-05-26
78	147	L-CL-110	2028-05-26
79	148	L-CL-339	2028-05-26
80	150	L-CL-662	2028-05-26
81	158	L-ESC-01	2028-05-26
82	159	L-ESC-02	2028-05-26
83	160	L-ESC-03	2028-05-26
84	165	L-ESC-04	2028-05-26
85	171	L-ELE-112	2028-05-26
86	182	L-PAP-01	2028-05-26
87	183	L-PAP-02	2028-05-26
88	189	L-PAP-03	2028-05-26
89	195	L-MAN-101	2028-05-26
90	198	L-MAN-102	2028-05-26
91	104	L-0101	2028-06-02
\.


--
-- TOC entry 3738 (class 0 OID 16511)
-- Dependencies: 234
-- Data for Name: movimentacoes; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.movimentacoes (id, tipo, subtipo, data_movimentacao, usuario_id, fornecedor_id, departamento_id, almoxarifado_origem_id, almoxarifado_destino_id, documento, observacao, status, requisicao_id) FROM stdin;
4	ENTRADA	IMPORTACAO	2026-11-26 14:18:18.562325	1	\N	\N	\N	1	NF-IMPORT	Carga inicial via CSV	CONFIRMADA	\N
5	SAIDA	REQUISICAO	2026-11-26 14:25:28.875049	2	\N	4	1	\N	\N	Atendimento da REQ-0001	CONFIRMADA	1
6	SAIDA	REQUISICAO	2026-11-26 14:36:16.345344	2	\N	4	1	\N	\N	Atendimento da REQ-0002	CONFIRMADA	2
7	SAIDA	REQUISICAO	2026-11-26 14:41:08.554577	2	\N	4	1	\N	\N	Atendimento da REQ-0003	CONFIRMADA	3
8	ENTRADA	COMPRA	2026-11-26 14:48:41.294378	2	16	\N	\N	1	142536	Recebimento do Pedido de Compra PC-0001	CONFIRMADA	\N
\.


--
-- TOC entry 3755 (class 0 OID 16925)
-- Dependencies: 253
-- Data for Name: pedidos_compra; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.pedidos_compra (id, numero, solicitante_id, aprovador_id, status, justificativa, data_criacao, data_aprovacao, data_compra, documento_compra, observacao, almoxarifado_id, fornecedor_id) FROM stdin;
1	PC-0001	2	3	RECEBIDO	A Copa está sem copos descartáveis que foram utilizados no evento.	2026-11-26 14:42:37.135655	2026-11-26 14:43:00.463668	2026-11-26 14:45:13.18855	142536	\N	1	16
\.


--
-- TOC entry 3757 (class 0 OID 16949)
-- Dependencies: 255
-- Data for Name: pedidos_compra_itens; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.pedidos_compra_itens (id, pedido_id, produto_id, quantidade, valor_unitario, quantidade_recebida) FROM stdin;
1	1	104	100.000	\N	100.000
\.


--
-- TOC entry 3734 (class 0 OID 16474)
-- Dependencies: 230
-- Data for Name: produtos; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.produtos (id, codigo, codigo_barras, descricao, categoria_id, unidade_medida_id, estoque_minimo, estoque_maximo, controla_lote, ativo, criado_em, fornecedor_id) FROM stdin;
101	ALI-26-001	\N	Café em pó torrado e moído (Pacote 500g)	7	2	0.000	\N	t	t	2026-11-26 14:18:18.562325	\N
102	ALI-26-002	\N	Açúcar refinado (Pacote 1kg)	7	3	0.000	\N	t	t	2026-11-26 14:18:18.562325	\N
103	ALI-26-003	\N	Água mineral sem gás (Garrafa 500ml - Fardo c/12)	7	2	0.000	\N	t	t	2026-11-26 14:18:18.562325	\N
105	ALI-26-005	\N	Leite integral UHT (Caixa 1L)	7	4	0.000	\N	t	t	2026-11-26 14:18:18.562325	\N
106	ALI-26-006	\N	Biscoito cream cracker (Pacote 400g)	7	2	0.000	\N	t	t	2026-11-26 14:18:18.562325	\N
107	ALI-26-007	\N	Suco de fruta concentrado (Garrafa 1L)	7	4	0.000	\N	t	t	2026-11-26 14:18:18.562325	\N
108	ALI-26-008	\N	Achocolatado em pó (Lata 400g)	7	2	0.000	\N	t	t	2026-11-26 14:18:18.562325	\N
109	ALI-26-009	\N	Chá em sachê (Caixa c/25)	7	2	0.000	\N	t	t	2026-11-26 14:18:18.562325	\N
110	ALI-26-010	\N	Adoçante líquido (Frasco 100ml)	7	2	0.000	\N	t	t	2026-11-26 14:18:18.562325	\N
111	ALI-26-011	\N	Prato descartável de papel (Pacote c/10)	7	2	0.000	\N	t	t	2026-11-26 14:18:18.562325	\N
112	ALI-26-012	\N	Guardanapo de papel (Pacote c/50)	7	2	0.000	\N	t	t	2026-11-26 14:18:18.562325	\N
113	ALI-26-013	\N	Sal refinado iodado (Pacote 1kg)	7	3	0.000	\N	t	t	2026-11-26 14:18:18.562325	\N
114	ALI-26-014	\N	Óleo de soja (Frasco 900ml)	7	2	0.000	\N	t	t	2026-11-26 14:18:18.562325	\N
115	ALI-26-015	\N	Arroz branco tipo 1 (Pacote 5kg)	7	3	0.000	\N	t	t	2026-11-26 14:18:18.562325	\N
116	ALI-26-016	\N	Feijão carioca (Pacote 1kg)	7	3	0.000	\N	t	t	2026-11-26 14:18:18.562325	\N
117	ALI-26-017	\N	Bolo de pote individual (Unidade)	7	1	0.000	\N	t	t	2026-11-26 14:18:18.562325	\N
118	ALI-26-018	\N	Água tônica (Lata 350ml)	7	2	0.000	\N	t	t	2026-11-26 14:18:18.562325	\N
119	ALI-26-019	\N	Refrigerante de cola (Garrafa 2L)	7	1	0.000	\N	t	t	2026-11-26 14:18:18.562325	\N
120	ALI-26-020	\N	Mix de castanhas (Pacote 200g)	7	2	0.000	\N	t	t	2026-11-26 14:18:18.562325	\N
121	INF-26-001	\N	Mouse óptico USB	4	1	0.000	\N	f	t	2026-11-26 14:18:18.562325	\N
122	INF-26-002	\N	Teclado ABNT2 USB	4	1	0.000	\N	f	t	2026-11-26 14:18:18.562325	\N
123	INF-26-003	\N	Monitor LED 21.5"	4	1	0.000	\N	f	t	2026-11-26 14:18:18.562325	\N
124	INF-26-004	\N	Cabo HDMI 2.0 (2 metros)	4	1	0.000	\N	f	t	2026-11-26 14:18:18.562325	\N
125	INF-26-005	\N	Pen Drive 32GB	4	1	0.000	\N	f	t	2026-11-26 14:18:18.562325	\N
126	INF-26-006	\N	Cartucho de tinta preta (Impressora Jato)	4	1	0.000	\N	t	t	2026-11-26 14:18:18.562325	\N
127	INF-26-007	\N	Cartucho de tinta colorida (Impressora Jato)	4	1	0.000	\N	t	t	2026-11-26 14:18:18.562325	\N
128	INF-26-008	\N	Toner para impressora laser (Preto)	4	1	0.000	\N	t	t	2026-11-26 14:18:18.562325	\N
129	INF-26-009	\N	HD Externo 1TB	4	1	0.000	\N	f	t	2026-11-26 14:18:18.562325	\N
130	INF-26-010	\N	Webcam Full HD 1080p	4	1	0.000	\N	f	t	2026-11-26 14:18:18.562325	\N
131	INF-26-011	\N	Fone de ouvido com microfone (Headset)	4	1	0.000	\N	f	t	2026-11-26 14:18:18.562325	\N
132	INF-26-012	\N	Cabo de rede Cat6 (Rolo 100m)	4	5	0.000	\N	f	t	2026-11-26 14:18:18.562325	\N
133	INF-26-013	\N	Mousepad ergonômico	4	1	0.000	\N	f	t	2026-11-26 14:18:18.562325	\N
134	INF-26-014	\N	Adaptador Wi-Fi USB	4	1	0.000	\N	f	t	2026-11-26 14:18:18.562325	\N
135	INF-26-015	\N	Estabilizador 300VA	4	1	0.000	\N	f	t	2026-11-26 14:18:18.562325	\N
136	LIM-26-001	\N	Detergente líquido neutro (Frasco 500ml)	3	2	0.000	\N	t	t	2026-11-26 14:18:18.562325	\N
137	LIM-26-002	\N	Desinfetante lavanda (Galão 2L)	3	4	0.000	\N	t	t	2026-11-26 14:18:18.562325	\N
138	LIM-26-003	\N	Álcool etílico 70% (Frasco 1L)	3	4	0.000	\N	t	t	2026-11-26 14:18:18.562325	\N
139	LIM-26-004	\N	Papel toalha interfolha (Pacote c/1000)	3	2	0.000	\N	t	t	2026-11-26 14:18:18.562325	\N
140	LIM-26-005	\N	Sabonete líquido para mãos (Galão 5L)	3	4	0.000	\N	t	t	2026-11-26 14:18:18.562325	\N
141	LIM-26-006	\N	Saco de lixo 100L (Pacote c/100)	3	2	0.000	\N	t	t	2026-11-26 14:18:18.562325	\N
142	LIM-26-007	\N	Vassoura de nylon (Cabo de madeira)	3	1	0.000	\N	f	t	2026-11-26 14:18:18.562325	\N
143	LIM-26-008	\N	Rodo de alumínio 40cm	3	1	0.000	\N	f	t	2026-11-26 14:18:18.562325	\N
144	LIM-26-009	\N	Água sanitária (Galão 2L)	3	4	0.000	\N	t	t	2026-11-26 14:18:18.562325	\N
145	LIM-26-010	\N	Esponja multiuso dupla face (Pacote c/10)	3	2	0.000	\N	t	t	2026-11-26 14:18:18.562325	\N
146	LIM-26-011	\N	Limpador de vidros (Frasco 500ml)	3	2	0.000	\N	t	t	2026-11-26 14:18:18.562325	\N
147	LIM-26-012	\N	Cera líquida para piso (Galão 5L)	3	4	0.000	\N	t	t	2026-11-26 14:18:18.562325	\N
148	LIM-26-013	\N	Luva de látex descartável (Caixa c/100)	3	2	0.000	\N	t	t	2026-11-26 14:18:18.562325	\N
149	LIM-26-014	\N	Pano de microfibra multiuso (Pacote c/5)	3	2	0.000	\N	f	t	2026-11-26 14:18:18.562325	\N
150	LIM-26-015	\N	Odorizador de ambiente aerossol (300ml)	3	2	0.000	\N	t	t	2026-11-26 14:18:18.562325	\N
151	ESC-26-001	\N	Caneta esferográfica azul	1	2	0.000	\N	f	t	2026-11-26 14:18:18.562325	\N
152	ESC-26-002	\N	Caneta esferográfica preta	1	2	0.000	\N	f	t	2026-11-26 14:18:18.562325	\N
153	ESC-26-003	\N	Lápis preto HB	1	2	0.000	\N	f	t	2026-11-26 14:18:18.562325	\N
154	ESC-26-004	\N	Borracha branca escolar	1	2	0.000	\N	f	t	2026-11-26 14:18:18.562325	\N
155	ESC-26-005	\N	Grampeador de mesa 26/6	1	1	0.000	\N	f	t	2026-11-26 14:18:18.562325	\N
156	ESC-26-006	\N	Clips para papel 2/0 (Caixa 500g)	1	2	0.000	\N	f	t	2026-11-26 14:18:18.562325	\N
157	ESC-26-007	\N	Pasta suspensa com haste (Pacote c/10)	1	2	0.000	\N	f	t	2026-11-26 14:18:18.562325	\N
158	ESC-26-008	\N	Marcador de texto amarelo	1	2	0.000	\N	t	t	2026-11-26 14:18:18.562325	\N
159	ESC-26-009	\N	Fita adesiva transparente (Rolo 45x50)	1	2	0.000	\N	t	t	2026-11-26 14:18:18.562325	\N
160	ESC-26-010	\N	Cola em bastão (Tubete 20g)	1	2	0.000	\N	t	t	2026-11-26 14:18:18.562325	\N
161	ESC-26-011	\N	Tesoura sem ponta 21cm	1	1	0.000	\N	f	t	2026-11-26 14:18:18.562325	\N
162	ESC-26-012	\N	Perfurador de papel 2 furos	1	1	0.000	\N	f	t	2026-11-26 14:18:18.562325	\N
163	ESC-26-013	\N	Extrator de grampos	1	1	0.000	\N	f	t	2026-11-26 14:18:18.562325	\N
164	ESC-26-014	\N	Envelope pardo ofício (Pacote c/50)	1	2	0.000	\N	f	t	2026-11-26 14:18:18.562325	\N
165	ESC-26-015	\N	Bloco autoadesivo (Post-it) 76x76mm	1	2	0.000	\N	t	t	2026-11-26 14:18:18.562325	\N
166	ELE-26-001	\N	Lâmpada LED 9W (Luz Branca)	11	2	0.000	\N	f	t	2026-11-26 14:18:18.562325	\N
167	ELE-26-002	\N	Lâmpada LED 9W (Luz Fria)	11	2	0.000	\N	f	t	2026-11-26 14:18:18.562325	\N
168	ELE-26-003	\N	Fiação cabo flexível 2,5mm (Rolo 100m)	11	5	0.000	\N	f	t	2026-11-26 14:18:18.562325	\N
169	ELE-26-004	\N	Tomada padrão 2P+T 10A	11	2	0.000	\N	f	t	2026-11-26 14:18:18.562325	\N
170	ELE-26-005	\N	Interruptor simples 10A	11	2	0.000	\N	f	t	2026-11-26 14:18:18.562325	\N
171	ELE-26-006	\N	Fita isolante antichama (Rolo 20m)	11	2	0.000	\N	t	t	2026-11-26 14:18:18.562325	\N
172	ELE-26-007	\N	Extensão elétrica 5 tomadas (5m)	11	1	0.000	\N	f	t	2026-11-26 14:18:18.562325	\N
173	ELE-26-008	\N	Disjuntor monopolar 20A	11	1	0.000	\N	f	t	2026-11-26 14:18:18.562325	\N
174	ELE-26-009	\N	Reator eletrônico para lâmpada fluorescente	11	1	0.000	\N	f	t	2026-11-26 14:18:18.562325	\N
175	ELE-26-010	\N	Fita veda rosca (Rolo 18mm x 10m)	11	2	0.000	\N	f	t	2026-11-26 14:18:18.562325	\N
176	PAP-26-001	\N	Papel sulfite A4 branco 75g (Resma 500 folhas)	12	6	0.000	\N	f	t	2026-11-26 14:18:18.562325	\N
177	PAP-26-002	\N	Papel sulfite A3 branco 75g (Resma 500 folhas)	12	6	0.000	\N	f	t	2026-11-26 14:18:18.562325	\N
178	PAP-26-003	\N	Cartolina branca (Unidade)	12	1	0.000	\N	f	t	2026-11-26 14:18:18.562325	\N
179	PAP-26-004	\N	Cartolina colorida (Pacote c/10)	12	2	0.000	\N	f	t	2026-11-26 14:18:18.562325	\N
180	PAP-26-005	\N	Caderno universitário 10 matérias	12	1	0.000	\N	f	t	2026-11-26 14:18:18.562325	\N
181	PAP-26-006	\N	Bloco de notas pautado A5	12	2	0.000	\N	f	t	2026-11-26 14:18:18.562325	\N
182	PAP-26-007	\N	Pincel para quadro branco (Preto)	12	2	0.000	\N	t	t	2026-11-26 14:18:18.562325	\N
183	PAP-26-008	\N	Pincel para quadro branco (Azul)	12	2	0.000	\N	t	t	2026-11-26 14:18:18.562325	\N
184	PAP-26-009	\N	Apagador para quadro branco	12	1	0.000	\N	f	t	2026-11-26 14:18:18.562325	\N
185	PAP-26-010	\N	Papel pardo para embrulho (Rolo)	12	5	0.000	\N	f	t	2026-11-26 14:18:18.562325	\N
186	PAP-26-011	\N	Papel cartão fosco (Pacote c/50)	12	2	0.000	\N	f	t	2026-11-26 14:18:18.562325	\N
187	PAP-26-012	\N	Fita adesiva colorida para demarcação	12	1	0.000	\N	f	t	2026-11-26 14:18:18.562325	\N
188	PAP-26-013	\N	Prancheta porta-documentos A4	12	1	0.000	\N	f	t	2026-11-26 14:18:18.562325	\N
189	PAP-26-014	\N	Papel fotográfico glossy A4 (Pacote c/20)	12	2	0.000	\N	t	t	2026-11-26 14:18:18.562325	\N
190	PAP-26-015	\N	Etiqueta adesiva Pimaco (Caixa c/100 folhas)	12	2	0.000	\N	f	t	2026-11-26 14:18:18.562325	\N
191	MAN-26-001	\N	Parafuso chipboard 4x40mm (Caixa 100g)	2	3	0.000	\N	f	t	2026-11-26 14:18:18.562325	\N
192	MAN-26-002	\N	Prego de aço 18x27 (Caixa 1kg)	2	3	0.000	\N	f	t	2026-11-26 14:18:18.562325	\N
193	MAN-26-003	\N	Fechadura de porta externa (Mecânica)	2	1	0.000	\N	f	t	2026-11-26 14:18:18.562325	\N
194	MAN-26-004	\N	Dobradiça de aço inoxidável 3" (Par)	2	1	0.000	\N	f	t	2026-11-26 14:18:18.562325	\N
195	MAN-26-005	\N	Tinta acrílica para parede (Branco Neve - 18L)	2	4	0.000	\N	t	t	2026-11-26 14:18:18.562325	\N
196	MAN-26-006	\N	Broxa para pintura 5"	2	1	0.000	\N	f	t	2026-11-26 14:18:18.562325	\N
197	MAN-26-007	\N	Fita métrica de aço 5m	2	1	0.000	\N	f	t	2026-11-26 14:18:18.562325	\N
198	MAN-26-008	\N	Silicone vedante incolor (Tubo 300ml)	2	2	0.000	\N	t	t	2026-11-26 14:18:18.562325	\N
199	MAN-26-009	\N	Chave de fenda combinada (Kit c/5)	2	2	0.000	\N	f	t	2026-11-26 14:18:18.562325	\N
200	MAN-26-010	\N	Fita veda calha (Rolo 10cm x 10m)	2	5	0.000	\N	f	t	2026-11-26 14:18:18.562325	\N
104	ALI-26-004	\N	Copo descartável para café (100ml)	7	2	5.000	\N	t	t	2026-11-26 14:18:18.562325	\N
\.


--
-- TOC entry 3746 (class 0 OID 16630)
-- Dependencies: 244
-- Data for Name: requisicoes; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.requisicoes (id, numero, solicitante_id, departamento_id, almoxarifado_id, status, justificativa, prioridade, aprovador_id, data_aprovacao, motivo_rejeicao, criado_em, atualizado_em, motivo_cancelamento) FROM stdin;
1	REQ-0001	4	4	1	ATENDIDA	Solicitação para a Copa do 1 andar.	NORMAL	2	2026-11-26 14:23:59.303283	\N	2026-11-26 14:22:48.103367	2026-11-26 14:22:48.103367	\N
2	REQ-0002	4	4	1	ATENDIDA	Colocar nas mesas da sala de professores.	ALTA	2	2026-11-26 14:28:45.301062	\N	2026-11-26 14:28:10.330377	2026-11-26 14:28:10.330377	\N
3	REQ-0003	4	4	1	ATENDIDA	Evento de Final do ano.	URGENTE	2	2026-11-26 14:41:04.09196	\N	2026-11-26 14:40:41.195046	2026-11-26 14:40:41.195046	\N
\.


--
-- TOC entry 3750 (class 0 OID 16692)
-- Dependencies: 248
-- Data for Name: requisicoes_aprovacoes; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.requisicoes_aprovacoes (id, requisicao_id, usuario_id, acao, comentario, criado_em) FROM stdin;
\.


--
-- TOC entry 3748 (class 0 OID 16667)
-- Dependencies: 246
-- Data for Name: requisicoes_itens; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.requisicoes_itens (id, requisicao_id, produto_id, quantidade_solicitada, quantidade_aprovada, quantidade_atendida, observacao, status_item, acao_pendente, data_ultimo_atendimento, prioridade_backorder) FROM stdin;
1	1	101	10.000	10.000	10.000	\N	PENDENTE	\N	\N	0
2	1	102	5.000	5.000	5.000	\N	PENDENTE	\N	\N	0
3	1	106	5.000	5.000	5.000	\N	PENDENTE	\N	\N	0
4	2	151	10.000	10.000	10.000	\N	PENDENTE	\N	\N	0
5	2	152	10.000	10.000	10.000	\N	PENDENTE	\N	\N	0
6	3	104	50.000	50.000	50.000	\N	PENDENTE	\N	\N	0
\.


--
-- TOC entry 3742 (class 0 OID 16575)
-- Dependencies: 238
-- Data for Name: saldo_estoque; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.saldo_estoque (id, produto_id, almoxarifado_id, lote_id, quantidade, atualizado_em, quantidade_reservada) FROM stdin;
103	103	1	48	50.000	2026-11-26 14:18:18.562325	0.000
105	105	1	50	50.000	2026-11-26 14:18:18.562325	0.000
107	107	1	52	50.000	2026-11-26 14:18:18.562325	0.000
108	108	1	53	50.000	2026-11-26 14:18:18.562325	0.000
109	109	1	54	50.000	2026-11-26 14:18:18.562325	0.000
110	110	1	55	50.000	2026-11-26 14:18:18.562325	0.000
111	111	1	56	50.000	2026-11-26 14:18:18.562325	0.000
112	112	1	57	50.000	2026-11-26 14:18:18.562325	0.000
113	113	1	58	50.000	2026-11-26 14:18:18.562325	0.000
114	114	1	59	50.000	2026-11-26 14:18:18.562325	0.000
115	115	1	60	50.000	2026-11-26 14:18:18.562325	0.000
116	116	1	61	50.000	2026-11-26 14:18:18.562325	0.000
117	117	1	62	50.000	2026-11-26 14:18:18.562325	0.000
118	118	1	63	50.000	2026-11-26 14:18:18.562325	0.000
119	119	1	64	50.000	2026-11-26 14:18:18.562325	0.000
120	120	1	65	50.000	2026-11-26 14:18:18.562325	0.000
121	121	1	\N	50.000	2026-11-26 14:18:18.562325	0.000
122	122	1	\N	50.000	2026-11-26 14:18:18.562325	0.000
123	123	1	\N	50.000	2026-11-26 14:18:18.562325	0.000
124	124	1	\N	50.000	2026-11-26 14:18:18.562325	0.000
125	125	1	\N	50.000	2026-11-26 14:18:18.562325	0.000
126	126	1	66	50.000	2026-11-26 14:18:18.562325	0.000
127	127	1	67	50.000	2026-11-26 14:18:18.562325	0.000
128	128	1	68	50.000	2026-11-26 14:18:18.562325	0.000
129	129	1	\N	50.000	2026-11-26 14:18:18.562325	0.000
130	130	1	\N	50.000	2026-11-26 14:18:18.562325	0.000
131	131	1	\N	50.000	2026-11-26 14:18:18.562325	0.000
132	132	1	\N	50.000	2026-11-26 14:18:18.562325	0.000
133	133	1	\N	50.000	2026-11-26 14:18:18.562325	0.000
134	134	1	\N	50.000	2026-11-26 14:18:18.562325	0.000
135	135	1	\N	50.000	2026-11-26 14:18:18.562325	0.000
136	136	1	69	50.000	2026-11-26 14:18:18.562325	0.000
137	137	1	70	50.000	2026-11-26 14:18:18.562325	0.000
138	138	1	71	50.000	2026-11-26 14:18:18.562325	0.000
139	139	1	72	50.000	2026-11-26 14:18:18.562325	0.000
140	140	1	73	50.000	2026-11-26 14:18:18.562325	0.000
141	141	1	74	50.000	2026-11-26 14:18:18.562325	0.000
142	142	1	\N	50.000	2026-11-26 14:18:18.562325	0.000
143	143	1	\N	50.000	2026-11-26 14:18:18.562325	0.000
144	144	1	75	50.000	2026-11-26 14:18:18.562325	0.000
145	145	1	76	50.000	2026-11-26 14:18:18.562325	0.000
146	146	1	77	50.000	2026-11-26 14:18:18.562325	0.000
147	147	1	78	50.000	2026-11-26 14:18:18.562325	0.000
148	148	1	79	50.000	2026-11-26 14:18:18.562325	0.000
149	149	1	\N	50.000	2026-11-26 14:18:18.562325	0.000
150	150	1	80	50.000	2026-11-26 14:18:18.562325	0.000
153	153	1	\N	50.000	2026-11-26 14:18:18.562325	0.000
154	154	1	\N	50.000	2026-11-26 14:18:18.562325	0.000
155	155	1	\N	50.000	2026-11-26 14:18:18.562325	0.000
156	156	1	\N	50.000	2026-11-26 14:18:18.562325	0.000
157	157	1	\N	50.000	2026-11-26 14:18:18.562325	0.000
158	158	1	81	50.000	2026-11-26 14:18:18.562325	0.000
159	159	1	82	50.000	2026-11-26 14:18:18.562325	0.000
160	160	1	83	50.000	2026-11-26 14:18:18.562325	0.000
161	161	1	\N	50.000	2026-11-26 14:18:18.562325	0.000
162	162	1	\N	50.000	2026-11-26 14:18:18.562325	0.000
163	163	1	\N	50.000	2026-11-26 14:18:18.562325	0.000
164	164	1	\N	50.000	2026-11-26 14:18:18.562325	0.000
165	165	1	84	50.000	2026-11-26 14:18:18.562325	0.000
166	166	1	\N	50.000	2026-11-26 14:18:18.562325	0.000
167	167	1	\N	50.000	2026-11-26 14:18:18.562325	0.000
168	168	1	\N	50.000	2026-11-26 14:18:18.562325	0.000
169	169	1	\N	50.000	2026-11-26 14:18:18.562325	0.000
170	170	1	\N	50.000	2026-11-26 14:18:18.562325	0.000
171	171	1	85	50.000	2026-11-26 14:18:18.562325	0.000
172	172	1	\N	50.000	2026-11-26 14:18:18.562325	0.000
173	173	1	\N	50.000	2026-11-26 14:18:18.562325	0.000
174	174	1	\N	50.000	2026-11-26 14:18:18.562325	0.000
175	175	1	\N	50.000	2026-11-26 14:18:18.562325	0.000
176	176	1	\N	50.000	2026-11-26 14:18:18.562325	0.000
177	177	1	\N	50.000	2026-11-26 14:18:18.562325	0.000
178	178	1	\N	50.000	2026-11-26 14:18:18.562325	0.000
179	179	1	\N	50.000	2026-11-26 14:18:18.562325	0.000
180	180	1	\N	50.000	2026-11-26 14:18:18.562325	0.000
181	181	1	\N	50.000	2026-11-26 14:18:18.562325	0.000
182	182	1	86	50.000	2026-11-26 14:18:18.562325	0.000
183	183	1	87	50.000	2026-11-26 14:18:18.562325	0.000
184	184	1	\N	50.000	2026-11-26 14:18:18.562325	0.000
185	185	1	\N	50.000	2026-11-26 14:18:18.562325	0.000
186	186	1	\N	50.000	2026-11-26 14:18:18.562325	0.000
187	187	1	\N	50.000	2026-11-26 14:18:18.562325	0.000
188	188	1	\N	50.000	2026-11-26 14:18:18.562325	0.000
189	189	1	88	50.000	2026-11-26 14:18:18.562325	0.000
190	190	1	\N	50.000	2026-11-26 14:18:18.562325	0.000
191	191	1	\N	50.000	2026-11-26 14:18:18.562325	0.000
192	192	1	\N	50.000	2026-11-26 14:18:18.562325	0.000
193	193	1	\N	50.000	2026-11-26 14:18:18.562325	0.000
194	194	1	\N	50.000	2026-11-26 14:18:18.562325	0.000
195	195	1	89	50.000	2026-11-26 14:18:18.562325	0.000
196	196	1	\N	50.000	2026-11-26 14:18:18.562325	0.000
197	197	1	\N	50.000	2026-11-26 14:18:18.562325	0.000
198	198	1	90	50.000	2026-11-26 14:18:18.562325	0.000
199	199	1	\N	50.000	2026-11-26 14:18:18.562325	0.000
200	200	1	\N	50.000	2026-11-26 14:18:18.562325	0.000
101	101	1	46	40.000	2026-11-26 14:25:28.875049	0.000
102	102	1	47	45.000	2026-11-26 14:25:28.875049	0.000
106	106	1	51	45.000	2026-11-26 14:25:28.875049	0.000
151	151	1	\N	40.000	2026-11-26 14:36:16.345344	0.000
152	152	1	\N	40.000	2026-11-26 14:36:16.345344	0.000
104	104	1	49	0.000	2026-11-26 14:41:08.554577	0.000
201	104	1	91	100.000	2026-11-26 14:48:41.294378	0.000
\.


--
-- TOC entry 3730 (class 0 OID 16452)
-- Dependencies: 226
-- Data for Name: unidades_medida; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.unidades_medida (id, sigla, descricao) FROM stdin;
1	UN	Unidade
2	CX	Caixa
3	KG	Quilograma
4	L	Litro
5	M	Metro
6	RES	Resma
7	FD	Fardo
\.


--
-- TOC entry 3722 (class 0 OID 16400)
-- Dependencies: 218
-- Data for Name: usuarios; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.usuarios (id, nome, email, senha_hash, perfil, ativo, criado_em, departamento_id, reset_token, reset_expira_em, deve_trocar_senha) FROM stdin;
1	Administrador	admin@ufms.br	$2y$10$b0Y3.0MXfDV9n/Op0QsIzOiUfFyHomgpK8.HAaAvTItas0zjtT/b6	ADMIN	t	2026-11-24 14:23:06.462734	1	\N	\N	f
3	Gerente	gerencia@email.com	$2y$10$bn8Z7zTe6nLZr0V1yrfTxO//z0L2H7TdAa14er5ZdNf2vWnashEzq	GERENTE	t	2026-11-26 13:51:56.301597	6	\N	\N	f
4	Operador Geral	operador@email.com	$2y$10$5F8dQYn2DschqFd0A61y0OkcXu2IouSJgRjqTdmeeP9oVQBTXpaQy	OPERADOR	t	2026-11-26 14:00:01.138911	4	\N	\N	f
5	Operador Docentes	operador2@email.com	$2y$10$sYIJrznMyWurpgmNlBEjs.Ky1fRchA4sWY1nL.C2Hjok1eVN.49je	OPERADOR	t	2026-11-26 14:00:22.91615	5	\N	\N	f
2	Almoxarife	almoxarife@teste.com	$2y$10$eF7pAwN/yX8wYKKd1pU7Quj8ZWWfbjb/GmqooJIZTAMMGC/L6xKWa	ALMOXARIFE	t	2026-11-26 13:48:10.322183	1	\N	\N	f
\.


--
-- TOC entry 3785 (class 0 OID 0)
-- Dependencies: 227
-- Name: almoxarifados_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.almoxarifados_id_seq', 2, true);


--
-- TOC entry 3786 (class 0 OID 0)
-- Dependencies: 239
-- Name: auditoria_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.auditoria_id_seq', 338, true);


--
-- TOC entry 3787 (class 0 OID 0)
-- Dependencies: 249
-- Name: backorders_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.backorders_id_seq', 1, false);


--
-- TOC entry 3788 (class 0 OID 0)
-- Dependencies: 223
-- Name: categorias_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.categorias_id_seq', 27, true);


--
-- TOC entry 3789 (class 0 OID 0)
-- Dependencies: 256
-- Name: configuracoes_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.configuracoes_id_seq', 1, false);


--
-- TOC entry 3790 (class 0 OID 0)
-- Dependencies: 219
-- Name: departamentos_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.departamentos_id_seq', 6, true);


--
-- TOC entry 3791 (class 0 OID 0)
-- Dependencies: 221
-- Name: fornecedores_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.fornecedores_id_seq', 30, true);


--
-- TOC entry 3792 (class 0 OID 0)
-- Dependencies: 235
-- Name: itens_movimentacao_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.itens_movimentacao_id_seq', 207, true);


--
-- TOC entry 3793 (class 0 OID 0)
-- Dependencies: 231
-- Name: lotes_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.lotes_id_seq', 91, true);


--
-- TOC entry 3794 (class 0 OID 0)
-- Dependencies: 233
-- Name: movimentacoes_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.movimentacoes_id_seq', 8, true);


--
-- TOC entry 3795 (class 0 OID 0)
-- Dependencies: 252
-- Name: pedidos_compra_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.pedidos_compra_id_seq', 1, true);


--
-- TOC entry 3796 (class 0 OID 0)
-- Dependencies: 254
-- Name: pedidos_compra_itens_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.pedidos_compra_itens_id_seq', 1, true);


--
-- TOC entry 3797 (class 0 OID 0)
-- Dependencies: 229
-- Name: produtos_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.produtos_id_seq', 200, true);


--
-- TOC entry 3798 (class 0 OID 0)
-- Dependencies: 247
-- Name: requisicoes_aprovacoes_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.requisicoes_aprovacoes_id_seq', 1, false);


--
-- TOC entry 3799 (class 0 OID 0)
-- Dependencies: 243
-- Name: requisicoes_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.requisicoes_id_seq', 3, true);


--
-- TOC entry 3800 (class 0 OID 0)
-- Dependencies: 245
-- Name: requisicoes_itens_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.requisicoes_itens_id_seq', 6, true);


--
-- TOC entry 3801 (class 0 OID 0)
-- Dependencies: 237
-- Name: saldo_estoque_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.saldo_estoque_id_seq', 201, true);


--
-- TOC entry 3802 (class 0 OID 0)
-- Dependencies: 225
-- Name: unidades_medida_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.unidades_medida_id_seq', 7, true);


--
-- TOC entry 3803 (class 0 OID 0)
-- Dependencies: 217
-- Name: usuarios_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.usuarios_id_seq', 5, true);


--
-- TOC entry 3487 (class 2606 OID 16467)
-- Name: almoxarifados almoxarifados_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.almoxarifados
    ADD CONSTRAINT almoxarifados_pkey PRIMARY KEY (id);


--
-- TOC entry 3507 (class 2606 OID 16610)
-- Name: auditoria auditoria_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.auditoria
    ADD CONSTRAINT auditoria_pkey PRIMARY KEY (id);


--
-- TOC entry 3517 (class 2606 OID 16733)
-- Name: backorders backorders_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.backorders
    ADD CONSTRAINT backorders_pkey PRIMARY KEY (id);


--
-- TOC entry 3519 (class 2606 OID 16735)
-- Name: backorders backorders_requisicao_item_id_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.backorders
    ADD CONSTRAINT backorders_requisicao_item_id_key UNIQUE (requisicao_item_id);


--
-- TOC entry 3479 (class 2606 OID 16445)
-- Name: categorias categorias_nome_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.categorias
    ADD CONSTRAINT categorias_nome_key UNIQUE (nome);


--
-- TOC entry 3481 (class 2606 OID 16443)
-- Name: categorias categorias_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.categorias
    ADD CONSTRAINT categorias_pkey PRIMARY KEY (id);


--
-- TOC entry 3530 (class 2606 OID 17171)
-- Name: configuracoes configuracoes_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.configuracoes
    ADD CONSTRAINT configuracoes_pkey PRIMARY KEY (id);


--
-- TOC entry 3522 (class 2606 OID 16820)
-- Name: departamentos_almoxarifados departamentos_almoxarifados_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.departamentos_almoxarifados
    ADD CONSTRAINT departamentos_almoxarifados_pkey PRIMARY KEY (departamento_id, almoxarifado_id);


--
-- TOC entry 3471 (class 2606 OID 16423)
-- Name: departamentos departamentos_nome_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.departamentos
    ADD CONSTRAINT departamentos_nome_key UNIQUE (nome);


--
-- TOC entry 3473 (class 2606 OID 16421)
-- Name: departamentos departamentos_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.departamentos
    ADD CONSTRAINT departamentos_pkey PRIMARY KEY (id);


--
-- TOC entry 3475 (class 2606 OID 16435)
-- Name: fornecedores fornecedores_cnpj_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.fornecedores
    ADD CONSTRAINT fornecedores_cnpj_key UNIQUE (cnpj);


--
-- TOC entry 3477 (class 2606 OID 16433)
-- Name: fornecedores fornecedores_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.fornecedores
    ADD CONSTRAINT fornecedores_pkey PRIMARY KEY (id);


--
-- TOC entry 3499 (class 2606 OID 16558)
-- Name: itens_movimentacao itens_movimentacao_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.itens_movimentacao
    ADD CONSTRAINT itens_movimentacao_pkey PRIMARY KEY (id);


--
-- TOC entry 3493 (class 2606 OID 16502)
-- Name: lotes lotes_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.lotes
    ADD CONSTRAINT lotes_pkey PRIMARY KEY (id);


--
-- TOC entry 3495 (class 2606 OID 16504)
-- Name: lotes lotes_produto_id_numero_lote_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.lotes
    ADD CONSTRAINT lotes_produto_id_numero_lote_key UNIQUE (produto_id, numero_lote);


--
-- TOC entry 3497 (class 2606 OID 16523)
-- Name: movimentacoes movimentacoes_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.movimentacoes
    ADD CONSTRAINT movimentacoes_pkey PRIMARY KEY (id);


--
-- TOC entry 3528 (class 2606 OID 16956)
-- Name: pedidos_compra_itens pedidos_compra_itens_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.pedidos_compra_itens
    ADD CONSTRAINT pedidos_compra_itens_pkey PRIMARY KEY (id);


--
-- TOC entry 3524 (class 2606 OID 16937)
-- Name: pedidos_compra pedidos_compra_numero_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.pedidos_compra
    ADD CONSTRAINT pedidos_compra_numero_key UNIQUE (numero);


--
-- TOC entry 3526 (class 2606 OID 16935)
-- Name: pedidos_compra pedidos_compra_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.pedidos_compra
    ADD CONSTRAINT pedidos_compra_pkey PRIMARY KEY (id);


--
-- TOC entry 3489 (class 2606 OID 16485)
-- Name: produtos produtos_codigo_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.produtos
    ADD CONSTRAINT produtos_codigo_key UNIQUE (codigo);


--
-- TOC entry 3491 (class 2606 OID 16483)
-- Name: produtos produtos_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.produtos
    ADD CONSTRAINT produtos_pkey PRIMARY KEY (id);


--
-- TOC entry 3515 (class 2606 OID 16701)
-- Name: requisicoes_aprovacoes requisicoes_aprovacoes_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.requisicoes_aprovacoes
    ADD CONSTRAINT requisicoes_aprovacoes_pkey PRIMARY KEY (id);


--
-- TOC entry 3513 (class 2606 OID 16680)
-- Name: requisicoes_itens requisicoes_itens_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.requisicoes_itens
    ADD CONSTRAINT requisicoes_itens_pkey PRIMARY KEY (id);


--
-- TOC entry 3509 (class 2606 OID 16645)
-- Name: requisicoes requisicoes_numero_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.requisicoes
    ADD CONSTRAINT requisicoes_numero_key UNIQUE (numero);


--
-- TOC entry 3511 (class 2606 OID 16643)
-- Name: requisicoes requisicoes_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.requisicoes
    ADD CONSTRAINT requisicoes_pkey PRIMARY KEY (id);


--
-- TOC entry 3501 (class 2606 OID 16583)
-- Name: saldo_estoque saldo_estoque_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.saldo_estoque
    ADD CONSTRAINT saldo_estoque_pkey PRIMARY KEY (id);


--
-- TOC entry 3503 (class 2606 OID 16585)
-- Name: saldo_estoque saldo_estoque_produto_id_almoxarifado_id_lote_id_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.saldo_estoque
    ADD CONSTRAINT saldo_estoque_produto_id_almoxarifado_id_lote_id_key UNIQUE (produto_id, almoxarifado_id, lote_id);


--
-- TOC entry 3483 (class 2606 OID 16457)
-- Name: unidades_medida unidades_medida_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.unidades_medida
    ADD CONSTRAINT unidades_medida_pkey PRIMARY KEY (id);


--
-- TOC entry 3485 (class 2606 OID 16459)
-- Name: unidades_medida unidades_medida_sigla_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.unidades_medida
    ADD CONSTRAINT unidades_medida_sigla_key UNIQUE (sigla);


--
-- TOC entry 3505 (class 2606 OID 16756)
-- Name: saldo_estoque uq_saldo_estoque; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.saldo_estoque
    ADD CONSTRAINT uq_saldo_estoque UNIQUE NULLS NOT DISTINCT (produto_id, almoxarifado_id, lote_id);


--
-- TOC entry 3467 (class 2606 OID 16413)
-- Name: usuarios usuarios_email_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.usuarios
    ADD CONSTRAINT usuarios_email_key UNIQUE (email);


--
-- TOC entry 3469 (class 2606 OID 16411)
-- Name: usuarios usuarios_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.usuarios
    ADD CONSTRAINT usuarios_pkey PRIMARY KEY (id);


--
-- TOC entry 3520 (class 1259 OID 16751)
-- Name: ix_backorders_fila; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX ix_backorders_fila ON public.backorders USING btree (produto_id, almoxarifado_id, prioridade DESC, data_entrada_fila) WHERE (atendido_em IS NULL);


--
-- TOC entry 3573 (class 2620 OID 16753)
-- Name: itens_movimentacao tg_atualiza_saldo; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER tg_atualiza_saldo AFTER INSERT ON public.itens_movimentacao FOR EACH ROW EXECUTE FUNCTION public.fn_atualiza_saldo();


--
-- TOC entry 3575 (class 2620 OID 16986)
-- Name: pedidos_compra tg_auditar_compras; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER tg_auditar_compras AFTER INSERT OR DELETE OR UPDATE ON public.pedidos_compra FOR EACH ROW EXECUTE FUNCTION public.fn_auditar_alteracao();


--
-- TOC entry 3572 (class 2620 OID 16987)
-- Name: movimentacoes tg_auditar_movimentacoes; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER tg_auditar_movimentacoes AFTER INSERT OR DELETE OR UPDATE ON public.movimentacoes FOR EACH ROW EXECUTE FUNCTION public.fn_auditar_alteracao();


--
-- TOC entry 3571 (class 2620 OID 16982)
-- Name: produtos tg_auditar_produtos; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER tg_auditar_produtos AFTER INSERT OR DELETE OR UPDATE ON public.produtos FOR EACH ROW EXECUTE FUNCTION public.fn_auditar_alteracao();


--
-- TOC entry 3574 (class 2620 OID 16985)
-- Name: requisicoes tg_auditar_requisicoes; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER tg_auditar_requisicoes AFTER INSERT OR DELETE OR UPDATE ON public.requisicoes FOR EACH ROW EXECUTE FUNCTION public.fn_auditar_alteracao();


--
-- TOC entry 3570 (class 2620 OID 16984)
-- Name: usuarios tg_auditar_usuarios; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER tg_auditar_usuarios AFTER INSERT OR DELETE OR UPDATE ON public.usuarios FOR EACH ROW EXECUTE FUNCTION public.fn_auditar_alteracao();


--
-- TOC entry 3533 (class 2606 OID 16468)
-- Name: almoxarifados almoxarifados_responsavel_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.almoxarifados
    ADD CONSTRAINT almoxarifados_responsavel_id_fkey FOREIGN KEY (responsavel_id) REFERENCES public.usuarios(id);


--
-- TOC entry 3550 (class 2606 OID 16611)
-- Name: auditoria auditoria_usuario_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.auditoria
    ADD CONSTRAINT auditoria_usuario_id_fkey FOREIGN KEY (usuario_id) REFERENCES public.usuarios(id);


--
-- TOC entry 3559 (class 2606 OID 16746)
-- Name: backorders backorders_almoxarifado_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.backorders
    ADD CONSTRAINT backorders_almoxarifado_id_fkey FOREIGN KEY (almoxarifado_id) REFERENCES public.almoxarifados(id);


--
-- TOC entry 3560 (class 2606 OID 16741)
-- Name: backorders backorders_produto_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.backorders
    ADD CONSTRAINT backorders_produto_id_fkey FOREIGN KEY (produto_id) REFERENCES public.produtos(id);


--
-- TOC entry 3561 (class 2606 OID 16736)
-- Name: backorders backorders_requisicao_item_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.backorders
    ADD CONSTRAINT backorders_requisicao_item_id_fkey FOREIGN KEY (requisicao_item_id) REFERENCES public.requisicoes_itens(id) ON DELETE CASCADE;


--
-- TOC entry 3532 (class 2606 OID 16446)
-- Name: categorias categorias_categoria_pai_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.categorias
    ADD CONSTRAINT categorias_categoria_pai_id_fkey FOREIGN KEY (categoria_pai_id) REFERENCES public.categorias(id);


--
-- TOC entry 3562 (class 2606 OID 16826)
-- Name: departamentos_almoxarifados departamentos_almoxarifados_almoxarifado_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.departamentos_almoxarifados
    ADD CONSTRAINT departamentos_almoxarifados_almoxarifado_id_fkey FOREIGN KEY (almoxarifado_id) REFERENCES public.almoxarifados(id) ON DELETE CASCADE;


--
-- TOC entry 3563 (class 2606 OID 16821)
-- Name: departamentos_almoxarifados departamentos_almoxarifados_departamento_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.departamentos_almoxarifados
    ADD CONSTRAINT departamentos_almoxarifados_departamento_id_fkey FOREIGN KEY (departamento_id) REFERENCES public.departamentos(id) ON DELETE CASCADE;


--
-- TOC entry 3544 (class 2606 OID 16569)
-- Name: itens_movimentacao itens_movimentacao_lote_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.itens_movimentacao
    ADD CONSTRAINT itens_movimentacao_lote_id_fkey FOREIGN KEY (lote_id) REFERENCES public.lotes(id);


--
-- TOC entry 3545 (class 2606 OID 16559)
-- Name: itens_movimentacao itens_movimentacao_movimentacao_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.itens_movimentacao
    ADD CONSTRAINT itens_movimentacao_movimentacao_id_fkey FOREIGN KEY (movimentacao_id) REFERENCES public.movimentacoes(id) ON DELETE CASCADE;


--
-- TOC entry 3546 (class 2606 OID 16564)
-- Name: itens_movimentacao itens_movimentacao_produto_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.itens_movimentacao
    ADD CONSTRAINT itens_movimentacao_produto_id_fkey FOREIGN KEY (produto_id) REFERENCES public.produtos(id);


--
-- TOC entry 3537 (class 2606 OID 16505)
-- Name: lotes lotes_produto_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.lotes
    ADD CONSTRAINT lotes_produto_id_fkey FOREIGN KEY (produto_id) REFERENCES public.produtos(id);


--
-- TOC entry 3538 (class 2606 OID 16544)
-- Name: movimentacoes movimentacoes_almoxarifado_destino_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.movimentacoes
    ADD CONSTRAINT movimentacoes_almoxarifado_destino_id_fkey FOREIGN KEY (almoxarifado_destino_id) REFERENCES public.almoxarifados(id);


--
-- TOC entry 3539 (class 2606 OID 16539)
-- Name: movimentacoes movimentacoes_almoxarifado_origem_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.movimentacoes
    ADD CONSTRAINT movimentacoes_almoxarifado_origem_id_fkey FOREIGN KEY (almoxarifado_origem_id) REFERENCES public.almoxarifados(id);


--
-- TOC entry 3540 (class 2606 OID 16534)
-- Name: movimentacoes movimentacoes_departamento_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.movimentacoes
    ADD CONSTRAINT movimentacoes_departamento_id_fkey FOREIGN KEY (departamento_id) REFERENCES public.departamentos(id);


--
-- TOC entry 3541 (class 2606 OID 16529)
-- Name: movimentacoes movimentacoes_fornecedor_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.movimentacoes
    ADD CONSTRAINT movimentacoes_fornecedor_id_fkey FOREIGN KEY (fornecedor_id) REFERENCES public.fornecedores(id);


--
-- TOC entry 3542 (class 2606 OID 16712)
-- Name: movimentacoes movimentacoes_requisicao_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.movimentacoes
    ADD CONSTRAINT movimentacoes_requisicao_id_fkey FOREIGN KEY (requisicao_id) REFERENCES public.requisicoes(id);


--
-- TOC entry 3543 (class 2606 OID 16524)
-- Name: movimentacoes movimentacoes_usuario_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.movimentacoes
    ADD CONSTRAINT movimentacoes_usuario_id_fkey FOREIGN KEY (usuario_id) REFERENCES public.usuarios(id);


--
-- TOC entry 3564 (class 2606 OID 16967)
-- Name: pedidos_compra pedidos_compra_almoxarifado_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.pedidos_compra
    ADD CONSTRAINT pedidos_compra_almoxarifado_id_fkey FOREIGN KEY (almoxarifado_id) REFERENCES public.almoxarifados(id);


--
-- TOC entry 3565 (class 2606 OID 16943)
-- Name: pedidos_compra pedidos_compra_aprovador_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.pedidos_compra
    ADD CONSTRAINT pedidos_compra_aprovador_id_fkey FOREIGN KEY (aprovador_id) REFERENCES public.usuarios(id);


--
-- TOC entry 3566 (class 2606 OID 16972)
-- Name: pedidos_compra pedidos_compra_fornecedor_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.pedidos_compra
    ADD CONSTRAINT pedidos_compra_fornecedor_id_fkey FOREIGN KEY (fornecedor_id) REFERENCES public.fornecedores(id);


--
-- TOC entry 3568 (class 2606 OID 16957)
-- Name: pedidos_compra_itens pedidos_compra_itens_pedido_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.pedidos_compra_itens
    ADD CONSTRAINT pedidos_compra_itens_pedido_id_fkey FOREIGN KEY (pedido_id) REFERENCES public.pedidos_compra(id) ON DELETE CASCADE;


--
-- TOC entry 3569 (class 2606 OID 16962)
-- Name: pedidos_compra_itens pedidos_compra_itens_produto_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.pedidos_compra_itens
    ADD CONSTRAINT pedidos_compra_itens_produto_id_fkey FOREIGN KEY (produto_id) REFERENCES public.produtos(id);


--
-- TOC entry 3567 (class 2606 OID 16938)
-- Name: pedidos_compra pedidos_compra_solicitante_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.pedidos_compra
    ADD CONSTRAINT pedidos_compra_solicitante_id_fkey FOREIGN KEY (solicitante_id) REFERENCES public.usuarios(id);


--
-- TOC entry 3534 (class 2606 OID 16486)
-- Name: produtos produtos_categoria_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.produtos
    ADD CONSTRAINT produtos_categoria_id_fkey FOREIGN KEY (categoria_id) REFERENCES public.categorias(id);


--
-- TOC entry 3535 (class 2606 OID 16837)
-- Name: produtos produtos_fornecedor_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.produtos
    ADD CONSTRAINT produtos_fornecedor_id_fkey FOREIGN KEY (fornecedor_id) REFERENCES public.fornecedores(id);


--
-- TOC entry 3536 (class 2606 OID 16491)
-- Name: produtos produtos_unidade_medida_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.produtos
    ADD CONSTRAINT produtos_unidade_medida_id_fkey FOREIGN KEY (unidade_medida_id) REFERENCES public.unidades_medida(id);


--
-- TOC entry 3551 (class 2606 OID 16656)
-- Name: requisicoes requisicoes_almoxarifado_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.requisicoes
    ADD CONSTRAINT requisicoes_almoxarifado_id_fkey FOREIGN KEY (almoxarifado_id) REFERENCES public.almoxarifados(id);


--
-- TOC entry 3557 (class 2606 OID 16702)
-- Name: requisicoes_aprovacoes requisicoes_aprovacoes_requisicao_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.requisicoes_aprovacoes
    ADD CONSTRAINT requisicoes_aprovacoes_requisicao_id_fkey FOREIGN KEY (requisicao_id) REFERENCES public.requisicoes(id) ON DELETE CASCADE;


--
-- TOC entry 3558 (class 2606 OID 16707)
-- Name: requisicoes_aprovacoes requisicoes_aprovacoes_usuario_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.requisicoes_aprovacoes
    ADD CONSTRAINT requisicoes_aprovacoes_usuario_id_fkey FOREIGN KEY (usuario_id) REFERENCES public.usuarios(id);


--
-- TOC entry 3552 (class 2606 OID 16661)
-- Name: requisicoes requisicoes_aprovador_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.requisicoes
    ADD CONSTRAINT requisicoes_aprovador_id_fkey FOREIGN KEY (aprovador_id) REFERENCES public.usuarios(id);


--
-- TOC entry 3553 (class 2606 OID 16651)
-- Name: requisicoes requisicoes_departamento_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.requisicoes
    ADD CONSTRAINT requisicoes_departamento_id_fkey FOREIGN KEY (departamento_id) REFERENCES public.departamentos(id);


--
-- TOC entry 3555 (class 2606 OID 16686)
-- Name: requisicoes_itens requisicoes_itens_produto_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.requisicoes_itens
    ADD CONSTRAINT requisicoes_itens_produto_id_fkey FOREIGN KEY (produto_id) REFERENCES public.produtos(id);


--
-- TOC entry 3556 (class 2606 OID 16681)
-- Name: requisicoes_itens requisicoes_itens_requisicao_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.requisicoes_itens
    ADD CONSTRAINT requisicoes_itens_requisicao_id_fkey FOREIGN KEY (requisicao_id) REFERENCES public.requisicoes(id) ON DELETE CASCADE;


--
-- TOC entry 3554 (class 2606 OID 16646)
-- Name: requisicoes requisicoes_solicitante_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.requisicoes
    ADD CONSTRAINT requisicoes_solicitante_id_fkey FOREIGN KEY (solicitante_id) REFERENCES public.usuarios(id);


--
-- TOC entry 3547 (class 2606 OID 16591)
-- Name: saldo_estoque saldo_estoque_almoxarifado_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.saldo_estoque
    ADD CONSTRAINT saldo_estoque_almoxarifado_id_fkey FOREIGN KEY (almoxarifado_id) REFERENCES public.almoxarifados(id);


--
-- TOC entry 3548 (class 2606 OID 16596)
-- Name: saldo_estoque saldo_estoque_lote_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.saldo_estoque
    ADD CONSTRAINT saldo_estoque_lote_id_fkey FOREIGN KEY (lote_id) REFERENCES public.lotes(id);


--
-- TOC entry 3549 (class 2606 OID 16586)
-- Name: saldo_estoque saldo_estoque_produto_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.saldo_estoque
    ADD CONSTRAINT saldo_estoque_produto_id_fkey FOREIGN KEY (produto_id) REFERENCES public.produtos(id);


--
-- TOC entry 3531 (class 2606 OID 16831)
-- Name: usuarios usuarios_departamento_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.usuarios
    ADD CONSTRAINT usuarios_departamento_id_fkey FOREIGN KEY (departamento_id) REFERENCES public.departamentos(id);


-- Completed on 2026-12-03 09:22:36 -04

--
-- PostgreSQL database dump complete
--

\unrestrict MxouHE25wcuIp4NrxUoaJfek5f1WU2me8edzVNk13wwlgYnUi5dwDmscYI603Ue

--
-- Database "gicod" dump
--

--
-- PostgreSQL database dump
--

\restrict rGEa9iR6tTc3ZUZDcoSWy6ycPkODYTqOaTaQVbxUmlEm3wbc0veuGrepMXaQbpz

-- Dumped from database version 16.15 (Ubuntu 16.15-0ubuntu0.24.04.1)
-- Dumped by pg_dump version 16.15 (Ubuntu 16.15-0ubuntu0.24.04.1)

-- Started on 2026-12-03 09:22:36 -04

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- TOC entry 3668 (class 1262 OID 17203)
-- Name: gicod; Type: DATABASE; Schema: -; Owner: postgres
--

CREATE DATABASE gicod WITH TEMPLATE = template0 ENCODING = 'UTF8' LOCALE_PROVIDER = libc LOCALE = 'pt_BR.UTF-8';


ALTER DATABASE gicod OWNER TO postgres;

\unrestrict rGEa9iR6tTc3ZUZDcoSWy6ycPkODYTqOaTaQVbxUmlEm3wbc0veuGrepMXaQbpz
\connect gicod
\restrict rGEa9iR6tTc3ZUZDcoSWy6ycPkODYTqOaTaQVbxUmlEm3wbc0veuGrepMXaQbpz

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- TOC entry 4 (class 3079 OID 17461)
-- Name: pg_trgm; Type: EXTENSION; Schema: -; Owner: -
--

CREATE EXTENSION IF NOT EXISTS pg_trgm WITH SCHEMA public;


--
-- TOC entry 3669 (class 0 OID 0)
-- Dependencies: 4
-- Name: EXTENSION pg_trgm; Type: COMMENT; Schema: -; Owner: 
--

COMMENT ON EXTENSION pg_trgm IS 'text similarity measurement and index searching based on trigrams';


--
-- TOC entry 2 (class 3079 OID 17417)
-- Name: pgcrypto; Type: EXTENSION; Schema: -; Owner: -
--

CREATE EXTENSION IF NOT EXISTS pgcrypto WITH SCHEMA public;


--
-- TOC entry 3670 (class 0 OID 0)
-- Dependencies: 2
-- Name: EXTENSION pgcrypto; Type: COMMENT; Schema: -; Owner: 
--

COMMENT ON EXTENSION pgcrypto IS 'cryptographic functions';


--
-- TOC entry 3 (class 3079 OID 17454)
-- Name: unaccent; Type: EXTENSION; Schema: -; Owner: -
--

CREATE EXTENSION IF NOT EXISTS unaccent WITH SCHEMA public;


--
-- TOC entry 3671 (class 0 OID 0)
-- Dependencies: 3
-- Name: EXTENSION unaccent; Type: COMMENT; Schema: -; Owner: 
--

COMMENT ON EXTENSION unaccent IS 'text search dictionary that removes accents';


--
-- TOC entry 299 (class 1255 OID 17415)
-- Name: recalc_totais_comanda(); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.recalc_totais_comanda() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
  v_id UUID := COALESCE(NEW.comanda_id, OLD.comanda_id);
BEGIN
  UPDATE comandas c SET
    subtotal = COALESCE((
      SELECT SUM(total) FROM comanda_itens
      WHERE comanda_id = v_id AND status <> 'cancelado'
    ), 0),
    total = COALESCE((
      SELECT SUM(total) FROM comanda_itens
      WHERE comanda_id = v_id AND status <> 'cancelado'
    ), 0) - c.desconto + c.taxa_servico,
    atualizado_em = now()
  WHERE c.id = v_id;
  RETURN NULL;
END; $$;


ALTER FUNCTION public.recalc_totais_comanda() OWNER TO postgres;

--
-- TOC entry 244 (class 1255 OID 17413)
-- Name: set_atualizado_em(); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.set_atualizado_em() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
  NEW.atualizado_em := now();
  RETURN NEW;
END; $$;


ALTER FUNCTION public.set_atualizado_em() OWNER TO postgres;

--
-- TOC entry 296 (class 1255 OID 17542)
-- Name: tg_set_atualizado_em(); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.tg_set_atualizado_em() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
  NEW.atualizado_em := now();
  RETURN NEW;
END $$;


ALTER FUNCTION public.tg_set_atualizado_em() OWNER TO postgres;

SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- TOC entry 219 (class 1259 OID 17277)
-- Name: categorias; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.categorias (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    estabelecimento_id uuid NOT NULL,
    nome character varying(100) NOT NULL,
    ordem integer DEFAULT 0 NOT NULL,
    ativo boolean DEFAULT true NOT NULL
);


ALTER TABLE public.categorias OWNER TO postgres;

--
-- TOC entry 218 (class 1259 OID 17247)
-- Name: clientes; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.clientes (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    estabelecimento_id uuid NOT NULL,
    nome character varying(150) NOT NULL,
    telefone character varying(20),
    cpf character varying(14),
    email character varying(150),
    data_nascimento date,
    pontos_fidelidade integer DEFAULT 0 NOT NULL,
    criado_em timestamp with time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.clientes OWNER TO postgres;

--
-- TOC entry 223 (class 1259 OID 17356)
-- Name: comanda_itens; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.comanda_itens (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    comanda_id uuid NOT NULL,
    produto_id uuid NOT NULL,
    quantidade numeric(10,3) DEFAULT 1 NOT NULL,
    preco_unitario numeric(10,2) NOT NULL,
    desconto numeric(10,2) DEFAULT 0 NOT NULL,
    total numeric(10,2) GENERATED ALWAYS AS (((quantidade * preco_unitario) - desconto)) STORED,
    status character varying(20) DEFAULT 'pendente'::character varying NOT NULL,
    observacao text,
    criado_por uuid,
    criado_em timestamp with time zone DEFAULT now() NOT NULL,
    atualizado_em timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT comanda_itens_preco_unitario_check CHECK ((preco_unitario >= (0)::numeric)),
    CONSTRAINT comanda_itens_quantidade_check CHECK ((quantidade > (0)::numeric)),
    CONSTRAINT comanda_itens_status_check CHECK (((status)::text = ANY ((ARRAY['pendente'::character varying, 'em_preparo'::character varying, 'pronto'::character varying, 'entregue'::character varying, 'cancelado'::character varying])::text[])))
);


ALTER TABLE public.comanda_itens OWNER TO postgres;

--
-- TOC entry 222 (class 1259 OID 17315)
-- Name: comandas; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.comandas (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    numero bigint NOT NULL,
    estabelecimento_id uuid NOT NULL,
    mesa_id uuid,
    cliente_id uuid,
    usuario_abertura_id uuid NOT NULL,
    usuario_fechamento_id uuid,
    status character varying(25) DEFAULT 'aberta'::character varying NOT NULL,
    subtotal numeric(10,2) DEFAULT 0 NOT NULL,
    desconto numeric(10,2) DEFAULT 0 NOT NULL,
    taxa_servico numeric(10,2) DEFAULT 0 NOT NULL,
    total numeric(10,2) DEFAULT 0 NOT NULL,
    observacao text,
    aberta_em timestamp with time zone DEFAULT now() NOT NULL,
    fechada_em timestamp with time zone,
    atualizado_em timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT comandas_status_check CHECK (((status)::text = ANY ((ARRAY['aberta'::character varying, 'aguardando_pagamento'::character varying, 'fechada'::character varying, 'cancelada'::character varying])::text[])))
);


ALTER TABLE public.comandas OWNER TO postgres;

--
-- TOC entry 221 (class 1259 OID 17314)
-- Name: comandas_numero_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

ALTER TABLE public.comandas ALTER COLUMN numero ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.comandas_numero_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 225 (class 1259 OID 17543)
-- Name: estabelecimentos; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.estabelecimentos (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    nome character varying(150) NOT NULL,
    cnpj character varying(18),
    telefone character varying(20),
    email character varying(150),
    endereco text,
    ativo boolean DEFAULT true NOT NULL,
    criado_em timestamp with time zone DEFAULT now() NOT NULL,
    atualizado_em timestamp with time zone DEFAULT now() NOT NULL,
    excluido_em timestamp with time zone
);


ALTER TABLE public.estabelecimentos OWNER TO postgres;

--
-- TOC entry 227 (class 1259 OID 17578)
-- Name: mesas; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.mesas (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    estabelecimento_id uuid NOT NULL,
    numero character varying(10) NOT NULL,
    descricao character varying(100),
    capacidade smallint,
    status character varying(15) DEFAULT 'livre'::character varying NOT NULL,
    criado_em timestamp with time zone DEFAULT now() NOT NULL,
    atualizado_em timestamp with time zone DEFAULT now() NOT NULL,
    excluido_em timestamp with time zone,
    CONSTRAINT mesas_capacidade_check CHECK ((capacidade > 0)),
    CONSTRAINT mesas_status_check CHECK (((status)::text = ANY ((ARRAY['livre'::character varying, 'ocupada'::character varying, 'reservada'::character varying, 'inativa'::character varying])::text[])))
);


ALTER TABLE public.mesas OWNER TO postgres;

--
-- TOC entry 224 (class 1259 OID 17388)
-- Name: pagamentos; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.pagamentos (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    comanda_id uuid NOT NULL,
    forma_pagamento character varying(20) NOT NULL,
    valor numeric(10,2) NOT NULL,
    troco numeric(10,2) DEFAULT 0 NOT NULL,
    autorizacao character varying(100),
    registrado_por uuid,
    criado_em timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT pagamentos_forma_pagamento_check CHECK (((forma_pagamento)::text = ANY ((ARRAY['dinheiro'::character varying, 'credito'::character varying, 'debito'::character varying, 'pix'::character varying, 'voucher'::character varying, 'outro'::character varying])::text[]))),
    CONSTRAINT pagamentos_valor_check CHECK ((valor > (0)::numeric))
);


ALTER TABLE public.pagamentos OWNER TO postgres;

--
-- TOC entry 220 (class 1259 OID 17292)
-- Name: produtos; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.produtos (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    estabelecimento_id uuid NOT NULL,
    categoria_id uuid,
    nome character varying(150) NOT NULL,
    descricao text,
    preco numeric(10,2) NOT NULL,
    controla_estoque boolean DEFAULT false NOT NULL,
    estoque_atual numeric(12,3),
    ativo boolean DEFAULT true NOT NULL,
    criado_em timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT produtos_preco_check CHECK ((preco >= (0)::numeric))
);


ALTER TABLE public.produtos OWNER TO postgres;

--
-- TOC entry 226 (class 1259 OID 17557)
-- Name: usuarios; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.usuarios (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    estabelecimento_id uuid NOT NULL,
    nome character varying(150) NOT NULL,
    email character varying(150) NOT NULL,
    senha_hash character varying(255) NOT NULL,
    perfil character varying(20) DEFAULT 'garcom'::character varying NOT NULL,
    ativo boolean DEFAULT true NOT NULL,
    criado_em timestamp with time zone DEFAULT now() NOT NULL,
    atualizado_em timestamp with time zone DEFAULT now() NOT NULL,
    excluido_em timestamp with time zone,
    CONSTRAINT usuarios_perfil_check CHECK (((perfil)::text = ANY ((ARRAY['admin'::character varying, 'gerente'::character varying, 'garcom'::character varying, 'caixa'::character varying, 'cozinha'::character varying])::text[])))
);


ALTER TABLE public.usuarios OWNER TO postgres;

--
-- TOC entry 3654 (class 0 OID 17277)
-- Dependencies: 219
-- Data for Name: categorias; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.categorias (id, estabelecimento_id, nome, ordem, ativo) FROM stdin;
\.


--
-- TOC entry 3653 (class 0 OID 17247)
-- Dependencies: 218
-- Data for Name: clientes; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.clientes (id, estabelecimento_id, nome, telefone, cpf, email, data_nascimento, pontos_fidelidade, criado_em) FROM stdin;
\.


--
-- TOC entry 3658 (class 0 OID 17356)
-- Dependencies: 223
-- Data for Name: comanda_itens; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.comanda_itens (id, comanda_id, produto_id, quantidade, preco_unitario, desconto, status, observacao, criado_por, criado_em, atualizado_em) FROM stdin;
\.


--
-- TOC entry 3657 (class 0 OID 17315)
-- Dependencies: 222
-- Data for Name: comandas; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.comandas (id, numero, estabelecimento_id, mesa_id, cliente_id, usuario_abertura_id, usuario_fechamento_id, status, subtotal, desconto, taxa_servico, total, observacao, aberta_em, fechada_em, atualizado_em) FROM stdin;
\.


--
-- TOC entry 3660 (class 0 OID 17543)
-- Dependencies: 225
-- Data for Name: estabelecimentos; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.estabelecimentos (id, nome, cnpj, telefone, email, endereco, ativo, criado_em, atualizado_em, excluido_em) FROM stdin;
d2e7492d-c3eb-49d9-b233-cfa380e3e5ea	Bar do Zé	12.345.678/0001-90	(11) 99999-0000	\N	\N	t	2026-11-30 15:24:13.112734-04	2026-11-30 15:24:13.112734-04	\N
\.


--
-- TOC entry 3662 (class 0 OID 17578)
-- Dependencies: 227
-- Data for Name: mesas; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.mesas (id, estabelecimento_id, numero, descricao, capacidade, status, criado_em, atualizado_em, excluido_em) FROM stdin;
83b6c1fd-7217-4b71-bbcc-408d54d46068	d2e7492d-c3eb-49d9-b233-cfa380e3e5ea	1	\N	4	livre	2026-11-30 15:25:19.19241-04	2026-11-30 15:25:19.19241-04	\N
7cb922ed-c1e6-432c-b6f7-0011a5e1241a	d2e7492d-c3eb-49d9-b233-cfa380e3e5ea	2	\N	4	livre	2026-11-30 15:25:19.19241-04	2026-11-30 15:25:19.19241-04	\N
9a00cb44-c2bf-4071-bae2-a569c2c1ef1b	d2e7492d-c3eb-49d9-b233-cfa380e3e5ea	VIP	\N	8	livre	2026-11-30 15:25:19.19241-04	2026-11-30 15:25:19.19241-04	\N
\.


--
-- TOC entry 3659 (class 0 OID 17388)
-- Dependencies: 224
-- Data for Name: pagamentos; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.pagamentos (id, comanda_id, forma_pagamento, valor, troco, autorizacao, registrado_por, criado_em) FROM stdin;
\.


--
-- TOC entry 3655 (class 0 OID 17292)
-- Dependencies: 220
-- Data for Name: produtos; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.produtos (id, estabelecimento_id, categoria_id, nome, descricao, preco, controla_estoque, estoque_atual, ativo, criado_em) FROM stdin;
\.


--
-- TOC entry 3661 (class 0 OID 17557)
-- Dependencies: 226
-- Data for Name: usuarios; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.usuarios (id, estabelecimento_id, nome, email, senha_hash, perfil, ativo, criado_em, atualizado_em, excluido_em) FROM stdin;
bee545bd-e6d1-42e5-97fc-320ff099332d	d2e7492d-c3eb-49d9-b233-cfa380e3e5ea	Zé Admin	ze@bar.com	hash_fake	admin	t	2026-11-30 15:24:54.184599-04	2026-11-30 15:24:54.184599-04	\N
33a69789-10a7-45bc-a317-64249eec08a0	d2e7492d-c3eb-49d9-b233-cfa380e3e5ea	Maria Caixa	maria@bar.com	hash_fake	caixa	t	2026-11-30 15:24:54.184599-04	2026-11-30 15:24:54.184599-04	\N
d2c642a5-fa50-40a8-bcd3-093db8f1d344	d2e7492d-c3eb-49d9-b233-cfa380e3e5ea	João Garçom	joao@bar.com	hash_fake	garcom	t	2026-11-30 15:24:54.184599-04	2026-11-30 15:24:54.184599-04	\N
\.


--
-- TOC entry 3672 (class 0 OID 0)
-- Dependencies: 221
-- Name: comandas_numero_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.comandas_numero_seq', 1, false);


--
-- TOC entry 3471 (class 2606 OID 17286)
-- Name: categorias categorias_estabelecimento_id_nome_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.categorias
    ADD CONSTRAINT categorias_estabelecimento_id_nome_key UNIQUE (estabelecimento_id, nome);


--
-- TOC entry 3473 (class 2606 OID 17284)
-- Name: categorias categorias_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.categorias
    ADD CONSTRAINT categorias_pkey PRIMARY KEY (id);


--
-- TOC entry 3467 (class 2606 OID 17256)
-- Name: clientes clientes_estabelecimento_id_cpf_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.clientes
    ADD CONSTRAINT clientes_estabelecimento_id_cpf_key UNIQUE (estabelecimento_id, cpf);


--
-- TOC entry 3469 (class 2606 OID 17254)
-- Name: clientes clientes_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.clientes
    ADD CONSTRAINT clientes_pkey PRIMARY KEY (id);


--
-- TOC entry 3482 (class 2606 OID 17372)
-- Name: comanda_itens comanda_itens_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.comanda_itens
    ADD CONSTRAINT comanda_itens_pkey PRIMARY KEY (id);


--
-- TOC entry 3478 (class 2606 OID 17330)
-- Name: comandas comandas_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.comandas
    ADD CONSTRAINT comandas_pkey PRIMARY KEY (id);


--
-- TOC entry 3488 (class 2606 OID 17553)
-- Name: estabelecimentos estabelecimentos_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.estabelecimentos
    ADD CONSTRAINT estabelecimentos_pkey PRIMARY KEY (id);


--
-- TOC entry 3496 (class 2606 OID 17588)
-- Name: mesas mesas_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.mesas
    ADD CONSTRAINT mesas_pkey PRIMARY KEY (id);


--
-- TOC entry 3486 (class 2606 OID 17397)
-- Name: pagamentos pagamentos_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.pagamentos
    ADD CONSTRAINT pagamentos_pkey PRIMARY KEY (id);


--
-- TOC entry 3476 (class 2606 OID 17303)
-- Name: produtos produtos_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.produtos
    ADD CONSTRAINT produtos_pkey PRIMARY KEY (id);


--
-- TOC entry 3493 (class 2606 OID 17569)
-- Name: usuarios usuarios_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.usuarios
    ADD CONSTRAINT usuarios_pkey PRIMARY KEY (id);


--
-- TOC entry 3483 (class 1259 OID 17410)
-- Name: idx_comanda_itens_comanda; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_comanda_itens_comanda ON public.comanda_itens USING btree (comanda_id);


--
-- TOC entry 3479 (class 1259 OID 17408)
-- Name: idx_comandas_estab_status; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_comandas_estab_status ON public.comandas USING btree (estabelecimento_id, status);


--
-- TOC entry 3480 (class 1259 OID 17409)
-- Name: idx_comandas_mesa_abertas; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_comandas_mesa_abertas ON public.comandas USING btree (mesa_id) WHERE ((status)::text = ANY ((ARRAY['aberta'::character varying, 'aguardando_pagamento'::character varying])::text[]));


--
-- TOC entry 3494 (class 1259 OID 17595)
-- Name: idx_mesas_estab_status; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_mesas_estab_status ON public.mesas USING btree (estabelecimento_id, status) WHERE (excluido_em IS NULL);


--
-- TOC entry 3484 (class 1259 OID 17412)
-- Name: idx_pagamentos_comanda; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_pagamentos_comanda ON public.pagamentos USING btree (comanda_id);


--
-- TOC entry 3474 (class 1259 OID 17411)
-- Name: idx_produtos_estab; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_produtos_estab ON public.produtos USING btree (estabelecimento_id);


--
-- TOC entry 3490 (class 1259 OID 17576)
-- Name: idx_usuarios_estab; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_usuarios_estab ON public.usuarios USING btree (estabelecimento_id) WHERE (excluido_em IS NULL);


--
-- TOC entry 3489 (class 1259 OID 17554)
-- Name: uq_estabelecimentos_cnpj; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX uq_estabelecimentos_cnpj ON public.estabelecimentos USING btree (cnpj) WHERE ((excluido_em IS NULL) AND (cnpj IS NOT NULL));


--
-- TOC entry 3497 (class 1259 OID 17594)
-- Name: uq_mesas_numero_por_estab; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX uq_mesas_numero_por_estab ON public.mesas USING btree (estabelecimento_id, numero) WHERE (excluido_em IS NULL);


--
-- TOC entry 3491 (class 1259 OID 17575)
-- Name: uq_usuarios_email_por_estab; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX uq_usuarios_email_por_estab ON public.usuarios USING btree (estabelecimento_id, email) WHERE (excluido_em IS NULL);


--
-- TOC entry 3505 (class 2620 OID 17414)
-- Name: comandas trg_comandas_upd; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER trg_comandas_upd BEFORE UPDATE ON public.comandas FOR EACH ROW EXECUTE FUNCTION public.set_atualizado_em();


--
-- TOC entry 3507 (class 2620 OID 17555)
-- Name: estabelecimentos trg_estabelecimentos_upd; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER trg_estabelecimentos_upd BEFORE UPDATE ON public.estabelecimentos FOR EACH ROW EXECUTE FUNCTION public.tg_set_atualizado_em();


--
-- TOC entry 3506 (class 2620 OID 17416)
-- Name: comanda_itens trg_itens_recalc; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER trg_itens_recalc AFTER INSERT OR DELETE OR UPDATE ON public.comanda_itens FOR EACH ROW EXECUTE FUNCTION public.recalc_totais_comanda();


--
-- TOC entry 3509 (class 2620 OID 17596)
-- Name: mesas trg_mesas_upd; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER trg_mesas_upd BEFORE UPDATE ON public.mesas FOR EACH ROW EXECUTE FUNCTION public.tg_set_atualizado_em();


--
-- TOC entry 3508 (class 2620 OID 17577)
-- Name: usuarios trg_usuarios_upd; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER trg_usuarios_upd BEFORE UPDATE ON public.usuarios FOR EACH ROW EXECUTE FUNCTION public.tg_set_atualizado_em();


--
-- TOC entry 3500 (class 2606 OID 17373)
-- Name: comanda_itens comanda_itens_comanda_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.comanda_itens
    ADD CONSTRAINT comanda_itens_comanda_id_fkey FOREIGN KEY (comanda_id) REFERENCES public.comandas(id) ON DELETE CASCADE;


--
-- TOC entry 3501 (class 2606 OID 17378)
-- Name: comanda_itens comanda_itens_produto_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.comanda_itens
    ADD CONSTRAINT comanda_itens_produto_id_fkey FOREIGN KEY (produto_id) REFERENCES public.produtos(id);


--
-- TOC entry 3499 (class 2606 OID 17341)
-- Name: comandas comandas_cliente_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.comandas
    ADD CONSTRAINT comandas_cliente_id_fkey FOREIGN KEY (cliente_id) REFERENCES public.clientes(id) ON DELETE SET NULL;


--
-- TOC entry 3504 (class 2606 OID 17589)
-- Name: mesas mesas_estabelecimento_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.mesas
    ADD CONSTRAINT mesas_estabelecimento_id_fkey FOREIGN KEY (estabelecimento_id) REFERENCES public.estabelecimentos(id) ON DELETE CASCADE;


--
-- TOC entry 3502 (class 2606 OID 17398)
-- Name: pagamentos pagamentos_comanda_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.pagamentos
    ADD CONSTRAINT pagamentos_comanda_id_fkey FOREIGN KEY (comanda_id) REFERENCES public.comandas(id) ON DELETE CASCADE;


--
-- TOC entry 3498 (class 2606 OID 17309)
-- Name: produtos produtos_categoria_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.produtos
    ADD CONSTRAINT produtos_categoria_id_fkey FOREIGN KEY (categoria_id) REFERENCES public.categorias(id) ON DELETE SET NULL;


--
-- TOC entry 3503 (class 2606 OID 17570)
-- Name: usuarios usuarios_estabelecimento_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.usuarios
    ADD CONSTRAINT usuarios_estabelecimento_id_fkey FOREIGN KEY (estabelecimento_id) REFERENCES public.estabelecimentos(id) ON DELETE CASCADE;


-- Completed on 2026-12-03 09:22:36 -04

--
-- PostgreSQL database dump complete
--

\unrestrict rGEa9iR6tTc3ZUZDcoSWy6ycPkODYTqOaTaQVbxUmlEm3wbc0veuGrepMXaQbpz

--
-- Database "gicod_dev" dump
--

--
-- PostgreSQL database dump
--

\restrict RxTLvIlFpUCGjENHL27S4VJ2lhmiZfP8U9Rcnumpfi9u6bo5SZYRkGDsv7htt5N

-- Dumped from database version 16.15 (Ubuntu 16.15-0ubuntu0.24.04.1)
-- Dumped by pg_dump version 16.15 (Ubuntu 16.15-0ubuntu0.24.04.1)

-- Started on 2026-12-03 09:22:36 -04

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- TOC entry 3840 (class 1262 OID 17597)
-- Name: gicod_dev; Type: DATABASE; Schema: -; Owner: postgres
--

CREATE DATABASE gicod_dev WITH TEMPLATE = template0 ENCODING = 'UTF8' LOCALE_PROVIDER = libc LOCALE = 'pt_BR.UTF-8';


ALTER DATABASE gicod_dev OWNER TO postgres;

\unrestrict RxTLvIlFpUCGjENHL27S4VJ2lhmiZfP8U9Rcnumpfi9u6bo5SZYRkGDsv7htt5N
\connect gicod_dev
\restrict RxTLvIlFpUCGjENHL27S4VJ2lhmiZfP8U9Rcnumpfi9u6bo5SZYRkGDsv7htt5N

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- TOC entry 3 (class 3079 OID 17605)
-- Name: pg_trgm; Type: EXTENSION; Schema: -; Owner: -
--

CREATE EXTENSION IF NOT EXISTS pg_trgm WITH SCHEMA public;


--
-- TOC entry 3841 (class 0 OID 0)
-- Dependencies: 3
-- Name: EXTENSION pg_trgm; Type: COMMENT; Schema: -; Owner: 
--

COMMENT ON EXTENSION pg_trgm IS 'text similarity measurement and index searching based on trigrams';


--
-- TOC entry 2 (class 3079 OID 17598)
-- Name: unaccent; Type: EXTENSION; Schema: -; Owner: -
--

CREATE EXTENSION IF NOT EXISTS unaccent WITH SCHEMA public;


--
-- TOC entry 3842 (class 0 OID 0)
-- Dependencies: 2
-- Name: EXTENSION unaccent; Type: COMMENT; Schema: -; Owner: 
--

COMMENT ON EXTENSION unaccent IS 'text search dictionary that removes accents';


--
-- TOC entry 307 (class 1255 OID 18047)
-- Name: fn_recalc_comanda(bigint); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.fn_recalc_comanda(p_comanda_id bigint) RETURNS void
    LANGUAGE plpgsql
    AS $$
DECLARE v_subtotal NUMERIC(10,2); v_desc NUMERIC(10,2); v_taxa NUMERIC(10,2);
BEGIN
  SELECT COALESCE(SUM(total), 0) INTO v_subtotal FROM comanda_itens WHERE comanda_id = p_comanda_id AND status <> 'cancelado' AND excluido_em IS NULL;
  SELECT desconto, taxa_servico INTO v_desc, v_taxa FROM comandas WHERE id = p_comanda_id;
  UPDATE comandas SET subtotal = v_subtotal, total = v_subtotal - v_desc + v_taxa WHERE id = p_comanda_id;
END $$;


ALTER FUNCTION public.fn_recalc_comanda(p_comanda_id bigint) OWNER TO postgres;

--
-- TOC entry 306 (class 1255 OID 18042)
-- Name: fn_recalc_item(bigint); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.fn_recalc_item(p_item_id bigint) RETURNS void
    LANGUAGE plpgsql
    AS $$
DECLARE v_total NUMERIC(10,2);
BEGIN
  SELECT (ci.quantidade * ci.preco_unitario) - ci.desconto + COALESCE((SELECT SUM(cic.preco_adicional) FROM comanda_item_complementos cic WHERE cic.comanda_item_id = ci.id), 0)
  INTO v_total FROM comanda_itens ci WHERE ci.id = p_item_id;
  UPDATE comanda_itens SET total = COALESCE(v_total, 0) WHERE id = p_item_id;
END $$;


ALTER FUNCTION public.fn_recalc_item(p_item_id bigint) OWNER TO postgres;

--
-- TOC entry 305 (class 1255 OID 18132)
-- Name: fn_transferir_comanda_mesa(bigint, bigint, bigint, text); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.fn_transferir_comanda_mesa(p_comanda_id bigint, p_nova_mesa_id bigint, p_usuario_id bigint, p_motivo text) RETURNS void
    LANGUAGE plpgsql
    AS $$
DECLARE
  v_mesa_antiga BIGINT;
BEGIN
  SELECT mesa_id INTO v_mesa_antiga FROM comandas WHERE id = p_comanda_id;

  -- Atualiza a mesa da comanda
  UPDATE comandas SET mesa_id = p_nova_mesa_id WHERE id = p_comanda_id;

  -- Registra auditoria
  INSERT INTO eventos_comanda (comanda_id, usuario_id, tipo_evento, detalhes)
  VALUES (p_comanda_id, p_usuario_id, 'transferencia_mesa', 
          jsonb_build_object(
            'mesa_antiga', v_mesa_antiga, 
            'mesa_nova', p_nova_mesa_id, 
            'motivo', p_motivo
          ));
END $$;


ALTER FUNCTION public.fn_transferir_comanda_mesa(p_comanda_id bigint, p_nova_mesa_id bigint, p_usuario_id bigint, p_motivo text) OWNER TO postgres;

--
-- TOC entry 304 (class 1255 OID 18131)
-- Name: fn_transferir_item(bigint, bigint, bigint, text); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.fn_transferir_item(p_item_id bigint, p_nova_comanda_id bigint, p_usuario_id bigint, p_motivo text) RETURNS void
    LANGUAGE plpgsql
    AS $$
DECLARE
  v_comanda_antiga BIGINT;
BEGIN
  -- Descobre de onde o item está saindo
  SELECT comanda_id INTO v_comanda_antiga FROM comanda_itens WHERE id = p_item_id;

  -- Move o item
  UPDATE comanda_itens SET comanda_id = p_nova_comanda_id WHERE id = p_item_id;

  -- Registra a auditoria na comanda de origem
  INSERT INTO eventos_comanda (comanda_id, usuario_id, tipo_evento, detalhes)
  VALUES (v_comanda_antiga, p_usuario_id, 'transferencia_item', 
          jsonb_build_object(
            'item_id', p_item_id, 
            'destino', p_nova_comanda_id, 
            'motivo', p_motivo
          ));
          
  -- (Os triggers da Fase 3 já recalcularam os totais das duas comandas!)
END $$;


ALTER FUNCTION public.fn_transferir_item(p_item_id bigint, p_nova_comanda_id bigint, p_usuario_id bigint, p_motivo text) OWNER TO postgres;

--
-- TOC entry 311 (class 1255 OID 18194)
-- Name: tg_descontar_estoque_item(); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.tg_descontar_estoque_item() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
  v_controla BOOLEAN;
BEGIN
  SELECT controla_estoque INTO v_controla FROM produtos WHERE id = NEW.produto_id;
  
  IF v_controla = true THEN
    UPDATE produtos SET estoque_atual = estoque_atual - NEW.quantidade WHERE id = NEW.produto_id;
  END IF;
  
  RETURN NEW;
END $$;


ALTER FUNCTION public.tg_descontar_estoque_item() OWNER TO postgres;

--
-- TOC entry 312 (class 1255 OID 18196)
-- Name: tg_devolver_estoque_item(); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.tg_devolver_estoque_item() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
  v_controla BOOLEAN;
BEGIN
  -- Só devolve se o status mudou para 'cancelado' (e antes não era)
  IF NEW.status = 'cancelado' AND OLD.status != 'cancelado' THEN
    SELECT controla_estoque INTO v_controla FROM produtos WHERE id = NEW.produto_id;
    
    IF v_controla = true THEN
      UPDATE produtos SET estoque_atual = estoque_atual + NEW.quantidade WHERE id = NEW.produto_id;
    END IF;
  END IF;
  
  RETURN NEW;
END $$;


ALTER FUNCTION public.tg_devolver_estoque_item() OWNER TO postgres;

--
-- TOC entry 303 (class 1255 OID 18092)
-- Name: tg_fechar_comanda_auto(); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.tg_fechar_comanda_auto() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
  v_total     NUMERIC(10,2);
  v_status    VARCHAR(25);
  v_pago      NUMERIC(10,2);
BEGIN
  SELECT total, status INTO v_total, v_status
  FROM comandas WHERE id = NEW.comanda_id;

  IF v_status NOT IN ('aberta','aguardando_pagamento') THEN
    RETURN NEW;  -- já fechada/cancelada
  END IF;

  SELECT COALESCE(SUM(valor), 0) INTO v_pago
  FROM pagamentos
  WHERE comanda_id = NEW.comanda_id AND status = 'confirmado';

  IF v_pago >= v_total THEN
    UPDATE comandas
       SET status                = 'fechada',
           fechada_em            = now(),
           usuario_fechamento_id = NEW.registrado_por
     WHERE id = NEW.comanda_id;
  END IF;

  RETURN NEW;
END $$;


ALTER FUNCTION public.tg_fechar_comanda_auto() OWNER TO postgres;

--
-- TOC entry 309 (class 1255 OID 18186)
-- Name: tg_finalizar_itens_ao_fechar_comanda(); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.tg_finalizar_itens_ao_fechar_comanda() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
  -- Se a comanda acabou de ser fechada ou cancelada
  IF NEW.status IN ('fechada', 'cancelada') AND OLD.status NOT IN ('fechada', 'cancelada') THEN
    
    UPDATE comanda_itens 
    SET status = CASE WHEN NEW.status = 'cancelada' THEN 'cancelado' ELSE 'entregue' END,
        entregue_em = CASE WHEN NEW.status = 'fechada' THEN now() ELSE NULL END,
        cancelado_em = CASE WHEN NEW.status = 'cancelada' THEN now() ELSE NULL END
    WHERE comanda_id = NEW.id 
      AND status IN ('pendente', 'em_preparo', 'pronto');
      
  END IF;
  RETURN NEW;
END $$;


ALTER FUNCTION public.tg_finalizar_itens_ao_fechar_comanda() OWNER TO postgres;

--
-- TOC entry 285 (class 1255 OID 18040)
-- Name: tg_gerar_numero_comanda(); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.tg_gerar_numero_comanda() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
  v_num BIGINT;
BEGIN
  INSERT INTO comanda_contadores (estabelecimento_id, ultimo_numero)
  VALUES (NEW.estabelecimento_id, 1)
  ON CONFLICT (estabelecimento_id)
  DO UPDATE SET ultimo_numero = comanda_contadores.ultimo_numero + 1
  RETURNING ultimo_numero INTO v_num;

  NEW.numero := v_num;
  RETURN NEW;
END $$;


ALTER FUNCTION public.tg_gerar_numero_comanda() OWNER TO postgres;

--
-- TOC entry 300 (class 1255 OID 18054)
-- Name: tg_item_somente_comanda_aberta(); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.tg_item_somente_comanda_aberta() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
  v_status VARCHAR(25);
BEGIN
  SELECT status INTO v_status FROM comandas WHERE id = NEW.comanda_id;
  IF v_status NOT IN ('aberta') THEN
    RAISE EXCEPTION 'Comanda % não aceita novos itens (status=%)',
      NEW.comanda_id, v_status;
  END IF;
  RETURN NEW;
END $$;


ALTER FUNCTION public.tg_item_somente_comanda_aberta() OWNER TO postgres;

--
-- TOC entry 293 (class 1255 OID 18052)
-- Name: tg_mesa_por_comanda(); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.tg_mesa_por_comanda() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
  -- Abertura → mesa ocupada
  IF TG_OP = 'INSERT'
     AND NEW.mesa_id IS NOT NULL
     AND NEW.status IN ('aberta','aguardando_pagamento') THEN
    UPDATE mesas SET status = 'ocupada'
     WHERE id = NEW.mesa_id AND status = 'livre';
  END IF;

  -- Fechamento/cancelamento → mesa livre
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


ALTER FUNCTION public.tg_mesa_por_comanda() OWNER TO postgres;

--
-- TOC entry 288 (class 1255 OID 18050)
-- Name: tg_recalc_comanda_self(); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.tg_recalc_comanda_self() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
  PERFORM fn_recalc_comanda(NEW.id);
  RETURN NEW;
END $$;


ALTER FUNCTION public.tg_recalc_comanda_self() OWNER TO postgres;

--
-- TOC entry 308 (class 1255 OID 18048)
-- Name: tg_recalc_comanda_via_item(); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.tg_recalc_comanda_via_item() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN PERFORM fn_recalc_comanda(COALESCE(NEW.comanda_id, OLD.comanda_id)); RETURN NULL; END $$;


ALTER FUNCTION public.tg_recalc_comanda_via_item() OWNER TO postgres;

--
-- TOC entry 286 (class 1255 OID 18043)
-- Name: tg_recalc_item_self(); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.tg_recalc_item_self() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN PERFORM fn_recalc_item(NEW.id); RETURN NEW; END $$;


ALTER FUNCTION public.tg_recalc_item_self() OWNER TO postgres;

--
-- TOC entry 287 (class 1255 OID 18045)
-- Name: tg_recalc_item_via_compl(); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.tg_recalc_item_via_compl() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
  PERFORM fn_recalc_item(COALESCE(NEW.comanda_item_id, OLD.comanda_item_id));
  RETURN NULL;
END $$;


ALTER FUNCTION public.tg_recalc_item_via_compl() OWNER TO postgres;

--
-- TOC entry 284 (class 1255 OID 17686)
-- Name: tg_set_atualizado_em(); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.tg_set_atualizado_em() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
  NEW.atualizado_em := now();
  RETURN NEW;
END $$;


ALTER FUNCTION public.tg_set_atualizado_em() OWNER TO postgres;

--
-- TOC entry 310 (class 1255 OID 18192)
-- Name: tg_validar_estoque_item(); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.tg_validar_estoque_item() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
  v_controla BOOLEAN;
  v_estoque NUMERIC(12,3);
  v_nome VARCHAR(150);
BEGIN
  SELECT controla_estoque, estoque_atual, nome INTO v_controla, v_estoque, v_nome
  FROM produtos WHERE id = NEW.produto_id;

  IF v_controla = true AND v_estoque < NEW.quantidade THEN
    RAISE EXCEPTION 'Estoque insuficiente para "%". Disponível: %, Solicitado: %', v_nome, v_estoque, NEW.quantidade;
  END IF;
  
  RETURN NEW;
END $$;


ALTER FUNCTION public.tg_validar_estoque_item() OWNER TO postgres;

--
-- TOC entry 302 (class 1255 OID 18090)
-- Name: tg_validar_pagamento(); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.tg_validar_pagamento() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
  v_status    VARCHAR(25);
  v_total     NUMERIC(10,2);
  v_ja_pago   NUMERIC(10,2);
BEGIN
  SELECT status, total INTO v_status, v_total
  FROM comandas WHERE id = NEW.comanda_id;

  IF v_status NOT IN ('aberta','aguardando_pagamento') THEN
    RAISE EXCEPTION 'Comanda % não aceita pagamento (status=%)',
      NEW.comanda_id, v_status;
  END IF;

  IF NEW.status = 'confirmado' THEN
    SELECT COALESCE(SUM(valor), 0) INTO v_ja_pago
    FROM pagamentos
    WHERE comanda_id = NEW.comanda_id
      AND status = 'confirmado'
      AND id <> COALESCE(NEW.id, 0);

    IF v_ja_pago + NEW.valor > v_total THEN
      RAISE EXCEPTION
        'Pagamento excede total: já pago=%, novo=%, total=%',
        v_ja_pago, NEW.valor, v_total;
    END IF;
  END IF;

  RETURN NEW;
END $$;


ALTER FUNCTION public.tg_validar_pagamento() OWNER TO postgres;

SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- TOC entry 224 (class 1259 OID 17744)
-- Name: categorias; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.categorias (
    id bigint NOT NULL,
    estabelecimento_id bigint NOT NULL,
    nome character varying(100) NOT NULL,
    descricao character varying(255),
    ordem integer DEFAULT 0 NOT NULL,
    ativo boolean DEFAULT true NOT NULL,
    criado_em timestamp with time zone DEFAULT now() NOT NULL,
    atualizado_em timestamp with time zone DEFAULT now() NOT NULL,
    excluido_em timestamp with time zone
);


ALTER TABLE public.categorias OWNER TO postgres;

--
-- TOC entry 223 (class 1259 OID 17743)
-- Name: categorias_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.categorias_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.categorias_id_seq OWNER TO postgres;

--
-- TOC entry 3843 (class 0 OID 0)
-- Dependencies: 223
-- Name: categorias_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.categorias_id_seq OWNED BY public.categorias.id;


--
-- TOC entry 235 (class 1259 OID 17897)
-- Name: clientes; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.clientes (
    id bigint NOT NULL,
    estabelecimento_id bigint NOT NULL,
    nome character varying(150) NOT NULL,
    telefone character varying(20),
    cpf character varying(14),
    email character varying(150),
    observacao text,
    criado_em timestamp with time zone DEFAULT now() NOT NULL,
    atualizado_em timestamp with time zone DEFAULT now() NOT NULL,
    excluido_em timestamp with time zone
);


ALTER TABLE public.clientes OWNER TO postgres;

--
-- TOC entry 234 (class 1259 OID 17896)
-- Name: clientes_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.clientes_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.clientes_id_seq OWNER TO postgres;

--
-- TOC entry 3844 (class 0 OID 0)
-- Dependencies: 234
-- Name: clientes_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.clientes_id_seq OWNED BY public.clientes.id;


--
-- TOC entry 236 (class 1259 OID 17917)
-- Name: comanda_contadores; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.comanda_contadores (
    estabelecimento_id bigint NOT NULL,
    ultimo_numero bigint DEFAULT 0 NOT NULL
);


ALTER TABLE public.comanda_contadores OWNER TO postgres;

--
-- TOC entry 240 (class 1259 OID 18020)
-- Name: comanda_item_complementos; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.comanda_item_complementos (
    id bigint NOT NULL,
    comanda_item_id bigint NOT NULL,
    complemento_id bigint NOT NULL,
    nome_snapshot character varying(100) NOT NULL,
    preco_adicional numeric(10,2) DEFAULT 0 NOT NULL,
    criado_em timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT comanda_item_complementos_preco_adicional_check CHECK ((preco_adicional >= (0)::numeric))
);


ALTER TABLE public.comanda_item_complementos OWNER TO postgres;

--
-- TOC entry 239 (class 1259 OID 18019)
-- Name: comanda_item_complementos_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.comanda_item_complementos_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.comanda_item_complementos_id_seq OWNER TO postgres;

--
-- TOC entry 3845 (class 0 OID 0)
-- Dependencies: 239
-- Name: comanda_item_complementos_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.comanda_item_complementos_id_seq OWNED BY public.comanda_item_complementos.id;


--
-- TOC entry 248 (class 1259 OID 18144)
-- Name: comanda_itens; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.comanda_itens (
    id bigint NOT NULL,
    comanda_id bigint NOT NULL,
    produto_id bigint NOT NULL,
    produto_variacao_id bigint,
    nome_snapshot character varying(150) NOT NULL,
    variacao_snapshot character varying(100),
    quantidade numeric(10,3) NOT NULL,
    preco_unitario numeric(10,2) NOT NULL,
    desconto numeric(10,2) DEFAULT 0 NOT NULL,
    total numeric(10,2) DEFAULT 0 NOT NULL,
    status character varying(20) DEFAULT 'pendente'::character varying NOT NULL,
    observacao text,
    criado_por bigint,
    iniciado_em timestamp with time zone,
    pronto_em timestamp with time zone,
    entregue_em timestamp with time zone,
    cancelado_em timestamp with time zone,
    criado_em timestamp with time zone DEFAULT now() NOT NULL,
    atualizado_em timestamp with time zone DEFAULT now() NOT NULL,
    excluido_em timestamp with time zone,
    CONSTRAINT comanda_itens_desconto_check CHECK ((desconto >= (0)::numeric)),
    CONSTRAINT comanda_itens_preco_unitario_check CHECK ((preco_unitario >= (0)::numeric)),
    CONSTRAINT comanda_itens_quantidade_check CHECK ((quantidade > (0)::numeric)),
    CONSTRAINT comanda_itens_status_check CHECK (((status)::text = ANY ((ARRAY['pendente'::character varying, 'em_preparo'::character varying, 'pronto'::character varying, 'entregue'::character varying, 'cancelado'::character varying])::text[])))
);


ALTER TABLE public.comanda_itens OWNER TO postgres;

--
-- TOC entry 247 (class 1259 OID 18143)
-- Name: comanda_itens_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.comanda_itens_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.comanda_itens_id_seq OWNER TO postgres;

--
-- TOC entry 3846 (class 0 OID 0)
-- Dependencies: 247
-- Name: comanda_itens_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.comanda_itens_id_seq OWNED BY public.comanda_itens.id;


--
-- TOC entry 238 (class 1259 OID 17929)
-- Name: comandas; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.comandas (
    id bigint NOT NULL,
    numero bigint NOT NULL,
    estabelecimento_id bigint NOT NULL,
    mesa_id bigint,
    cliente_id bigint,
    usuario_abertura_id bigint NOT NULL,
    usuario_fechamento_id bigint,
    status character varying(25) DEFAULT 'aberta'::character varying NOT NULL,
    subtotal numeric(10,2) DEFAULT 0 NOT NULL,
    desconto numeric(10,2) DEFAULT 0 NOT NULL,
    taxa_servico numeric(10,2) DEFAULT 0 NOT NULL,
    total numeric(10,2) DEFAULT 0 NOT NULL,
    observacao text,
    aberta_em timestamp with time zone DEFAULT now() NOT NULL,
    fechada_em timestamp with time zone,
    atualizado_em timestamp with time zone DEFAULT now() NOT NULL,
    excluido_em timestamp with time zone,
    CONSTRAINT ck_comandas_mesa_ou_cliente CHECK (((mesa_id IS NOT NULL) OR (cliente_id IS NOT NULL))),
    CONSTRAINT comandas_desconto_check CHECK ((desconto >= (0)::numeric)),
    CONSTRAINT comandas_status_check CHECK (((status)::text = ANY ((ARRAY['aberta'::character varying, 'aguardando_pagamento'::character varying, 'fechada'::character varying, 'cancelada'::character varying])::text[]))),
    CONSTRAINT comandas_taxa_servico_check CHECK ((taxa_servico >= (0)::numeric))
);


ALTER TABLE public.comandas OWNER TO postgres;

--
-- TOC entry 237 (class 1259 OID 17928)
-- Name: comandas_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.comandas_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.comandas_id_seq OWNER TO postgres;

--
-- TOC entry 3847 (class 0 OID 0)
-- Dependencies: 237
-- Name: comandas_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.comandas_id_seq OWNED BY public.comandas.id;


--
-- TOC entry 232 (class 1259 OID 17842)
-- Name: complementos; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.complementos (
    id bigint NOT NULL,
    grupo_id bigint NOT NULL,
    nome character varying(100) NOT NULL,
    descricao character varying(255),
    preco_adicional numeric(10,2) DEFAULT 0 NOT NULL,
    ordem integer DEFAULT 0 NOT NULL,
    ativo boolean DEFAULT true NOT NULL,
    criado_em timestamp with time zone DEFAULT now() NOT NULL,
    atualizado_em timestamp with time zone DEFAULT now() NOT NULL,
    excluido_em timestamp with time zone,
    CONSTRAINT complementos_preco_adicional_check CHECK ((preco_adicional >= (0)::numeric))
);


ALTER TABLE public.complementos OWNER TO postgres;

--
-- TOC entry 231 (class 1259 OID 17841)
-- Name: complementos_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.complementos_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.complementos_id_seq OWNER TO postgres;

--
-- TOC entry 3848 (class 0 OID 0)
-- Dependencies: 231
-- Name: complementos_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.complementos_id_seq OWNED BY public.complementos.id;


--
-- TOC entry 245 (class 1259 OID 18116)
-- Name: configuracoes_estabelecimento; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.configuracoes_estabelecimento (
    estabelecimento_id bigint NOT NULL,
    dados jsonb DEFAULT '{}'::jsonb NOT NULL,
    atualizado_em timestamp with time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.configuracoes_estabelecimento OWNER TO postgres;

--
-- TOC entry 218 (class 1259 OID 17688)
-- Name: estabelecimentos; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.estabelecimentos (
    id bigint NOT NULL,
    nome character varying(150) NOT NULL,
    cnpj character varying(18),
    telefone character varying(20),
    email character varying(150),
    endereco text,
    ativo boolean DEFAULT true NOT NULL,
    criado_em timestamp with time zone DEFAULT now() NOT NULL,
    atualizado_em timestamp with time zone DEFAULT now() NOT NULL,
    excluido_em timestamp with time zone
);


ALTER TABLE public.estabelecimentos OWNER TO postgres;

--
-- TOC entry 217 (class 1259 OID 17687)
-- Name: estabelecimentos_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.estabelecimentos_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.estabelecimentos_id_seq OWNER TO postgres;

--
-- TOC entry 3849 (class 0 OID 0)
-- Dependencies: 217
-- Name: estabelecimentos_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.estabelecimentos_id_seq OWNED BY public.estabelecimentos.id;


--
-- TOC entry 244 (class 1259 OID 18095)
-- Name: eventos_comanda; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.eventos_comanda (
    id bigint NOT NULL,
    comanda_id bigint NOT NULL,
    usuario_id bigint,
    tipo_evento character varying(50) NOT NULL,
    detalhes jsonb DEFAULT '{}'::jsonb NOT NULL,
    criado_em timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT eventos_comanda_tipo_evento_check CHECK (((tipo_evento)::text = ANY ((ARRAY['abertura'::character varying, 'fechamento'::character varying, 'cancelamento_item'::character varying, 'cancelamento_comanda'::character varying, 'desconto_item'::character varying, 'desconto_comanda'::character varying, 'transferencia_item'::character varying, 'transferencia_mesa'::character varying, 'estorno_pagamento'::character varying])::text[])))
);


ALTER TABLE public.eventos_comanda OWNER TO postgres;

--
-- TOC entry 243 (class 1259 OID 18094)
-- Name: eventos_comanda_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.eventos_comanda_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.eventos_comanda_id_seq OWNER TO postgres;

--
-- TOC entry 3850 (class 0 OID 0)
-- Dependencies: 243
-- Name: eventos_comanda_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.eventos_comanda_id_seq OWNED BY public.eventos_comanda.id;


--
-- TOC entry 230 (class 1259 OID 17817)
-- Name: grupos_complementos; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.grupos_complementos (
    id bigint NOT NULL,
    estabelecimento_id bigint NOT NULL,
    nome character varying(100) NOT NULL,
    descricao character varying(255),
    min_escolhas smallint DEFAULT 0 NOT NULL,
    max_escolhas smallint DEFAULT 1 NOT NULL,
    obrigatorio boolean DEFAULT false NOT NULL,
    ordem integer DEFAULT 0 NOT NULL,
    ativo boolean DEFAULT true NOT NULL,
    criado_em timestamp with time zone DEFAULT now() NOT NULL,
    atualizado_em timestamp with time zone DEFAULT now() NOT NULL,
    excluido_em timestamp with time zone,
    CONSTRAINT ck_grupos_min_max CHECK ((min_escolhas <= max_escolhas)),
    CONSTRAINT ck_grupos_obrigatorio CHECK (((NOT obrigatorio) OR (min_escolhas >= 1))),
    CONSTRAINT grupos_complementos_max_escolhas_check CHECK ((max_escolhas >= 1)),
    CONSTRAINT grupos_complementos_min_escolhas_check CHECK ((min_escolhas >= 0))
);


ALTER TABLE public.grupos_complementos OWNER TO postgres;

--
-- TOC entry 229 (class 1259 OID 17816)
-- Name: grupos_complementos_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.grupos_complementos_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.grupos_complementos_id_seq OWNER TO postgres;

--
-- TOC entry 3851 (class 0 OID 0)
-- Dependencies: 229
-- Name: grupos_complementos_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.grupos_complementos_id_seq OWNED BY public.grupos_complementos.id;


--
-- TOC entry 222 (class 1259 OID 17724)
-- Name: mesas; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.mesas (
    id bigint NOT NULL,
    estabelecimento_id bigint NOT NULL,
    numero character varying(10) NOT NULL,
    descricao character varying(100),
    capacidade smallint,
    status character varying(15) DEFAULT 'livre'::character varying NOT NULL,
    criado_em timestamp with time zone DEFAULT now() NOT NULL,
    atualizado_em timestamp with time zone DEFAULT now() NOT NULL,
    excluido_em timestamp with time zone,
    CONSTRAINT mesas_capacidade_check CHECK ((capacidade > 0)),
    CONSTRAINT mesas_status_check CHECK (((status)::text = ANY ((ARRAY['livre'::character varying, 'ocupada'::character varying, 'reservada'::character varying, 'inativa'::character varying])::text[])))
);


ALTER TABLE public.mesas OWNER TO postgres;

--
-- TOC entry 221 (class 1259 OID 17723)
-- Name: mesas_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.mesas_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.mesas_id_seq OWNER TO postgres;

--
-- TOC entry 3852 (class 0 OID 0)
-- Dependencies: 221
-- Name: mesas_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.mesas_id_seq OWNED BY public.mesas.id;


--
-- TOC entry 242 (class 1259 OID 18057)
-- Name: pagamentos; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.pagamentos (
    id bigint NOT NULL,
    comanda_id bigint NOT NULL,
    forma_pagamento character varying(20) NOT NULL,
    valor numeric(10,2) NOT NULL,
    valor_recebido numeric(10,2) NOT NULL,
    troco numeric(10,2) GENERATED ALWAYS AS ((valor_recebido - valor)) STORED,
    autorizacao character varying(100),
    observacao text,
    status character varying(15) DEFAULT 'confirmado'::character varying NOT NULL,
    registrado_por bigint,
    cancelado_por bigint,
    cancelado_em timestamp with time zone,
    motivo_cancelamento text,
    criado_em timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT ck_pagamentos_troco_so_dinheiro CHECK (((valor_recebido = valor) OR ((forma_pagamento)::text = 'dinheiro'::text))),
    CONSTRAINT pagamentos_check CHECK ((valor_recebido >= valor)),
    CONSTRAINT pagamentos_forma_pagamento_check CHECK (((forma_pagamento)::text = ANY ((ARRAY['dinheiro'::character varying, 'credito'::character varying, 'debito'::character varying, 'pix'::character varying, 'voucher'::character varying, 'outro'::character varying])::text[]))),
    CONSTRAINT pagamentos_status_check CHECK (((status)::text = ANY ((ARRAY['confirmado'::character varying, 'cancelado'::character varying])::text[]))),
    CONSTRAINT pagamentos_valor_check CHECK ((valor > (0)::numeric))
);


ALTER TABLE public.pagamentos OWNER TO postgres;

--
-- TOC entry 241 (class 1259 OID 18056)
-- Name: pagamentos_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.pagamentos_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.pagamentos_id_seq OWNER TO postgres;

--
-- TOC entry 3853 (class 0 OID 0)
-- Dependencies: 241
-- Name: pagamentos_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.pagamentos_id_seq OWNED BY public.pagamentos.id;


--
-- TOC entry 233 (class 1259 OID 17862)
-- Name: produto_grupos_complementos; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.produto_grupos_complementos (
    produto_id bigint NOT NULL,
    grupo_complemento_id bigint NOT NULL,
    ordem integer DEFAULT 0 NOT NULL
);


ALTER TABLE public.produto_grupos_complementos OWNER TO postgres;

--
-- TOC entry 228 (class 1259 OID 17797)
-- Name: produto_variacoes; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.produto_variacoes (
    id bigint NOT NULL,
    produto_id bigint NOT NULL,
    nome character varying(100) NOT NULL,
    preco numeric(10,2) NOT NULL,
    ordem integer DEFAULT 0 NOT NULL,
    ativo boolean DEFAULT true NOT NULL,
    criado_em timestamp with time zone DEFAULT now() NOT NULL,
    atualizado_em timestamp with time zone DEFAULT now() NOT NULL,
    excluido_em timestamp with time zone,
    CONSTRAINT produto_variacoes_preco_check CHECK ((preco >= (0)::numeric))
);


ALTER TABLE public.produto_variacoes OWNER TO postgres;

--
-- TOC entry 227 (class 1259 OID 17796)
-- Name: produto_variacoes_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.produto_variacoes_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.produto_variacoes_id_seq OWNER TO postgres;

--
-- TOC entry 3854 (class 0 OID 0)
-- Dependencies: 227
-- Name: produto_variacoes_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.produto_variacoes_id_seq OWNED BY public.produto_variacoes.id;


--
-- TOC entry 226 (class 1259 OID 17763)
-- Name: produtos; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.produtos (
    id bigint NOT NULL,
    estabelecimento_id bigint NOT NULL,
    categoria_id bigint NOT NULL,
    codigo character varying(30),
    nome character varying(150) NOT NULL,
    descricao text,
    preco numeric(10,2) NOT NULL,
    vende_por_peso boolean DEFAULT false NOT NULL,
    controla_estoque boolean DEFAULT false NOT NULL,
    estoque_atual numeric(12,3),
    tempo_preparo_min smallint,
    destaque boolean DEFAULT false NOT NULL,
    ativo boolean DEFAULT true NOT NULL,
    disponivel boolean DEFAULT true NOT NULL,
    ordem integer DEFAULT 0 NOT NULL,
    imagem_url character varying(500),
    criado_em timestamp with time zone DEFAULT now() NOT NULL,
    atualizado_em timestamp with time zone DEFAULT now() NOT NULL,
    excluido_em timestamp with time zone,
    CONSTRAINT produtos_preco_check CHECK ((preco >= (0)::numeric)),
    CONSTRAINT produtos_tempo_preparo_min_check CHECK ((tempo_preparo_min >= 0))
);


ALTER TABLE public.produtos OWNER TO postgres;

--
-- TOC entry 225 (class 1259 OID 17762)
-- Name: produtos_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.produtos_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.produtos_id_seq OWNER TO postgres;

--
-- TOC entry 3855 (class 0 OID 0)
-- Dependencies: 225
-- Name: produtos_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.produtos_id_seq OWNED BY public.produtos.id;


--
-- TOC entry 220 (class 1259 OID 17702)
-- Name: usuarios; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.usuarios (
    id bigint NOT NULL,
    estabelecimento_id bigint NOT NULL,
    nome character varying(150) NOT NULL,
    email character varying(150) NOT NULL,
    senha_hash character varying(255) NOT NULL,
    perfil character varying(20) DEFAULT 'garcom'::character varying NOT NULL,
    ativo boolean DEFAULT true NOT NULL,
    criado_em timestamp with time zone DEFAULT now() NOT NULL,
    atualizado_em timestamp with time zone DEFAULT now() NOT NULL,
    excluido_em timestamp with time zone,
    CONSTRAINT usuarios_perfil_check CHECK (((perfil)::text = ANY ((ARRAY['admin'::character varying, 'gerente'::character varying, 'garcom'::character varying, 'caixa'::character varying, 'cozinha'::character varying])::text[])))
);


ALTER TABLE public.usuarios OWNER TO postgres;

--
-- TOC entry 219 (class 1259 OID 17701)
-- Name: usuarios_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.usuarios_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.usuarios_id_seq OWNER TO postgres;

--
-- TOC entry 3856 (class 0 OID 0)
-- Dependencies: 219
-- Name: usuarios_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.usuarios_id_seq OWNED BY public.usuarios.id;


--
-- TOC entry 246 (class 1259 OID 18133)
-- Name: vw_fechamento_caixa_dia; Type: VIEW; Schema: public; Owner: postgres
--

CREATE VIEW public.vw_fechamento_caixa_dia AS
 SELECT c.estabelecimento_id,
    CURRENT_DATE AS data_referencia,
    count(DISTINCT c.id) AS total_comandas,
    sum(c.total) AS faturamento_bruto,
    sum(c.desconto) AS total_descontos,
    sum(c.taxa_servico) AS total_gorjetas,
    sum(p.valor) FILTER (WHERE ((p.forma_pagamento)::text = 'dinheiro'::text)) AS pago_dinheiro,
    sum(p.valor) FILTER (WHERE ((p.forma_pagamento)::text = 'pix'::text)) AS pago_pix,
    sum(p.valor) FILTER (WHERE ((p.forma_pagamento)::text = ANY ((ARRAY['credito'::character varying, 'debito'::character varying])::text[]))) AS pago_cartao
   FROM (public.comandas c
     LEFT JOIN public.pagamentos p ON (((p.comanda_id = c.id) AND ((p.status)::text = 'confirmado'::text))))
  WHERE (((c.status)::text = 'fechada'::text) AND ((c.fechada_em)::date = CURRENT_DATE))
  GROUP BY c.estabelecimento_id;


ALTER VIEW public.vw_fechamento_caixa_dia OWNER TO postgres;

--
-- TOC entry 3455 (class 2604 OID 17747)
-- Name: categorias id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.categorias ALTER COLUMN id SET DEFAULT nextval('public.categorias_id_seq'::regclass);


--
-- TOC entry 3489 (class 2604 OID 17900)
-- Name: clientes id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.clientes ALTER COLUMN id SET DEFAULT nextval('public.clientes_id_seq'::regclass);


--
-- TOC entry 3501 (class 2604 OID 18023)
-- Name: comanda_item_complementos id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.comanda_item_complementos ALTER COLUMN id SET DEFAULT nextval('public.comanda_item_complementos_id_seq'::regclass);


--
-- TOC entry 3513 (class 2604 OID 18147)
-- Name: comanda_itens id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.comanda_itens ALTER COLUMN id SET DEFAULT nextval('public.comanda_itens_id_seq'::regclass);


--
-- TOC entry 3493 (class 2604 OID 17932)
-- Name: comandas id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.comandas ALTER COLUMN id SET DEFAULT nextval('public.comandas_id_seq'::regclass);


--
-- TOC entry 3482 (class 2604 OID 17845)
-- Name: complementos id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.complementos ALTER COLUMN id SET DEFAULT nextval('public.complementos_id_seq'::regclass);


--
-- TOC entry 3442 (class 2604 OID 17691)
-- Name: estabelecimentos id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.estabelecimentos ALTER COLUMN id SET DEFAULT nextval('public.estabelecimentos_id_seq'::regclass);


--
-- TOC entry 3508 (class 2604 OID 18098)
-- Name: eventos_comanda id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.eventos_comanda ALTER COLUMN id SET DEFAULT nextval('public.eventos_comanda_id_seq'::regclass);


--
-- TOC entry 3474 (class 2604 OID 17820)
-- Name: grupos_complementos id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.grupos_complementos ALTER COLUMN id SET DEFAULT nextval('public.grupos_complementos_id_seq'::regclass);


--
-- TOC entry 3451 (class 2604 OID 17727)
-- Name: mesas id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.mesas ALTER COLUMN id SET DEFAULT nextval('public.mesas_id_seq'::regclass);


--
-- TOC entry 3504 (class 2604 OID 18060)
-- Name: pagamentos id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.pagamentos ALTER COLUMN id SET DEFAULT nextval('public.pagamentos_id_seq'::regclass);


--
-- TOC entry 3469 (class 2604 OID 17800)
-- Name: produto_variacoes id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.produto_variacoes ALTER COLUMN id SET DEFAULT nextval('public.produto_variacoes_id_seq'::regclass);


--
-- TOC entry 3460 (class 2604 OID 17766)
-- Name: produtos id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.produtos ALTER COLUMN id SET DEFAULT nextval('public.produtos_id_seq'::regclass);


--
-- TOC entry 3446 (class 2604 OID 17705)
-- Name: usuarios id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.usuarios ALTER COLUMN id SET DEFAULT nextval('public.usuarios_id_seq'::regclass);


--
-- TOC entry 3811 (class 0 OID 17744)
-- Dependencies: 224
-- Data for Name: categorias; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.categorias (id, estabelecimento_id, nome, descricao, ordem, ativo, criado_em, atualizado_em, excluido_em) FROM stdin;
1	1	Pratos Quentes	\N	0	t	2026-12-03 07:59:33.566713-04	2026-12-03 07:59:33.566713-04	\N
2	1	Serf-service	\N	0	t	2026-12-03 07:59:50.932592-04	2026-12-03 07:59:50.932592-04	\N
3	1	Cervejas	\N	0	t	2026-12-03 08:00:08.200044-04	2026-12-03 08:00:08.200044-04	\N
4	1	Refrigerantes	\N	0	t	2026-12-03 08:00:50.91779-04	2026-12-03 08:00:50.91779-04	\N
5	1	Bebidas em Geral	\N	0	t	2026-12-03 08:00:56.684206-04	2026-12-03 08:00:56.684206-04	\N
6	1	Sobremesas/Doces	\N	0	t	2026-12-03 08:01:10.500768-04	2026-12-03 08:01:10.500768-04	\N
7	1	Porções	\N	0	t	2026-12-03 08:01:23.418479-04	2026-12-03 08:01:23.418479-04	\N
8	1	Chopes	\N	0	t	2026-12-03 08:02:17.867154-04	2026-12-03 08:02:17.867154-04	\N
9	1	Lanches	\N	0	t	2026-12-03 08:26:12.649595-04	2026-12-03 08:26:12.649595-04	\N
\.


--
-- TOC entry 3822 (class 0 OID 17897)
-- Dependencies: 235
-- Data for Name: clientes; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.clientes (id, estabelecimento_id, nome, telefone, cpf, email, observacao, criado_em, atualizado_em, excluido_em) FROM stdin;
\.


--
-- TOC entry 3823 (class 0 OID 17917)
-- Dependencies: 236
-- Data for Name: comanda_contadores; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.comanda_contadores (estabelecimento_id, ultimo_numero) FROM stdin;
1	2
\.


--
-- TOC entry 3827 (class 0 OID 18020)
-- Dependencies: 240
-- Data for Name: comanda_item_complementos; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.comanda_item_complementos (id, comanda_item_id, complemento_id, nome_snapshot, preco_adicional, criado_em) FROM stdin;
\.


--
-- TOC entry 3834 (class 0 OID 18144)
-- Dependencies: 248
-- Data for Name: comanda_itens; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.comanda_itens (id, comanda_id, produto_id, produto_variacao_id, nome_snapshot, variacao_snapshot, quantidade, preco_unitario, desconto, total, status, observacao, criado_por, iniciado_em, pronto_em, entregue_em, cancelado_em, criado_em, atualizado_em, excluido_em) FROM stdin;
2	1	22	23	Buffet Livre (Semana)	\N	2.000	35.99	0.00	71.98	entregue	\N	2	2026-12-03 08:37:03.258155-04	2026-12-03 08:37:44.904013-04	2026-12-03 08:37:59.943695-04	\N	2026-12-03 08:33:27.422955-04	2026-12-03 08:37:59.943695-04	\N
3	1	25	\N	Buffet (KG)	\N	0.689	89.90	0.00	61.94	entregue	\N	2	2026-12-03 08:37:53.424528-04	2026-12-03 08:37:56.796641-04	2026-12-03 08:38:00.463709-04	\N	2026-12-03 08:34:46.462255-04	2026-12-03 08:38:00.463709-04	\N
1	1	10	21	Coca Cola (KS 300ml)	\N	3.000	7.99	0.00	23.97	entregue	\N	2	2026-12-03 08:37:02.592669-04	2026-12-03 08:37:51.46031-04	2026-12-03 08:38:01.371944-04	\N	2026-12-03 08:33:27.422955-04	2026-12-03 08:38:01.371944-04	\N
5	2	10	19	Coca Cola (1L)	\N	1.000	10.99	0.00	10.99	entregue	\N	2	2026-12-03 08:37:01.144914-04	2026-12-03 08:37:52.251645-04	2026-12-03 08:38:01.749827-04	\N	2026-12-03 08:35:35.567658-04	2026-12-03 08:38:01.749827-04	\N
4	2	22	23	Buffet Livre (Semana)	\N	2.000	35.99	0.00	71.98	entregue	\N	2	2026-12-03 08:37:54.303934-04	2026-12-03 08:37:57.512362-04	2026-12-03 08:38:02.237831-04	\N	2026-12-03 08:35:35.567658-04	2026-12-03 08:38:02.237831-04	\N
\.


--
-- TOC entry 3825 (class 0 OID 17929)
-- Dependencies: 238
-- Data for Name: comandas; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.comandas (id, numero, estabelecimento_id, mesa_id, cliente_id, usuario_abertura_id, usuario_fechamento_id, status, subtotal, desconto, taxa_servico, total, observacao, aberta_em, fechada_em, atualizado_em, excluido_em) FROM stdin;
2	2	1	9	\N	2	2	fechada	82.97	0.00	0.00	82.97	\N	2026-12-03 08:34:59.001381-04	2026-12-03 08:38:14.034664-04	2026-12-03 08:38:14.034664-04	\N
1	1	1	1	\N	2	2	fechada	157.89	0.00	0.00	157.89	\N	2026-12-03 08:31:34.940771-04	2026-12-03 08:38:18.712891-04	2026-12-03 08:38:18.712891-04	\N
\.


--
-- TOC entry 3819 (class 0 OID 17842)
-- Dependencies: 232
-- Data for Name: complementos; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.complementos (id, grupo_id, nome, descricao, preco_adicional, ordem, ativo, criado_em, atualizado_em, excluido_em) FROM stdin;
\.


--
-- TOC entry 3832 (class 0 OID 18116)
-- Dependencies: 245
-- Data for Name: configuracoes_estabelecimento; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.configuracoes_estabelecimento (estabelecimento_id, dados, atualizado_em) FROM stdin;
\.


--
-- TOC entry 3805 (class 0 OID 17688)
-- Dependencies: 218
-- Data for Name: estabelecimentos; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.estabelecimentos (id, nome, cnpj, telefone, email, endereco, ativo, criado_em, atualizado_em, excluido_em) FROM stdin;
1	Meu Restaurante	00.000.000/0001-00	\N	\N	\N	t	2026-12-03 07:37:06.064956-04	2026-12-03 07:37:06.064956-04	\N
\.


--
-- TOC entry 3831 (class 0 OID 18095)
-- Dependencies: 244
-- Data for Name: eventos_comanda; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.eventos_comanda (id, comanda_id, usuario_id, tipo_evento, detalhes, criado_em) FROM stdin;
\.


--
-- TOC entry 3817 (class 0 OID 17817)
-- Dependencies: 230
-- Data for Name: grupos_complementos; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.grupos_complementos (id, estabelecimento_id, nome, descricao, min_escolhas, max_escolhas, obrigatorio, ordem, ativo, criado_em, atualizado_em, excluido_em) FROM stdin;
\.


--
-- TOC entry 3809 (class 0 OID 17724)
-- Dependencies: 222
-- Data for Name: mesas; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.mesas (id, estabelecimento_id, numero, descricao, capacidade, status, criado_em, atualizado_em, excluido_em) FROM stdin;
2	1	2	MESA 2 - 4 LUGARES	4	livre	2026-12-03 07:53:40.543488-04	2026-12-03 07:53:40.543488-04	\N
3	1	3	MESA 3 - 4 LUGARES	4	livre	2026-12-03 07:53:40.543488-04	2026-12-03 07:53:40.543488-04	\N
4	1	4	MESA 4 - 4 LUGARES	4	livre	2026-12-03 07:53:40.543488-04	2026-12-03 07:53:40.543488-04	\N
5	1	5	MESA 5 - 4 LUGARES	4	livre	2026-12-03 07:53:40.543488-04	2026-12-03 07:53:40.543488-04	\N
6	1	6	MESA 6 - 4 LUGARES	4	livre	2026-12-03 07:53:40.543488-04	2026-12-03 07:53:40.543488-04	\N
7	1	7	MESA 7 - 4 LUGARES	4	livre	2026-12-03 07:53:40.543488-04	2026-12-03 07:53:40.543488-04	\N
8	1	8	MESA 8 - 4 LUGARES	4	livre	2026-12-03 07:53:40.543488-04	2026-12-03 07:53:40.543488-04	\N
10	1	10	MESA 10 - 4 LUGARES	4	livre	2026-12-03 07:53:40.543488-04	2026-12-03 07:53:40.543488-04	\N
9	1	9	MESA 9 - 4 LUGARES	4	livre	2026-12-03 07:53:40.543488-04	2026-12-03 08:38:14.034664-04	\N
1	1	1	MESA 1 - 4 LUGARES	4	livre	2026-12-03 07:52:06.903767-04	2026-12-03 08:38:18.712891-04	\N
\.


--
-- TOC entry 3829 (class 0 OID 18057)
-- Dependencies: 242
-- Data for Name: pagamentos; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.pagamentos (id, comanda_id, forma_pagamento, valor, valor_recebido, autorizacao, observacao, status, registrado_por, cancelado_por, cancelado_em, motivo_cancelamento, criado_em) FROM stdin;
1	2	dinheiro	82.97	82.97	\N	\N	confirmado	2	\N	\N	\N	2026-12-03 08:38:14.034664-04
2	1	dinheiro	157.89	157.89	\N	\N	confirmado	2	\N	\N	\N	2026-12-03 08:38:18.712891-04
\.


--
-- TOC entry 3820 (class 0 OID 17862)
-- Dependencies: 233
-- Data for Name: produto_grupos_complementos; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.produto_grupos_complementos (produto_id, grupo_complemento_id, ordem) FROM stdin;
\.


--
-- TOC entry 3815 (class 0 OID 17797)
-- Dependencies: 228
-- Data for Name: produto_variacoes; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.produto_variacoes (id, produto_id, nome, preco, ordem, ativo, criado_em, atualizado_em, excluido_em) FROM stdin;
1	1	Chope 300ml	7.99	0	t	2026-12-03 08:04:34.470502-04	2026-12-03 08:04:34.470502-04	\N
2	1	Chope 500ml	9.99	0	t	2026-12-03 08:04:51.186575-04	2026-12-03 08:04:51.186575-04	\N
3	1	Chope 1L	14.99	0	t	2026-12-03 08:05:06.253917-04	2026-12-03 08:05:06.253917-04	\N
4	2	Chope 500ml	9.99	0	t	2026-12-03 08:07:06.155441-04	2026-12-03 08:07:06.155441-04	\N
5	2	Chope 1L	15.99	0	t	2026-12-03 08:07:19.822078-04	2026-12-03 08:07:19.822078-04	\N
6	4	600ml	8.99	0	t	2026-12-03 08:08:58.623655-04	2026-12-03 08:08:58.623655-04	\N
7	4	Long neck 350ml	4.99	0	t	2026-12-03 08:09:45.172741-04	2026-12-03 08:09:45.172741-04	\N
8	4	Lata 350ml	4.99	0	t	2026-12-03 08:10:07.074852-04	2026-12-03 08:10:07.074852-04	\N
9	2	Long Nech 350ml	9.99	0	t	2026-12-03 08:12:00.475678-04	2026-12-03 08:12:00.475678-04	\N
10	6	Long Nech 350ml	8.99	0	t	2026-12-03 08:12:45.642495-04	2026-12-03 08:12:45.642495-04	\N
11	7	Cristal	14.99	0	t	2026-12-03 08:14:28.847271-04	2026-12-03 08:14:28.847271-04	\N
12	7	Witbier	16.99	0	t	2026-12-03 08:14:46.347846-04	2026-12-03 08:14:46.347846-04	\N
13	7	Golden	16.99	0	t	2026-12-03 08:14:58.298772-04	2026-12-03 08:14:58.298772-04	\N
14	7	Amber Lager	16.99	0	t	2026-12-03 08:15:11.699689-04	2026-12-03 08:15:11.699689-04	\N
15	8	C/Gás	6.99	0	t	2026-12-03 08:16:27.26997-04	2026-12-03 08:16:27.26997-04	\N
16	8	S/ Gás	5.99	0	t	2026-12-03 08:16:41.537242-04	2026-12-03 08:16:41.537242-04	\N
17	9	Jarra 1L	12.99	0	t	2026-12-03 08:18:13.175111-04	2026-12-03 08:18:13.175111-04	\N
18	9	Copo 600ml	9.99	0	t	2026-12-03 08:18:25.009682-04	2026-12-03 08:18:25.009682-04	\N
19	10	1L	10.99	0	t	2026-12-03 08:19:20.494084-04	2026-12-03 08:19:20.494084-04	\N
20	10	Lata 350ml	7.99	0	t	2026-12-03 08:19:43.161965-04	2026-12-03 08:19:43.161965-04	\N
21	10	KS 300ml	7.99	0	t	2026-12-03 08:19:58.412422-04	2026-12-03 08:19:58.412422-04	\N
22	10	KS 300ml ZERO	6.99	0	t	2026-12-03 08:20:15.313073-04	2026-12-03 08:20:15.313073-04	\N
23	22	Semana	35.99	0	t	2026-12-03 08:29:22.895975-04	2026-12-03 08:29:22.895975-04	\N
24	22	Domingo	39.99	0	t	2026-12-03 08:29:37.795743-04	2026-12-03 08:29:37.795743-04	\N
25	23	Sábado/Feriado	109.99	0	t	2026-12-03 08:30:44.997925-04	2026-12-03 08:30:44.997925-04	\N
\.


--
-- TOC entry 3813 (class 0 OID 17763)
-- Dependencies: 226
-- Data for Name: produtos; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.produtos (id, estabelecimento_id, categoria_id, codigo, nome, descricao, preco, vende_por_peso, controla_estoque, estoque_atual, tempo_preparo_min, destaque, ativo, disponivel, ordem, imagem_url, criado_em, atualizado_em, excluido_em) FROM stdin;
1	1	8	\N	Chope Brahma	\N	7.99	f	t	150.000	\N	t	t	t	0	https://cdn.outback.com.br/wp-data/wp-content/uploads/2018/10/Chopp_BRAHMA.jpg	2026-12-03 08:03:57.453863-04	2026-12-03 08:03:57.453863-04	\N
2	1	8	\N	Chope Heineken	\N	9.99	f	t	100.000	\N	t	t	t	0	https://encrypted-tbn0.gstatic.com/images?q=tbn:ANd9GcQpc28C6I8J1DY0OWda7h1wClCuHkBIookLVQQ1q_h4iQ&s=10	2026-12-03 08:06:48.272485-04	2026-12-03 08:06:48.272485-04	\N
3	1	8	\N	Torre Chope 2.5L	\N	49.90	f	t	20.000	\N	t	t	t	0	https://images.tcdn.com.br/img/img_prod/581466/torre_de_chopp_marchesoni_de_3_5_litros_6679_1_20260805135111.jpg	2026-12-03 08:08:17.490308-04	2026-12-03 08:08:17.490308-04	\N
4	1	3	\N	Cerveja Brahma	\N	8.99	f	t	100.000	\N	f	t	t	0	\N	2026-12-03 08:08:47.68951-04	2026-12-03 08:08:47.68951-04	\N
5	1	3	\N	Cerveja Heineken	\N	12.99	f	t	100.000	\N	t	t	t	0	\N	2026-12-03 08:11:47.259088-04	2026-12-03 08:11:47.259088-04	\N
6	1	3	\N	Cerveja Stela Artois	\N	12.99	f	t	60.000	\N	f	t	t	0	\N	2026-12-03 08:12:35.375574-04	2026-12-03 08:12:35.375574-04	\N
7	1	3	\N	Cerveja Artesanal Baden-Baden	\N	14.99	f	t	50.000	\N	t	t	t	0	\N	2026-12-03 08:14:16.729868-04	2026-12-03 08:14:16.729868-04	\N
8	1	5	\N	Água Mineral 500ml	\N	5.99	f	t	60.000	\N	f	t	t	0	https://www.imigrantesbebidas.com.br/bebida/images/products/full/2893-agua-mineral-crystal-sem-gas-500ml.jpg	2026-12-03 08:16:13.535996-04	2026-12-03 08:16:13.535996-04	\N
9	1	5	\N	Suco Natural	\N	12.90	f	f	\N	15	t	t	t	0	\N	2026-12-03 08:17:46.806757-04	2026-12-03 08:17:46.806757-04	\N
11	1	4	\N	Guaraná Antárctica LATA 350ml	\N	7.99	f	t	50.000	\N	f	t	t	0	\N	2026-12-03 08:20:59.981469-04	2026-12-03 08:20:59.981469-04	\N
12	1	1	\N	Picanha na Pedra (900g)	\N	89.90	f	f	\N	35	t	t	t	0	\N	2026-12-03 08:21:58.516418-04	2026-12-03 08:21:58.516418-04	\N
13	1	1	\N	Filé Mignon a Parmegiana	\N	69.90	f	f	\N	30	t	t	t	0	\N	2026-12-03 08:22:25.283948-04	2026-12-03 08:22:25.283948-04	\N
14	1	1	\N	Frango a Passarinho Crocante	\N	69.90	f	f	\N	31	t	t	t	0	\N	2026-12-03 08:24:04.603939-04	2026-12-03 08:24:04.603939-04	\N
15	1	1	\N	Escondidinho de Carne Seca da casa	\N	79.90	f	f	\N	35	f	t	t	0	\N	2026-12-03 08:24:39.704882-04	2026-12-03 08:24:39.704882-04	\N
16	1	7	\N	Calabresa Acebolada	\N	29.90	f	f	\N	15	t	t	t	0	\N	2026-12-03 08:25:01.522335-04	2026-12-03 08:25:01.522335-04	\N
17	1	7	\N	Batata frita com Chedar	\N	18.99	f	f	\N	15	f	t	t	0	\N	2026-12-03 08:25:26.256217-04	2026-12-03 08:25:26.256217-04	\N
18	1	7	\N	Isca de tilápia empanada	\N	29.90	f	f	\N	25	t	t	t	0	\N	2026-12-03 08:25:56.674075-04	2026-12-03 08:25:56.674075-04	\N
19	1	9	\N	X-salada especial da casa	\N	26.99	f	f	\N	20	t	t	t	0	\N	2026-12-03 08:26:40.675077-04	2026-12-03 08:26:40.675077-04	\N
20	1	9	\N	X-Mignon	\N	39.90	f	f	\N	25	f	t	t	0	\N	2026-12-03 08:27:13.342626-04	2026-12-03 08:27:13.342626-04	\N
21	1	9	\N	Sanduíche Beirute	\N	49.90	f	f	\N	25	t	t	t	0	\N	2026-12-03 08:27:55.743814-04	2026-12-03 08:27:55.743814-04	\N
22	1	2	\N	Buffet Livre	\N	35.99	f	f	\N	\N	t	t	t	0	\N	2026-12-03 08:28:47.912216-04	2026-12-03 08:28:47.912216-04	\N
24	1	2	\N	Feijoada	\N	69.99	f	f	\N	\N	t	t	t	0	\N	2026-12-03 08:31:12.44898-04	2026-12-03 08:31:12.44898-04	\N
23	1	2	\N	Buffet (KG)	\N	89.90	t	f	\N	\N	t	t	t	0	\N	2026-12-03 08:30:21.91405-04	2026-12-03 08:33:49.929835-04	2026-12-03 08:33:49.929835-04
25	1	2	\N	Buffet (KG)	\N	89.90	t	f	\N	\N	f	t	t	0	\N	2026-12-03 08:34:11.469512-04	2026-12-03 08:34:11.469512-04	\N
10	1	4	\N	Coca Cola	\N	7.99	f	t	146.000	\N	t	t	t	0	\N	2026-12-03 08:19:08.628031-04	2026-12-03 08:35:35.567658-04	\N
\.


--
-- TOC entry 3807 (class 0 OID 17702)
-- Dependencies: 220
-- Data for Name: usuarios; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.usuarios (id, estabelecimento_id, nome, email, senha_hash, perfil, ativo, criado_em, atualizado_em, excluido_em) FROM stdin;
1	1	Administrador	admin@teste.com	$2y$10$NZuGRxDbdcp8vHIRRj.EReuxOhzwblRW/O3Om1n/aHKmHxYwNMvvS	admin	t	2026-12-03 07:43:51.377889-04	2026-12-03 07:43:51.377889-04	\N
2	1	Heraldo Ribeiro	heraldo.ribeiro@ufms.br	$2y$10$9II0vS1Xn39TAIyk8YW1q.vlJMplK9TfjDyRTo2bIhdx453vC35QO	admin	t	2026-12-03 07:58:18.163086-04	2026-12-03 07:58:18.163086-04	\N
3	1	Garçom teste	garcom@teste.com	$2y$10$If8x.Yli2MAN3goV4eXQyecSCegBf3a1fTs68zZ0MRMxLS7ocZeQ.	garcom	t	2026-12-03 07:58:40.307294-04	2026-12-03 07:58:40.307294-04	\N
\.


--
-- TOC entry 3857 (class 0 OID 0)
-- Dependencies: 223
-- Name: categorias_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.categorias_id_seq', 9, true);


--
-- TOC entry 3858 (class 0 OID 0)
-- Dependencies: 234
-- Name: clientes_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.clientes_id_seq', 1, false);


--
-- TOC entry 3859 (class 0 OID 0)
-- Dependencies: 239
-- Name: comanda_item_complementos_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.comanda_item_complementos_id_seq', 1, false);


--
-- TOC entry 3860 (class 0 OID 0)
-- Dependencies: 247
-- Name: comanda_itens_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.comanda_itens_id_seq', 5, true);


--
-- TOC entry 3861 (class 0 OID 0)
-- Dependencies: 237
-- Name: comandas_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.comandas_id_seq', 2, true);


--
-- TOC entry 3862 (class 0 OID 0)
-- Dependencies: 231
-- Name: complementos_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.complementos_id_seq', 1, false);


--
-- TOC entry 3863 (class 0 OID 0)
-- Dependencies: 217
-- Name: estabelecimentos_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.estabelecimentos_id_seq', 1, false);


--
-- TOC entry 3864 (class 0 OID 0)
-- Dependencies: 243
-- Name: eventos_comanda_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.eventos_comanda_id_seq', 1, false);


--
-- TOC entry 3865 (class 0 OID 0)
-- Dependencies: 229
-- Name: grupos_complementos_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.grupos_complementos_id_seq', 1, false);


--
-- TOC entry 3866 (class 0 OID 0)
-- Dependencies: 221
-- Name: mesas_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.mesas_id_seq', 10, true);


--
-- TOC entry 3867 (class 0 OID 0)
-- Dependencies: 241
-- Name: pagamentos_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.pagamentos_id_seq', 2, true);


--
-- TOC entry 3868 (class 0 OID 0)
-- Dependencies: 227
-- Name: produto_variacoes_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.produto_variacoes_id_seq', 25, true);


--
-- TOC entry 3869 (class 0 OID 0)
-- Dependencies: 225
-- Name: produtos_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.produtos_id_seq', 25, true);


--
-- TOC entry 3870 (class 0 OID 0)
-- Dependencies: 219
-- Name: usuarios_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.usuarios_id_seq', 3, true);


--
-- TOC entry 3557 (class 2606 OID 17753)
-- Name: categorias categorias_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.categorias
    ADD CONSTRAINT categorias_pkey PRIMARY KEY (id);


--
-- TOC entry 3581 (class 2606 OID 17906)
-- Name: clientes clientes_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.clientes
    ADD CONSTRAINT clientes_pkey PRIMARY KEY (id);


--
-- TOC entry 3586 (class 2606 OID 17922)
-- Name: comanda_contadores comanda_contadores_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.comanda_contadores
    ADD CONSTRAINT comanda_contadores_pkey PRIMARY KEY (estabelecimento_id);


--
-- TOC entry 3594 (class 2606 OID 18028)
-- Name: comanda_item_complementos comanda_item_complementos_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.comanda_item_complementos
    ADD CONSTRAINT comanda_item_complementos_pkey PRIMARY KEY (id);


--
-- TOC entry 3605 (class 2606 OID 18160)
-- Name: comanda_itens comanda_itens_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.comanda_itens
    ADD CONSTRAINT comanda_itens_pkey PRIMARY KEY (id);


--
-- TOC entry 3588 (class 2606 OID 17947)
-- Name: comandas comandas_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.comandas
    ADD CONSTRAINT comandas_pkey PRIMARY KEY (id);


--
-- TOC entry 3574 (class 2606 OID 17853)
-- Name: complementos complementos_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.complementos
    ADD CONSTRAINT complementos_pkey PRIMARY KEY (id);


--
-- TOC entry 3603 (class 2606 OID 18124)
-- Name: configuracoes_estabelecimento configuracoes_estabelecimento_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.configuracoes_estabelecimento
    ADD CONSTRAINT configuracoes_estabelecimento_pkey PRIMARY KEY (estabelecimento_id);


--
-- TOC entry 3546 (class 2606 OID 17698)
-- Name: estabelecimentos estabelecimentos_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.estabelecimentos
    ADD CONSTRAINT estabelecimentos_pkey PRIMARY KEY (id);


--
-- TOC entry 3601 (class 2606 OID 18105)
-- Name: eventos_comanda eventos_comanda_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.eventos_comanda
    ADD CONSTRAINT eventos_comanda_pkey PRIMARY KEY (id);


--
-- TOC entry 3571 (class 2606 OID 17833)
-- Name: grupos_complementos grupos_complementos_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.grupos_complementos
    ADD CONSTRAINT grupos_complementos_pkey PRIMARY KEY (id);


--
-- TOC entry 3554 (class 2606 OID 17734)
-- Name: mesas mesas_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.mesas
    ADD CONSTRAINT mesas_pkey PRIMARY KEY (id);


--
-- TOC entry 3599 (class 2606 OID 18072)
-- Name: pagamentos pagamentos_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.pagamentos
    ADD CONSTRAINT pagamentos_pkey PRIMARY KEY (id);


--
-- TOC entry 3579 (class 2606 OID 17867)
-- Name: produto_grupos_complementos produto_grupos_complementos_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.produto_grupos_complementos
    ADD CONSTRAINT produto_grupos_complementos_pkey PRIMARY KEY (produto_id, grupo_complemento_id);


--
-- TOC entry 3568 (class 2606 OID 17807)
-- Name: produto_variacoes produto_variacoes_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.produto_variacoes
    ADD CONSTRAINT produto_variacoes_pkey PRIMARY KEY (id);


--
-- TOC entry 3564 (class 2606 OID 17780)
-- Name: produtos produtos_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.produtos
    ADD CONSTRAINT produtos_pkey PRIMARY KEY (id);


--
-- TOC entry 3551 (class 2606 OID 17714)
-- Name: usuarios usuarios_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.usuarios
    ADD CONSTRAINT usuarios_pkey PRIMARY KEY (id);


--
-- TOC entry 3558 (class 1259 OID 17760)
-- Name: idx_categorias_estab_ordem; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_categorias_estab_ordem ON public.categorias USING btree (estabelecimento_id, ordem) WHERE ((excluido_em IS NULL) AND (ativo = true));


--
-- TOC entry 3582 (class 1259 OID 17914)
-- Name: idx_clientes_nome_trgm; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_clientes_nome_trgm ON public.clientes USING gin (nome public.gin_trgm_ops) WHERE (excluido_em IS NULL);


--
-- TOC entry 3583 (class 1259 OID 17913)
-- Name: idx_clientes_telefone; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_clientes_telefone ON public.clientes USING btree (estabelecimento_id, telefone) WHERE (excluido_em IS NULL);


--
-- TOC entry 3589 (class 1259 OID 17976)
-- Name: idx_comandas_cliente; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_comandas_cliente ON public.comandas USING btree (cliente_id) WHERE ((cliente_id IS NOT NULL) AND (excluido_em IS NULL));


--
-- TOC entry 3590 (class 1259 OID 17975)
-- Name: idx_comandas_estab_status; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_comandas_estab_status ON public.comandas USING btree (estabelecimento_id, status) WHERE (excluido_em IS NULL);


--
-- TOC entry 3575 (class 1259 OID 17860)
-- Name: idx_complementos_grupo; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_complementos_grupo ON public.complementos USING btree (grupo_id, ordem) WHERE ((excluido_em IS NULL) AND (ativo = true));


--
-- TOC entry 3595 (class 1259 OID 18039)
-- Name: idx_item_compl_item; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_item_compl_item ON public.comanda_item_complementos USING btree (comanda_item_id);


--
-- TOC entry 3606 (class 1259 OID 18181)
-- Name: idx_itens_comanda; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_itens_comanda ON public.comanda_itens USING btree (comanda_id) WHERE (excluido_em IS NULL);


--
-- TOC entry 3607 (class 1259 OID 18182)
-- Name: idx_itens_fila_producao; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_itens_fila_producao ON public.comanda_itens USING btree (criado_em) WHERE (((status)::text = ANY ((ARRAY['pendente'::character varying, 'em_preparo'::character varying])::text[])) AND (excluido_em IS NULL));


--
-- TOC entry 3552 (class 1259 OID 17741)
-- Name: idx_mesas_estab_status; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_mesas_estab_status ON public.mesas USING btree (estabelecimento_id, status) WHERE (excluido_em IS NULL);


--
-- TOC entry 3596 (class 1259 OID 18088)
-- Name: idx_pagamentos_comanda; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_pagamentos_comanda ON public.pagamentos USING btree (comanda_id) WHERE ((status)::text = 'confirmado'::text);


--
-- TOC entry 3597 (class 1259 OID 18089)
-- Name: idx_pagamentos_data; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_pagamentos_data ON public.pagamentos USING btree (criado_em) WHERE ((status)::text = 'confirmado'::text);


--
-- TOC entry 3577 (class 1259 OID 17878)
-- Name: idx_produto_grupos_grupo; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_produto_grupos_grupo ON public.produto_grupos_complementos USING btree (grupo_complemento_id);


--
-- TOC entry 3560 (class 1259 OID 17793)
-- Name: idx_produtos_disponiveis; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_produtos_disponiveis ON public.produtos USING btree (estabelecimento_id, disponivel) WHERE ((excluido_em IS NULL) AND (ativo = true));


--
-- TOC entry 3561 (class 1259 OID 17792)
-- Name: idx_produtos_estab_categoria; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_produtos_estab_categoria ON public.produtos USING btree (estabelecimento_id, categoria_id, ordem) WHERE (excluido_em IS NULL);


--
-- TOC entry 3562 (class 1259 OID 17794)
-- Name: idx_produtos_nome_trgm; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_produtos_nome_trgm ON public.produtos USING gin (nome public.gin_trgm_ops) WHERE (excluido_em IS NULL);


--
-- TOC entry 3548 (class 1259 OID 17721)
-- Name: idx_usuarios_estab; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_usuarios_estab ON public.usuarios USING btree (estabelecimento_id) WHERE (excluido_em IS NULL);


--
-- TOC entry 3566 (class 1259 OID 17814)
-- Name: idx_variacoes_produto; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_variacoes_produto ON public.produto_variacoes USING btree (produto_id, ordem) WHERE ((excluido_em IS NULL) AND (ativo = true));


--
-- TOC entry 3559 (class 1259 OID 17759)
-- Name: uq_categorias_nome_por_estab; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX uq_categorias_nome_por_estab ON public.categorias USING btree (estabelecimento_id, nome) WHERE (excluido_em IS NULL);


--
-- TOC entry 3584 (class 1259 OID 17912)
-- Name: uq_clientes_cpf_por_estab; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX uq_clientes_cpf_por_estab ON public.clientes USING btree (estabelecimento_id, cpf) WHERE ((excluido_em IS NULL) AND (cpf IS NOT NULL));


--
-- TOC entry 3591 (class 1259 OID 17974)
-- Name: uq_comandas_mesa_ativa; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX uq_comandas_mesa_ativa ON public.comandas USING btree (mesa_id) WHERE ((mesa_id IS NOT NULL) AND ((status)::text = ANY ((ARRAY['aberta'::character varying, 'aguardando_pagamento'::character varying])::text[])));


--
-- TOC entry 3592 (class 1259 OID 17973)
-- Name: uq_comandas_numero_por_estab; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX uq_comandas_numero_por_estab ON public.comandas USING btree (estabelecimento_id, numero);


--
-- TOC entry 3576 (class 1259 OID 17859)
-- Name: uq_complementos_nome_por_grupo; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX uq_complementos_nome_por_grupo ON public.complementos USING btree (grupo_id, nome) WHERE (excluido_em IS NULL);


--
-- TOC entry 3547 (class 1259 OID 17699)
-- Name: uq_estabelecimentos_cnpj; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX uq_estabelecimentos_cnpj ON public.estabelecimentos USING btree (cnpj) WHERE ((excluido_em IS NULL) AND (cnpj IS NOT NULL));


--
-- TOC entry 3572 (class 1259 OID 17839)
-- Name: uq_grupos_nome_por_estab; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX uq_grupos_nome_por_estab ON public.grupos_complementos USING btree (estabelecimento_id, nome) WHERE (excluido_em IS NULL);


--
-- TOC entry 3555 (class 1259 OID 17740)
-- Name: uq_mesas_numero_por_estab; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX uq_mesas_numero_por_estab ON public.mesas USING btree (estabelecimento_id, numero) WHERE (excluido_em IS NULL);


--
-- TOC entry 3565 (class 1259 OID 17791)
-- Name: uq_produtos_codigo_por_estab; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX uq_produtos_codigo_por_estab ON public.produtos USING btree (estabelecimento_id, codigo) WHERE ((excluido_em IS NULL) AND (codigo IS NOT NULL));


--
-- TOC entry 3549 (class 1259 OID 17720)
-- Name: uq_usuarios_email_por_estab; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX uq_usuarios_email_por_estab ON public.usuarios USING btree (estabelecimento_id, email) WHERE (excluido_em IS NULL);


--
-- TOC entry 3569 (class 1259 OID 17813)
-- Name: uq_variacoes_nome_por_produto; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX uq_variacoes_nome_por_produto ON public.produto_variacoes USING btree (produto_id, nome) WHERE (excluido_em IS NULL);


--
-- TOC entry 3639 (class 2620 OID 17761)
-- Name: categorias trg_categorias_upd; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER trg_categorias_upd BEFORE UPDATE ON public.categorias FOR EACH ROW EXECUTE FUNCTION public.tg_set_atualizado_em();


--
-- TOC entry 3644 (class 2620 OID 17915)
-- Name: clientes trg_clientes_upd; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER trg_clientes_upd BEFORE UPDATE ON public.clientes FOR EACH ROW EXECUTE FUNCTION public.tg_set_atualizado_em();


--
-- TOC entry 3645 (class 2620 OID 18051)
-- Name: comandas trg_comanda_recalc_self; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER trg_comanda_recalc_self AFTER UPDATE OF desconto, taxa_servico ON public.comandas FOR EACH ROW EXECUTE FUNCTION public.tg_recalc_comanda_self();


--
-- TOC entry 3654 (class 2620 OID 18185)
-- Name: comanda_itens trg_comanda_recalc_via_item; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER trg_comanda_recalc_via_item AFTER INSERT OR DELETE OR UPDATE OF total, status ON public.comanda_itens FOR EACH ROW EXECUTE FUNCTION public.tg_recalc_comanda_via_item();


--
-- TOC entry 3646 (class 2620 OID 18041)
-- Name: comandas trg_comandas_numero; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER trg_comandas_numero BEFORE INSERT ON public.comandas FOR EACH ROW EXECUTE FUNCTION public.tg_gerar_numero_comanda();


--
-- TOC entry 3647 (class 2620 OID 17977)
-- Name: comandas trg_comandas_upd; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER trg_comandas_upd BEFORE UPDATE ON public.comandas FOR EACH ROW EXECUTE FUNCTION public.tg_set_atualizado_em();


--
-- TOC entry 3643 (class 2620 OID 17861)
-- Name: complementos trg_complementos_upd; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER trg_complementos_upd BEFORE UPDATE ON public.complementos FOR EACH ROW EXECUTE FUNCTION public.tg_set_atualizado_em();


--
-- TOC entry 3653 (class 2620 OID 18130)
-- Name: configuracoes_estabelecimento trg_config_upd; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER trg_config_upd BEFORE UPDATE ON public.configuracoes_estabelecimento FOR EACH ROW EXECUTE FUNCTION public.tg_set_atualizado_em();


--
-- TOC entry 3655 (class 2620 OID 18195)
-- Name: comanda_itens trg_descontar_estoque; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER trg_descontar_estoque AFTER INSERT ON public.comanda_itens FOR EACH ROW EXECUTE FUNCTION public.tg_descontar_estoque_item();


--
-- TOC entry 3656 (class 2620 OID 18197)
-- Name: comanda_itens trg_devolver_estoque; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER trg_devolver_estoque AFTER UPDATE OF status ON public.comanda_itens FOR EACH ROW EXECUTE FUNCTION public.tg_devolver_estoque_item();


--
-- TOC entry 3636 (class 2620 OID 17700)
-- Name: estabelecimentos trg_estabelecimentos_upd; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER trg_estabelecimentos_upd BEFORE UPDATE ON public.estabelecimentos FOR EACH ROW EXECUTE FUNCTION public.tg_set_atualizado_em();


--
-- TOC entry 3648 (class 2620 OID 18187)
-- Name: comandas trg_finalizar_itens_ao_fechar_comanda; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER trg_finalizar_itens_ao_fechar_comanda AFTER UPDATE OF status ON public.comandas FOR EACH ROW EXECUTE FUNCTION public.tg_finalizar_itens_ao_fechar_comanda();


--
-- TOC entry 3642 (class 2620 OID 17840)
-- Name: grupos_complementos trg_grupos_upd; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER trg_grupos_upd BEFORE UPDATE ON public.grupos_complementos FOR EACH ROW EXECUTE FUNCTION public.tg_set_atualizado_em();


--
-- TOC entry 3650 (class 2620 OID 18046)
-- Name: comanda_item_complementos trg_item_recalc_compl; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER trg_item_recalc_compl AFTER INSERT OR DELETE OR UPDATE ON public.comanda_item_complementos FOR EACH ROW EXECUTE FUNCTION public.tg_recalc_item_via_compl();


--
-- TOC entry 3657 (class 2620 OID 18184)
-- Name: comanda_itens trg_item_recalc_self; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER trg_item_recalc_self AFTER INSERT OR UPDATE OF quantidade, preco_unitario, desconto ON public.comanda_itens FOR EACH ROW EXECUTE FUNCTION public.tg_recalc_item_self();


--
-- TOC entry 3658 (class 2620 OID 18183)
-- Name: comanda_itens trg_itens_upd; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER trg_itens_upd BEFORE UPDATE ON public.comanda_itens FOR EACH ROW EXECUTE FUNCTION public.tg_set_atualizado_em();


--
-- TOC entry 3649 (class 2620 OID 18053)
-- Name: comandas trg_mesa_por_comanda; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER trg_mesa_por_comanda AFTER INSERT OR UPDATE OF status ON public.comandas FOR EACH ROW EXECUTE FUNCTION public.tg_mesa_por_comanda();


--
-- TOC entry 3638 (class 2620 OID 17742)
-- Name: mesas trg_mesas_upd; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER trg_mesas_upd BEFORE UPDATE ON public.mesas FOR EACH ROW EXECUTE FUNCTION public.tg_set_atualizado_em();


--
-- TOC entry 3651 (class 2620 OID 18093)
-- Name: pagamentos trg_pagamentos_fechar_auto; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER trg_pagamentos_fechar_auto AFTER INSERT OR UPDATE OF status ON public.pagamentos FOR EACH ROW EXECUTE FUNCTION public.tg_fechar_comanda_auto();


--
-- TOC entry 3652 (class 2620 OID 18091)
-- Name: pagamentos trg_pagamentos_validar; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER trg_pagamentos_validar BEFORE INSERT OR UPDATE ON public.pagamentos FOR EACH ROW EXECUTE FUNCTION public.tg_validar_pagamento();


--
-- TOC entry 3640 (class 2620 OID 17795)
-- Name: produtos trg_produtos_upd; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER trg_produtos_upd BEFORE UPDATE ON public.produtos FOR EACH ROW EXECUTE FUNCTION public.tg_set_atualizado_em();


--
-- TOC entry 3637 (class 2620 OID 17722)
-- Name: usuarios trg_usuarios_upd; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER trg_usuarios_upd BEFORE UPDATE ON public.usuarios FOR EACH ROW EXECUTE FUNCTION public.tg_set_atualizado_em();


--
-- TOC entry 3659 (class 2620 OID 18193)
-- Name: comanda_itens trg_validar_estoque; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER trg_validar_estoque BEFORE INSERT ON public.comanda_itens FOR EACH ROW EXECUTE FUNCTION public.tg_validar_estoque_item();


--
-- TOC entry 3641 (class 2620 OID 17815)
-- Name: produto_variacoes trg_variacoes_upd; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER trg_variacoes_upd BEFORE UPDATE ON public.produto_variacoes FOR EACH ROW EXECUTE FUNCTION public.tg_set_atualizado_em();


--
-- TOC entry 3610 (class 2606 OID 17754)
-- Name: categorias categorias_estabelecimento_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.categorias
    ADD CONSTRAINT categorias_estabelecimento_id_fkey FOREIGN KEY (estabelecimento_id) REFERENCES public.estabelecimentos(id) ON DELETE CASCADE;


--
-- TOC entry 3618 (class 2606 OID 17907)
-- Name: clientes clientes_estabelecimento_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.clientes
    ADD CONSTRAINT clientes_estabelecimento_id_fkey FOREIGN KEY (estabelecimento_id) REFERENCES public.estabelecimentos(id) ON DELETE CASCADE;


--
-- TOC entry 3619 (class 2606 OID 17923)
-- Name: comanda_contadores comanda_contadores_estabelecimento_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.comanda_contadores
    ADD CONSTRAINT comanda_contadores_estabelecimento_id_fkey FOREIGN KEY (estabelecimento_id) REFERENCES public.estabelecimentos(id) ON DELETE CASCADE;


--
-- TOC entry 3625 (class 2606 OID 18034)
-- Name: comanda_item_complementos comanda_item_complementos_complemento_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.comanda_item_complementos
    ADD CONSTRAINT comanda_item_complementos_complemento_id_fkey FOREIGN KEY (complemento_id) REFERENCES public.complementos(id) ON DELETE RESTRICT;


--
-- TOC entry 3632 (class 2606 OID 18161)
-- Name: comanda_itens comanda_itens_comanda_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.comanda_itens
    ADD CONSTRAINT comanda_itens_comanda_id_fkey FOREIGN KEY (comanda_id) REFERENCES public.comandas(id) ON DELETE CASCADE;


--
-- TOC entry 3633 (class 2606 OID 18176)
-- Name: comanda_itens comanda_itens_criado_por_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.comanda_itens
    ADD CONSTRAINT comanda_itens_criado_por_fkey FOREIGN KEY (criado_por) REFERENCES public.usuarios(id) ON DELETE RESTRICT;


--
-- TOC entry 3634 (class 2606 OID 18166)
-- Name: comanda_itens comanda_itens_produto_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.comanda_itens
    ADD CONSTRAINT comanda_itens_produto_id_fkey FOREIGN KEY (produto_id) REFERENCES public.produtos(id) ON DELETE RESTRICT;


--
-- TOC entry 3635 (class 2606 OID 18171)
-- Name: comanda_itens comanda_itens_produto_variacao_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.comanda_itens
    ADD CONSTRAINT comanda_itens_produto_variacao_id_fkey FOREIGN KEY (produto_variacao_id) REFERENCES public.produto_variacoes(id) ON DELETE RESTRICT;


--
-- TOC entry 3620 (class 2606 OID 17958)
-- Name: comandas comandas_cliente_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.comandas
    ADD CONSTRAINT comandas_cliente_id_fkey FOREIGN KEY (cliente_id) REFERENCES public.clientes(id) ON DELETE RESTRICT;


--
-- TOC entry 3621 (class 2606 OID 17948)
-- Name: comandas comandas_estabelecimento_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.comandas
    ADD CONSTRAINT comandas_estabelecimento_id_fkey FOREIGN KEY (estabelecimento_id) REFERENCES public.estabelecimentos(id) ON DELETE CASCADE;


--
-- TOC entry 3622 (class 2606 OID 17953)
-- Name: comandas comandas_mesa_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.comandas
    ADD CONSTRAINT comandas_mesa_id_fkey FOREIGN KEY (mesa_id) REFERENCES public.mesas(id) ON DELETE RESTRICT;


--
-- TOC entry 3623 (class 2606 OID 17963)
-- Name: comandas comandas_usuario_abertura_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.comandas
    ADD CONSTRAINT comandas_usuario_abertura_id_fkey FOREIGN KEY (usuario_abertura_id) REFERENCES public.usuarios(id) ON DELETE RESTRICT;


--
-- TOC entry 3624 (class 2606 OID 17968)
-- Name: comandas comandas_usuario_fechamento_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.comandas
    ADD CONSTRAINT comandas_usuario_fechamento_id_fkey FOREIGN KEY (usuario_fechamento_id) REFERENCES public.usuarios(id) ON DELETE RESTRICT;


--
-- TOC entry 3615 (class 2606 OID 17854)
-- Name: complementos complementos_grupo_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.complementos
    ADD CONSTRAINT complementos_grupo_id_fkey FOREIGN KEY (grupo_id) REFERENCES public.grupos_complementos(id) ON DELETE CASCADE;


--
-- TOC entry 3631 (class 2606 OID 18125)
-- Name: configuracoes_estabelecimento configuracoes_estabelecimento_estabelecimento_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.configuracoes_estabelecimento
    ADD CONSTRAINT configuracoes_estabelecimento_estabelecimento_id_fkey FOREIGN KEY (estabelecimento_id) REFERENCES public.estabelecimentos(id) ON DELETE CASCADE;


--
-- TOC entry 3629 (class 2606 OID 18106)
-- Name: eventos_comanda eventos_comanda_comanda_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.eventos_comanda
    ADD CONSTRAINT eventos_comanda_comanda_id_fkey FOREIGN KEY (comanda_id) REFERENCES public.comandas(id) ON DELETE CASCADE;


--
-- TOC entry 3630 (class 2606 OID 18111)
-- Name: eventos_comanda eventos_comanda_usuario_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.eventos_comanda
    ADD CONSTRAINT eventos_comanda_usuario_id_fkey FOREIGN KEY (usuario_id) REFERENCES public.usuarios(id) ON DELETE SET NULL;


--
-- TOC entry 3614 (class 2606 OID 17834)
-- Name: grupos_complementos grupos_complementos_estabelecimento_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.grupos_complementos
    ADD CONSTRAINT grupos_complementos_estabelecimento_id_fkey FOREIGN KEY (estabelecimento_id) REFERENCES public.estabelecimentos(id) ON DELETE CASCADE;


--
-- TOC entry 3609 (class 2606 OID 17735)
-- Name: mesas mesas_estabelecimento_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.mesas
    ADD CONSTRAINT mesas_estabelecimento_id_fkey FOREIGN KEY (estabelecimento_id) REFERENCES public.estabelecimentos(id) ON DELETE CASCADE;


--
-- TOC entry 3626 (class 2606 OID 18083)
-- Name: pagamentos pagamentos_cancelado_por_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.pagamentos
    ADD CONSTRAINT pagamentos_cancelado_por_fkey FOREIGN KEY (cancelado_por) REFERENCES public.usuarios(id) ON DELETE RESTRICT;


--
-- TOC entry 3627 (class 2606 OID 18073)
-- Name: pagamentos pagamentos_comanda_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.pagamentos
    ADD CONSTRAINT pagamentos_comanda_id_fkey FOREIGN KEY (comanda_id) REFERENCES public.comandas(id) ON DELETE RESTRICT;


--
-- TOC entry 3628 (class 2606 OID 18078)
-- Name: pagamentos pagamentos_registrado_por_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.pagamentos
    ADD CONSTRAINT pagamentos_registrado_por_fkey FOREIGN KEY (registrado_por) REFERENCES public.usuarios(id) ON DELETE RESTRICT;


--
-- TOC entry 3616 (class 2606 OID 17873)
-- Name: produto_grupos_complementos produto_grupos_complementos_grupo_complemento_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.produto_grupos_complementos
    ADD CONSTRAINT produto_grupos_complementos_grupo_complemento_id_fkey FOREIGN KEY (grupo_complemento_id) REFERENCES public.grupos_complementos(id) ON DELETE CASCADE;


--
-- TOC entry 3617 (class 2606 OID 17868)
-- Name: produto_grupos_complementos produto_grupos_complementos_produto_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.produto_grupos_complementos
    ADD CONSTRAINT produto_grupos_complementos_produto_id_fkey FOREIGN KEY (produto_id) REFERENCES public.produtos(id) ON DELETE CASCADE;


--
-- TOC entry 3613 (class 2606 OID 17808)
-- Name: produto_variacoes produto_variacoes_produto_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.produto_variacoes
    ADD CONSTRAINT produto_variacoes_produto_id_fkey FOREIGN KEY (produto_id) REFERENCES public.produtos(id) ON DELETE CASCADE;


--
-- TOC entry 3611 (class 2606 OID 17786)
-- Name: produtos produtos_categoria_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.produtos
    ADD CONSTRAINT produtos_categoria_id_fkey FOREIGN KEY (categoria_id) REFERENCES public.categorias(id) ON DELETE RESTRICT;


--
-- TOC entry 3612 (class 2606 OID 17781)
-- Name: produtos produtos_estabelecimento_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.produtos
    ADD CONSTRAINT produtos_estabelecimento_id_fkey FOREIGN KEY (estabelecimento_id) REFERENCES public.estabelecimentos(id) ON DELETE CASCADE;


--
-- TOC entry 3608 (class 2606 OID 17715)
-- Name: usuarios usuarios_estabelecimento_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.usuarios
    ADD CONSTRAINT usuarios_estabelecimento_id_fkey FOREIGN KEY (estabelecimento_id) REFERENCES public.estabelecimentos(id) ON DELETE CASCADE;


-- Completed on 2026-12-03 09:22:36 -04

--
-- PostgreSQL database dump complete
--

\unrestrict RxTLvIlFpUCGjENHL27S4VJ2lhmiZfP8U9Rcnumpfi9u6bo5SZYRkGDsv7htt5N

--
-- Database "postgres" dump
--

\connect postgres

--
-- PostgreSQL database dump
--

\restrict OaWqAvw8LLbFhpIffnpQo2uPgGIha6fAPawM8S8KJy5hjWJkk2lvnAJtldcUZRZ

-- Dumped from database version 16.15 (Ubuntu 16.15-0ubuntu0.24.04.1)
-- Dumped by pg_dump version 16.15 (Ubuntu 16.15-0ubuntu0.24.04.1)

-- Started on 2026-12-03 09:22:36 -04

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

-- Completed on 2026-12-03 09:22:36 -04

--
-- PostgreSQL database dump complete
--

\unrestrict OaWqAvw8LLbFhpIffnpQo2uPgGIha6fAPawM8S8KJy5hjWJkk2lvnAJtldcUZRZ

-- Completed on 2026-12-03 09:22:36 -04

--
-- PostgreSQL database cluster dump complete
--

