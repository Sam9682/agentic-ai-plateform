--
-- PostgreSQL database dump
--

\restrict t4AEIddEtdveLVRDNTWcMaz6HVFt9GeRbLCK5nfOUE8TTqD405HGatGIaQOwAvn

-- Dumped from database version 18.7 (Ubuntu 18.7-0ubuntu0.26.04.1)
-- Dumped by pg_dump version 18.7 (Ubuntu 18.7-0ubuntu0.26.04.1)

-- Started on 2026-12-18 16:24:21 UTC

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET transaction_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

DROP DATABASE IF EXISTS ai_swautomorph;
--
-- TOC entry 4429 (class 1262 OID 21871)
-- Name: ai_swautomorph; Type: DATABASE; Schema: -; Owner: swautomorph
--

CREATE DATABASE ai_swautomorph WITH TEMPLATE = template0 ENCODING = 'UTF8' LOCALE_PROVIDER = libc LOCALE = 'C.UTF-8';


ALTER DATABASE ai_swautomorph OWNER TO swautomorph;

\unrestrict t4AEIddEtdveLVRDNTWcMaz6HVFt9GeRbLCK5nfOUE8TTqD405HGatGIaQOwAvn
\connect ai_swautomorph
\restrict t4AEIddEtdveLVRDNTWcMaz6HVFt9GeRbLCK5nfOUE8TTqD405HGatGIaQOwAvn

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET transaction_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- TOC entry 2 (class 3079 OID 21872)
-- Name: uuid-ossp; Type: EXTENSION; Schema: -; Owner: -
--

CREATE EXTENSION IF NOT EXISTS "uuid-ossp" WITH SCHEMA public;


--
-- TOC entry 4430 (class 0 OID 0)
-- Dependencies: 2
-- Name: EXTENSION "uuid-ossp"; Type: COMMENT; Schema: -; Owner: 
--

COMMENT ON EXTENSION "uuid-ossp" IS 'generate universally unique identifiers (UUIDs)';


--
-- TOC entry 329 (class 1255 OID 26545)
-- Name: agent_events_guard_update(); Type: FUNCTION; Schema: public; Owner: swautomorph
--

CREATE FUNCTION public.agent_events_guard_update() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF OLD.record_hash IS NOT NULL THEN
        RAISE EXCEPTION 'agent_events row % is sealed and immutable', OLD.id;
    END IF;
    IF (to_jsonb(NEW) - ARRAY['chain_seq', 'prev_hash', 'record_hash'])
       IS DISTINCT FROM
       (to_jsonb(OLD) - ARRAY['chain_seq', 'prev_hash', 'record_hash']) THEN
        RAISE EXCEPTION 'agent_events is append-only: content of row % cannot change', OLD.id;
    END IF;
    RETURN NEW;
END;
$$;


ALTER FUNCTION public.agent_events_guard_update() OWNER TO swautomorph;

--
-- TOC entry 328 (class 1255 OID 22195)
-- Name: update_updated_at_column(); Type: FUNCTION; Schema: public; Owner: swautomorph
--

CREATE FUNCTION public.update_updated_at_column() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    NEW.updated_at = CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$$;


ALTER FUNCTION public.update_updated_at_column() OWNER TO swautomorph;

SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- TOC entry 303 (class 1259 OID 24293)
-- Name: agent_anomalies; Type: TABLE; Schema: public; Owner: swautomorph
--

CREATE TABLE public.agent_anomalies (
    id bigint NOT NULL,
    tenant_id bigint NOT NULL,
    agent_identity character varying(512),
    rule_id character varying(128) NOT NULL,
    severity character varying(16) DEFAULT 'LOW'::character varying NOT NULL,
    risk_score integer DEFAULT 0 NOT NULL,
    evidence jsonb DEFAULT '[]'::jsonb NOT NULL,
    status character varying(16) DEFAULT 'open'::character varying NOT NULL,
    detected_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    anomaly_ref character varying(64),
    runtime_id character varying(255),
    session_id character varying(255),
    recommended_action character varying(32),
    enforcement_status character varying(32) DEFAULT 'pending'::character varying,
    agent_db_id bigint,
    trace_id character varying(128),
    category character varying(16),
    observed_facts jsonb,
    inference text,
    confidence_label character varying(16),
    rule_version character varying(32),
    enforcement_action character varying(32),
    source_event_id character varying(128),
    dedupe_key character varying(255),
    CONSTRAINT agent_anomalies_severity_check CHECK (((severity)::text = ANY ((ARRAY['INFO'::character varying, 'LOW'::character varying, 'MEDIUM'::character varying, 'HIGH'::character varying, 'CRITICAL'::character varying])::text[]))),
    CONSTRAINT agent_anomalies_status_check CHECK (((status)::text = ANY ((ARRAY['open'::character varying, 'acknowledged'::character varying, 'resolved'::character varying])::text[])))
);


ALTER TABLE public.agent_anomalies OWNER TO swautomorph;

--
-- TOC entry 302 (class 1259 OID 24292)
-- Name: agent_anomalies_id_seq; Type: SEQUENCE; Schema: public; Owner: swautomorph
--

CREATE SEQUENCE public.agent_anomalies_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.agent_anomalies_id_seq OWNER TO swautomorph;

--
-- TOC entry 4431 (class 0 OID 0)
-- Dependencies: 302
-- Name: agent_anomalies_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: swautomorph
--

ALTER SEQUENCE public.agent_anomalies_id_seq OWNED BY public.agent_anomalies.id;


--
-- TOC entry 317 (class 1259 OID 26505)
-- Name: agent_baselines; Type: TABLE; Schema: public; Owner: swautomorph
--

CREATE TABLE public.agent_baselines (
    id bigint NOT NULL,
    tenant_id bigint NOT NULL,
    agent_id bigint NOT NULL,
    metric character varying(64) NOT NULL,
    window_seconds integer DEFAULT 300 NOT NULL,
    mean double precision,
    stddev double precision,
    sample_count integer DEFAULT 0 NOT NULL,
    excluded_windows integer DEFAULT 0 NOT NULL,
    runtime_reported_ratio double precision,
    confidence character varying(16) DEFAULT 'insufficient'::character varying NOT NULL,
    computed_at timestamp with time zone,
    reset_at timestamp with time zone,
    reset_by_user_id bigint
);


ALTER TABLE public.agent_baselines OWNER TO swautomorph;

--
-- TOC entry 316 (class 1259 OID 26504)
-- Name: agent_baselines_id_seq; Type: SEQUENCE; Schema: public; Owner: swautomorph
--

CREATE SEQUENCE public.agent_baselines_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.agent_baselines_id_seq OWNER TO swautomorph;

--
-- TOC entry 4432 (class 0 OID 0)
-- Dependencies: 316
-- Name: agent_baselines_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: swautomorph
--

ALTER SEQUENCE public.agent_baselines_id_seq OWNED BY public.agent_baselines.id;


--
-- TOC entry 315 (class 1259 OID 26460)
-- Name: agent_behavior_rules; Type: TABLE; Schema: public; Owner: swautomorph
--

CREATE TABLE public.agent_behavior_rules (
    id bigint NOT NULL,
    tenant_id bigint NOT NULL,
    agent_id bigint,
    rule_key character varying(128) NOT NULL,
    version integer DEFAULT 1 NOT NULL,
    enabled boolean DEFAULT true NOT NULL,
    kind character varying(16) DEFAULT 'override'::character varying NOT NULL,
    category character varying(16),
    matcher jsonb DEFAULT '{}'::jsonb NOT NULL,
    threshold integer,
    window_seconds integer,
    risk_level character varying(16),
    enforcement_action character varying(32),
    description text,
    created_by_user_id bigint,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT agent_behavior_rules_action_check CHECK (((enforcement_action IS NULL) OR ((enforcement_action)::text = ANY ((ARRAY['ALERT'::character varying, 'REQUIRE_APPROVAL'::character varying, 'DENY'::character varying, 'RATE_LIMIT'::character varying, 'REVOKE_PERMISSION'::character varying, 'QUARANTINE'::character varying])::text[])))),
    CONSTRAINT agent_behavior_rules_kind_check CHECK (((kind)::text = ANY ((ARRAY['override'::character varying, 'threshold'::character varying])::text[]))),
    CONSTRAINT agent_behavior_rules_risk_check CHECK (((risk_level IS NULL) OR ((risk_level)::text = ANY ((ARRAY['info'::character varying, 'low'::character varying, 'medium'::character varying, 'high'::character varying, 'critical'::character varying])::text[])))),
    CONSTRAINT agent_behavior_rules_threshold_check CHECK ((((threshold IS NULL) OR (threshold > 0)) AND ((window_seconds IS NULL) OR ((window_seconds > 0) AND (window_seconds <= 86400)))))
);


ALTER TABLE public.agent_behavior_rules OWNER TO swautomorph;

--
-- TOC entry 314 (class 1259 OID 26459)
-- Name: agent_behavior_rules_id_seq; Type: SEQUENCE; Schema: public; Owner: swautomorph
--

CREATE SEQUENCE public.agent_behavior_rules_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.agent_behavior_rules_id_seq OWNER TO swautomorph;

--
-- TOC entry 4433 (class 0 OID 0)
-- Dependencies: 314
-- Name: agent_behavior_rules_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: swautomorph
--

ALTER SEQUENCE public.agent_behavior_rules_id_seq OWNED BY public.agent_behavior_rules.id;


--
-- TOC entry 307 (class 1259 OID 24598)
-- Name: agent_cost_records; Type: TABLE; Schema: public; Owner: swautomorph
--

CREATE TABLE public.agent_cost_records (
    id bigint NOT NULL,
    tenant_id bigint NOT NULL,
    agent_identity character varying(512),
    parent_task_id bigint,
    delegation_id character varying(64),
    usage jsonb DEFAULT '{}'::jsonb NOT NULL,
    estimated_cost numeric(18,6) DEFAULT 0 NOT NULL,
    data_source character varying(16),
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT agent_cost_records_data_source_check CHECK (((data_source)::text = ANY ((ARRAY['MEASURED'::character varying, 'ESTIMATED'::character varying, 'MIXED'::character varying])::text[])))
);


ALTER TABLE public.agent_cost_records OWNER TO swautomorph;

--
-- TOC entry 306 (class 1259 OID 24597)
-- Name: agent_cost_records_id_seq; Type: SEQUENCE; Schema: public; Owner: swautomorph
--

CREATE SEQUENCE public.agent_cost_records_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.agent_cost_records_id_seq OWNER TO swautomorph;

--
-- TOC entry 4434 (class 0 OID 0)
-- Dependencies: 306
-- Name: agent_cost_records_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: swautomorph
--

ALTER SEQUENCE public.agent_cost_records_id_seq OWNED BY public.agent_cost_records.id;


--
-- TOC entry 277 (class 1259 OID 23822)
-- Name: agent_credentials; Type: TABLE; Schema: public; Owner: swautomorph
--

CREATE TABLE public.agent_credentials (
    id bigint NOT NULL,
    tenant_id bigint NOT NULL,
    agent_id character varying(255),
    name character varying(255) NOT NULL,
    kind character varying(64) DEFAULT 'generic'::character varying NOT NULL,
    scope character varying(512) DEFAULT ''::character varying NOT NULL,
    ciphertext text NOT NULL,
    status character varying(32) DEFAULT 'active'::character varying NOT NULL,
    rotated_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    key_version character varying(8),
    CONSTRAINT agent_credentials_status_check CHECK (((status)::text = ANY ((ARRAY['active'::character varying, 'revoked'::character varying])::text[])))
);


ALTER TABLE public.agent_credentials OWNER TO swautomorph;

--
-- TOC entry 276 (class 1259 OID 23821)
-- Name: agent_credentials_id_seq; Type: SEQUENCE; Schema: public; Owner: swautomorph
--

CREATE SEQUENCE public.agent_credentials_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.agent_credentials_id_seq OWNER TO swautomorph;

--
-- TOC entry 4435 (class 0 OID 0)
-- Dependencies: 276
-- Name: agent_credentials_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: swautomorph
--

ALTER SEQUENCE public.agent_credentials_id_seq OWNED BY public.agent_credentials.id;


--
-- TOC entry 275 (class 1259 OID 23783)
-- Name: agent_events; Type: TABLE; Schema: public; Owner: swautomorph
--

CREATE TABLE public.agent_events (
    id bigint NOT NULL,
    event_id character varying(128) NOT NULL,
    tenant_id bigint NOT NULL,
    agent_id character varying(255),
    execution_id character varying(255),
    event_type character varying(128) NOT NULL,
    source character varying(128) NOT NULL,
    action jsonb DEFAULT '{}'::jsonb NOT NULL,
    decision character varying(32),
    risk_score integer DEFAULT 0 NOT NULL,
    severity character varying(16) DEFAULT 'INFO'::character varying NOT NULL,
    correlation_id character varying(128),
    occurred_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    recorded_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    trace_id character varying(128),
    session_id character varying(255),
    task_id character varying(255),
    parent_event_id character varying(128),
    category character varying(16),
    normalized_action character varying(255),
    resource text,
    outcome character varying(16),
    duration_ms integer,
    ingest_source character varying(32) DEFAULT 'control_plane'::character varying NOT NULL,
    ingest_principal character varying(255),
    chain_seq bigint,
    prev_hash character varying(64),
    record_hash character varying(64),
    CONSTRAINT agent_events_category_check CHECK (((category IS NULL) OR ((category)::text = ANY ((ARRAY['PROCESS'::character varying, 'SHELL'::character varying, 'FILESYSTEM'::character varying, 'NETWORK'::character varying, 'MCP'::character varying, 'LLM'::character varying, 'API'::character varying, 'DATABASE'::character varying, 'RUNTIME'::character varying, 'SECURITY'::character varying, 'RESOURCE'::character varying])::text[])))),
    CONSTRAINT agent_events_decision_check CHECK (((decision IS NULL) OR ((decision)::text = ANY ((ARRAY['ALLOW'::character varying, 'DENY'::character varying, 'REQUIRE_APPROVAL'::character varying, 'QUARANTINE'::character varying])::text[])))),
    CONSTRAINT agent_events_duration_check CHECK (((duration_ms IS NULL) OR (duration_ms >= 0))),
    CONSTRAINT agent_events_ingest_source_check CHECK (((ingest_source)::text = ANY ((ARRAY['control_plane'::character varying, 'runtime_reported'::character varying])::text[]))),
    CONSTRAINT agent_events_outcome_check CHECK (((outcome IS NULL) OR ((outcome)::text = ANY ((ARRAY['SUCCESS'::character varying, 'FAILURE'::character varying, 'DENIED'::character varying, 'UNKNOWN'::character varying])::text[])))),
    CONSTRAINT agent_events_risk_score_check CHECK (((risk_score >= 0) AND (risk_score <= 100))),
    CONSTRAINT agent_events_severity_check CHECK (((severity)::text = ANY ((ARRAY['INFO'::character varying, 'LOW'::character varying, 'MEDIUM'::character varying, 'HIGH'::character varying, 'CRITICAL'::character varying])::text[])))
);


ALTER TABLE public.agent_events OWNER TO swautomorph;

--
-- TOC entry 274 (class 1259 OID 23782)
-- Name: agent_events_id_seq; Type: SEQUENCE; Schema: public; Owner: swautomorph
--

CREATE SEQUENCE public.agent_events_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.agent_events_id_seq OWNER TO swautomorph;

--
-- TOC entry 4436 (class 0 OID 0)
-- Dependencies: 274
-- Name: agent_events_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: swautomorph
--

ALTER SEQUENCE public.agent_events_id_seq OWNED BY public.agent_events.id;


--
-- TOC entry 287 (class 1259 OID 24025)
-- Name: agent_executions; Type: TABLE; Schema: public; Owner: swautomorph
--

CREATE TABLE public.agent_executions (
    id bigint NOT NULL,
    tenant_id bigint NOT NULL,
    agent_id bigint NOT NULL,
    execution_ref character varying(255) NOT NULL,
    server_id bigint,
    container_id text,
    status character varying(32) DEFAULT 'STARTING'::character varying NOT NULL,
    detail jsonb DEFAULT '{}'::jsonb NOT NULL,
    started_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    ended_at timestamp with time zone,
    session_id text,
    runtime_handle text,
    runtime_adapter character varying(64),
    CONSTRAINT agent_executions_status_check CHECK (((status)::text = ANY ((ARRAY['STARTING'::character varying, 'RUNNING'::character varying, 'STOPPING'::character varying, 'STOPPED'::character varying, 'FAILED'::character varying, 'UNHEALTHY'::character varying, 'QUARANTINED'::character varying, 'TERMINATED'::character varying])::text[])))
);


ALTER TABLE public.agent_executions OWNER TO swautomorph;

--
-- TOC entry 286 (class 1259 OID 24024)
-- Name: agent_executions_id_seq; Type: SEQUENCE; Schema: public; Owner: swautomorph
--

CREATE SEQUENCE public.agent_executions_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.agent_executions_id_seq OWNER TO swautomorph;

--
-- TOC entry 4437 (class 0 OID 0)
-- Dependencies: 286
-- Name: agent_executions_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: swautomorph
--

ALTER SEQUENCE public.agent_executions_id_seq OWNED BY public.agent_executions.id;


--
-- TOC entry 313 (class 1259 OID 26422)
-- Name: agent_ingest_tokens; Type: TABLE; Schema: public; Owner: swautomorph
--

CREATE TABLE public.agent_ingest_tokens (
    id bigint NOT NULL,
    tenant_id bigint NOT NULL,
    agent_id bigint NOT NULL,
    token_hash character varying(128) NOT NULL,
    token_prefix character varying(32) NOT NULL,
    scope character varying(64) DEFAULT 'telemetry:ingest'::character varying NOT NULL,
    expires_at timestamp with time zone NOT NULL,
    revoked boolean DEFAULT false NOT NULL,
    revoked_at timestamp with time zone,
    created_by_user_id bigint,
    last_used_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


ALTER TABLE public.agent_ingest_tokens OWNER TO swautomorph;

--
-- TOC entry 312 (class 1259 OID 26421)
-- Name: agent_ingest_tokens_id_seq; Type: SEQUENCE; Schema: public; Owner: swautomorph
--

CREATE SEQUENCE public.agent_ingest_tokens_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.agent_ingest_tokens_id_seq OWNER TO swautomorph;

--
-- TOC entry 4438 (class 0 OID 0)
-- Dependencies: 312
-- Name: agent_ingest_tokens_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: swautomorph
--

ALTER SEQUENCE public.agent_ingest_tokens_id_seq OWNED BY public.agent_ingest_tokens.id;


--
-- TOC entry 293 (class 1259 OID 24149)
-- Name: agent_permissions; Type: TABLE; Schema: public; Owner: swautomorph
--

CREATE TABLE public.agent_permissions (
    id bigint NOT NULL,
    tenant_id bigint NOT NULL,
    agent_id bigint NOT NULL,
    action_glob character varying(255) NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


ALTER TABLE public.agent_permissions OWNER TO swautomorph;

--
-- TOC entry 292 (class 1259 OID 24148)
-- Name: agent_permissions_id_seq; Type: SEQUENCE; Schema: public; Owner: swautomorph
--

CREATE SEQUENCE public.agent_permissions_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.agent_permissions_id_seq OWNER TO swautomorph;

--
-- TOC entry 4439 (class 0 OID 0)
-- Dependencies: 292
-- Name: agent_permissions_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: swautomorph
--

ALTER SEQUENCE public.agent_permissions_id_seq OWNED BY public.agent_permissions.id;


--
-- TOC entry 281 (class 1259 OID 23887)
-- Name: agent_runtimes; Type: TABLE; Schema: public; Owner: swautomorph
--

CREATE TABLE public.agent_runtimes (
    id bigint NOT NULL,
    tenant_id bigint NOT NULL,
    identifier character varying(128) NOT NULL,
    name character varying(255) NOT NULL,
    version character varying(64) NOT NULL,
    vendor character varying(255),
    install_source text,
    install_method jsonb DEFAULT '{}'::jsonb NOT NULL,
    supported_protocols jsonb DEFAULT '[]'::jsonb NOT NULL,
    dependencies jsonb DEFAULT '[]'::jsonb NOT NULL,
    required_permissions jsonb DEFAULT '[]'::jsonb NOT NULL,
    execution_modes jsonb DEFAULT '[]'::jsonb NOT NULL,
    health_check jsonb DEFAULT '{}'::jsonb NOT NULL,
    config_schema jsonb DEFAULT '{}'::jsonb NOT NULL,
    status character varying(32) DEFAULT 'registered'::character varying NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT agent_runtimes_status_check CHECK (((status)::text = ANY ((ARRAY['registered'::character varying, 'disabled'::character varying])::text[])))
);


ALTER TABLE public.agent_runtimes OWNER TO swautomorph;

--
-- TOC entry 280 (class 1259 OID 23886)
-- Name: agent_runtimes_id_seq; Type: SEQUENCE; Schema: public; Owner: swautomorph
--

CREATE SEQUENCE public.agent_runtimes_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.agent_runtimes_id_seq OWNER TO swautomorph;

--
-- TOC entry 4440 (class 0 OID 0)
-- Dependencies: 280
-- Name: agent_runtimes_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: swautomorph
--

ALTER SEQUENCE public.agent_runtimes_id_seq OWNED BY public.agent_runtimes.id;


--
-- TOC entry 279 (class 1259 OID 23853)
-- Name: agent_scoped_tokens; Type: TABLE; Schema: public; Owner: swautomorph
--

CREATE TABLE public.agent_scoped_tokens (
    id bigint NOT NULL,
    tenant_id bigint NOT NULL,
    credential_id bigint NOT NULL,
    agent_id character varying(255),
    token_hash character varying(128) NOT NULL,
    scope character varying(512) DEFAULT ''::character varying NOT NULL,
    expires_at timestamp with time zone NOT NULL,
    revoked boolean DEFAULT false NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


ALTER TABLE public.agent_scoped_tokens OWNER TO swautomorph;

--
-- TOC entry 278 (class 1259 OID 23852)
-- Name: agent_scoped_tokens_id_seq; Type: SEQUENCE; Schema: public; Owner: swautomorph
--

CREATE SEQUENCE public.agent_scoped_tokens_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.agent_scoped_tokens_id_seq OWNER TO swautomorph;

--
-- TOC entry 4441 (class 0 OID 0)
-- Dependencies: 278
-- Name: agent_scoped_tokens_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: swautomorph
--

ALTER SEQUENCE public.agent_scoped_tokens_id_seq OWNED BY public.agent_scoped_tokens.id;


--
-- TOC entry 289 (class 1259 OID 24064)
-- Name: agent_tasks; Type: TABLE; Schema: public; Owner: swautomorph
--

CREATE TABLE public.agent_tasks (
    id bigint NOT NULL,
    tenant_id bigint NOT NULL,
    agent_id bigint NOT NULL,
    task_ref character varying(255) NOT NULL,
    operation character varying(128) DEFAULT 'prompt'::character varying NOT NULL,
    payload jsonb DEFAULT '{}'::jsonb NOT NULL,
    initiator_user_id bigint,
    priority integer DEFAULT 100 NOT NULL,
    status character varying(32) DEFAULT 'pending'::character varying NOT NULL,
    policy_context jsonb DEFAULT '{}'::jsonb NOT NULL,
    result_ref text,
    result jsonb,
    attempts integer DEFAULT 0 NOT NULL,
    max_attempts integer DEFAULT 1 NOT NULL,
    timeout_seconds integer DEFAULT 1800 NOT NULL,
    cancel_requested boolean DEFAULT false NOT NULL,
    worker_id character varying(128),
    deadline timestamp with time zone,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    started_at timestamp with time zone,
    finished_at timestamp with time zone,
    idempotency_key character varying(255),
    parent_task_id bigint,
    depends_on jsonb DEFAULT '[]'::jsonb,
    role_name character varying(64),
    lease_expires_at timestamp with time zone,
    heartbeat_at timestamp with time zone,
    CONSTRAINT agent_tasks_status_check CHECK (((status)::text = ANY ((ARRAY['pending'::character varying, 'claimed'::character varying, 'running'::character varying, 'succeeded'::character varying, 'failed'::character varying, 'cancelled'::character varying, 'timeout'::character varying, 'timed_out'::character varying, 'denied'::character varying])::text[])))
);


ALTER TABLE public.agent_tasks OWNER TO swautomorph;

--
-- TOC entry 288 (class 1259 OID 24063)
-- Name: agent_tasks_id_seq; Type: SEQUENCE; Schema: public; Owner: swautomorph
--

CREATE SEQUENCE public.agent_tasks_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.agent_tasks_id_seq OWNER TO swautomorph;

--
-- TOC entry 4442 (class 0 OID 0)
-- Dependencies: 288
-- Name: agent_tasks_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: swautomorph
--

ALTER SEQUENCE public.agent_tasks_id_seq OWNED BY public.agent_tasks.id;


--
-- TOC entry 285 (class 1259 OID 23970)
-- Name: agents; Type: TABLE; Schema: public; Owner: swautomorph
--

CREATE TABLE public.agents (
    id bigint NOT NULL,
    tenant_id bigint NOT NULL,
    identity character varying(512) NOT NULL,
    name character varying(255) NOT NULL,
    runtime_id bigint NOT NULL,
    environment_id bigint,
    owner_user_id bigint,
    status character varying(32) DEFAULT 'REGISTERED'::character varying NOT NULL,
    configuration jsonb DEFAULT '{}'::jsonb NOT NULL,
    permissions jsonb DEFAULT '[]'::jsonb NOT NULL,
    policy_refs jsonb DEFAULT '[]'::jsonb NOT NULL,
    credential_refs jsonb DEFAULT '[]'::jsonb NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT agents_status_check CHECK (((status)::text = ANY ((ARRAY['REGISTERED'::character varying, 'INSTALLING'::character varying, 'INSTALLED'::character varying, 'CONFIGURING'::character varying, 'READY'::character varying, 'STARTING'::character varying, 'RUNNING'::character varying, 'STOPPING'::character varying, 'STOPPED'::character varying, 'FAILED'::character varying, 'UNHEALTHY'::character varying, 'QUARANTINED'::character varying, 'TERMINATED'::character varying])::text[])))
);


ALTER TABLE public.agents OWNER TO swautomorph;

--
-- TOC entry 284 (class 1259 OID 23969)
-- Name: agents_id_seq; Type: SEQUENCE; Schema: public; Owner: swautomorph
--

CREATE SEQUENCE public.agents_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.agents_id_seq OWNER TO swautomorph;

--
-- TOC entry 4443 (class 0 OID 0)
-- Dependencies: 284
-- Name: agents_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: swautomorph
--

ALTER SEQUENCE public.agents_id_seq OWNED BY public.agents.id;


--
-- TOC entry 233 (class 1259 OID 22014)
-- Name: application_costs; Type: TABLE; Schema: public; Owner: swautomorph
--

CREATE TABLE public.application_costs (
    id bigint NOT NULL,
    application_id bigint NOT NULL,
    cost_per_day numeric(10,2) DEFAULT 1.0,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP
);


ALTER TABLE public.application_costs OWNER TO swautomorph;

--
-- TOC entry 232 (class 1259 OID 22013)
-- Name: application_costs_id_seq; Type: SEQUENCE; Schema: public; Owner: swautomorph
--

CREATE SEQUENCE public.application_costs_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.application_costs_id_seq OWNER TO swautomorph;

--
-- TOC entry 4444 (class 0 OID 0)
-- Dependencies: 232
-- Name: application_costs_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: swautomorph
--

ALTER SEQUENCE public.application_costs_id_seq OWNED BY public.application_costs.id;


--
-- TOC entry 223 (class 1259 OID 21903)
-- Name: applications; Type: TABLE; Schema: public; Owner: swautomorph
--

CREATE TABLE public.applications (
    id bigint NOT NULL,
    name character varying(255) NOT NULL,
    url text,
    description text,
    git_url text,
    git_remote_url text,
    git_local_url text,
    git_repo_size integer DEFAULT 50,
    docker_build_duration integer,
    docker_start_duration integer,
    docker_stop_duration integer,
    docker_ps_duration integer,
    docker_compose_ports text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP
);


ALTER TABLE public.applications OWNER TO swautomorph;

--
-- TOC entry 222 (class 1259 OID 21902)
-- Name: applications_id_seq; Type: SEQUENCE; Schema: public; Owner: swautomorph
--

CREATE SEQUENCE public.applications_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.applications_id_seq OWNER TO swautomorph;

--
-- TOC entry 4445 (class 0 OID 0)
-- Dependencies: 222
-- Name: applications_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: swautomorph
--

ALTER SEQUENCE public.applications_id_seq OWNED BY public.applications.id;


--
-- TOC entry 297 (class 1259 OID 24200)
-- Name: approval_requests; Type: TABLE; Schema: public; Owner: swautomorph
--

CREATE TABLE public.approval_requests (
    id bigint NOT NULL,
    tenant_id bigint NOT NULL,
    agent_identity character varying(512),
    action character varying(255) NOT NULL,
    resource text,
    params jsonb DEFAULT '{}'::jsonb NOT NULL,
    params_hash character varying(128) NOT NULL,
    risk_explanation text,
    triggering_policy jsonb,
    status character varying(16) DEFAULT 'pending'::character varying NOT NULL,
    approver_user_id bigint,
    decided_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    expires_at timestamp with time zone,
    session_id character varying(255),
    consumed_at timestamp with time zone,
    consumed_by character varying(255),
    CONSTRAINT approval_requests_status_check CHECK (((status)::text = ANY ((ARRAY['pending'::character varying, 'approved'::character varying, 'rejected'::character varying, 'expired'::character varying])::text[])))
);


ALTER TABLE public.approval_requests OWNER TO swautomorph;

--
-- TOC entry 296 (class 1259 OID 24199)
-- Name: approval_requests_id_seq; Type: SEQUENCE; Schema: public; Owner: swautomorph
--

CREATE SEQUENCE public.approval_requests_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.approval_requests_id_seq OWNER TO swautomorph;

--
-- TOC entry 4446 (class 0 OID 0)
-- Dependencies: 296
-- Name: approval_requests_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: swautomorph
--

ALTER SEQUENCE public.approval_requests_id_seq OWNED BY public.approval_requests.id;


--
-- TOC entry 225 (class 1259 OID 21918)
-- Name: auth_tokens; Type: TABLE; Schema: public; Owner: swautomorph
--

CREATE TABLE public.auth_tokens (
    id bigint NOT NULL,
    user_id bigint NOT NULL,
    token_hash character varying(255) NOT NULL,
    expires_at timestamp with time zone NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP,
    token_mac character varying(128)
);


ALTER TABLE public.auth_tokens OWNER TO swautomorph;

--
-- TOC entry 224 (class 1259 OID 21917)
-- Name: auth_tokens_id_seq; Type: SEQUENCE; Schema: public; Owner: swautomorph
--

CREATE SEQUENCE public.auth_tokens_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.auth_tokens_id_seq OWNER TO swautomorph;

--
-- TOC entry 4447 (class 0 OID 0)
-- Dependencies: 224
-- Name: auth_tokens_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: swautomorph
--

ALTER SEQUENCE public.auth_tokens_id_seq OWNED BY public.auth_tokens.id;


--
-- TOC entry 235 (class 1259 OID 22031)
-- Name: billing_activities; Type: TABLE; Schema: public; Owner: swautomorph
--

CREATE TABLE public.billing_activities (
    id bigint NOT NULL,
    user_id bigint NOT NULL,
    application_id bigint NOT NULL,
    action character varying(50) NOT NULL,
    started_at timestamp with time zone,
    stopped_at timestamp with time zone,
    duration_seconds integer,
    cost_amount numeric(10,2),
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP
);


ALTER TABLE public.billing_activities OWNER TO swautomorph;

--
-- TOC entry 234 (class 1259 OID 22030)
-- Name: billing_activities_id_seq; Type: SEQUENCE; Schema: public; Owner: swautomorph
--

CREATE SEQUENCE public.billing_activities_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.billing_activities_id_seq OWNER TO swautomorph;

--
-- TOC entry 4448 (class 0 OID 0)
-- Dependencies: 234
-- Name: billing_activities_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: swautomorph
--

ALTER SEQUENCE public.billing_activities_id_seq OWNED BY public.billing_activities.id;


--
-- TOC entry 243 (class 1259 OID 22112)
-- Name: configuration; Type: TABLE; Schema: public; Owner: swautomorph
--

CREATE TABLE public.configuration (
    param_id bigint NOT NULL,
    parent character varying(255),
    key character varying(255),
    value text
);


ALTER TABLE public.configuration OWNER TO swautomorph;

--
-- TOC entry 242 (class 1259 OID 22111)
-- Name: configuration_param_id_seq; Type: SEQUENCE; Schema: public; Owner: swautomorph
--

CREATE SEQUENCE public.configuration_param_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.configuration_param_id_seq OWNER TO swautomorph;

--
-- TOC entry 4449 (class 0 OID 0)
-- Dependencies: 242
-- Name: configuration_param_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: swautomorph
--

ALTER SEQUENCE public.configuration_param_id_seq OWNED BY public.configuration.param_id;


--
-- TOC entry 261 (class 1259 OID 22378)
-- Name: deploy_templates; Type: TABLE; Schema: public; Owner: swautomorph
--

CREATE TABLE public.deploy_templates (
    id bigint NOT NULL,
    template_id character varying(63) NOT NULL,
    app_type character varying(64) NOT NULL,
    display_name character varying(255) NOT NULL,
    source_image text NOT NULL,
    ports jsonb NOT NULL,
    environment jsonb DEFAULT '[]'::jsonb NOT NULL,
    memory_mb integer NOT NULL,
    cpu_cores numeric(4,1) NOT NULL,
    timeout_seconds integer DEFAULT 300 NOT NULL,
    enabled boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT deploy_templates_cpu_cores_check CHECK (((cpu_cores >= 0.1) AND (cpu_cores <= (64)::numeric))),
    CONSTRAINT deploy_templates_memory_mb_check CHECK (((memory_mb >= 64) AND (memory_mb <= 65536))),
    CONSTRAINT deploy_templates_timeout_seconds_check CHECK (((timeout_seconds >= 1) AND (timeout_seconds <= 3600)))
);


ALTER TABLE public.deploy_templates OWNER TO swautomorph;

--
-- TOC entry 260 (class 1259 OID 22377)
-- Name: deploy_templates_id_seq; Type: SEQUENCE; Schema: public; Owner: swautomorph
--

CREATE SEQUENCE public.deploy_templates_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.deploy_templates_id_seq OWNER TO swautomorph;

--
-- TOC entry 4450 (class 0 OID 0)
-- Dependencies: 260
-- Name: deploy_templates_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: swautomorph
--

ALTER SEQUENCE public.deploy_templates_id_seq OWNED BY public.deploy_templates.id;


--
-- TOC entry 231 (class 1259 OID 21982)
-- Name: deployments; Type: TABLE; Schema: public; Owner: swautomorph
--

CREATE TABLE public.deployments (
    id bigint NOT NULL,
    user_id bigint NOT NULL,
    application_id bigint,
    application_name character varying(255) NOT NULL,
    status character varying(50) DEFAULT 'pending'::character varying,
    deployment_path text,
    git_url text,
    swautomorph_url text,
    gitea_branch_url text,
    modification_history jsonb DEFAULT '[]'::jsonb,
    backups_history jsonb DEFAULT '[]'::jsonb,
    server_id bigint,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP,
    is_sandbox boolean DEFAULT false NOT NULL
);


ALTER TABLE public.deployments OWNER TO swautomorph;

--
-- TOC entry 4451 (class 0 OID 0)
-- Dependencies: 231
-- Name: COLUMN deployments.modification_history; Type: COMMENT; Schema: public; Owner: swautomorph
--

COMMENT ON COLUMN public.deployments.modification_history IS 'JSON array containing modification history with branch names and Gitea URLs';


--
-- TOC entry 4452 (class 0 OID 0)
-- Dependencies: 231
-- Name: COLUMN deployments.backups_history; Type: COMMENT; Schema: public; Owner: swautomorph
--

COMMENT ON COLUMN public.deployments.backups_history IS 'JSON array containing backup history with links to PostgreSQL database backups in S3';


--
-- TOC entry 230 (class 1259 OID 21981)
-- Name: deployments_id_seq; Type: SEQUENCE; Schema: public; Owner: swautomorph
--

CREATE SEQUENCE public.deployments_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.deployments_id_seq OWNER TO swautomorph;

--
-- TOC entry 4453 (class 0 OID 0)
-- Dependencies: 230
-- Name: deployments_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: swautomorph
--

ALTER SEQUENCE public.deployments_id_seq OWNED BY public.deployments.id;


--
-- TOC entry 283 (class 1259 OID 23928)
-- Name: execution_environments; Type: TABLE; Schema: public; Owner: swautomorph
--

CREATE TABLE public.execution_environments (
    id bigint NOT NULL,
    tenant_id bigint NOT NULL,
    name character varying(255) NOT NULL,
    kind character varying(32) DEFAULT 'docker'::character varying NOT NULL,
    cpu_limit character varying(16) DEFAULT '1'::character varying NOT NULL,
    memory_limit character varying(16) DEFAULT '512m'::character varying NOT NULL,
    disk_limit character varying(16),
    pids_limit integer DEFAULT 256 NOT NULL,
    exec_timeout_seconds integer DEFAULT 1800 NOT NULL,
    network_policy character varying(16) DEFAULT 'proxy'::character varying NOT NULL,
    read_only boolean DEFAULT true NOT NULL,
    run_as_user character varying(64) DEFAULT 'nobody'::character varying NOT NULL,
    env jsonb DEFAULT '{}'::jsonb NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT execution_environments_kind_check CHECK (((kind)::text = ANY ((ARRAY['docker'::character varying, 'kata'::character varying, 'firecracker'::character varying, 'k8s'::character varying])::text[]))),
    CONSTRAINT execution_environments_network_policy_check CHECK (((network_policy)::text = ANY ((ARRAY['proxy'::character varying, 'none'::character varying])::text[])))
);


ALTER TABLE public.execution_environments OWNER TO swautomorph;

--
-- TOC entry 282 (class 1259 OID 23927)
-- Name: execution_environments_id_seq; Type: SEQUENCE; Schema: public; Owner: swautomorph
--

CREATE SEQUENCE public.execution_environments_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.execution_environments_id_seq OWNER TO swautomorph;

--
-- TOC entry 4454 (class 0 OID 0)
-- Dependencies: 282
-- Name: execution_environments_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: swautomorph
--

ALTER SEQUENCE public.execution_environments_id_seq OWNED BY public.execution_environments.id;


--
-- TOC entry 295 (class 1259 OID 24175)
-- Name: governance_decisions; Type: TABLE; Schema: public; Owner: swautomorph
--

CREATE TABLE public.governance_decisions (
    id bigint NOT NULL,
    tenant_id bigint NOT NULL,
    agent_identity character varying(512),
    action character varying(255) NOT NULL,
    resource text,
    decision character varying(32) NOT NULL,
    matched_rule jsonb,
    risk_score integer DEFAULT 0 NOT NULL,
    reason text,
    params_hash character varying(128),
    decided_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT governance_decisions_decision_check CHECK (((decision)::text = ANY ((ARRAY['ALLOW'::character varying, 'DENY'::character varying, 'REQUIRE_APPROVAL'::character varying, 'QUARANTINE'::character varying])::text[])))
);


ALTER TABLE public.governance_decisions OWNER TO swautomorph;

--
-- TOC entry 294 (class 1259 OID 24174)
-- Name: governance_decisions_id_seq; Type: SEQUENCE; Schema: public; Owner: swautomorph
--

CREATE SEQUENCE public.governance_decisions_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.governance_decisions_id_seq OWNER TO swautomorph;

--
-- TOC entry 4455 (class 0 OID 0)
-- Dependencies: 294
-- Name: governance_decisions_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: swautomorph
--

ALTER SEQUENCE public.governance_decisions_id_seq OWNED BY public.governance_decisions.id;


--
-- TOC entry 291 (class 1259 OID 24118)
-- Name: governance_policies; Type: TABLE; Schema: public; Owner: swautomorph
--

CREATE TABLE public.governance_policies (
    id bigint NOT NULL,
    tenant_id bigint NOT NULL,
    name character varying(255) NOT NULL,
    version integer DEFAULT 1 NOT NULL,
    scope character varying(32) DEFAULT 'tenant'::character varying NOT NULL,
    rules jsonb DEFAULT '[]'::jsonb NOT NULL,
    enabled boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT governance_policies_scope_check CHECK (((scope)::text = ANY ((ARRAY['tenant'::character varying, 'agent'::character varying])::text[])))
);


ALTER TABLE public.governance_policies OWNER TO swautomorph;

--
-- TOC entry 290 (class 1259 OID 24117)
-- Name: governance_policies_id_seq; Type: SEQUENCE; Schema: public; Owner: swautomorph
--

CREATE SEQUENCE public.governance_policies_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.governance_policies_id_seq OWNER TO swautomorph;

--
-- TOC entry 4456 (class 0 OID 0)
-- Dependencies: 290
-- Name: governance_policies_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: swautomorph
--

ALTER SEQUENCE public.governance_policies_id_seq OWNED BY public.governance_policies.id;


--
-- TOC entry 247 (class 1259 OID 22146)
-- Name: instances; Type: TABLE; Schema: public; Owner: swautomorph
--

CREATE TABLE public.instances (
    id bigint NOT NULL,
    service_id bigint NOT NULL,
    instance_id character varying(255) NOT NULL,
    server_id bigint NOT NULL,
    service_name character varying(255),
    container_id character varying(255),
    status character varying(50) DEFAULT 'pending'::character varying,
    port integer,
    health_status character varying(50) DEFAULT 'unknown'::character varying,
    last_health_check timestamp with time zone,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP,
    restart_attempts integer DEFAULT 0 NOT NULL,
    needs_attention boolean DEFAULT false NOT NULL,
    replaced boolean DEFAULT false NOT NULL,
    started_at timestamp with time zone,
    grace_until timestamp with time zone
);


ALTER TABLE public.instances OWNER TO swautomorph;

--
-- TOC entry 246 (class 1259 OID 22145)
-- Name: instances_id_seq; Type: SEQUENCE; Schema: public; Owner: swautomorph
--

CREATE SEQUENCE public.instances_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.instances_id_seq OWNER TO swautomorph;

--
-- TOC entry 4457 (class 0 OID 0)
-- Dependencies: 246
-- Name: instances_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: swautomorph
--

ALTER SEQUENCE public.instances_id_seq OWNED BY public.instances.id;


--
-- TOC entry 241 (class 1259 OID 22089)
-- Name: invoicing; Type: TABLE; Schema: public; Owner: swautomorph
--

CREATE TABLE public.invoicing (
    id bigint NOT NULL,
    user_id bigint NOT NULL,
    invoice_month character varying(7) NOT NULL,
    total_amount numeric(10,2) NOT NULL,
    status character varying(50) DEFAULT 'unpaid'::character varying,
    payment_date timestamp with time zone,
    payment_mode_id bigint,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP
);


ALTER TABLE public.invoicing OWNER TO swautomorph;

--
-- TOC entry 240 (class 1259 OID 22088)
-- Name: invoicing_id_seq; Type: SEQUENCE; Schema: public; Owner: swautomorph
--

CREATE SEQUENCE public.invoicing_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.invoicing_id_seq OWNER TO swautomorph;

--
-- TOC entry 4458 (class 0 OID 0)
-- Dependencies: 240
-- Name: invoicing_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: swautomorph
--

ALTER SEQUENCE public.invoicing_id_seq OWNED BY public.invoicing.id;


--
-- TOC entry 299 (class 1259 OID 24232)
-- Name: mcp_servers; Type: TABLE; Schema: public; Owner: swautomorph
--

CREATE TABLE public.mcp_servers (
    id bigint NOT NULL,
    tenant_id bigint NOT NULL,
    name character varying(255) NOT NULL,
    transport character varying(32) DEFAULT 'stdio'::character varying NOT NULL,
    endpoint text,
    enabled boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT mcp_servers_transport_check CHECK (((transport)::text = ANY ((ARRAY['stdio'::character varying, 'http'::character varying, 'sse'::character varying])::text[])))
);


ALTER TABLE public.mcp_servers OWNER TO swautomorph;

--
-- TOC entry 298 (class 1259 OID 24231)
-- Name: mcp_servers_id_seq; Type: SEQUENCE; Schema: public; Owner: swautomorph
--

CREATE SEQUENCE public.mcp_servers_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.mcp_servers_id_seq OWNER TO swautomorph;

--
-- TOC entry 4459 (class 0 OID 0)
-- Dependencies: 298
-- Name: mcp_servers_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: swautomorph
--

ALTER SEQUENCE public.mcp_servers_id_seq OWNED BY public.mcp_servers.id;


--
-- TOC entry 301 (class 1259 OID 24258)
-- Name: mcp_tools; Type: TABLE; Schema: public; Owner: swautomorph
--

CREATE TABLE public.mcp_tools (
    id bigint NOT NULL,
    tenant_id bigint NOT NULL,
    server_id bigint NOT NULL,
    tool_name character varying(255) NOT NULL,
    canonical_action character varying(255) NOT NULL,
    param_schema jsonb DEFAULT '{}'::jsonb NOT NULL,
    rate_limit_per_minute integer DEFAULT 60 NOT NULL,
    enabled boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


ALTER TABLE public.mcp_tools OWNER TO swautomorph;

--
-- TOC entry 300 (class 1259 OID 24257)
-- Name: mcp_tools_id_seq; Type: SEQUENCE; Schema: public; Owner: swautomorph
--

CREATE SEQUENCE public.mcp_tools_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.mcp_tools_id_seq OWNER TO swautomorph;

--
-- TOC entry 4460 (class 0 OID 0)
-- Dependencies: 300
-- Name: mcp_tools_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: swautomorph
--

ALTER SEQUENCE public.mcp_tools_id_seq OWNED BY public.mcp_tools.id;


--
-- TOC entry 259 (class 1259 OID 22336)
-- Name: mig_instances; Type: TABLE; Schema: public; Owner: swautomorph
--

CREATE TABLE public.mig_instances (
    id integer NOT NULL,
    server_id integer NOT NULL,
    instance_uuid character varying(36) NOT NULL,
    profile_name character varying(50) NOT NULL,
    gpu_memory_mb integer NOT NULL,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT mig_instances_gpu_memory_mb_check CHECK (((gpu_memory_mb >= 1) AND (gpu_memory_mb <= 81920)))
);


ALTER TABLE public.mig_instances OWNER TO swautomorph;

--
-- TOC entry 258 (class 1259 OID 22335)
-- Name: mig_instances_id_seq; Type: SEQUENCE; Schema: public; Owner: swautomorph
--

CREATE SEQUENCE public.mig_instances_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.mig_instances_id_seq OWNER TO swautomorph;

--
-- TOC entry 4461 (class 0 OID 0)
-- Dependencies: 258
-- Name: mig_instances_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: swautomorph
--

ALTER SEQUENCE public.mig_instances_id_seq OWNED BY public.mig_instances.id;


--
-- TOC entry 257 (class 1259 OID 22314)
-- Name: mig_profiles; Type: TABLE; Schema: public; Owner: swautomorph
--

CREATE TABLE public.mig_profiles (
    id integer NOT NULL,
    server_id integer NOT NULL,
    profile_name character varying(64) NOT NULL,
    profile_id character varying(128) NOT NULL,
    gpu_memory_gb integer NOT NULL,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT mig_profiles_gpu_memory_gb_check CHECK (((gpu_memory_gb >= 1) AND (gpu_memory_gb <= 80)))
);


ALTER TABLE public.mig_profiles OWNER TO swautomorph;

--
-- TOC entry 256 (class 1259 OID 22313)
-- Name: mig_profiles_id_seq; Type: SEQUENCE; Schema: public; Owner: swautomorph
--

CREATE SEQUENCE public.mig_profiles_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.mig_profiles_id_seq OWNER TO swautomorph;

--
-- TOC entry 4462 (class 0 OID 0)
-- Dependencies: 256
-- Name: mig_profiles_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: swautomorph
--

ALTER SEQUENCE public.mig_profiles_id_seq OWNED BY public.mig_profiles.id;


--
-- TOC entry 249 (class 1259 OID 22201)
-- Name: password_reset_tokens; Type: TABLE; Schema: public; Owner: swautomorph
--

CREATE TABLE public.password_reset_tokens (
    id bigint NOT NULL,
    user_id bigint NOT NULL,
    token_hash character varying(255) NOT NULL,
    expires_at timestamp with time zone NOT NULL,
    used boolean DEFAULT false,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP
);


ALTER TABLE public.password_reset_tokens OWNER TO swautomorph;

--
-- TOC entry 248 (class 1259 OID 22200)
-- Name: password_reset_tokens_id_seq; Type: SEQUENCE; Schema: public; Owner: swautomorph
--

CREATE SEQUENCE public.password_reset_tokens_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.password_reset_tokens_id_seq OWNER TO swautomorph;

--
-- TOC entry 4463 (class 0 OID 0)
-- Dependencies: 248
-- Name: password_reset_tokens_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: swautomorph
--

ALTER SEQUENCE public.password_reset_tokens_id_seq OWNED BY public.password_reset_tokens.id;


--
-- TOC entry 239 (class 1259 OID 22070)
-- Name: payment_modes; Type: TABLE; Schema: public; Owner: swautomorph
--

CREATE TABLE public.payment_modes (
    id bigint NOT NULL,
    user_id bigint NOT NULL,
    payment_type character varying(50) NOT NULL,
    bank_account character varying(255),
    paypal_email character varying(255),
    card_last_four character varying(4),
    card_type character varying(50),
    is_default boolean DEFAULT false,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP
);


ALTER TABLE public.payment_modes OWNER TO swautomorph;

--
-- TOC entry 238 (class 1259 OID 22069)
-- Name: payment_modes_id_seq; Type: SEQUENCE; Schema: public; Owner: swautomorph
--

CREATE SEQUENCE public.payment_modes_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.payment_modes_id_seq OWNER TO swautomorph;

--
-- TOC entry 4464 (class 0 OID 0)
-- Dependencies: 238
-- Name: payment_modes_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: swautomorph
--

ALTER SEQUENCE public.payment_modes_id_seq OWNED BY public.payment_modes.id;


--
-- TOC entry 267 (class 1259 OID 22469)
-- Name: runtime_anomalies; Type: TABLE; Schema: public; Owner: swautomorph
--

CREATE TABLE public.runtime_anomalies (
    id bigint NOT NULL,
    container_pk bigint NOT NULL,
    rule_id text NOT NULL,
    severity text DEFAULT 'low'::text NOT NULL,
    evidence jsonb DEFAULT '[]'::jsonb NOT NULL,
    status text DEFAULT 'open'::text NOT NULL,
    detected_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT runtime_anomalies_severity_check CHECK ((severity = ANY (ARRAY['low'::text, 'medium'::text, 'high'::text, 'critical'::text]))),
    CONSTRAINT runtime_anomalies_status_check CHECK ((status = ANY (ARRAY['open'::text, 'acknowledged'::text, 'resolved'::text])))
);


ALTER TABLE public.runtime_anomalies OWNER TO swautomorph;

--
-- TOC entry 266 (class 1259 OID 22468)
-- Name: runtime_anomalies_id_seq; Type: SEQUENCE; Schema: public; Owner: swautomorph
--

CREATE SEQUENCE public.runtime_anomalies_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.runtime_anomalies_id_seq OWNER TO swautomorph;

--
-- TOC entry 4465 (class 0 OID 0)
-- Dependencies: 266
-- Name: runtime_anomalies_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: swautomorph
--

ALTER SEQUENCE public.runtime_anomalies_id_seq OWNED BY public.runtime_anomalies.id;


--
-- TOC entry 263 (class 1259 OID 22410)
-- Name: runtime_containers; Type: TABLE; Schema: public; Owner: swautomorph
--

CREATE TABLE public.runtime_containers (
    id bigint NOT NULL,
    server_id bigint NOT NULL,
    container_id text NOT NULL,
    name text,
    image text,
    runtime text,
    state text DEFAULT 'unknown'::text NOT NULL,
    is_platform_managed boolean DEFAULT false NOT NULL,
    classification text DEFAULT 'unclassified'::text NOT NULL,
    confidence_score double precision DEFAULT 0.0 NOT NULL,
    classification_evidence jsonb DEFAULT '[]'::jsonb NOT NULL,
    labels jsonb DEFAULT '{}'::jsonb NOT NULL,
    first_seen timestamp with time zone DEFAULT CURRENT_TIMESTAMP,
    last_seen timestamp with time zone DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT runtime_containers_classification_check CHECK ((classification = ANY (ARRAY['probable_agent'::text, 'unclassified'::text])))
);


ALTER TABLE public.runtime_containers OWNER TO swautomorph;

--
-- TOC entry 262 (class 1259 OID 22409)
-- Name: runtime_containers_id_seq; Type: SEQUENCE; Schema: public; Owner: swautomorph
--

CREATE SEQUENCE public.runtime_containers_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.runtime_containers_id_seq OWNER TO swautomorph;

--
-- TOC entry 4466 (class 0 OID 0)
-- Dependencies: 262
-- Name: runtime_containers_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: swautomorph
--

ALTER SEQUENCE public.runtime_containers_id_seq OWNED BY public.runtime_containers.id;


--
-- TOC entry 265 (class 1259 OID 22447)
-- Name: runtime_observations; Type: TABLE; Schema: public; Owner: swautomorph
--

CREATE TABLE public.runtime_observations (
    id bigint NOT NULL,
    container_pk bigint NOT NULL,
    cpu_percent double precision,
    memory_bytes bigint,
    pids integer,
    process_summary jsonb DEFAULT '[]'::jsonb NOT NULL,
    network_summary jsonb DEFAULT '{}'::jsonb NOT NULL,
    state text,
    observed_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP
);


ALTER TABLE public.runtime_observations OWNER TO swautomorph;

--
-- TOC entry 264 (class 1259 OID 22446)
-- Name: runtime_observations_id_seq; Type: SEQUENCE; Schema: public; Owner: swautomorph
--

CREATE SEQUENCE public.runtime_observations_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.runtime_observations_id_seq OWNER TO swautomorph;

--
-- TOC entry 4467 (class 0 OID 0)
-- Dependencies: 264
-- Name: runtime_observations_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: swautomorph
--

ALTER SEQUENCE public.runtime_observations_id_seq OWNED BY public.runtime_observations.id;


--
-- TOC entry 269 (class 1259 OID 22497)
-- Name: runtime_scan_runs; Type: TABLE; Schema: public; Owner: swautomorph
--

CREATE TABLE public.runtime_scan_runs (
    id bigint NOT NULL,
    server_id bigint,
    started_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP,
    finished_at timestamp with time zone,
    containers_seen integer DEFAULT 0 NOT NULL,
    error text
);


ALTER TABLE public.runtime_scan_runs OWNER TO swautomorph;

--
-- TOC entry 268 (class 1259 OID 22496)
-- Name: runtime_scan_runs_id_seq; Type: SEQUENCE; Schema: public; Owner: swautomorph
--

CREATE SEQUENCE public.runtime_scan_runs_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.runtime_scan_runs_id_seq OWNER TO swautomorph;

--
-- TOC entry 4468 (class 0 OID 0)
-- Dependencies: 268
-- Name: runtime_scan_runs_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: swautomorph
--

ALTER SEQUENCE public.runtime_scan_runs_id_seq OWNED BY public.runtime_scan_runs.id;


--
-- TOC entry 305 (class 1259 OID 24324)
-- Name: security_incidents; Type: TABLE; Schema: public; Owner: swautomorph
--

CREATE TABLE public.security_incidents (
    id bigint NOT NULL,
    tenant_id bigint NOT NULL,
    agent_identity character varying(512),
    kind character varying(64) NOT NULL,
    severity character varying(16) DEFAULT 'HIGH'::character varying NOT NULL,
    summary text NOT NULL,
    detail jsonb DEFAULT '{}'::jsonb NOT NULL,
    status character varying(16) DEFAULT 'open'::character varying NOT NULL,
    actions_taken jsonb DEFAULT '[]'::jsonb NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT security_incidents_severity_check CHECK (((severity)::text = ANY ((ARRAY['INFO'::character varying, 'LOW'::character varying, 'MEDIUM'::character varying, 'HIGH'::character varying, 'CRITICAL'::character varying])::text[]))),
    CONSTRAINT security_incidents_status_check CHECK (((status)::text = ANY ((ARRAY['open'::character varying, 'contained'::character varying, 'resolved'::character varying])::text[])))
);


ALTER TABLE public.security_incidents OWNER TO swautomorph;

--
-- TOC entry 304 (class 1259 OID 24323)
-- Name: security_incidents_id_seq; Type: SEQUENCE; Schema: public; Owner: swautomorph
--

CREATE SEQUENCE public.security_incidents_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.security_incidents_id_seq OWNER TO swautomorph;

--
-- TOC entry 4469 (class 0 OID 0)
-- Dependencies: 304
-- Name: security_incidents_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: swautomorph
--

ALTER SEQUENCE public.security_incidents_id_seq OWNED BY public.security_incidents.id;


--
-- TOC entry 254 (class 1259 OID 22278)
-- Name: serverless_job_logs; Type: TABLE; Schema: public; Owner: swautomorph
--

CREATE TABLE public.serverless_job_logs (
    id bigint NOT NULL,
    job_id uuid NOT NULL,
    stream text NOT NULL,
    content text NOT NULL,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT serverless_job_logs_stream_check CHECK ((stream = ANY (ARRAY['stdout'::text, 'stderr'::text])))
);


ALTER TABLE public.serverless_job_logs OWNER TO swautomorph;

--
-- TOC entry 253 (class 1259 OID 22277)
-- Name: serverless_job_logs_id_seq; Type: SEQUENCE; Schema: public; Owner: swautomorph
--

CREATE SEQUENCE public.serverless_job_logs_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.serverless_job_logs_id_seq OWNER TO swautomorph;

--
-- TOC entry 4470 (class 0 OID 0)
-- Dependencies: 253
-- Name: serverless_job_logs_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: swautomorph
--

ALTER SEQUENCE public.serverless_job_logs_id_seq OWNED BY public.serverless_job_logs.id;


--
-- TOC entry 255 (class 1259 OID 22298)
-- Name: serverless_job_results; Type: TABLE; Schema: public; Owner: swautomorph
--

CREATE TABLE public.serverless_job_results (
    job_id uuid NOT NULL,
    result jsonb,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP
);


ALTER TABLE public.serverless_job_results OWNER TO swautomorph;

--
-- TOC entry 252 (class 1259 OID 22244)
-- Name: serverless_jobs; Type: TABLE; Schema: public; Owner: swautomorph
--

CREATE TABLE public.serverless_jobs (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id integer NOT NULL,
    image text NOT NULL,
    command jsonb NOT NULL,
    environment jsonb DEFAULT '{}'::jsonb,
    timeout_seconds integer DEFAULT 300 NOT NULL,
    status text DEFAULT 'pending'::text NOT NULL,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    started_at timestamp without time zone,
    completed_at timestamp without time zone,
    exit_code integer,
    worker_id text,
    target_link text,
    CONSTRAINT serverless_jobs_status_check CHECK ((status = ANY (ARRAY['pending'::text, 'running'::text, 'completed'::text, 'failed'::text, 'timeout'::text, 'cancelled'::text]))),
    CONSTRAINT serverless_jobs_timeout_seconds_check CHECK (((timeout_seconds >= 1) AND (timeout_seconds <= 3600)))
);


ALTER TABLE public.serverless_jobs OWNER TO swautomorph;

--
-- TOC entry 4471 (class 0 OID 0)
-- Dependencies: 252
-- Name: COLUMN serverless_jobs.target_link; Type: COMMENT; Schema: public; Owner: swautomorph
--

COMMENT ON COLUMN public.serverless_jobs.target_link IS 'The agentic-ai-plateform-serverless-brik endpoint URL selected for job execution';


--
-- TOC entry 229 (class 1259 OID 21963)
-- Name: servers; Type: TABLE; Schema: public; Owner: swautomorph
--

CREATE TABLE public.servers (
    id bigint NOT NULL,
    server_ip inet NOT NULL,
    server_name character varying(255) NOT NULL,
    server_capacity_user_max integer NOT NULL,
    server_capacity_appli_max integer NOT NULL,
    server_status character varying(50) DEFAULT 'STAND_BY'::character varying,
    server_type character varying(50) NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP,
    shared_gpu_enabled boolean DEFAULT false
);


ALTER TABLE public.servers OWNER TO swautomorph;

--
-- TOC entry 228 (class 1259 OID 21962)
-- Name: servers_id_seq; Type: SEQUENCE; Schema: public; Owner: swautomorph
--

CREATE SEQUENCE public.servers_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.servers_id_seq OWNER TO swautomorph;

--
-- TOC entry 4472 (class 0 OID 0)
-- Dependencies: 228
-- Name: servers_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: swautomorph
--

ALTER SEQUENCE public.servers_id_seq OWNED BY public.servers.id;


--
-- TOC entry 245 (class 1259 OID 22122)
-- Name: services; Type: TABLE; Schema: public; Owner: swautomorph
--

CREATE TABLE public.services (
    id bigint NOT NULL,
    name character varying(255) NOT NULL,
    image character varying(255) NOT NULL,
    user_id bigint NOT NULL,
    desired_replicas integer DEFAULT 1,
    ports text,
    environment text,
    volumes text,
    health_check_path character varying(255) DEFAULT '/health'::character varying,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP
);


ALTER TABLE public.services OWNER TO swautomorph;

--
-- TOC entry 244 (class 1259 OID 22121)
-- Name: services_id_seq; Type: SEQUENCE; Schema: public; Owner: swautomorph
--

CREATE SEQUENCE public.services_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.services_id_seq OWNER TO swautomorph;

--
-- TOC entry 4473 (class 0 OID 0)
-- Dependencies: 244
-- Name: services_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: swautomorph
--

ALTER SEQUENCE public.services_id_seq OWNED BY public.services.id;


--
-- TOC entry 309 (class 1259 OID 24627)
-- Name: supervisor_delegations; Type: TABLE; Schema: public; Owner: swautomorph
--

CREATE TABLE public.supervisor_delegations (
    id bigint NOT NULL,
    tenant_id bigint NOT NULL,
    delegation_ref character varying(64),
    parent_task_id bigint,
    child_task_id bigint,
    role_name character varying(64),
    effective_scope jsonb DEFAULT '{}'::jsonb NOT NULL,
    status character varying(32) DEFAULT 'pending'::character varying NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.supervisor_delegations OWNER TO swautomorph;

--
-- TOC entry 308 (class 1259 OID 24626)
-- Name: supervisor_delegations_id_seq; Type: SEQUENCE; Schema: public; Owner: swautomorph
--

CREATE SEQUENCE public.supervisor_delegations_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.supervisor_delegations_id_seq OWNER TO swautomorph;

--
-- TOC entry 4474 (class 0 OID 0)
-- Dependencies: 308
-- Name: supervisor_delegations_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: swautomorph
--

ALTER SEQUENCE public.supervisor_delegations_id_seq OWNED BY public.supervisor_delegations.id;


--
-- TOC entry 311 (class 1259 OID 24657)
-- Name: supervisor_roles; Type: TABLE; Schema: public; Owner: swautomorph
--

CREATE TABLE public.supervisor_roles (
    id bigint NOT NULL,
    tenant_id bigint,
    name character varying(64) NOT NULL,
    capabilities jsonb DEFAULT '[]'::jsonb NOT NULL,
    default_scope jsonb DEFAULT '{}'::jsonb NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.supervisor_roles OWNER TO swautomorph;

--
-- TOC entry 310 (class 1259 OID 24656)
-- Name: supervisor_roles_id_seq; Type: SEQUENCE; Schema: public; Owner: swautomorph
--

CREATE SEQUENCE public.supervisor_roles_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.supervisor_roles_id_seq OWNER TO swautomorph;

--
-- TOC entry 4475 (class 0 OID 0)
-- Dependencies: 310
-- Name: supervisor_roles_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: swautomorph
--

ALTER SEQUENCE public.supervisor_roles_id_seq OWNED BY public.supervisor_roles.id;


--
-- TOC entry 273 (class 1259 OID 23753)
-- Name: tenant_members; Type: TABLE; Schema: public; Owner: swautomorph
--

CREATE TABLE public.tenant_members (
    id bigint NOT NULL,
    tenant_id bigint NOT NULL,
    user_id bigint NOT NULL,
    role character varying(32) DEFAULT 'operator'::character varying NOT NULL,
    is_default boolean DEFAULT false NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT tenant_members_role_check CHECK (((role)::text = ANY ((ARRAY['viewer'::character varying, 'operator'::character varying, 'admin'::character varying])::text[])))
);


ALTER TABLE public.tenant_members OWNER TO swautomorph;

--
-- TOC entry 272 (class 1259 OID 23752)
-- Name: tenant_members_id_seq; Type: SEQUENCE; Schema: public; Owner: swautomorph
--

CREATE SEQUENCE public.tenant_members_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.tenant_members_id_seq OWNER TO swautomorph;

--
-- TOC entry 4476 (class 0 OID 0)
-- Dependencies: 272
-- Name: tenant_members_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: swautomorph
--

ALTER SEQUENCE public.tenant_members_id_seq OWNED BY public.tenant_members.id;


--
-- TOC entry 271 (class 1259 OID 23737)
-- Name: tenants; Type: TABLE; Schema: public; Owner: swautomorph
--

CREATE TABLE public.tenants (
    id bigint NOT NULL,
    slug character varying(64) NOT NULL,
    name character varying(255) NOT NULL,
    status character varying(32) DEFAULT 'active'::character varying NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT tenants_status_check CHECK (((status)::text = ANY ((ARRAY['active'::character varying, 'suspended'::character varying, 'archived'::character varying])::text[])))
);


ALTER TABLE public.tenants OWNER TO swautomorph;

--
-- TOC entry 270 (class 1259 OID 23736)
-- Name: tenants_id_seq; Type: SEQUENCE; Schema: public; Owner: swautomorph
--

CREATE SEQUENCE public.tenants_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.tenants_id_seq OWNER TO swautomorph;

--
-- TOC entry 4477 (class 0 OID 0)
-- Dependencies: 270
-- Name: tenants_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: swautomorph
--

ALTER SEQUENCE public.tenants_id_seq OWNED BY public.tenants.id;


--
-- TOC entry 251 (class 1259 OID 22225)
-- Name: twofa_email_codes; Type: TABLE; Schema: public; Owner: swautomorph
--

CREATE TABLE public.twofa_email_codes (
    id bigint NOT NULL,
    user_id bigint NOT NULL,
    code character varying(6) NOT NULL,
    expires_at timestamp with time zone NOT NULL,
    used boolean DEFAULT false,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP
);


ALTER TABLE public.twofa_email_codes OWNER TO swautomorph;

--
-- TOC entry 250 (class 1259 OID 22224)
-- Name: twofa_email_codes_id_seq; Type: SEQUENCE; Schema: public; Owner: swautomorph
--

CREATE SEQUENCE public.twofa_email_codes_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.twofa_email_codes_id_seq OWNER TO swautomorph;

--
-- TOC entry 4478 (class 0 OID 0)
-- Dependencies: 250
-- Name: twofa_email_codes_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: swautomorph
--

ALTER SEQUENCE public.twofa_email_codes_id_seq OWNED BY public.twofa_email_codes.id;


--
-- TOC entry 227 (class 1259 OID 21937)
-- Name: user_applications; Type: TABLE; Schema: public; Owner: swautomorph
--

CREATE TABLE public.user_applications (
    id bigint NOT NULL,
    user_id bigint NOT NULL,
    application_id bigint NOT NULL,
    url text NOT NULL,
    http_port integer,
    https_port integer,
    http_port2 integer,
    https_port2 integer,
    http_port3 integer,
    https_port3 integer,
    http_port4 integer,
    https_port4 integer,
    http_port5 integer,
    https_port5 integer,
    http_port6 integer,
    https_port6 integer,
    others_port integer,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP
);


ALTER TABLE public.user_applications OWNER TO swautomorph;

--
-- TOC entry 4479 (class 0 OID 0)
-- Dependencies: 227
-- Name: COLUMN user_applications.http_port3; Type: COMMENT; Schema: public; Owner: swautomorph
--

COMMENT ON COLUMN public.user_applications.http_port3 IS 'Third HTTP port allocated to the application';


--
-- TOC entry 4480 (class 0 OID 0)
-- Dependencies: 227
-- Name: COLUMN user_applications.https_port3; Type: COMMENT; Schema: public; Owner: swautomorph
--

COMMENT ON COLUMN public.user_applications.https_port3 IS 'Third HTTPS port allocated to the application';


--
-- TOC entry 4481 (class 0 OID 0)
-- Dependencies: 227
-- Name: COLUMN user_applications.http_port4; Type: COMMENT; Schema: public; Owner: swautomorph
--

COMMENT ON COLUMN public.user_applications.http_port4 IS 'Fourth HTTP port allocated to the application';


--
-- TOC entry 4482 (class 0 OID 0)
-- Dependencies: 227
-- Name: COLUMN user_applications.https_port4; Type: COMMENT; Schema: public; Owner: swautomorph
--

COMMENT ON COLUMN public.user_applications.https_port4 IS 'Fourth HTTPS port allocated to the application';


--
-- TOC entry 4483 (class 0 OID 0)
-- Dependencies: 227
-- Name: COLUMN user_applications.http_port5; Type: COMMENT; Schema: public; Owner: swautomorph
--

COMMENT ON COLUMN public.user_applications.http_port5 IS 'Fifth HTTP port allocated to the application';


--
-- TOC entry 4484 (class 0 OID 0)
-- Dependencies: 227
-- Name: COLUMN user_applications.https_port5; Type: COMMENT; Schema: public; Owner: swautomorph
--

COMMENT ON COLUMN public.user_applications.https_port5 IS 'Fifth HTTPS port allocated to the application';


--
-- TOC entry 4485 (class 0 OID 0)
-- Dependencies: 227
-- Name: COLUMN user_applications.http_port6; Type: COMMENT; Schema: public; Owner: swautomorph
--

COMMENT ON COLUMN public.user_applications.http_port6 IS 'Sixth HTTP port allocated to the application';


--
-- TOC entry 4486 (class 0 OID 0)
-- Dependencies: 227
-- Name: COLUMN user_applications.https_port6; Type: COMMENT; Schema: public; Owner: swautomorph
--

COMMENT ON COLUMN public.user_applications.https_port6 IS 'Sixth HTTPS port allocated to the application';


--
-- TOC entry 226 (class 1259 OID 21936)
-- Name: user_applications_id_seq; Type: SEQUENCE; Schema: public; Owner: swautomorph
--

CREATE SEQUENCE public.user_applications_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.user_applications_id_seq OWNER TO swautomorph;

--
-- TOC entry 4487 (class 0 OID 0)
-- Dependencies: 226
-- Name: user_applications_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: swautomorph
--

ALTER SEQUENCE public.user_applications_id_seq OWNED BY public.user_applications.id;


--
-- TOC entry 221 (class 1259 OID 21884)
-- Name: users; Type: TABLE; Schema: public; Owner: swautomorph
--

CREATE TABLE public.users (
    id bigint NOT NULL,
    username character varying(255) NOT NULL,
    email character varying(255) NOT NULL,
    password_hash character varying(255) NOT NULL,
    first_name character varying(255),
    last_name character varying(255),
    suspended boolean DEFAULT true,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP,
    totp_secret character varying(64),
    totp_enabled boolean DEFAULT false,
    totp_backup_codes text,
    twofa_email_enabled boolean DEFAULT false,
    account_type character varying(32),
    is_admin boolean DEFAULT false
);


ALTER TABLE public.users OWNER TO swautomorph;

--
-- TOC entry 220 (class 1259 OID 21883)
-- Name: users_id_seq; Type: SEQUENCE; Schema: public; Owner: swautomorph
--

CREATE SEQUENCE public.users_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.users_id_seq OWNER TO swautomorph;

--
-- TOC entry 4488 (class 0 OID 0)
-- Dependencies: 220
-- Name: users_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: swautomorph
--

ALTER SEQUENCE public.users_id_seq OWNED BY public.users.id;


--
-- TOC entry 237 (class 1259 OID 22053)
-- Name: users_logs; Type: TABLE; Schema: public; Owner: swautomorph
--

CREATE TABLE public.users_logs (
    id bigint NOT NULL,
    user_id bigint NOT NULL,
    username character varying(255) NOT NULL,
    action character varying(50) NOT NULL,
    datetime timestamp with time zone DEFAULT CURRENT_TIMESTAMP
);


ALTER TABLE public.users_logs OWNER TO swautomorph;

--
-- TOC entry 236 (class 1259 OID 22052)
-- Name: users_logs_id_seq; Type: SEQUENCE; Schema: public; Owner: swautomorph
--

CREATE SEQUENCE public.users_logs_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.users_logs_id_seq OWNER TO swautomorph;

--
-- TOC entry 4489 (class 0 OID 0)
-- Dependencies: 236
-- Name: users_logs_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: swautomorph
--

ALTER SEQUENCE public.users_logs_id_seq OWNED BY public.users_logs.id;


--
-- TOC entry 3770 (class 2604 OID 24296)
-- Name: agent_anomalies id; Type: DEFAULT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.agent_anomalies ALTER COLUMN id SET DEFAULT nextval('public.agent_anomalies_id_seq'::regclass);


--
-- TOC entry 3806 (class 2604 OID 26508)
-- Name: agent_baselines id; Type: DEFAULT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.agent_baselines ALTER COLUMN id SET DEFAULT nextval('public.agent_baselines_id_seq'::regclass);


--
-- TOC entry 3799 (class 2604 OID 26463)
-- Name: agent_behavior_rules id; Type: DEFAULT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.agent_behavior_rules ALTER COLUMN id SET DEFAULT nextval('public.agent_behavior_rules_id_seq'::regclass);


--
-- TOC entry 3783 (class 2604 OID 24601)
-- Name: agent_cost_records id; Type: DEFAULT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.agent_cost_records ALTER COLUMN id SET DEFAULT nextval('public.agent_cost_records_id_seq'::regclass);


--
-- TOC entry 3692 (class 2604 OID 23825)
-- Name: agent_credentials id; Type: DEFAULT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.agent_credentials ALTER COLUMN id SET DEFAULT nextval('public.agent_credentials_id_seq'::regclass);


--
-- TOC entry 3685 (class 2604 OID 23786)
-- Name: agent_events id; Type: DEFAULT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.agent_events ALTER COLUMN id SET DEFAULT nextval('public.agent_events_id_seq'::regclass);


--
-- TOC entry 3730 (class 2604 OID 24028)
-- Name: agent_executions id; Type: DEFAULT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.agent_executions ALTER COLUMN id SET DEFAULT nextval('public.agent_executions_id_seq'::regclass);


--
-- TOC entry 3795 (class 2604 OID 26425)
-- Name: agent_ingest_tokens id; Type: DEFAULT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.agent_ingest_tokens ALTER COLUMN id SET DEFAULT nextval('public.agent_ingest_tokens_id_seq'::regclass);


--
-- TOC entry 3752 (class 2604 OID 24152)
-- Name: agent_permissions id; Type: DEFAULT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.agent_permissions ALTER COLUMN id SET DEFAULT nextval('public.agent_permissions_id_seq'::regclass);


--
-- TOC entry 3701 (class 2604 OID 23890)
-- Name: agent_runtimes id; Type: DEFAULT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.agent_runtimes ALTER COLUMN id SET DEFAULT nextval('public.agent_runtimes_id_seq'::regclass);


--
-- TOC entry 3697 (class 2604 OID 23856)
-- Name: agent_scoped_tokens id; Type: DEFAULT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.agent_scoped_tokens ALTER COLUMN id SET DEFAULT nextval('public.agent_scoped_tokens_id_seq'::regclass);


--
-- TOC entry 3734 (class 2604 OID 24067)
-- Name: agent_tasks id; Type: DEFAULT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.agent_tasks ALTER COLUMN id SET DEFAULT nextval('public.agent_tasks_id_seq'::regclass);


--
-- TOC entry 3722 (class 2604 OID 23973)
-- Name: agents id; Type: DEFAULT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.agents ALTER COLUMN id SET DEFAULT nextval('public.agents_id_seq'::regclass);


--
-- TOC entry 3606 (class 2604 OID 22017)
-- Name: application_costs id; Type: DEFAULT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.application_costs ALTER COLUMN id SET DEFAULT nextval('public.application_costs_id_seq'::regclass);


--
-- TOC entry 3588 (class 2604 OID 21906)
-- Name: applications id; Type: DEFAULT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.applications ALTER COLUMN id SET DEFAULT nextval('public.applications_id_seq'::regclass);


--
-- TOC entry 3757 (class 2604 OID 24203)
-- Name: approval_requests id; Type: DEFAULT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.approval_requests ALTER COLUMN id SET DEFAULT nextval('public.approval_requests_id_seq'::regclass);


--
-- TOC entry 3591 (class 2604 OID 21921)
-- Name: auth_tokens id; Type: DEFAULT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.auth_tokens ALTER COLUMN id SET DEFAULT nextval('public.auth_tokens_id_seq'::regclass);


--
-- TOC entry 3610 (class 2604 OID 22034)
-- Name: billing_activities id; Type: DEFAULT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.billing_activities ALTER COLUMN id SET DEFAULT nextval('public.billing_activities_id_seq'::regclass);


--
-- TOC entry 3620 (class 2604 OID 22115)
-- Name: configuration param_id; Type: DEFAULT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.configuration ALTER COLUMN param_id SET DEFAULT nextval('public.configuration_param_id_seq'::regclass);


--
-- TOC entry 3652 (class 2604 OID 22381)
-- Name: deploy_templates id; Type: DEFAULT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.deploy_templates ALTER COLUMN id SET DEFAULT nextval('public.deploy_templates_id_seq'::regclass);


--
-- TOC entry 3599 (class 2604 OID 21985)
-- Name: deployments id; Type: DEFAULT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.deployments ALTER COLUMN id SET DEFAULT nextval('public.deployments_id_seq'::regclass);


--
-- TOC entry 3711 (class 2604 OID 23931)
-- Name: execution_environments id; Type: DEFAULT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.execution_environments ALTER COLUMN id SET DEFAULT nextval('public.execution_environments_id_seq'::regclass);


--
-- TOC entry 3754 (class 2604 OID 24178)
-- Name: governance_decisions id; Type: DEFAULT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.governance_decisions ALTER COLUMN id SET DEFAULT nextval('public.governance_decisions_id_seq'::regclass);


--
-- TOC entry 3746 (class 2604 OID 24121)
-- Name: governance_policies id; Type: DEFAULT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.governance_policies ALTER COLUMN id SET DEFAULT nextval('public.governance_policies_id_seq'::regclass);


--
-- TOC entry 3626 (class 2604 OID 22149)
-- Name: instances id; Type: DEFAULT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.instances ALTER COLUMN id SET DEFAULT nextval('public.instances_id_seq'::regclass);


--
-- TOC entry 3617 (class 2604 OID 22092)
-- Name: invoicing id; Type: DEFAULT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.invoicing ALTER COLUMN id SET DEFAULT nextval('public.invoicing_id_seq'::regclass);


--
-- TOC entry 3761 (class 2604 OID 24235)
-- Name: mcp_servers id; Type: DEFAULT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.mcp_servers ALTER COLUMN id SET DEFAULT nextval('public.mcp_servers_id_seq'::regclass);


--
-- TOC entry 3765 (class 2604 OID 24261)
-- Name: mcp_tools id; Type: DEFAULT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.mcp_tools ALTER COLUMN id SET DEFAULT nextval('public.mcp_tools_id_seq'::regclass);


--
-- TOC entry 3650 (class 2604 OID 22339)
-- Name: mig_instances id; Type: DEFAULT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.mig_instances ALTER COLUMN id SET DEFAULT nextval('public.mig_instances_id_seq'::regclass);


--
-- TOC entry 3648 (class 2604 OID 22317)
-- Name: mig_profiles id; Type: DEFAULT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.mig_profiles ALTER COLUMN id SET DEFAULT nextval('public.mig_profiles_id_seq'::regclass);


--
-- TOC entry 3634 (class 2604 OID 22204)
-- Name: password_reset_tokens id; Type: DEFAULT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.password_reset_tokens ALTER COLUMN id SET DEFAULT nextval('public.password_reset_tokens_id_seq'::regclass);


--
-- TOC entry 3614 (class 2604 OID 22073)
-- Name: payment_modes id; Type: DEFAULT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.payment_modes ALTER COLUMN id SET DEFAULT nextval('public.payment_modes_id_seq'::regclass);


--
-- TOC entry 3670 (class 2604 OID 22472)
-- Name: runtime_anomalies id; Type: DEFAULT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.runtime_anomalies ALTER COLUMN id SET DEFAULT nextval('public.runtime_anomalies_id_seq'::regclass);


--
-- TOC entry 3657 (class 2604 OID 22413)
-- Name: runtime_containers id; Type: DEFAULT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.runtime_containers ALTER COLUMN id SET DEFAULT nextval('public.runtime_containers_id_seq'::regclass);


--
-- TOC entry 3666 (class 2604 OID 22450)
-- Name: runtime_observations id; Type: DEFAULT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.runtime_observations ALTER COLUMN id SET DEFAULT nextval('public.runtime_observations_id_seq'::regclass);


--
-- TOC entry 3675 (class 2604 OID 22500)
-- Name: runtime_scan_runs id; Type: DEFAULT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.runtime_scan_runs ALTER COLUMN id SET DEFAULT nextval('public.runtime_scan_runs_id_seq'::regclass);


--
-- TOC entry 3777 (class 2604 OID 24327)
-- Name: security_incidents id; Type: DEFAULT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.security_incidents ALTER COLUMN id SET DEFAULT nextval('public.security_incidents_id_seq'::regclass);


--
-- TOC entry 3645 (class 2604 OID 22281)
-- Name: serverless_job_logs id; Type: DEFAULT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.serverless_job_logs ALTER COLUMN id SET DEFAULT nextval('public.serverless_job_logs_id_seq'::regclass);


--
-- TOC entry 3595 (class 2604 OID 21966)
-- Name: servers id; Type: DEFAULT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.servers ALTER COLUMN id SET DEFAULT nextval('public.servers_id_seq'::regclass);


--
-- TOC entry 3621 (class 2604 OID 22125)
-- Name: services id; Type: DEFAULT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.services ALTER COLUMN id SET DEFAULT nextval('public.services_id_seq'::regclass);


--
-- TOC entry 3787 (class 2604 OID 24630)
-- Name: supervisor_delegations id; Type: DEFAULT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.supervisor_delegations ALTER COLUMN id SET DEFAULT nextval('public.supervisor_delegations_id_seq'::regclass);


--
-- TOC entry 3791 (class 2604 OID 24660)
-- Name: supervisor_roles id; Type: DEFAULT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.supervisor_roles ALTER COLUMN id SET DEFAULT nextval('public.supervisor_roles_id_seq'::regclass);


--
-- TOC entry 3681 (class 2604 OID 23756)
-- Name: tenant_members id; Type: DEFAULT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.tenant_members ALTER COLUMN id SET DEFAULT nextval('public.tenant_members_id_seq'::regclass);


--
-- TOC entry 3678 (class 2604 OID 23740)
-- Name: tenants id; Type: DEFAULT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.tenants ALTER COLUMN id SET DEFAULT nextval('public.tenants_id_seq'::regclass);


--
-- TOC entry 3637 (class 2604 OID 22228)
-- Name: twofa_email_codes id; Type: DEFAULT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.twofa_email_codes ALTER COLUMN id SET DEFAULT nextval('public.twofa_email_codes_id_seq'::regclass);


--
-- TOC entry 3593 (class 2604 OID 21940)
-- Name: user_applications id; Type: DEFAULT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.user_applications ALTER COLUMN id SET DEFAULT nextval('public.user_applications_id_seq'::regclass);


--
-- TOC entry 3582 (class 2604 OID 21887)
-- Name: users id; Type: DEFAULT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.users ALTER COLUMN id SET DEFAULT nextval('public.users_id_seq'::regclass);


--
-- TOC entry 3612 (class 2604 OID 22056)
-- Name: users_logs id; Type: DEFAULT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.users_logs ALTER COLUMN id SET DEFAULT nextval('public.users_logs_id_seq'::regclass);


--
-- TOC entry 4409 (class 0 OID 24293)
-- Dependencies: 303
-- Data for Name: agent_anomalies; Type: TABLE DATA; Schema: public; Owner: swautomorph
--

COPY public.agent_anomalies (id, tenant_id, agent_identity, rule_id, severity, risk_score, evidence, status, detected_at, anomaly_ref, runtime_id, session_id, recommended_action, enforcement_status, agent_db_id, trace_id, category, observed_facts, inference, confidence_label, rule_version, enforcement_action, source_event_id, dedupe_key) FROM stdin;
\.


--
-- TOC entry 4423 (class 0 OID 26505)
-- Dependencies: 317
-- Data for Name: agent_baselines; Type: TABLE DATA; Schema: public; Owner: swautomorph
--

COPY public.agent_baselines (id, tenant_id, agent_id, metric, window_seconds, mean, stddev, sample_count, excluded_windows, runtime_reported_ratio, confidence, computed_at, reset_at, reset_by_user_id) FROM stdin;
\.


--
-- TOC entry 4421 (class 0 OID 26460)
-- Dependencies: 315
-- Data for Name: agent_behavior_rules; Type: TABLE DATA; Schema: public; Owner: swautomorph
--

COPY public.agent_behavior_rules (id, tenant_id, agent_id, rule_key, version, enabled, kind, category, matcher, threshold, window_seconds, risk_level, enforcement_action, description, created_by_user_id, created_at, updated_at) FROM stdin;
\.


--
-- TOC entry 4413 (class 0 OID 24598)
-- Dependencies: 307
-- Data for Name: agent_cost_records; Type: TABLE DATA; Schema: public; Owner: swautomorph
--

COPY public.agent_cost_records (id, tenant_id, agent_identity, parent_task_id, delegation_id, usage, estimated_cost, data_source, created_at) FROM stdin;
\.


--
-- TOC entry 4383 (class 0 OID 23822)
-- Dependencies: 277
-- Data for Name: agent_credentials; Type: TABLE DATA; Schema: public; Owner: swautomorph
--

COPY public.agent_credentials (id, tenant_id, agent_id, name, kind, scope, ciphertext, status, rotated_at, created_at, key_version) FROM stdin;
\.


--
-- TOC entry 4381 (class 0 OID 23783)
-- Dependencies: 275
-- Data for Name: agent_events; Type: TABLE DATA; Schema: public; Owner: swautomorph
--

COPY public.agent_events (id, event_id, tenant_id, agent_id, execution_id, event_type, source, action, decision, risk_score, severity, correlation_id, occurred_at, recorded_at, trace_id, session_id, task_id, parent_event_id, category, normalized_action, resource, outcome, duration_ms, ingest_source, ingest_principal, chain_seq, prev_hash, record_hash) FROM stdin;
1	evt-86ab5c6969854149b5677c8ffcf5fd18	1	agent://default/test1	\N	agent.transition	lifecycle	{"to": "INSTALLING", "from": "REGISTERED"}	\N	0	INFO	evt-86ab5c6969854149b5677c8ffcf5fd18	2026-11-02 16:13:13.192141+00	2026-11-02 16:13:13.192276+00	\N	\N	\N	\N	\N	\N	\N	\N	\N	control_plane	\N	\N	\N	\N
2	evt-3bb00c5f5a9846f09bd0369f8f736d0f	1	agent://default/test1	\N	agent.transition	lifecycle	{"to": "INSTALLED", "from": "INSTALLING"}	\N	0	INFO	evt-3bb00c5f5a9846f09bd0369f8f736d0f	2026-11-02 16:13:13.194616+00	2026-11-02 16:13:13.194688+00	\N	\N	\N	\N	\N	\N	\N	\N	\N	control_plane	\N	\N	\N	\N
3	evt-746dd9c4dfb5451f86ff2bf37fac468a	1	agent://default/test1	\N	agent.transition	lifecycle	{"to": "CONFIGURING", "from": "INSTALLED"}	\N	0	INFO	evt-746dd9c4dfb5451f86ff2bf37fac468a	2026-11-02 16:13:13.196287+00	2026-11-02 16:13:13.196343+00	\N	\N	\N	\N	\N	\N	\N	\N	\N	control_plane	\N	\N	\N	\N
4	evt-f7592165eb614edfbee81d3181c80b52	1	agent://default/test1	\N	agent.transition	lifecycle	{"to": "READY", "from": "CONFIGURING"}	\N	0	INFO	evt-f7592165eb614edfbee81d3181c80b52	2026-11-02 16:13:13.197763+00	2026-11-02 16:13:13.197817+00	\N	\N	\N	\N	\N	\N	\N	\N	\N	control_plane	\N	\N	\N	\N
5	evt-ab409232dc614baaab851e74fb568cfb	1	agent://default/test1	\N	agent.transition	lifecycle	{"to": "STARTING", "from": "READY"}	\N	0	INFO	evt-ab409232dc614baaab851e74fb568cfb	2026-11-02 16:13:13.226749+00	2026-11-02 16:13:13.226857+00	\N	\N	\N	\N	\N	\N	\N	\N	\N	control_plane	\N	\N	\N	\N
6	evt-7d1dcf75efc44a98b407b65b3beb7c6b	1	agent://default/test1	\N	agent.transition	lifecycle	{"to": "RUNNING", "from": "STARTING"}	\N	0	INFO	evt-7d1dcf75efc44a98b407b65b3beb7c6b	2026-11-02 16:13:13.230184+00	2026-11-02 16:13:13.230244+00	\N	\N	\N	\N	\N	\N	\N	\N	\N	control_plane	\N	\N	\N	\N
7	evt-bfb986ebd83146d1bb11e0303b51274a	1	agent://default/test1	\N	agent.start.failed	lifecycle	{"error": "column \\"session_id\\" of relation \\"agent_executions\\" does not exist\\nLINE 1: UPDATE agent_executions SET session_id = NULL, runtime_handl...\\n                                    ^\\n"}	\N	0	INFO	evt-bfb986ebd83146d1bb11e0303b51274a	2026-11-02 16:13:13.244842+00	2026-11-02 16:13:13.244934+00	\N	\N	\N	\N	\N	\N	\N	\N	\N	control_plane	\N	\N	\N	\N
8	evt-b4f9b74643064adbb0cbb101d7fd3aff	1	agent://default/test1	\N	agent.transition	lifecycle	{"to": "STARTING", "from": "READY"}	\N	0	INFO	evt-b4f9b74643064adbb0cbb101d7fd3aff	2026-11-02 16:13:21.556015+00	2026-11-02 16:13:21.556126+00	\N	\N	\N	\N	\N	\N	\N	\N	\N	control_plane	\N	\N	\N	\N
9	evt-a686f62e40ca47df85cefd2768445cb8	1	agent://default/test1	\N	agent.transition	lifecycle	{"to": "RUNNING", "from": "STARTING"}	\N	0	INFO	evt-a686f62e40ca47df85cefd2768445cb8	2026-11-02 16:13:21.558491+00	2026-11-02 16:13:21.558549+00	\N	\N	\N	\N	\N	\N	\N	\N	\N	control_plane	\N	\N	\N	\N
10	evt-bf304d9feb7a4bb580d979429d6b5c56	1	agent://default/test1	\N	agent.start.failed	lifecycle	{"error": "column \\"session_id\\" of relation \\"agent_executions\\" does not exist\\nLINE 1: UPDATE agent_executions SET session_id = NULL, runtime_handl...\\n                                    ^\\n"}	\N	0	INFO	evt-bf304d9feb7a4bb580d979429d6b5c56	2026-11-02 16:13:21.57243+00	2026-11-02 16:13:21.572519+00	\N	\N	\N	\N	\N	\N	\N	\N	\N	control_plane	\N	\N	\N	\N
11	evt-a3b1c7366e5e4e7497736ce8ba614228	1	agent://default/test1	\N	agent.transition	lifecycle	{"to": "STARTING", "from": "READY"}	\N	0	INFO	evt-a3b1c7366e5e4e7497736ce8ba614228	2026-11-02 16:14:49.864856+00	2026-11-02 16:14:49.864941+00	\N	\N	\N	\N	\N	\N	\N	\N	\N	control_plane	\N	\N	\N	\N
12	evt-b078955be9be4ba284dfe3da81dcc224	1	agent://default/test1	\N	agent.transition	lifecycle	{"to": "RUNNING", "from": "STARTING"}	\N	0	INFO	evt-b078955be9be4ba284dfe3da81dcc224	2026-11-02 16:14:49.873564+00	2026-11-02 16:14:49.873786+00	\N	\N	\N	\N	\N	\N	\N	\N	\N	control_plane	\N	\N	\N	\N
13	evt-2370bf57a0dc4773b4c7d226b3fb29f4	1	agent://default/test1	\N	agent.start.failed	lifecycle	{"error": "column \\"session_id\\" of relation \\"agent_executions\\" does not exist\\nLINE 1: UPDATE agent_executions SET session_id = NULL, runtime_handl...\\n                                    ^\\n"}	\N	0	INFO	evt-2370bf57a0dc4773b4c7d226b3fb29f4	2026-11-02 16:14:49.916017+00	2026-11-02 16:14:49.916144+00	\N	\N	\N	\N	\N	\N	\N	\N	\N	control_plane	\N	\N	\N	\N
14	evt-bd6808ec2651454e947df5d955031f18	1	agent://default/test1	\N	agent.transition	lifecycle	{"to": "STARTING", "from": "READY"}	\N	0	INFO	evt-bd6808ec2651454e947df5d955031f18	2026-11-02 17:48:57.0677+00	2026-11-02 17:48:57.067807+00	\N	\N	\N	\N	\N	\N	\N	\N	\N	control_plane	\N	\N	\N	\N
15	evt-a88f1c64990b4c39ad6a70af14a06907	1	agent://default/test1	\N	agent.transition	lifecycle	{"to": "RUNNING", "from": "STARTING"}	\N	0	INFO	evt-a88f1c64990b4c39ad6a70af14a06907	2026-11-02 17:48:57.070391+00	2026-11-02 17:48:57.070451+00	\N	\N	\N	\N	\N	\N	\N	\N	\N	control_plane	\N	\N	\N	\N
16	evt-c42dc5783b4d40f0a3c2c9b563561bd9	1	agent://default/test1	\N	agent.start.failed	lifecycle	{"error": "column \\"session_id\\" of relation \\"agent_executions\\" does not exist\\nLINE 1: UPDATE agent_executions SET session_id = NULL, runtime_handl...\\n                                    ^\\n"}	\N	0	INFO	evt-c42dc5783b4d40f0a3c2c9b563561bd9	2026-11-02 17:48:57.081296+00	2026-11-02 17:48:57.081443+00	\N	\N	\N	\N	\N	\N	\N	\N	\N	control_plane	\N	\N	\N	\N
17	evt-979696b790264cc0a1f6c07b5a349309	1	agent://default/test1	\N	agent.transition	lifecycle	{"to": "STARTING", "from": "READY"}	\N	0	INFO	evt-979696b790264cc0a1f6c07b5a349309	2026-11-02 18:07:29.541426+00	2026-11-02 18:07:29.541534+00	\N	\N	\N	\N	\N	\N	\N	\N	\N	control_plane	\N	\N	\N	\N
18	evt-8c85204133a945088a665166a1736d16	1	agent://default/test1	\N	agent.transition	lifecycle	{"to": "RUNNING", "from": "STARTING"}	\N	0	INFO	evt-8c85204133a945088a665166a1736d16	2026-11-02 18:07:29.544137+00	2026-11-02 18:07:29.544197+00	\N	\N	\N	\N	\N	\N	\N	\N	\N	control_plane	\N	\N	\N	\N
19	evt-013cc34d87a2412fb5fefc1c08ca205d	1	agent://default/test1	\N	agent.start.failed	lifecycle	{"error": "column \\"session_id\\" of relation \\"agent_executions\\" does not exist\\nLINE 1: UPDATE agent_executions SET session_id = NULL, runtime_handl...\\n                                    ^\\n"}	\N	0	INFO	evt-013cc34d87a2412fb5fefc1c08ca205d	2026-11-02 18:07:29.555371+00	2026-11-02 18:07:29.55544+00	\N	\N	\N	\N	\N	\N	\N	\N	\N	control_plane	\N	\N	\N	\N
20	evt-dfe52400b1884cfc956fabf512459e8f	1	agent://default/test1	\N	agent.transition	lifecycle	{"to": "STARTING", "from": "READY"}	\N	0	INFO	evt-dfe52400b1884cfc956fabf512459e8f	2026-11-02 19:04:43.512787+00	2026-11-02 19:04:43.512904+00	\N	\N	\N	\N	\N	\N	\N	\N	\N	control_plane	\N	\N	\N	\N
21	evt-5ab8709943374527bd6f3219845e2182	1	agent://default/test1	\N	agent.transition	lifecycle	{"to": "RUNNING", "from": "STARTING"}	\N	0	INFO	evt-5ab8709943374527bd6f3219845e2182	2026-11-02 19:04:43.516861+00	2026-11-02 19:04:43.516984+00	\N	\N	\N	\N	\N	\N	\N	\N	\N	control_plane	\N	\N	\N	\N
22	evt-020b4ecfbeeb40578a55a5afd55fc380	1	agent://default/test1	\N	agent.start.failed	lifecycle	{"error": "column \\"session_id\\" of relation \\"agent_executions\\" does not exist\\nLINE 1: UPDATE agent_executions SET session_id = NULL, runtime_handl...\\n                                    ^\\n"}	\N	0	INFO	evt-020b4ecfbeeb40578a55a5afd55fc380	2026-11-02 19:04:43.543393+00	2026-11-02 19:04:43.543489+00	\N	\N	\N	\N	\N	\N	\N	\N	\N	control_plane	\N	\N	\N	\N
\.


--
-- TOC entry 4393 (class 0 OID 24025)
-- Dependencies: 287
-- Data for Name: agent_executions; Type: TABLE DATA; Schema: public; Owner: swautomorph
--

COPY public.agent_executions (id, tenant_id, agent_id, execution_ref, server_id, container_id, status, detail, started_at, ended_at, session_id, runtime_handle, runtime_adapter) FROM stdin;
1	1	2	exec-8cd7342f5bdf	\N	\N	FAILED	{}	2026-11-02 16:13:13.227718+00	2026-11-02 16:13:13.242257+00	\N	\N	\N
2	1	2	exec-5a8aafb40291	\N	\N	FAILED	{}	2026-11-02 16:13:21.556903+00	2026-11-02 16:13:21.570054+00	\N	\N	\N
3	1	2	exec-f26a0de514fd	\N	\N	FAILED	{}	2026-11-02 16:14:49.866145+00	2026-11-02 16:14:49.906575+00	\N	\N	\N
4	1	2	exec-7f136591cf12	\N	\N	FAILED	{}	2026-11-02 17:48:57.068711+00	2026-11-02 17:48:57.079076+00	\N	\N	\N
5	1	2	exec-989b7db22d80	\N	\N	FAILED	{}	2026-11-02 18:07:29.542474+00	2026-11-02 18:07:29.552936+00	\N	\N	\N
6	1	2	exec-b528ff349728	\N	\N	FAILED	{}	2026-11-02 19:04:43.514079+00	2026-11-02 19:04:43.539057+00	\N	\N	\N
\.


--
-- TOC entry 4419 (class 0 OID 26422)
-- Dependencies: 313
-- Data for Name: agent_ingest_tokens; Type: TABLE DATA; Schema: public; Owner: swautomorph
--

COPY public.agent_ingest_tokens (id, tenant_id, agent_id, token_hash, token_prefix, scope, expires_at, revoked, revoked_at, created_by_user_id, last_used_at, created_at) FROM stdin;
\.


--
-- TOC entry 4399 (class 0 OID 24149)
-- Dependencies: 293
-- Data for Name: agent_permissions; Type: TABLE DATA; Schema: public; Owner: swautomorph
--

COPY public.agent_permissions (id, tenant_id, agent_id, action_glob, created_at) FROM stdin;
\.


--
-- TOC entry 4387 (class 0 OID 23887)
-- Dependencies: 281
-- Data for Name: agent_runtimes; Type: TABLE DATA; Schema: public; Owner: swautomorph
--

COPY public.agent_runtimes (id, tenant_id, identifier, name, version, vendor, install_source, install_method, supported_protocols, dependencies, required_permissions, execution_modes, health_check, config_schema, status, created_at) FROM stdin;
1	1	kiro	Kiro (ACP)	1.0.0	Kiro	\N	{}	["acp"]	[]	[]	[]	{}	{}	registered	2026-11-02 16:11:26.538368+00
2	1	shai	SHAI (CLI)	0.2.2	SHAI	\N	{}	["cli"]	[]	[]	[]	{}	{}	registered	2026-11-02 16:11:26.567405+00
\.


--
-- TOC entry 4385 (class 0 OID 23853)
-- Dependencies: 279
-- Data for Name: agent_scoped_tokens; Type: TABLE DATA; Schema: public; Owner: swautomorph
--

COPY public.agent_scoped_tokens (id, tenant_id, credential_id, agent_id, token_hash, scope, expires_at, revoked, created_at) FROM stdin;
\.


--
-- TOC entry 4395 (class 0 OID 24064)
-- Dependencies: 289
-- Data for Name: agent_tasks; Type: TABLE DATA; Schema: public; Owner: swautomorph
--

COPY public.agent_tasks (id, tenant_id, agent_id, task_ref, operation, payload, initiator_user_id, priority, status, policy_context, result_ref, result, attempts, max_attempts, timeout_seconds, cancel_requested, worker_id, deadline, created_at, started_at, finished_at, idempotency_key, parent_task_id, depends_on, role_name, lease_expires_at, heartbeat_at) FROM stdin;
\.


--
-- TOC entry 4391 (class 0 OID 23970)
-- Dependencies: 285
-- Data for Name: agents; Type: TABLE DATA; Schema: public; Owner: swautomorph
--

COPY public.agents (id, tenant_id, identity, name, runtime_id, environment_id, owner_user_id, status, configuration, permissions, policy_refs, credential_refs, created_at, updated_at) FROM stdin;
1	1	agent://default/testagent	testagent	1	\N	\N	REGISTERED	{"custom_skill": "you are an IT operator agent. verify the usage in terms of CPU and memory"}	[]	[]	[]	2026-11-02 16:12:15.022775+00	2026-11-02 16:12:15.022775+00
2	1	agent://default/test1	test1	1	\N	\N	READY	{"skill_profile": "PS"}	[]	[]	[]	2026-11-02 16:13:13.158553+00	2026-11-02 19:04:43.541081+00
\.


--
-- TOC entry 4339 (class 0 OID 22014)
-- Dependencies: 233
-- Data for Name: application_costs; Type: TABLE DATA; Schema: public; Owner: swautomorph
--

COPY public.application_costs (id, application_id, cost_per_day, created_at, updated_at) FROM stdin;
1	1	1.00	2026-10-14 21:06:03.617941+00	2026-10-14 21:06:03.617941+00
2	2	1.00	2026-10-14 21:06:03.619728+00	2026-10-14 21:06:03.619728+00
3	3	1.00	2026-10-14 21:06:03.619728+00	2026-10-14 21:06:03.619728+00
4	10	1.00	2026-10-20 08:50:15.172373+00	2026-10-20 08:50:15.172373+00
5	11	1.00	2026-12-18 15:56:25.059654+00	2026-12-18 15:56:25.059654+00
\.


--
-- TOC entry 4329 (class 0 OID 21903)
-- Dependencies: 223
-- Data for Name: applications; Type: TABLE DATA; Schema: public; Owner: swautomorph
--

COPY public.applications (id, name, url, description, git_url, git_remote_url, git_local_url, git_repo_size, docker_build_duration, docker_start_duration, docker_stop_duration, docker_ps_duration, docker_compose_ports, created_at) FROM stdin;
1	opcp-serverless-brik	\N	agentic-ai-plateform Serverless Docker Execution	https://github.com/Sam9682/opcp-serverless-brik.git	\N	\N	10	30	30	10	1	\N	2026-10-14 21:06:03.617941+00
2	ai-staticwebsite	\N	Simple static Web Site	https://github.com/Sam9682/ai-staticwebsite.git	\N	\N	4	29	29	10	1	\N	2026-10-14 21:06:03.619728+00
3	ai-shai-web-interface	\N	Interface Web pour Shai	https://github.com/Sam9682/ai-shai-web-interface.git	\N	\N	10	30	30	10	1	\N	2026-10-14 21:06:03.619728+00
10	ai-hypervisia	https://agentic-ai-plateform.com:6208	ai hypervisia	https://github.com/Sam9682/ai-hypervisia.git	\N	\N	50	60	30	10	1	\N	2026-10-19 17:10:13.223733+00
11	ai-haccp		AI-HACCP is a serverless Food Safety Management Platform that automates HACCP compliance for restaurants. It provides temperature monitoring, product tracking, supplier management, and incident reporting through web interface, REST API, and AI integration via Model Context Protocol (MCP).	https://github.com/Sam9682/ai-haccp.git	\N	\N	50	60	30	10	1	\N	2026-12-17 21:10:38.533115+00
\.


--
-- TOC entry 4403 (class 0 OID 24200)
-- Dependencies: 297
-- Data for Name: approval_requests; Type: TABLE DATA; Schema: public; Owner: swautomorph
--

COPY public.approval_requests (id, tenant_id, agent_identity, action, resource, params, params_hash, risk_explanation, triggering_policy, status, approver_user_id, decided_at, created_at, expires_at, session_id, consumed_at, consumed_by) FROM stdin;
\.


--
-- TOC entry 4331 (class 0 OID 21918)
-- Dependencies: 225
-- Data for Name: auth_tokens; Type: TABLE DATA; Schema: public; Owner: swautomorph
--

COPY public.auth_tokens (id, user_id, token_hash, expires_at, created_at, token_mac) FROM stdin;
4686	1	5047ea43c35d73337628bfc83ddce923708a340809d0ffb0393d7488ded3df3f	2026-12-25 16:23:51.035882+00	2026-12-18 16:23:51.036092+00	1b35a61ff66f59234a57d15bcef91598aa56cfbb2a67d50d8a6969e741ea4a18
\.


--
-- TOC entry 4341 (class 0 OID 22031)
-- Dependencies: 235
-- Data for Name: billing_activities; Type: TABLE DATA; Schema: public; Owner: swautomorph
--

COPY public.billing_activities (id, user_id, application_id, action, started_at, stopped_at, duration_seconds, cost_amount, created_at) FROM stdin;
1	1	10	stop	\N	2026-10-19 17:41:40.979776+00	\N	\N	2026-10-19 17:41:40.979776+00
2	1	10	stop	\N	2026-10-24 12:12:00.975449+00	\N	\N	2026-10-24 12:12:00.975449+00
3	1	1	start	2026-11-01 18:47:50.398792+00	\N	\N	\N	2026-11-01 18:47:50.398792+00
4	1	2	START	2026-11-04 14:13:01.956443+00	\N	\N	\N	2026-11-04 14:13:01.956443+00
5	1	2	START	2026-11-04 14:40:21.300023+00	\N	\N	\N	2026-11-04 14:40:21.300023+00
6	1	2	START	2026-11-04 15:30:21.880053+00	2026-11-04 17:20:38.869854+00	6616	0.08	2026-11-04 15:30:21.880053+00
7	1	2	stop	\N	2026-11-04 17:20:38.870476+00	\N	\N	2026-11-04 17:20:38.870476+00
9	1	10	stop	\N	2026-12-06 17:30:32.557071+00	\N	\N	2026-12-06 17:30:32.557071+00
8	1	2	start	2026-11-04 17:21:18.260946+00	2026-12-06 17:36:46.261502+00	2765727	32.01	2026-11-04 17:21:18.260946+00
10	1	2	stop	\N	2026-12-06 17:36:46.26211+00	\N	\N	2026-12-06 17:36:46.26211+00
12	1	10	stop	\N	2026-12-06 18:03:43.257189+00	\N	\N	2026-12-06 18:03:43.257189+00
11	1	2	start	2026-12-06 17:37:34.568471+00	2026-12-17 21:54:55.29977+00	965840	11.18	2026-12-06 17:37:34.568471+00
13	1	2	stop	\N	2026-12-17 21:54:55.300655+00	\N	\N	2026-12-17 21:54:55.300655+00
14	1	2	start	2026-12-17 21:56:06.663231+00	\N	\N	\N	2026-12-17 21:56:06.663231+00
\.


--
-- TOC entry 4349 (class 0 OID 22112)
-- Dependencies: 243
-- Data for Name: configuration; Type: TABLE DATA; Schema: public; Owner: swautomorph
--

COPY public.configuration (param_id, parent, key, value) FROM stdin;
1	\N	agentic_engine	kiro-cli
2	\N	agentic_command	
3	\N	runtime_type	runc
\.


--
-- TOC entry 4367 (class 0 OID 22378)
-- Dependencies: 261
-- Data for Name: deploy_templates; Type: TABLE DATA; Schema: public; Owner: swautomorph
--

COPY public.deploy_templates (id, template_id, app_type, display_name, source_image, ports, environment, memory_mb, cpu_cores, timeout_seconds, enabled, created_at) FROM stdin;
1	static-site	static_site	Static Website	nginx:1.27-alpine	[{"protocol": "http", "container": 80}]	[]	128	0.5	300	t	2026-10-14 21:06:03.607361+00
2	fastapi-starter	fastapi	FastAPI Application	tiangolo/uvicorn-gunicorn-fastapi:python3.11	[{"protocol": "http", "container": 80}]	[{"name": "MODULE_NAME", "value": "app.main"}]	512	1.0	300	t	2026-10-14 21:06:03.607361+00
3	n8n	n8n	n8n Workflow Automation	n8nio/n8n:latest	[{"protocol": "http", "container": 5678}]	[{"name": "N8N_PORT", "value": "5678"}]	1024	1.0	600	t	2026-10-14 21:06:03.607361+00
4	ollama	ollama	Ollama LLM Runtime	ollama/ollama:latest	[{"protocol": "http", "container": 11434}]	[{"name": "OLLAMA_HOST", "value": "0.0.0.0"}]	4096	2.0	1200	t	2026-10-14 21:06:03.607361+00
5	jupyter	jupyter	Jupyter Notebook	jupyter/base-notebook:latest	[{"protocol": "http", "container": 8888}]	[{"name": "JUPYTER_ENABLE_LAB", "value": "yes"}]	2048	1.0	600	t	2026-10-14 21:06:03.607361+00
6	vector-db	vector_db	Qdrant Vector Database	qdrant/qdrant:latest	[{"protocol": "http", "container": 6333}]	[]	1024	1.0	300	t	2026-10-14 21:06:03.607361+00
\.


--
-- TOC entry 4337 (class 0 OID 21982)
-- Dependencies: 231
-- Data for Name: deployments; Type: TABLE DATA; Schema: public; Owner: swautomorph
--

COPY public.deployments (id, user_id, application_id, application_name, status, deployment_path, git_url, swautomorph_url, gitea_branch_url, modification_history, backups_history, server_id, created_at, updated_at, is_sandbox) FROM stdin;
2	1	3	ai-shai-web-interface	COMPLETED	/home/partipolia/deployments/admin/ai-shai-web-interface	https://github.com/Sam9682/ai-shai-web-interface.git	https://partipolia.fr, agentic-ai-plateform.com/admin/ai-shai-web-interface	https://github.com/Sam9682/ai-shai-web-interface.git	[]	[]	1	2026-10-14 21:37:28.530774+00	2026-12-18 16:24:18.847622+00	f
4	1	10	ai-hypervisia	COMPLETED	/home/partipolia/deployments/admin/ai-hypervisia	https://github.com/Sam9682/ai-hypervisia.git	https://partipolia.fr, agentic-ai-plateform.com/admin/ai-hypervisia	https://github.com/Sam9682/ai-hypervisia.git	[]	[]	1	2026-10-19 17:10:45.490744+00	2026-12-18 16:24:18.890702+00	f
1	1	1	opcp-serverless-brik	COMPLETED	/home/partipolia/deployments/admin/opcp-serverless-brik	https://github.com/Sam9682/opcp-serverless-brik.git	https://agentic-ai-plateform.com/admin/opcp-serverless-brik	https://github.com/Sam9682/opcp-serverless-brik.git	[]	[]	1	2026-10-14 21:08:15.58733+00	2026-12-18 16:24:18.88641+00	f
5	1	11	ai-haccp	COMPLETED	/home/partipolia/deployments/admin/ai-haccp	https://github.com/Sam9682/ai-haccp.git	https://partipolia.fr, agentic-ai-plateform.com/admin/ai-haccp	https://github.com/Sam9682/ai-haccp.git	[]	[]	1	2026-12-17 21:16:51.66979+00	2026-12-18 16:24:18.898569+00	f
3	1	2	ai-staticwebsite	COMPLETED	/home/partipolia/deployments/admin/ai-staticwebsite	https://github.com/Sam9682/ai-staticwebsite.git	https://partipolia.fr, agentic-ai-plateform.com/admin/ai-staticwebsite	https://github.com/Sam9682/ai-staticwebsite.git	[{"user": "admin", "message": "[DEVELOPER] [APP:ai-staticwebsite] [PATH:/home/partipolia/deployments/admin/ai-staticwebsite] Je veux un spécialiste développeur pour modifier le code de mon application ai-staticwebsite. Veuillez tro", "gitea_url": "http://localhost:3000/gitadmin/1-automorph-ai-staticwebsite-20261104-172142", "timestamp": "2026-11-04T17:22:34.876250", "branch_name": "1-automorph-ai-staticwebsite-20261104-172142"}, {"user": "admin", "message": "[DEVELOPER] [APP:ai-staticwebsite] [PATH:/home/partipolia/deployments/admin/ai-staticwebsite] Je veux un spécialiste développeur pour modifier le code de mon application ai-staticwebsite. Veuillez tro", "gitea_url": "http://localhost:3000/gitadmin/1-automorph-ai-staticwebsite-20261104-172358", "timestamp": "2026-11-04T17:24:53.770064", "branch_name": "1-automorph-ai-staticwebsite-20261104-172358"}, {"user": "admin", "message": "[DEVELOPER] [APP:ai-staticwebsite] [PATH:/home/partipolia/deployments/admin/ai-staticwebsite] I need a developer specialist to modify the code of the application ai-staticwebsite. Please, hereafter is", "gitea_url": "http://localhost:3000/gitadmin/1-automorph-ai-staticwebsite-20261104-205503", "timestamp": "2026-11-04T20:55:49.234158", "branch_name": "1-automorph-ai-staticwebsite-20261104-205503"}]	[]	1	2026-10-19 17:08:58.649755+00	2026-12-18 16:24:18.910869+00	f
\.


--
-- TOC entry 4389 (class 0 OID 23928)
-- Dependencies: 283
-- Data for Name: execution_environments; Type: TABLE DATA; Schema: public; Owner: swautomorph
--

COPY public.execution_environments (id, tenant_id, name, kind, cpu_limit, memory_limit, disk_limit, pids_limit, exec_timeout_seconds, network_policy, read_only, run_as_user, env, created_at) FROM stdin;
\.


--
-- TOC entry 4401 (class 0 OID 24175)
-- Dependencies: 295
-- Data for Name: governance_decisions; Type: TABLE DATA; Schema: public; Owner: swautomorph
--

COPY public.governance_decisions (id, tenant_id, agent_identity, action, resource, decision, matched_rule, risk_score, reason, params_hash, decided_at) FROM stdin;
\.


--
-- TOC entry 4397 (class 0 OID 24118)
-- Dependencies: 291
-- Data for Name: governance_policies; Type: TABLE DATA; Schema: public; Owner: swautomorph
--

COPY public.governance_policies (id, tenant_id, name, version, scope, rules, enabled, created_at) FROM stdin;
\.


--
-- TOC entry 4353 (class 0 OID 22146)
-- Dependencies: 247
-- Data for Name: instances; Type: TABLE DATA; Schema: public; Owner: swautomorph
--

COPY public.instances (id, service_id, instance_id, server_id, service_name, container_id, status, port, health_status, last_health_check, created_at, updated_at, restart_attempts, needs_attention, replaced, started_at, grace_until) FROM stdin;
\.


--
-- TOC entry 4347 (class 0 OID 22089)
-- Dependencies: 241
-- Data for Name: invoicing; Type: TABLE DATA; Schema: public; Owner: swautomorph
--

COPY public.invoicing (id, user_id, invoice_month, total_amount, status, payment_date, payment_mode_id, created_at) FROM stdin;
\.


--
-- TOC entry 4405 (class 0 OID 24232)
-- Dependencies: 299
-- Data for Name: mcp_servers; Type: TABLE DATA; Schema: public; Owner: swautomorph
--

COPY public.mcp_servers (id, tenant_id, name, transport, endpoint, enabled, created_at) FROM stdin;
\.


--
-- TOC entry 4407 (class 0 OID 24258)
-- Dependencies: 301
-- Data for Name: mcp_tools; Type: TABLE DATA; Schema: public; Owner: swautomorph
--

COPY public.mcp_tools (id, tenant_id, server_id, tool_name, canonical_action, param_schema, rate_limit_per_minute, enabled, created_at) FROM stdin;
\.


--
-- TOC entry 4365 (class 0 OID 22336)
-- Dependencies: 259
-- Data for Name: mig_instances; Type: TABLE DATA; Schema: public; Owner: swautomorph
--

COPY public.mig_instances (id, server_id, instance_uuid, profile_name, gpu_memory_mb, created_at) FROM stdin;
\.


--
-- TOC entry 4363 (class 0 OID 22314)
-- Dependencies: 257
-- Data for Name: mig_profiles; Type: TABLE DATA; Schema: public; Owner: swautomorph
--

COPY public.mig_profiles (id, server_id, profile_name, profile_id, gpu_memory_gb, created_at) FROM stdin;
\.


--
-- TOC entry 4355 (class 0 OID 22201)
-- Dependencies: 249
-- Data for Name: password_reset_tokens; Type: TABLE DATA; Schema: public; Owner: swautomorph
--

COPY public.password_reset_tokens (id, user_id, token_hash, expires_at, used, created_at) FROM stdin;
\.


--
-- TOC entry 4345 (class 0 OID 22070)
-- Dependencies: 239
-- Data for Name: payment_modes; Type: TABLE DATA; Schema: public; Owner: swautomorph
--

COPY public.payment_modes (id, user_id, payment_type, bank_account, paypal_email, card_last_four, card_type, is_default, created_at) FROM stdin;
1	2	bank_transfer	\N	\N	\N	\N	t	2026-10-14 21:06:03.620887+00
\.


--
-- TOC entry 4373 (class 0 OID 22469)
-- Dependencies: 267
-- Data for Name: runtime_anomalies; Type: TABLE DATA; Schema: public; Owner: swautomorph
--

COPY public.runtime_anomalies (id, container_pk, rule_id, severity, evidence, status, detected_at) FROM stdin;
\.


--
-- TOC entry 4369 (class 0 OID 22410)
-- Dependencies: 263
-- Data for Name: runtime_containers; Type: TABLE DATA; Schema: public; Owner: swautomorph
--

COPY public.runtime_containers (id, server_id, container_id, name, image, runtime, state, is_platform_managed, classification, confidence_score, classification_evidence, labels, first_seen, last_seen) FROM stdin;
\.


--
-- TOC entry 4371 (class 0 OID 22447)
-- Dependencies: 265
-- Data for Name: runtime_observations; Type: TABLE DATA; Schema: public; Owner: swautomorph
--

COPY public.runtime_observations (id, container_pk, cpu_percent, memory_bytes, pids, process_summary, network_summary, state, observed_at) FROM stdin;
\.


--
-- TOC entry 4375 (class 0 OID 22497)
-- Dependencies: 269
-- Data for Name: runtime_scan_runs; Type: TABLE DATA; Schema: public; Owner: swautomorph
--

COPY public.runtime_scan_runs (id, server_id, started_at, finished_at, containers_seen, error) FROM stdin;
\.


--
-- TOC entry 4411 (class 0 OID 24324)
-- Dependencies: 305
-- Data for Name: security_incidents; Type: TABLE DATA; Schema: public; Owner: swautomorph
--

COPY public.security_incidents (id, tenant_id, agent_identity, kind, severity, summary, detail, status, actions_taken, created_at) FROM stdin;
\.


--
-- TOC entry 4360 (class 0 OID 22278)
-- Dependencies: 254
-- Data for Name: serverless_job_logs; Type: TABLE DATA; Schema: public; Owner: swautomorph
--

COPY public.serverless_job_logs (id, job_id, stream, content, created_at) FROM stdin;
\.


--
-- TOC entry 4361 (class 0 OID 22298)
-- Dependencies: 255
-- Data for Name: serverless_job_results; Type: TABLE DATA; Schema: public; Owner: swautomorph
--

COPY public.serverless_job_results (job_id, result, created_at) FROM stdin;
\.


--
-- TOC entry 4358 (class 0 OID 22244)
-- Dependencies: 252
-- Data for Name: serverless_jobs; Type: TABLE DATA; Schema: public; Owner: swautomorph
--

COPY public.serverless_jobs (id, user_id, image, command, environment, timeout_seconds, status, created_at, started_at, completed_at, exit_code, worker_id, target_link) FROM stdin;
49f50b09-720d-4727-8c93-f343a0cafcd2	1	docker.io/library/python:3.11	["python3 -c \\"import time", "i=0", "while True:", "i+=1", "print(f'Value: {i}', flush=True)", "time.sleep(1)\\""]	{}	300	cancelled	2026-11-02 15:19:43.792795	\N	2026-11-02 15:44:25.012584	\N	\N	https://agentic-ai-plateform.com:6112
\.


--
-- TOC entry 4335 (class 0 OID 21963)
-- Dependencies: 229
-- Data for Name: servers; Type: TABLE DATA; Schema: public; Owner: swautomorph
--

COPY public.servers (id, server_ip, server_name, server_capacity_user_max, server_capacity_appli_max, server_status, server_type, created_at, shared_gpu_enabled) FROM stdin;
1	192.168.0.30	main-server	10	50	ACTIVE	STAND_ALONE	2026-10-14 21:06:03.620887+00	f
\.


--
-- TOC entry 4351 (class 0 OID 22122)
-- Dependencies: 245
-- Data for Name: services; Type: TABLE DATA; Schema: public; Owner: swautomorph
--

COPY public.services (id, name, image, user_id, desired_replicas, ports, environment, volumes, health_check_path, created_at, updated_at) FROM stdin;
\.


--
-- TOC entry 4415 (class 0 OID 24627)
-- Dependencies: 309
-- Data for Name: supervisor_delegations; Type: TABLE DATA; Schema: public; Owner: swautomorph
--

COPY public.supervisor_delegations (id, tenant_id, delegation_ref, parent_task_id, child_task_id, role_name, effective_scope, status, created_at) FROM stdin;
\.


--
-- TOC entry 4417 (class 0 OID 24657)
-- Dependencies: 311
-- Data for Name: supervisor_roles; Type: TABLE DATA; Schema: public; Owner: swautomorph
--

COPY public.supervisor_roles (id, tenant_id, name, capabilities, default_scope, created_at) FROM stdin;
\.


--
-- TOC entry 4379 (class 0 OID 23753)
-- Dependencies: 273
-- Data for Name: tenant_members; Type: TABLE DATA; Schema: public; Owner: swautomorph
--

COPY public.tenant_members (id, tenant_id, user_id, role, is_default, created_at) FROM stdin;
1	1	2	operator	t	2026-10-31 13:13:57.530504+00
2	1	1	admin	t	2026-10-31 13:13:57.530504+00
75	1	3	operator	t	2026-11-04 15:28:15.248591+00
\.


--
-- TOC entry 4377 (class 0 OID 23737)
-- Dependencies: 271
-- Data for Name: tenants; Type: TABLE DATA; Schema: public; Owner: swautomorph
--

COPY public.tenants (id, slug, name, status, created_at) FROM stdin;
1	default	Default Tenant	active	2026-10-31 13:13:57.530504+00
\.


--
-- TOC entry 4357 (class 0 OID 22225)
-- Dependencies: 251
-- Data for Name: twofa_email_codes; Type: TABLE DATA; Schema: public; Owner: swautomorph
--

COPY public.twofa_email_codes (id, user_id, code, expires_at, used, created_at) FROM stdin;
\.


--
-- TOC entry 4333 (class 0 OID 21937)
-- Dependencies: 227
-- Data for Name: user_applications; Type: TABLE DATA; Schema: public; Owner: swautomorph
--

COPY public.user_applications (id, user_id, application_id, url, http_port, https_port, http_port2, https_port2, http_port3, https_port3, http_port4, https_port4, http_port5, https_port5, http_port6, https_port6, others_port, created_at) FROM stdin;
1	2	1	https://www.agentic-ai-plateform.com:6212	6213	6212	6215	6214	6217	6216	6219	6218	6221	6220	6223	6222	\N	2026-10-14 21:06:03.620887+00
2	2	2	https://www.agentic-ai-plateform.com:6224	6225	6224	6227	6226	6229	6228	6231	6230	6233	6232	6235	6234	\N	2026-10-14 21:06:03.620887+00
3	2	3	https://www.agentic-ai-plateform.com:6236	6237	6236	6239	6238	6241	6240	6243	6242	6245	6244	6247	6246	\N	2026-10-14 21:06:03.620887+00
4	1	1	https://www.agentic-ai-plateform.com:6112	6113	6112	6115	6114	6117	6116	6119	6118	6121	6120	6123	6122	\N	2026-10-14 21:08:15.58733+00
5	1	3	https://agentic-ai-plateform.com:6124	6129	6124	6139	6138	6141	6140	6143	6142	6145	6144	6147	6146	\N	2026-10-14 21:37:23.771677+00
6	1	2	https://agentic-ai-plateform.com:6112	6113	6112	6127	6126	6129	6128	6131	6130	6133	6132	6135	6134	\N	2026-10-19 17:08:55.094536+00
9	1	10	https://agentic-ai-plateform.com:6208	6140	6141	6223	6222	6225	6224	6227	6226	6229	6228	6231	6230	\N	2026-10-19 17:10:41.761997+00
10	3	1	https://www.agentic-ai-plateform.com:6312	6313	6312	6315	6314	6317	6316	6319	6318	6321	6320	6323	6322	\N	2026-11-04 15:28:15.254702+00
14	1	11	https://partipolia.fr, agentic-ai-plateform.com:6232	6233	6232	6235	6234	6237	6236	6239	6238	6241	6240	6243	6242	\N	2026-12-17 21:16:48.421515+00
\.


--
-- TOC entry 4327 (class 0 OID 21884)
-- Dependencies: 221
-- Data for Name: users; Type: TABLE DATA; Schema: public; Owner: swautomorph
--

COPY public.users (id, username, email, password_hash, first_name, last_name, suspended, created_at, totp_secret, totp_enabled, totp_backup_codes, twofa_email_enabled, account_type, is_admin) FROM stdin;
2	demo	demo@agentic-ai-plateform.com	scrypt:32768:8:1$Ag5HYgTA1ieBffEA$739a219d3649e730ae93ee8e8f9a7f618f2d37326fe76948a4224bb6ff4968956f692b04a6bbe8c987ca200639b1eb07187d490017ebe89e490218d6e86728f6	System	Demo	f	2026-10-14 21:06:03.620887+00	\N	f	\N	f	\N	f
3	pkhdnwzgdw	szzvirdo@formtests.info	scrypt:32768:8:1$natblTRHYdJK1vWq$b1d92237d2cf1ad9bc8cff3fd027a598e1d487ebb2d03e979d63aa4f68af321dda3ade6e73ede00e9c84b40b114ada256133010ebcc49b459d469b881ff4c560	tninglrrfl	ntrfdzzsms	t	2026-11-02 19:23:29.976901+00	\N	f	\N	f	\N	f
1	admin	admin@agentic-ai-plateform.com	scrypt:32768:8:1$Ej4nO9RQ32FR1wkq$69d1ff6e64e90c6123d83ec77ff2231e5c66d9b5ee37091647dd5512b0f128db9fe4b960015994decdbbcc5d59928ef4826c7caf59503004e555f509a58e0626	System	Administrator	f	2026-10-14 21:06:03.620887+00	\N	f	\N	f	\N	t
\.


--
-- TOC entry 4343 (class 0 OID 22053)
-- Dependencies: 237
-- Data for Name: users_logs; Type: TABLE DATA; Schema: public; Owner: swautomorph
--

COPY public.users_logs (id, user_id, username, action, datetime) FROM stdin;
1	1	admin	login	2026-10-15 22:26:27.97751+00
2	1	admin	login	2026-10-19 17:08:29.115342+00
3	1	admin	login	2026-10-19 20:22:47.051452+00
4	1	admin	login	2026-10-20 09:04:27.630584+00
5	1	admin	login	2026-10-20 09:05:07.169676+00
6	1	admin	login	2026-10-20 17:39:33.766695+00
7	1	admin	login	2026-10-22 13:15:55.126716+00
8	1	admin	login	2026-10-27 14:15:18.045488+00
9	1	admin	login	2026-10-28 16:42:36.276752+00
10	1	admin	password_changed	2026-10-28 16:42:55.199487+00
11	1	admin	login	2026-10-28 17:00:40.67697+00
12	1	admin	login	2026-10-28 17:07:09.427333+00
13	1	admin	login	2026-10-28 17:17:45.860974+00
14	1	admin	login	2026-10-28 17:18:47.406623+00
15	1	admin	login	2026-10-28 17:19:20.662817+00
16	1	admin	login	2026-10-28 17:19:48.359379+00
17	1	admin	login	2026-10-28 17:20:21.545055+00
18	1	admin	login	2026-10-28 17:20:49.251626+00
19	1	admin	login	2026-10-28 17:21:22.343946+00
20	1	admin	login	2026-10-28 17:21:50.091511+00
21	1	admin	login	2026-10-28 17:22:51.752055+00
22	1	admin	login	2026-10-28 17:23:52.612158+00
23	1	admin	login	2026-10-28 17:24:53.486324+00
24	1	admin	login	2026-10-28 17:25:54.376234+00
25	1	admin	login	2026-10-28 17:26:55.302+00
26	1	admin	login	2026-10-28 17:27:56.743594+00
27	1	admin	login	2026-10-28 17:28:57.659355+00
28	1	admin	login	2026-10-28 17:29:58.534771+00
29	1	admin	login	2026-10-28 17:30:59.380466+00
30	1	admin	login	2026-10-28 17:32:00.945637+00
31	1	admin	login	2026-10-28 17:33:01.846059+00
32	1	admin	login	2026-10-28 17:34:02.695072+00
33	1	admin	login	2026-10-28 17:35:04.16009+00
34	1	admin	login	2026-10-28 17:36:04.993361+00
35	1	admin	login	2026-10-28 17:37:05.8273+00
36	1	admin	login	2026-10-28 17:38:06.6869+00
37	1	admin	login	2026-10-28 17:39:07.546684+00
38	1	admin	login	2026-10-28 17:40:09.064907+00
39	1	admin	login	2026-10-28 17:41:09.877354+00
40	1	admin	login	2026-10-28 17:42:10.808212+00
41	1	admin	login	2026-10-28 17:43:11.625569+00
42	1	admin	login	2026-10-28 17:44:12.447782+00
43	1	admin	login	2026-10-28 17:45:13.803822+00
44	1	admin	login	2026-10-28 17:46:14.578263+00
45	1	admin	login	2026-10-28 17:47:15.559843+00
46	1	admin	login	2026-10-28 17:48:16.430666+00
47	1	admin	login	2026-10-28 17:49:17.79921+00
48	1	admin	login	2026-10-28 17:50:18.628127+00
49	1	admin	login	2026-10-28 17:51:19.492309+00
50	1	admin	login	2026-10-28 17:52:20.38369+00
51	1	admin	login	2026-10-28 17:53:21.790814+00
52	1	admin	login	2026-10-28 17:54:22.666604+00
53	1	admin	login	2026-10-28 17:55:23.530652+00
54	1	admin	login	2026-10-28 17:56:24.343184+00
55	1	admin	login	2026-10-28 17:57:25.688861+00
56	1	admin	login	2026-10-28 17:58:26.551245+00
57	1	admin	login	2026-10-28 17:59:27.440727+00
58	1	admin	login	2026-10-28 18:00:28.606994+00
59	1	admin	login	2026-10-28 18:01:29.784499+00
60	1	admin	login	2026-10-28 18:02:30.696134+00
61	1	admin	login	2026-10-28 18:03:31.495151+00
62	1	admin	login	2026-10-28 18:04:32.777067+00
63	1	admin	login	2026-10-28 18:05:33.617741+00
64	1	admin	login	2026-10-28 18:06:34.480201+00
65	1	admin	login	2026-10-28 18:07:35.273106+00
66	1	admin	login	2026-10-28 18:08:36.131947+00
67	1	admin	login	2026-10-28 18:09:36.92479+00
68	1	admin	login	2026-10-28 18:10:38.326346+00
69	1	admin	login	2026-10-28 18:11:39.124307+00
70	1	admin	login	2026-10-28 18:12:39.981826+00
71	1	admin	login	2026-10-28 18:13:40.826177+00
72	1	admin	login	2026-10-28 18:14:42.168661+00
73	1	admin	login	2026-10-28 18:15:43.088974+00
74	1	admin	login	2026-10-28 18:16:44.055483+00
75	1	admin	login	2026-10-28 18:17:45.932385+00
76	1	admin	login	2026-10-28 18:18:46.740084+00
77	1	admin	login	2026-10-28 18:19:47.559678+00
78	1	admin	login	2026-10-28 18:20:49.021595+00
79	1	admin	login	2026-10-28 18:21:49.864039+00
80	1	admin	login	2026-10-28 18:22:50.70023+00
81	1	admin	login	2026-10-28 18:23:51.622017+00
82	1	admin	login	2026-10-28 18:24:52.992829+00
83	1	admin	login	2026-10-28 18:25:53.874565+00
84	1	admin	login	2026-10-28 18:26:54.676342+00
85	1	admin	login	2026-10-28 18:27:55.521033+00
86	1	admin	login	2026-10-28 18:28:56.904853+00
87	1	admin	login	2026-10-28 18:29:57.767405+00
88	1	admin	login	2026-10-28 18:30:58.737982+00
89	1	admin	login	2026-10-28 18:31:59.533418+00
90	1	admin	login	2026-10-28 18:33:01.005897+00
91	1	admin	login	2026-10-28 18:34:01.860424+00
92	1	admin	login	2026-10-28 18:35:02.648447+00
93	1	admin	login	2026-10-28 18:36:03.559092+00
94	1	admin	login	2026-10-28 18:37:04.757212+00
95	1	admin	login	2026-10-28 18:38:05.572306+00
96	1	admin	login	2026-10-28 18:39:06.38202+00
97	1	admin	login	2026-10-28 18:40:07.285184+00
98	1	admin	login	2026-10-28 18:41:08.664244+00
99	1	admin	login	2026-10-28 18:42:09.557031+00
100	1	admin	login	2026-10-28 18:43:10.433192+00
101	1	admin	login	2026-10-28 18:44:11.846681+00
102	1	admin	login	2026-10-28 18:45:12.714074+00
103	1	admin	login	2026-10-28 18:46:13.614813+00
104	1	admin	login	2026-10-28 18:47:14.400637+00
105	1	admin	login	2026-10-28 18:48:15.791503+00
106	1	admin	login	2026-10-28 18:49:16.673832+00
107	1	admin	login	2026-10-28 18:50:17.565413+00
108	1	admin	login	2026-10-28 18:51:18.368783+00
109	1	admin	login	2026-10-28 18:52:19.544982+00
110	1	admin	login	2026-10-28 18:53:20.981884+00
111	1	admin	login	2026-10-28 18:54:21.835268+00
112	1	admin	login	2026-10-28 18:55:22.714666+00
113	1	admin	login	2026-10-28 18:56:24.059691+00
114	1	admin	login	2026-10-28 18:57:24.914801+00
115	1	admin	login	2026-10-28 18:58:25.792416+00
116	1	admin	login	2026-10-28 18:59:26.694049+00
117	1	admin	login	2026-10-28 19:00:28.30478+00
118	1	admin	login	2026-10-28 19:01:29.125836+00
119	1	admin	login	2026-10-28 19:02:29.941659+00
120	1	admin	login	2026-10-28 19:03:30.770105+00
121	1	admin	login	2026-10-28 19:04:32.229519+00
125	1	admin	login	2026-10-28 19:08:36.052723+00
132	1	admin	login	2026-10-28 19:15:42.536993+00
145	1	admin	login	2026-10-28 19:28:56.106447+00
146	1	admin	login	2026-10-28 19:29:57.055139+00
148	1	admin	login	2026-10-28 19:31:59.282134+00
153	1	admin	login	2026-10-28 19:37:04.011804+00
159	1	admin	login	2026-10-28 19:43:10.356944+00
1219	1	admin	login	2026-10-29 13:38:37.233516+00
1222	1	admin	login	2026-10-29 13:41:39.851649+00
1225	1	admin	login	2026-10-29 13:44:42.555009+00
1230	1	admin	login	2026-10-29 13:49:46.928454+00
1231	1	admin	login	2026-10-29 13:50:47.85835+00
1238	1	admin	login	2026-10-29 13:57:53.780195+00
1240	1	admin	login	2026-10-29 13:59:55.441617+00
1247	1	admin	login	2026-10-29 14:07:01.522206+00
1252	1	admin	login	2026-10-29 14:12:05.898296+00
2210	1	admin	login	2026-10-30 06:23:32.023857+00
2213	1	admin	login	2026-10-30 06:26:34.530245+00
2214	1	admin	login	2026-10-30 06:27:35.334495+00
2220	1	admin	login	2026-10-30 06:33:40.080342+00
2224	1	admin	login	2026-10-30 06:37:43.504842+00
2231	1	admin	login	2026-10-30 06:44:49.231829+00
2235	1	admin	login	2026-10-30 06:48:52.608188+00
2237	1	admin	login	2026-10-30 06:50:54.300827+00
2244	1	admin	login	2026-10-30 06:58:00.112709+00
2245	1	admin	login	2026-10-30 06:59:01.048593+00
2255	1	admin	login	2026-10-30 07:09:09.431572+00
2256	1	admin	login	2026-10-30 07:10:10.292117+00
2259	1	admin	login	2026-10-30 07:13:12.776467+00
2260	1	admin	login	2026-10-30 07:14:13.6512+00
2267	1	admin	login	2026-10-30 07:21:19.495472+00
2272	1	admin	login	2026-10-30 07:26:23.519157+00
2278	1	admin	login	2026-10-30 07:32:28.425552+00
2284	1	admin	login	2026-10-30 07:38:33.801512+00
2287	1	admin	login	2026-10-30 07:41:36.320815+00
2291	1	admin	login	2026-10-30 07:45:39.669903+00
2308	1	admin	login	2026-10-30 08:02:54.159105+00
2312	1	admin	login	2026-10-30 08:06:57.607047+00
2314	1	admin	login	2026-10-30 08:08:59.461267+00
2320	1	admin	login	2026-10-30 08:15:04.49717+00
2323	1	admin	login	2026-10-30 08:18:07.06876+00
2728	1	admin	login	2026-10-30 15:08:55.19167+00
2737	1	admin	login	2026-10-30 15:18:02.800814+00
2739	1	admin	login	2026-10-30 15:20:04.427077+00
2740	1	admin	login	2026-10-30 15:21:05.289329+00
2743	1	admin	login	2026-10-30 15:24:07.852142+00
2745	1	admin	login	2026-10-30 15:26:09.539521+00
2748	1	admin	login	2026-10-30 15:29:12.127265+00
2749	1	admin	login	2026-10-30 15:30:13.003403+00
2750	1	admin	login	2026-10-30 15:31:13.844537+00
2763	1	admin	login	2026-10-30 15:44:25.341982+00
2764	1	admin	login	2026-10-30 15:45:26.13298+00
2765	1	admin	login	2026-10-30 15:46:26.992304+00
2766	1	admin	login	2026-10-30 15:47:27.781021+00
2770	1	admin	login	2026-10-30 15:51:31.258425+00
2775	1	admin	login	2026-10-30 15:56:35.632016+00
2776	1	admin	login	2026-10-30 15:57:36.504773+00
2777	1	admin	login	2026-10-30 15:58:37.450437+00
2785	1	admin	login	2026-10-30 16:06:44.610288+00
2799	1	admin	login	2026-10-30 16:20:56.546765+00
2803	1	admin	login	2026-10-30 16:25:00.256842+00
2814	1	admin	login	2026-10-30 16:36:09.973942+00
2829	1	admin	login	2026-10-30 16:51:23.238219+00
2840	1	admin	login	2026-10-30 17:02:32.957013+00
2846	1	admin	login	2026-10-30 17:08:38.189013+00
2850	1	admin	login	2026-10-30 17:12:41.485527+00
2854	1	admin	login	2026-10-30 17:16:45.183862+00
2855	1	admin	login	2026-10-30 17:17:46.063727+00
2859	1	admin	login	2026-10-30 17:21:49.483594+00
2860	1	admin	login	2026-10-30 17:22:50.321895+00
2862	1	admin	login	2026-10-30 17:24:52.161597+00
2870	1	admin	login	2026-10-30 17:32:59.319641+00
2871	1	admin	login	2026-10-30 17:34:00.350543+00
2872	1	admin	login	2026-10-30 17:35:01.227743+00
2875	1	admin	login	2026-10-30 17:38:03.87807+00
2885	1	admin	login	2026-10-30 17:48:12.411766+00
2889	1	admin	login	2026-10-30 17:52:15.612255+00
2896	1	admin	login	2026-10-30 17:59:21.550028+00
2905	1	admin	login	2026-10-30 18:08:29.517685+00
2910	1	admin	login	2026-10-30 18:13:33.628449+00
2912	1	admin	login	2026-10-30 18:15:35.280042+00
2916	1	admin	login	2026-10-30 18:19:38.572713+00
2917	1	admin	login	2026-10-30 18:20:39.412951+00
2922	1	admin	login	2026-10-30 18:25:43.693155+00
2928	1	admin	login	2026-10-30 18:31:48.831551+00
2933	1	admin	login	2026-10-30 18:36:53.140456+00
2934	1	admin	login	2026-10-30 18:37:54.054523+00
4018	1	admin	login	2026-10-31 12:57:05.09584+00
4021	1	admin	login	2026-10-31 13:00:07.450373+00
4414	1	admin	login	2026-11-01 09:56:51.862438+00
4523	1	admin	login	2026-11-01 11:46:37.258332+00
4524	1	admin	login	2026-11-01 11:47:37.64539+00
4526	1	admin	login	2026-11-01 11:49:38.364938+00
4528	1	admin	login	2026-11-01 11:51:39.146657+00
4533	1	admin	login	2026-11-01 11:56:41.300978+00
4552	1	admin	login	2026-11-01 12:15:49.161806+00
4565	1	admin	login	2026-11-01 12:28:54.420454+00
4567	1	admin	login	2026-11-01 12:30:55.274412+00
4570	1	admin	login	2026-11-01 12:33:56.527877+00
4575	1	admin	login	2026-11-01 12:38:58.4512+00
4607	1	admin	login	2026-11-01 13:11:11.453978+00
4614	1	admin	login	2026-11-01 13:18:14.406751+00
4618	1	admin	login	2026-11-01 13:22:15.860847+00
4619	1	admin	login	2026-11-01 13:23:16.257334+00
4620	1	admin	login	2026-11-01 13:24:16.661559+00
4625	1	admin	login	2026-11-01 13:29:18.762604+00
4626	1	admin	login	2026-11-01 13:30:19.15677+00
4627	1	admin	login	2026-11-01 13:31:19.505781+00
4630	1	admin	login	2026-11-01 13:34:20.876643+00
4631	1	admin	login	2026-11-01 13:35:21.249162+00
4632	1	admin	login	2026-11-01 13:36:21.645051+00
4634	1	admin	login	2026-11-01 13:38:22.383139+00
4643	1	admin	login	2026-11-07 12:30:59.113269+00
4646	1	admin	login	2026-11-07 12:31:59.64399+00
4647	1	admin	login	2026-11-07 12:33:00.206594+00
4650	1	admin	login	2026-11-07 12:36:01.878433+00
4651	1	admin	login	2026-11-07 12:37:02.406057+00
4652	1	admin	login	2026-11-07 12:38:02.981352+00
4654	1	admin	login	2026-11-07 12:40:04.082191+00
122	1	admin	login	2026-10-28 19:05:33.019055+00
123	1	admin	login	2026-10-28 19:06:33.869883+00
124	1	admin	login	2026-10-28 19:07:34.815044+00
136	1	admin	login	2026-10-28 19:19:47.076566+00
1220	1	admin	login	2026-10-29 13:39:38.103001+00
1237	1	admin	login	2026-10-29 13:56:52.877015+00
1242	1	admin	login	2026-10-29 14:01:57.134771+00
1246	1	admin	login	2026-10-29 14:06:00.587244+00
1248	1	admin	login	2026-10-29 14:08:02.363571+00
1251	1	admin	login	2026-10-29 14:11:05.002143+00
2297	1	admin	login	2026-10-30 07:51:44.692678+00
2299	1	admin	login	2026-10-30 07:53:46.466177+00
2300	1	admin	login	2026-10-30 07:54:47.367051+00
2304	1	admin	login	2026-10-30 07:58:50.711375+00
2305	1	admin	login	2026-10-30 07:59:51.640543+00
2309	1	admin	login	2026-10-30 08:03:55.030888+00
2313	1	admin	login	2026-10-30 08:07:58.46978+00
2319	1	admin	login	2026-10-30 08:14:03.71671+00
2322	1	admin	login	2026-10-30 08:17:06.271574+00
2326	1	admin	login	2026-10-30 08:21:09.5077+00
2729	1	admin	login	2026-10-30 15:09:56.011046+00
2734	1	admin	login	2026-10-30 15:15:00.271655+00
2742	1	admin	login	2026-10-30 15:23:06.921262+00
2752	1	admin	login	2026-10-30 15:33:15.515187+00
2756	1	admin	login	2026-10-30 15:37:19.236617+00
2759	1	admin	login	2026-10-30 15:40:21.885021+00
2762	1	admin	login	2026-10-30 15:43:24.495895+00
2772	1	admin	login	2026-10-30 15:53:33.045147+00
2778	1	admin	login	2026-10-30 15:59:38.384086+00
2789	1	admin	login	2026-10-30 16:10:48.009514+00
2791	1	admin	login	2026-10-30 16:12:49.6166+00
2800	1	admin	login	2026-10-30 16:21:57.451979+00
2802	1	admin	login	2026-10-30 16:23:59.348849+00
2804	1	admin	login	2026-10-30 16:26:01.185952+00
2806	1	admin	login	2026-10-30 16:28:02.938714+00
2815	1	admin	login	2026-10-30 16:37:10.835315+00
2818	1	admin	login	2026-10-30 16:40:13.393517+00
2819	1	admin	login	2026-10-30 16:41:14.289845+00
2826	1	admin	login	2026-10-30 16:48:20.553376+00
2837	1	admin	login	2026-10-30 16:59:30.27803+00
2851	1	admin	login	2026-10-30 17:13:42.391984+00
2874	1	admin	login	2026-10-30 17:37:03.056804+00
2882	1	admin	login	2026-10-30 17:45:09.902955+00
2883	1	admin	login	2026-10-30 17:46:10.707495+00
2895	1	admin	login	2026-10-30 17:58:20.669139+00
2897	1	admin	login	2026-10-30 18:00:22.401644+00
2904	1	admin	login	2026-10-30 18:07:28.658767+00
2915	1	admin	login	2026-10-30 18:18:37.750082+00
2920	1	admin	login	2026-10-30 18:23:42.045566+00
2926	1	admin	login	2026-10-30 18:29:47.108887+00
2932	1	admin	login	2026-10-30 18:35:52.240205+00
4036	1	admin	login	2026-10-31 13:14:19.164152+00
4044	1	admin	login	2026-10-31 13:22:27.467282+00
4045	1	admin	login	2026-10-31 13:23:28.276958+00
4048	1	admin	login	2026-10-31 13:26:31.505939+00
4057	1	admin	login	2026-10-31 13:35:40.909211+00
4058	1	admin	login	2026-10-31 13:36:42.474559+00
4059	1	admin	login	2026-10-31 13:37:43.339407+00
4061	1	admin	login	2026-10-31 13:39:45.208837+00
4416	1	admin	login	2026-11-01 09:58:52.600277+00
4422	1	admin	login	2026-11-01 10:04:55.163856+00
4424	1	admin	login	2026-11-01 10:06:55.923989+00
4425	1	admin	login	2026-11-01 10:07:56.30823+00
4439	1	admin	login	2026-11-01 10:22:02.033166+00
4443	1	admin	login	2026-11-01 10:26:03.765949+00
4449	1	admin	login	2026-11-01 10:32:06.082605+00
4458	1	admin	login	2026-11-01 10:41:09.883622+00
4463	1	admin	login	2026-11-01 10:46:11.743211+00
4467	1	admin	login	2026-11-01 10:50:13.654578+00
4468	1	admin	login	2026-11-01 10:51:14.038219+00
4469	1	admin	login	2026-11-01 10:52:14.42362+00
4472	1	admin	login	2026-11-01 10:55:15.874868+00
4525	1	admin	login	2026-11-01 11:48:38.005418+00
4531	1	admin	login	2026-11-01 11:54:40.44458+00
4532	1	admin	login	2026-11-01 11:55:40.844377+00
4536	1	admin	login	2026-11-01 11:59:42.468928+00
4540	1	admin	login	2026-11-01 12:03:44.176721+00
4576	1	admin	login	2026-11-01 12:39:58.909845+00
4580	1	admin	login	2026-11-01 12:44:00.407659+00
4582	1	admin	login	2026-11-01 12:46:01.215929+00
4612	1	admin	login	2026-11-01 13:16:13.444763+00
4613	1	admin	login	2026-11-01 13:17:14.00176+00
4644	1	admin	login	2026-11-07 12:31:01.424706+00
4656	1	admin	login	2026-11-07 12:42:05.12828+00
4665	1	admin	login	2026-12-18 13:00:10.159796+00
126	1	admin	login	2026-10-28 19:09:36.88933+00
129	1	admin	login	2026-10-28 19:12:39.988856+00
130	1	admin	login	2026-10-28 19:13:40.840993+00
138	1	admin	login	2026-10-28 19:21:48.858299+00
139	1	admin	login	2026-10-28 19:22:49.695274+00
141	1	admin	login	2026-10-28 19:24:51.950564+00
142	1	admin	login	2026-10-28 19:25:52.813239+00
150	1	admin	login	2026-10-28 19:34:00.858319+00
151	1	admin	login	2026-10-28 19:35:02.315513+00
155	1	admin	login	2026-10-28 19:39:06.362654+00
157	1	admin	login	2026-10-28 19:41:08.091785+00
1221	1	admin	login	2026-10-29 13:40:39.006079+00
1226	1	admin	login	2026-10-29 13:45:43.451569+00
1229	1	admin	login	2026-10-29 13:48:46.02959+00
1232	1	admin	login	2026-10-29 13:51:48.713273+00
1234	1	admin	login	2026-10-29 13:53:50.301564+00
1236	1	admin	login	2026-10-29 13:55:52.025438+00
1241	1	admin	login	2026-10-29 14:00:56.239433+00
1245	1	admin	login	2026-10-29 14:04:59.695998+00
1249	1	admin	login	2026-10-29 14:09:03.268846+00
1253	1	admin	login	2026-10-29 14:13:06.720539+00
2303	1	admin	login	2026-10-30 07:57:49.893069+00
2316	1	admin	login	2026-10-30 08:11:01.189026+00
2318	1	admin	login	2026-10-30 08:13:02.924535+00
2321	1	admin	login	2026-10-30 08:16:05.422691+00
2324	1	admin	login	2026-10-30 08:19:07.82977+00
2730	1	admin	login	2026-10-30 15:10:56.833077+00
2731	1	admin	login	2026-10-30 15:11:57.659897+00
2733	1	admin	login	2026-10-30 15:13:59.380555+00
2747	1	admin	login	2026-10-30 15:28:11.348012+00
2754	1	admin	login	2026-10-30 15:35:17.339944+00
2755	1	admin	login	2026-10-30 15:36:18.245235+00
2757	1	admin	login	2026-10-30 15:38:20.057829+00
2767	1	admin	login	2026-10-30 15:48:28.643853+00
2768	1	admin	login	2026-10-30 15:49:29.444997+00
2769	1	admin	login	2026-10-30 15:50:30.350161+00
2771	1	admin	login	2026-10-30 15:52:32.195591+00
2781	1	admin	login	2026-10-30 16:02:41.02598+00
2784	1	admin	login	2026-10-30 16:05:43.804255+00
2797	1	admin	login	2026-10-30 16:18:54.786899+00
2807	1	admin	login	2026-10-30 16:29:03.839173+00
2809	1	admin	login	2026-10-30 16:31:05.59206+00
2810	1	admin	login	2026-10-30 16:32:06.433692+00
2812	1	admin	login	2026-10-30 16:34:08.277043+00
2824	1	admin	login	2026-10-30 16:46:18.786031+00
2831	1	admin	login	2026-10-30 16:53:25.057292+00
2832	1	admin	login	2026-10-30 16:54:25.943172+00
2833	1	admin	login	2026-10-30 16:55:26.887875+00
2834	1	admin	login	2026-10-30 16:56:27.740504+00
2841	1	admin	login	2026-10-30 17:03:33.812891+00
2845	1	admin	login	2026-10-30 17:07:37.322255+00
2849	1	admin	login	2026-10-30 17:11:40.652488+00
2856	1	admin	login	2026-10-30 17:18:46.891528+00
2864	1	admin	login	2026-10-30 17:26:53.771096+00
2867	1	admin	login	2026-10-30 17:29:56.650048+00
2869	1	admin	login	2026-10-30 17:31:58.395892+00
2876	1	admin	login	2026-10-30 17:39:04.737601+00
2884	1	admin	login	2026-10-30 17:47:11.558608+00
2886	1	admin	login	2026-10-30 17:49:13.28085+00
2890	1	admin	login	2026-10-30 17:53:16.407031+00
2898	1	admin	login	2026-10-30 18:01:23.298466+00
2900	1	admin	login	2026-10-30 18:03:25.271892+00
2921	1	admin	login	2026-10-30 18:24:42.839071+00
2925	1	admin	login	2026-10-30 18:28:46.25306+00
2927	1	admin	login	2026-10-30 18:30:47.952183+00
2929	1	admin	login	2026-10-30 18:32:49.667026+00
4037	1	admin	login	2026-10-31 13:15:20.032401+00
4038	1	admin	login	2026-10-31 13:16:21.707734+00
4047	1	admin	login	2026-10-31 13:25:30.573198+00
4053	1	admin	login	2026-10-31 13:31:36.929126+00
4062	1	admin	login	2026-10-31 13:40:46.117925+00
4066	1	admin	login	2026-10-31 13:44:49.485216+00
4071	1	admin	login	2026-10-31 13:49:53.601757+00
4417	1	admin	login	2026-11-01 09:59:52.991982+00
4421	1	admin	login	2026-11-01 10:03:54.783871+00
4423	1	admin	login	2026-11-01 10:05:55.521051+00
4431	1	admin	login	2026-11-01 10:13:58.781178+00
4432	1	admin	login	2026-11-01 10:14:59.168191+00
4434	1	admin	login	2026-11-01 10:16:59.910483+00
4444	1	admin	login	2026-11-01 10:27:04.114715+00
4452	1	admin	login	2026-11-01 10:35:07.441245+00
4455	1	admin	login	2026-11-01 10:38:08.593458+00
4462	1	admin	login	2026-11-01 10:45:11.377199+00
4465	1	admin	login	2026-11-01 10:48:12.818545+00
4473	1	admin	login	2026-11-01 10:56:16.242044+00
4475	1	admin	login	2026-11-01 10:58:16.966839+00
4527	1	admin	login	2026-11-01 11:50:38.756089+00
4577	1	admin	login	2026-11-01 12:40:59.266931+00
4579	1	admin	login	2026-11-01 12:42:59.988188+00
4581	1	admin	login	2026-11-01 12:45:00.829172+00
4585	1	admin	login	2026-11-01 12:49:02.484859+00
4587	1	admin	login	2026-11-01 12:51:03.242129+00
4594	1	admin	login	2026-11-01 12:58:06.119798+00
4595	1	admin	login	2026-11-01 12:59:06.486154+00
4596	1	admin	login	2026-11-01 13:00:06.848001+00
4598	1	admin	login	2026-11-01 13:02:07.701475+00
4637	1	admin	logout	2026-11-01 13:46:48.469245+00
4649	1	admin	login	2026-11-07 12:35:01.353186+00
4666	1	admin	login	2026-12-18 15:57:20.23345+00
127	1	admin	login	2026-10-28 19:10:37.720958+00
128	1	admin	login	2026-10-28 19:11:38.682663+00
135	1	admin	login	2026-10-28 19:18:45.522291+00
137	1	admin	login	2026-10-28 19:20:47.952164+00
140	1	admin	login	2026-10-28 19:23:51.09013+00
147	1	admin	login	2026-10-28 19:30:58.431557+00
149	1	admin	login	2026-10-28 19:33:00.05504+00
152	1	admin	login	2026-10-28 19:36:03.14057+00
154	1	admin	login	2026-10-28 19:38:04.826705+00
158	1	admin	login	2026-10-28 19:42:09.499011+00
160	1	admin	login	2026-10-28 19:44:11.21862+00
1223	1	admin	login	2026-10-29 13:42:40.645167+00
1227	1	admin	login	2026-10-29 13:46:44.286554+00
1228	1	admin	login	2026-10-29 13:47:45.209811+00
1233	1	admin	login	2026-10-29 13:52:49.527681+00
1239	1	admin	login	2026-10-29 13:58:54.612021+00
1244	1	admin	login	2026-10-29 14:03:58.879713+00
1250	1	admin	login	2026-10-29 14:10:04.144589+00
2329	1	admin	login	2026-10-30 08:24:12.123465+00
2332	1	admin	login	2026-10-30 08:27:14.554622+00
2334	1	admin	login	2026-10-30 08:29:16.236464+00
2344	1	admin	login	2026-10-30 08:39:24.701035+00
2347	1	admin	login	2026-10-30 08:42:27.244779+00
2352	1	admin	login	2026-10-30 08:47:31.465418+00
2363	1	admin	login	2026-10-30 08:58:40.657601+00
2365	1	admin	login	2026-10-30 09:00:42.320219+00
2375	1	admin	login	2026-10-30 09:10:50.814801+00
2378	1	admin	login	2026-10-30 09:13:53.40006+00
2391	1	admin	login	2026-10-30 09:27:04.661214+00
2395	1	admin	login	2026-10-30 09:31:08.228827+00
2399	1	admin	login	2026-10-30 09:35:11.689539+00
2401	1	admin	login	2026-10-30 09:37:13.529785+00
2411	1	admin	login	2026-10-30 09:47:21.899431+00
2415	1	admin	login	2026-10-30 09:51:25.276652+00
2418	1	admin	login	2026-10-30 09:54:27.741254+00
2421	1	admin	login	2026-10-30 09:57:30.464218+00
2422	1	admin	login	2026-10-30 09:58:31.407083+00
2430	1	admin	login	2026-10-30 10:06:38.273023+00
2433	1	admin	login	2026-10-30 10:09:40.814053+00
2437	1	admin	login	2026-10-30 10:13:44.30351+00
2440	1	admin	login	2026-10-30 10:16:47.062213+00
2444	1	admin	login	2026-10-30 10:20:50.564195+00
2456	1	admin	login	2026-10-30 10:33:00.851174+00
2458	1	admin	login	2026-10-30 10:35:02.604199+00
2461	1	admin	login	2026-10-30 10:38:05.156617+00
2462	1	admin	login	2026-10-30 10:39:06.018063+00
2464	1	admin	login	2026-10-30 10:41:07.70448+00
2474	1	admin	login	2026-10-30 10:51:16.425185+00
2478	1	admin	login	2026-10-30 10:55:20.055787+00
2483	1	admin	login	2026-10-30 11:00:24.119097+00
2486	1	admin	login	2026-10-30 11:03:26.74541+00
2489	1	admin	login	2026-10-30 11:06:29.284897+00
2492	1	admin	login	2026-10-30 11:09:31.88754+00
2496	1	admin	login	2026-10-30 11:13:35.329961+00
2504	1	admin	login	2026-10-30 11:21:42.329412+00
2506	1	admin	login	2026-10-30 11:23:44.004192+00
2510	1	admin	login	2026-10-30 11:27:47.544722+00
2514	1	admin	login	2026-10-30 11:31:51.068098+00
2518	1	admin	login	2026-10-30 11:35:54.40196+00
2523	1	admin	login	2026-10-30 11:40:58.648889+00
2525	1	admin	login	2026-10-30 11:43:00.386478+00
2526	1	admin	login	2026-10-30 11:44:01.163176+00
2528	1	admin	login	2026-10-30 11:46:02.865386+00
2535	1	admin	login	2026-10-30 11:53:08.926835+00
2537	1	admin	login	2026-10-30 11:55:10.642411+00
2543	1	admin	login	2026-10-30 12:01:15.825402+00
2548	1	admin	login	2026-10-30 12:06:20.286568+00
2550	1	admin	login	2026-10-30 12:08:21.948987+00
2555	1	admin	login	2026-10-30 12:13:26.349086+00
2559	1	admin	login	2026-10-30 12:17:29.740623+00
2567	1	admin	login	2026-10-30 12:25:36.391454+00
2573	1	admin	login	2026-10-30 12:31:41.590671+00
2575	1	admin	login	2026-10-30 12:33:43.287765+00
2578	1	admin	login	2026-10-30 12:36:45.853807+00
2586	1	admin	login	2026-10-30 12:44:52.480733+00
2591	1	admin	login	2026-10-30 12:49:56.829155+00
2593	1	admin	login	2026-10-30 12:51:58.533231+00
2597	1	admin	login	2026-10-30 12:56:01.869956+00
2601	1	admin	login	2026-10-30 13:00:05.403494+00
2603	1	admin	login	2026-10-30 13:02:07.134441+00
2606	1	admin	login	2026-10-30 13:05:09.585797+00
2732	1	admin	login	2026-10-30 15:12:58.468956+00
2735	1	admin	login	2026-10-30 15:16:01.156652+00
2736	1	admin	login	2026-10-30 15:17:01.994953+00
2741	1	admin	login	2026-10-30 15:22:06.094317+00
2744	1	admin	login	2026-10-30 15:25:08.670647+00
2751	1	admin	login	2026-10-30 15:32:14.626318+00
2758	1	admin	login	2026-10-30 15:39:20.954464+00
2774	1	admin	login	2026-10-30 15:55:34.801259+00
2779	1	admin	login	2026-10-30 16:00:39.291366+00
2787	1	admin	login	2026-10-30 16:08:46.362156+00
2790	1	admin	login	2026-10-30 16:11:48.829368+00
2793	1	admin	login	2026-10-30 16:14:51.173461+00
2794	1	admin	login	2026-10-30 16:15:52.055456+00
2805	1	admin	login	2026-10-30 16:27:02.077964+00
2811	1	admin	login	2026-10-30 16:33:07.377219+00
2813	1	admin	login	2026-10-30 16:35:09.095148+00
2816	1	admin	login	2026-10-30 16:38:11.65029+00
2820	1	admin	login	2026-10-30 16:42:15.12779+00
2822	1	admin	login	2026-10-30 16:44:17.05809+00
2823	1	admin	login	2026-10-30 16:45:17.942872+00
2828	1	admin	login	2026-10-30 16:50:22.346007+00
2842	1	admin	login	2026-10-30 17:04:34.732436+00
2852	1	admin	login	2026-10-30 17:14:43.297001+00
2853	1	admin	login	2026-10-30 17:15:44.239054+00
2857	1	admin	login	2026-10-30 17:19:47.812695+00
2863	1	admin	login	2026-10-30 17:25:52.989083+00
2866	1	admin	login	2026-10-30 17:28:55.695185+00
2877	1	admin	login	2026-10-30 17:40:05.633951+00
2878	1	admin	login	2026-10-30 17:41:06.445632+00
2892	1	admin	login	2026-10-30 17:55:18.182386+00
2894	1	admin	login	2026-10-30 17:57:19.840163+00
2899	1	admin	login	2026-10-30 18:02:24.182047+00
2901	1	admin	login	2026-10-30 18:04:26.14234+00
2902	1	admin	login	2026-10-30 18:05:26.94738+00
2906	1	admin	login	2026-10-30 18:09:30.327557+00
2908	1	admin	login	2026-10-30 18:11:31.989369+00
2909	1	admin	login	2026-10-30 18:12:32.831531+00
2911	1	admin	login	2026-10-30 18:14:34.448265+00
2914	1	admin	login	2026-10-30 18:17:36.884479+00
131	1	admin	login	2026-10-28 19:14:41.682174+00
133	1	admin	login	2026-10-28 19:16:43.847945+00
134	1	admin	login	2026-10-28 19:17:44.679333+00
143	1	admin	login	2026-10-28 19:26:53.73807+00
144	1	admin	login	2026-10-28 19:27:55.091623+00
156	1	admin	login	2026-10-28 19:40:07.26221+00
161	1	admin	login	2026-10-28 19:45:12.107074+00
162	1	admin	login	2026-10-28 19:46:13.439567+00
163	1	admin	login	2026-10-28 19:47:14.280532+00
164	1	admin	login	2026-10-28 19:48:15.107437+00
165	1	admin	login	2026-10-28 19:49:16.445657+00
166	1	admin	login	2026-10-28 19:50:17.278201+00
167	1	admin	login	2026-10-28 19:51:18.099013+00
168	1	admin	login	2026-10-28 19:52:18.9713+00
169	1	admin	login	2026-10-28 19:53:20.494632+00
170	1	admin	login	2026-10-28 19:54:21.309981+00
171	1	admin	login	2026-10-28 19:55:22.162484+00
172	1	admin	login	2026-10-28 19:56:23.01452+00
173	1	admin	login	2026-10-28 19:57:24.564883+00
174	1	admin	login	2026-10-28 19:58:25.461187+00
175	1	admin	login	2026-10-28 19:59:26.308149+00
176	1	admin	login	2026-10-28 20:00:27.391023+00
177	1	admin	login	2026-10-28 20:01:28.696314+00
178	1	admin	login	2026-10-28 20:02:29.563756+00
179	1	admin	login	2026-10-28 20:03:30.419481+00
180	1	admin	login	2026-10-28 20:04:31.947866+00
181	1	admin	login	2026-10-28 20:05:32.853182+00
182	1	admin	login	2026-10-28 20:06:33.765603+00
183	1	admin	login	2026-10-28 20:07:34.612464+00
184	1	admin	login	2026-10-28 20:08:36.005657+00
185	1	admin	login	2026-10-28 20:09:36.843352+00
186	1	admin	login	2026-10-28 20:10:37.750597+00
187	1	admin	login	2026-10-28 20:11:38.686183+00
188	1	admin	login	2026-10-28 20:12:39.993008+00
189	1	admin	login	2026-10-28 20:13:40.854297+00
190	1	admin	login	2026-10-28 20:14:41.649945+00
191	1	admin	login	2026-10-28 20:15:43.20844+00
192	1	admin	login	2026-10-28 20:16:44.101231+00
193	1	admin	login	2026-10-28 20:17:44.917763+00
194	1	admin	login	2026-10-28 20:18:45.764846+00
195	1	admin	login	2026-10-28 20:19:47.07086+00
196	1	admin	login	2026-10-28 20:20:47.867449+00
197	1	admin	login	2026-10-28 20:21:48.701618+00
198	1	admin	login	2026-10-28 20:22:49.547633+00
199	1	admin	login	2026-10-28 20:23:50.929389+00
200	1	admin	login	2026-10-28 20:24:51.808457+00
201	1	admin	login	2026-10-28 20:25:52.612648+00
202	1	admin	login	2026-10-28 20:26:53.498128+00
203	1	admin	login	2026-10-28 20:27:55.163692+00
204	1	admin	login	2026-10-28 20:28:56.063019+00
205	1	admin	login	2026-10-28 20:29:56.905633+00
206	1	admin	login	2026-10-28 20:30:58.238393+00
207	1	admin	login	2026-10-28 20:31:59.066575+00
208	1	admin	login	2026-10-28 20:32:59.924818+00
209	1	admin	login	2026-10-28 20:34:00.724653+00
210	1	admin	login	2026-10-28 20:35:02.150314+00
211	1	admin	login	2026-10-28 20:36:02.9708+00
212	1	admin	login	2026-10-28 20:37:03.86896+00
213	1	admin	login	2026-10-28 20:38:04.690994+00
214	1	admin	login	2026-10-28 20:39:06.021001+00
215	1	admin	login	2026-10-28 20:40:06.853601+00
216	1	admin	login	2026-10-28 20:41:07.716977+00
217	1	admin	login	2026-10-28 20:42:08.502111+00
218	1	admin	login	2026-10-28 20:43:10.218845+00
219	1	admin	login	2026-10-28 20:44:11.082866+00
220	1	admin	login	2026-10-28 20:45:11.923238+00
221	1	admin	login	2026-10-28 20:46:13.295206+00
222	1	admin	login	2026-10-28 20:47:14.206319+00
223	1	admin	login	2026-10-28 20:48:15.014788+00
224	1	admin	login	2026-10-28 20:49:15.908518+00
225	1	admin	login	2026-10-28 20:50:17.240399+00
226	1	admin	login	2026-10-28 20:51:18.110811+00
227	1	admin	login	2026-10-28 20:52:18.982931+00
228	1	admin	login	2026-10-28 20:53:19.841907+00
229	1	admin	login	2026-10-28 20:54:21.25867+00
230	1	admin	login	2026-10-28 20:55:22.118592+00
231	1	admin	login	2026-10-28 20:56:22.98424+00
232	1	admin	login	2026-10-28 20:57:23.788879+00
233	1	admin	login	2026-10-28 20:58:25.165004+00
234	1	admin	login	2026-10-28 20:59:25.971679+00
235	1	admin	login	2026-10-28 21:00:26.798794+00
236	1	admin	login	2026-10-28 21:01:27.6999+00
237	1	admin	login	2026-10-28 21:02:29.048406+00
238	1	admin	login	2026-10-28 21:03:29.913316+00
239	1	admin	login	2026-10-28 21:04:30.75256+00
240	1	admin	login	2026-10-28 21:05:32.200557+00
241	1	admin	login	2026-10-28 21:06:32.976552+00
242	1	admin	login	2026-10-28 21:07:33.878935+00
243	1	admin	login	2026-10-28 21:08:34.701883+00
244	1	admin	login	2026-10-28 21:09:35.660844+00
245	1	admin	login	2026-10-28 21:10:36.529136+00
246	1	admin	login	2026-10-28 21:11:37.321164+00
247	1	admin	login	2026-10-28 21:12:38.112674+00
248	1	admin	login	2026-10-28 21:13:38.926737+00
249	1	admin	login	2026-10-28 21:14:39.784445+00
250	1	admin	login	2026-10-28 21:15:40.607161+00
251	1	admin	login	2026-10-28 21:16:41.541185+00
252	1	admin	login	2026-10-28 21:17:42.348316+00
253	1	admin	login	2026-10-28 21:18:43.288179+00
254	1	admin	login	2026-10-28 21:19:44.155012+00
255	1	admin	login	2026-10-28 21:20:45.10435+00
256	1	admin	login	2026-10-28 21:21:45.985859+00
257	1	admin	login	2026-10-28 21:22:46.834959+00
258	1	admin	login	2026-10-28 21:23:47.731049+00
259	1	admin	login	2026-10-28 21:24:48.552541+00
260	1	admin	login	2026-10-28 21:25:49.327822+00
261	1	admin	login	2026-10-28 21:26:50.16866+00
262	1	admin	login	2026-10-28 21:27:51.050714+00
263	1	admin	login	2026-10-28 21:28:51.859127+00
264	1	admin	login	2026-10-28 21:29:52.677345+00
265	1	admin	login	2026-10-28 21:30:53.557469+00
266	1	admin	login	2026-10-28 21:31:54.3806+00
267	1	admin	login	2026-10-28 21:32:55.291297+00
268	1	admin	login	2026-10-28 21:33:56.102055+00
269	1	admin	login	2026-10-28 21:34:56.961433+00
270	1	admin	login	2026-10-28 21:35:57.755423+00
271	1	admin	login	2026-10-28 21:36:58.636252+00
272	1	admin	login	2026-10-28 21:37:59.531741+00
273	1	admin	login	2026-10-28 21:39:00.393378+00
274	1	admin	login	2026-10-28 21:40:01.253674+00
275	1	admin	login	2026-10-28 21:41:02.117954+00
278	1	admin	login	2026-10-28 21:44:04.74769+00
280	1	admin	login	2026-10-28 21:46:06.41515+00
284	1	admin	login	2026-10-28 21:50:09.698405+00
291	1	admin	login	2026-10-28 21:57:15.662999+00
1224	1	admin	login	2026-10-29 13:43:41.673985+00
1235	1	admin	login	2026-10-29 13:54:51.230232+00
1243	1	admin	login	2026-10-29 14:02:57.945679+00
2330	1	admin	login	2026-10-30 08:25:12.978986+00
2333	1	admin	login	2026-10-30 08:28:15.371765+00
2335	1	admin	login	2026-10-30 08:30:17.122127+00
2341	1	admin	login	2026-10-30 08:36:22.16394+00
2349	1	admin	login	2026-10-30 08:44:28.858848+00
2354	1	admin	login	2026-10-30 08:49:33.092602+00
2359	1	admin	login	2026-10-30 08:54:37.200909+00
2370	1	admin	login	2026-10-30 09:05:46.559505+00
2372	1	admin	login	2026-10-30 09:07:48.238011+00
2374	1	admin	login	2026-10-30 09:09:49.924154+00
2377	1	admin	login	2026-10-30 09:12:52.471959+00
2381	1	admin	login	2026-10-30 09:16:55.964394+00
2384	1	admin	login	2026-10-30 09:19:58.720597+00
2387	1	admin	login	2026-10-30 09:23:01.262128+00
2389	1	admin	login	2026-10-30 09:25:02.997127+00
2398	1	admin	login	2026-10-30 09:34:10.837015+00
2402	1	admin	login	2026-10-30 09:38:14.354738+00
2409	1	admin	login	2026-10-30 09:45:20.247849+00
2412	1	admin	login	2026-10-30 09:48:22.738348+00
2414	1	admin	login	2026-10-30 09:50:24.405181+00
2419	1	admin	login	2026-10-30 09:55:28.631785+00
2434	1	admin	login	2026-10-30 10:10:41.613705+00
2439	1	admin	login	2026-10-30 10:15:46.123872+00
2450	1	admin	login	2026-10-30 10:26:55.774542+00
2455	1	admin	login	2026-10-30 10:32:00.018872+00
2457	1	admin	login	2026-10-30 10:34:01.733101+00
2470	1	admin	login	2026-10-30 10:47:12.967185+00
2482	1	admin	login	2026-10-30 10:59:23.27987+00
2490	1	admin	login	2026-10-30 11:07:30.114605+00
2494	1	admin	login	2026-10-30 11:11:33.57569+00
2507	1	admin	login	2026-10-30 11:24:44.894856+00
2531	1	admin	login	2026-10-30 11:49:05.353991+00
2541	1	admin	login	2026-10-30 11:59:14.074598+00
2546	1	admin	login	2026-10-30 12:04:18.419756+00
2552	1	admin	login	2026-10-30 12:10:23.711637+00
2565	1	admin	login	2026-10-30 12:23:34.712163+00
2570	1	admin	login	2026-10-30 12:28:38.90543+00
2574	1	admin	login	2026-10-30 12:32:42.47402+00
2579	1	admin	login	2026-10-30 12:37:46.64277+00
2580	1	admin	login	2026-10-30 12:38:47.432015+00
2581	1	admin	login	2026-10-30 12:39:48.279169+00
2583	1	admin	login	2026-10-30 12:41:49.976116+00
2585	1	admin	login	2026-10-30 12:43:51.659258+00
2587	1	admin	login	2026-10-30 12:45:53.267944+00
2590	1	admin	login	2026-10-30 12:48:55.900655+00
2595	1	admin	login	2026-10-30 12:54:00.179593+00
2596	1	admin	login	2026-10-30 12:55:00.975466+00
2599	1	admin	login	2026-10-30 12:58:03.685725+00
2608	1	admin	login	2026-10-30 13:07:11.364608+00
2738	1	admin	login	2026-10-30 15:19:03.630039+00
2746	1	admin	login	2026-10-30 15:27:10.458001+00
2753	1	admin	login	2026-10-30 15:34:16.416468+00
2760	1	admin	login	2026-10-30 15:41:22.782701+00
2761	1	admin	login	2026-10-30 15:42:23.665327+00
2773	1	admin	login	2026-10-30 15:54:33.88888+00
2780	1	admin	login	2026-10-30 16:01:40.148547+00
2782	1	admin	login	2026-10-30 16:03:41.896122+00
2783	1	admin	login	2026-10-30 16:04:42.885655+00
2786	1	admin	login	2026-10-30 16:07:45.454753+00
2788	1	admin	login	2026-10-30 16:09:47.165624+00
2792	1	admin	login	2026-10-30 16:13:50.383107+00
2795	1	admin	login	2026-10-30 16:16:52.91226+00
2796	1	admin	login	2026-10-30 16:17:53.826713+00
2798	1	admin	login	2026-10-30 16:19:55.640685+00
2801	1	admin	login	2026-10-30 16:22:58.394953+00
2808	1	admin	login	2026-10-30 16:30:04.762619+00
2817	1	admin	login	2026-10-30 16:39:12.548227+00
2821	1	admin	login	2026-10-30 16:43:16.071903+00
2825	1	admin	login	2026-10-30 16:47:19.645673+00
2827	1	admin	login	2026-10-30 16:49:21.463642+00
2830	1	admin	login	2026-10-30 16:52:24.153951+00
2835	1	admin	login	2026-10-30 16:57:28.581435+00
2836	1	admin	login	2026-10-30 16:58:29.431221+00
2838	1	admin	login	2026-10-30 17:00:31.165766+00
2839	1	admin	login	2026-10-30 17:01:32.073163+00
2843	1	admin	login	2026-10-30 17:05:35.57014+00
2844	1	admin	login	2026-10-30 17:06:36.478909+00
2847	1	admin	login	2026-10-30 17:09:38.992239+00
2848	1	admin	login	2026-10-30 17:10:39.802969+00
2858	1	admin	login	2026-10-30 17:20:48.639752+00
2861	1	admin	login	2026-10-30 17:23:51.308147+00
2865	1	admin	login	2026-10-30 17:27:54.652012+00
2868	1	admin	login	2026-10-30 17:30:57.572333+00
2873	1	admin	login	2026-10-30 17:36:02.165553+00
2879	1	admin	login	2026-10-30 17:42:07.292188+00
2880	1	admin	login	2026-10-30 17:43:08.122386+00
2881	1	admin	login	2026-10-30 17:44:09.013531+00
2887	1	admin	login	2026-10-30 17:50:14.061769+00
2888	1	admin	login	2026-10-30 17:51:14.850172+00
2891	1	admin	login	2026-10-30 17:54:17.298768+00
2893	1	admin	login	2026-10-30 17:56:19.000553+00
2903	1	admin	login	2026-10-30 18:06:27.856204+00
2907	1	admin	login	2026-10-30 18:10:31.196117+00
2913	1	admin	login	2026-10-30 18:16:36.070183+00
2918	1	admin	login	2026-10-30 18:21:40.293448+00
2923	1	admin	login	2026-10-30 18:26:44.553385+00
2931	1	admin	login	2026-10-30 18:34:51.382064+00
4039	1	admin	login	2026-10-31 13:17:22.532318+00
4043	1	admin	login	2026-10-31 13:21:26.15957+00
4054	1	admin	login	2026-10-31 13:32:37.719086+00
4056	1	admin	login	2026-10-31 13:34:40.060792+00
4060	1	admin	login	2026-10-31 13:38:44.141428+00
4063	1	admin	login	2026-10-31 13:41:46.96671+00
4064	1	admin	login	2026-10-31 13:42:47.75849+00
4067	1	admin	login	2026-10-31 13:45:50.320575+00
4070	1	admin	login	2026-10-31 13:48:52.757451+00
4418	1	admin	login	2026-11-01 10:00:53.379703+00
4426	1	admin	login	2026-11-01 10:08:56.685618+00
4427	1	admin	login	2026-11-01 10:09:57.210689+00
4428	1	admin	login	2026-11-01 10:10:57.588248+00
4429	1	admin	login	2026-11-01 10:11:58.018553+00
4430	1	admin	login	2026-11-01 10:12:58.401203+00
276	1	admin	login	2026-10-28 21:42:02.983179+00
279	1	admin	login	2026-10-28 21:45:05.595087+00
283	1	admin	login	2026-10-28 21:49:08.858316+00
286	1	admin	login	2026-10-28 21:52:11.352175+00
288	1	admin	login	2026-10-28 21:54:13.153958+00
289	1	admin	login	2026-10-28 21:55:14.005143+00
292	1	admin	login	2026-10-28 21:58:16.576897+00
294	1	admin	login	2026-10-28 22:00:18.219112+00
303	1	admin	login	2026-10-28 22:09:25.690805+00
305	1	admin	login	2026-10-28 22:11:27.362062+00
307	1	admin	login	2026-10-28 22:13:29.037193+00
1254	1	admin	login	2026-10-29 14:14:07.58551+00
1255	1	admin	login	2026-10-29 14:15:08.424129+00
1257	1	admin	login	2026-10-29 14:17:10.094683+00
1260	1	admin	login	2026-10-29 14:20:12.648892+00
1262	1	admin	login	2026-10-29 14:22:14.534249+00
1263	1	admin	login	2026-10-29 14:23:15.411943+00
1265	1	admin	login	2026-10-29 14:25:17.385407+00
1267	1	admin	login	2026-10-29 14:27:18.999658+00
1272	1	admin	login	2026-10-29 14:32:23.315565+00
1278	1	admin	login	2026-10-29 14:38:28.461479+00
1289	1	admin	login	2026-10-29 14:49:37.771631+00
1299	1	admin	login	2026-10-29 14:59:46.485722+00
1305	1	admin	login	2026-10-29 15:05:51.708416+00
1315	1	admin	login	2026-10-29 15:16:00.358262+00
1324	1	admin	login	2026-10-29 15:25:07.864826+00
1325	1	admin	login	2026-10-29 15:26:08.710695+00
1327	1	admin	login	2026-10-29 15:28:10.37357+00
1330	1	admin	login	2026-10-29 15:31:13.002069+00
1332	1	admin	login	2026-10-29 15:33:14.771318+00
1334	1	admin	login	2026-10-29 15:35:16.569825+00
1356	1	admin	login	2026-10-29 15:57:35.431088+00
1358	1	admin	login	2026-10-29 15:59:37.141209+00
1365	1	admin	login	2026-10-29 16:06:43.024861+00
1368	1	admin	login	2026-10-29 16:09:45.693343+00
1375	1	admin	login	2026-10-29 16:16:51.65402+00
1379	1	admin	login	2026-10-29 16:20:55.054973+00
1382	1	admin	login	2026-10-29 16:23:57.654973+00
1390	1	admin	login	2026-10-29 16:32:04.520073+00
1394	1	admin	login	2026-10-29 16:36:07.787371+00
1400	1	admin	login	2026-10-29 16:42:12.924641+00
1401	1	admin	login	2026-10-29 16:43:13.758166+00
1403	1	admin	login	2026-10-29 16:45:15.656972+00
1405	1	admin	login	2026-10-29 16:47:17.403761+00
1406	1	admin	login	2026-10-29 16:48:18.253882+00
1411	1	admin	login	2026-10-29 16:53:22.452505+00
1416	1	admin	login	2026-10-29 16:58:26.638257+00
1422	1	admin	login	2026-10-29 17:04:31.741451+00
1429	1	admin	login	2026-10-29 17:11:37.636276+00
2331	1	admin	login	2026-10-30 08:26:13.798871+00
2336	1	admin	login	2026-10-30 08:31:17.942319+00
2337	1	admin	login	2026-10-30 08:32:18.7426+00
2338	1	admin	login	2026-10-30 08:33:19.681709+00
2343	1	admin	login	2026-10-30 08:38:23.852082+00
2345	1	admin	login	2026-10-30 08:40:25.646361+00
2357	1	admin	login	2026-10-30 08:52:35.572228+00
2360	1	admin	login	2026-10-30 08:55:38.059562+00
2361	1	admin	login	2026-10-30 08:56:38.964169+00
2368	1	admin	login	2026-10-30 09:03:44.918383+00
2371	1	admin	login	2026-10-30 09:06:47.436521+00
2373	1	admin	login	2026-10-30 09:08:49.11406+00
2383	1	admin	login	2026-10-30 09:18:57.774504+00
2386	1	admin	login	2026-10-30 09:22:00.426947+00
2392	1	admin	login	2026-10-30 09:28:05.501137+00
2394	1	admin	login	2026-10-30 09:30:07.381039+00
2397	1	admin	login	2026-10-30 09:33:09.924767+00
2404	1	admin	login	2026-10-30 09:40:15.985624+00
2417	1	admin	login	2026-10-30 09:53:26.886637+00
2425	1	admin	login	2026-10-30 10:01:33.902532+00
2427	1	admin	login	2026-10-30 10:03:35.606257+00
2428	1	admin	login	2026-10-30 10:04:36.53438+00
2431	1	admin	login	2026-10-30 10:07:39.121023+00
2441	1	admin	login	2026-10-30 10:17:47.918656+00
2443	1	admin	login	2026-10-30 10:19:49.73529+00
2445	1	admin	login	2026-10-30 10:21:51.528927+00
2448	1	admin	login	2026-10-30 10:24:54.160653+00
2466	1	admin	login	2026-10-30 10:43:09.380256+00
2468	1	admin	login	2026-10-30 10:45:11.19483+00
2469	1	admin	login	2026-10-30 10:46:12.010364+00
2472	1	admin	login	2026-10-30 10:49:14.719566+00
2475	1	admin	login	2026-10-30 10:52:17.473743+00
2476	1	admin	login	2026-10-30 10:53:18.294296+00
2487	1	admin	login	2026-10-30 11:04:27.585006+00
2488	1	admin	login	2026-10-30 11:05:28.399163+00
2491	1	admin	login	2026-10-30 11:08:31.010884+00
2498	1	admin	login	2026-10-30 11:15:37.057961+00
2508	1	admin	login	2026-10-30 11:25:45.733368+00
2520	1	admin	login	2026-10-30 11:37:56.05931+00
2527	1	admin	login	2026-10-30 11:45:02.002252+00
2532	1	admin	login	2026-10-30 11:50:06.185571+00
2534	1	admin	login	2026-10-30 11:52:07.975283+00
2538	1	admin	login	2026-10-30 11:56:11.457786+00
2540	1	admin	login	2026-10-30 11:58:13.195042+00
2547	1	admin	login	2026-10-30 12:05:19.421985+00
2558	1	admin	login	2026-10-30 12:16:28.855604+00
2561	1	admin	login	2026-10-30 12:19:31.323118+00
2568	1	admin	login	2026-10-30 12:26:37.23219+00
2582	1	admin	login	2026-10-30 12:40:49.118723+00
2584	1	admin	login	2026-10-30 12:42:50.806876+00
2588	1	admin	login	2026-10-30 12:46:54.232232+00
2605	1	admin	login	2026-10-30 13:04:08.761159+00
2919	1	admin	login	2026-10-30 18:22:41.137854+00
2924	1	admin	login	2026-10-30 18:27:45.339677+00
2930	1	admin	login	2026-10-30 18:33:50.509363+00
4040	1	admin	login	2026-10-31 13:18:23.453586+00
4041	1	admin	login	2026-10-31 13:19:24.575552+00
4042	1	admin	login	2026-10-31 13:20:25.37478+00
4068	1	admin	login	2026-10-31 13:46:51.141293+00
4069	1	admin	login	2026-10-31 13:47:51.936206+00
4419	1	admin	login	2026-11-01 10:01:53.729847+00
4435	1	admin	login	2026-11-01 10:18:00.580109+00
4436	1	admin	login	2026-11-01 10:19:00.951238+00
4441	1	admin	login	2026-11-01 10:24:02.840096+00
4447	1	admin	login	2026-11-01 10:30:05.235009+00
4456	1	admin	login	2026-11-01 10:39:08.938626+00
4457	1	admin	login	2026-11-01 10:40:09.497798+00
4459	1	admin	login	2026-11-01 10:42:10.273332+00
4474	1	admin	login	2026-11-01 10:57:16.594471+00
4529	1	admin	login	2026-11-01 11:52:39.520235+00
4535	1	admin	login	2026-11-01 11:58:42.073529+00
277	1	admin	login	2026-10-28 21:43:03.820424+00
282	1	admin	login	2026-10-28 21:48:08.060257+00
297	1	admin	login	2026-10-28 22:03:20.753862+00
298	1	admin	login	2026-10-28 22:04:21.635887+00
301	1	admin	login	2026-10-28 22:07:24.036187+00
304	1	admin	login	2026-10-28 22:10:26.503054+00
1256	1	admin	login	2026-10-29 14:16:09.214519+00
1261	1	admin	login	2026-10-29 14:21:13.596677+00
1268	1	admin	login	2026-10-29 14:28:19.875906+00
1269	1	admin	login	2026-10-29 14:29:20.791863+00
1271	1	admin	login	2026-10-29 14:31:22.487979+00
1273	1	admin	login	2026-10-29 14:33:24.195367+00
1275	1	admin	login	2026-10-29 14:35:25.976562+00
1277	1	admin	login	2026-10-29 14:37:27.670659+00
1281	1	admin	login	2026-10-29 14:41:31.008442+00
1285	1	admin	login	2026-10-29 14:45:34.393192+00
1296	1	admin	login	2026-10-29 14:56:43.98319+00
1300	1	admin	login	2026-10-29 15:00:47.35904+00
1302	1	admin	login	2026-10-29 15:02:49.14977+00
1303	1	admin	login	2026-10-29 15:03:50.001669+00
1307	1	admin	login	2026-10-29 15:07:53.464226+00
1309	1	admin	login	2026-10-29 15:09:55.20861+00
1311	1	admin	login	2026-10-29 15:11:56.926333+00
1313	1	admin	login	2026-10-29 15:13:58.624062+00
1317	1	admin	login	2026-10-29 15:18:02.026863+00
1318	1	admin	login	2026-10-29 15:19:02.934516+00
1331	1	admin	login	2026-10-29 15:32:13.906247+00
1337	1	admin	login	2026-10-29 15:38:19.295846+00
1344	1	admin	login	2026-10-29 15:45:25.308415+00
1348	1	admin	login	2026-10-29 15:49:28.774977+00
1359	1	admin	login	2026-10-29 16:00:37.98114+00
1369	1	admin	login	2026-10-29 16:10:46.582891+00
1371	1	admin	login	2026-10-29 16:12:48.160505+00
1381	1	admin	login	2026-10-29 16:22:56.838979+00
1387	1	admin	login	2026-10-29 16:29:01.988498+00
1391	1	admin	login	2026-10-29 16:33:05.353656+00
1395	1	admin	login	2026-10-29 16:37:08.68158+00
1413	1	admin	login	2026-10-29 16:55:24.069832+00
1417	1	admin	login	2026-10-29 16:59:27.533004+00
1418	1	admin	login	2026-10-29 17:00:28.404991+00
1419	1	admin	login	2026-10-29 17:01:29.337717+00
1420	1	admin	login	2026-10-29 17:02:30.168517+00
1425	1	admin	login	2026-10-29 17:07:34.227933+00
1426	1	admin	login	2026-10-29 17:08:35.051849+00
1427	1	admin	login	2026-10-29 17:09:35.95129+00
2339	1	admin	login	2026-10-30 08:34:20.478769+00
2340	1	admin	login	2026-10-30 08:35:21.343082+00
2342	1	admin	login	2026-10-30 08:37:23.050678+00
2346	1	admin	login	2026-10-30 08:41:26.454863+00
2348	1	admin	login	2026-10-30 08:43:28.039198+00
2351	1	admin	login	2026-10-30 08:46:30.585343+00
2356	1	admin	login	2026-10-30 08:51:34.765747+00
2364	1	admin	login	2026-10-30 08:59:41.504584+00
2367	1	admin	login	2026-10-30 09:02:43.998001+00
2376	1	admin	login	2026-10-30 09:11:51.632024+00
2379	1	admin	login	2026-10-30 09:14:54.23301+00
2382	1	admin	login	2026-10-30 09:17:56.892818+00
2385	1	admin	login	2026-10-30 09:20:59.569778+00
2388	1	admin	login	2026-10-30 09:24:02.08864+00
2400	1	admin	login	2026-10-30 09:36:12.617816+00
2406	1	admin	login	2026-10-30 09:42:17.702562+00
2407	1	admin	login	2026-10-30 09:43:18.537898+00
2413	1	admin	login	2026-10-30 09:49:23.543073+00
2420	1	admin	login	2026-10-30 09:56:29.531767+00
2423	1	admin	login	2026-10-30 09:59:32.219996+00
2426	1	admin	login	2026-10-30 10:02:34.782814+00
2435	1	admin	login	2026-10-30 10:11:42.519519+00
2442	1	admin	login	2026-10-30 10:18:48.822126+00
2446	1	admin	login	2026-10-30 10:22:52.366307+00
2449	1	admin	login	2026-10-30 10:25:54.957617+00
2451	1	admin	login	2026-10-30 10:27:56.627211+00
2453	1	admin	login	2026-10-30 10:29:58.396895+00
2459	1	admin	login	2026-10-30 10:36:03.471951+00
2471	1	admin	login	2026-10-30 10:48:13.916119+00
2473	1	admin	login	2026-10-30 10:50:15.561806+00
2477	1	admin	login	2026-10-30 10:54:19.171986+00
2479	1	admin	login	2026-10-30 10:56:20.834847+00
2481	1	admin	login	2026-10-30 10:58:22.427018+00
2485	1	admin	login	2026-10-30 11:02:25.94461+00
2493	1	admin	login	2026-10-30 11:10:32.725303+00
2495	1	admin	login	2026-10-30 11:12:34.403138+00
2497	1	admin	login	2026-10-30 11:14:36.215027+00
2499	1	admin	login	2026-10-30 11:16:37.914667+00
2501	1	admin	login	2026-10-30 11:18:39.6063+00
2503	1	admin	login	2026-10-30 11:20:41.450207+00
2509	1	admin	login	2026-10-30 11:26:46.714905+00
2511	1	admin	login	2026-10-30 11:28:48.421148+00
2516	1	admin	login	2026-10-30 11:33:52.70299+00
2521	1	admin	login	2026-10-30 11:38:56.887343+00
2524	1	admin	login	2026-10-30 11:41:59.500174+00
2529	1	admin	login	2026-10-30 11:47:03.687095+00
2533	1	admin	login	2026-10-30 11:51:07.054953+00
2539	1	admin	login	2026-10-30 11:57:12.353686+00
2542	1	admin	login	2026-10-30 12:00:14.955455+00
2545	1	admin	login	2026-10-30 12:03:17.582483+00
2551	1	admin	login	2026-10-30 12:09:22.751856+00
2553	1	admin	login	2026-10-30 12:11:24.5376+00
2557	1	admin	login	2026-10-30 12:15:28.042374+00
2562	1	admin	login	2026-10-30 12:20:32.086226+00
2563	1	admin	login	2026-10-30 12:21:32.969346+00
2564	1	admin	login	2026-10-30 12:22:33.876331+00
2576	1	admin	login	2026-10-30 12:34:44.101901+00
2577	1	admin	login	2026-10-30 12:35:44.919844+00
2592	1	admin	login	2026-10-30 12:50:57.67173+00
2598	1	admin	login	2026-10-30 12:57:02.744476+00
2600	1	admin	login	2026-10-30 12:59:04.543164+00
2609	1	admin	login	2026-10-30 13:08:12.128985+00
2610	1	admin	login	2026-10-30 13:09:12.99051+00
2935	1	admin	login	2026-10-30 18:38:54.924538+00
2942	1	admin	login	2026-10-30 18:46:01.141134+00
2944	1	admin	login	2026-10-30 18:48:02.780467+00
2952	1	admin	login	2026-10-30 18:56:09.570353+00
2970	1	admin	login	2026-10-30 19:14:25.003852+00
2971	1	admin	login	2026-10-30 19:15:25.817397+00
2984	1	admin	login	2026-10-30 19:28:36.852973+00
2985	1	admin	login	2026-10-30 19:29:37.650508+00
2986	1	admin	login	2026-10-30 19:30:38.498901+00
2987	1	admin	login	2026-10-30 19:31:39.345019+00
3000	1	admin	login	2026-10-30 19:44:50.356991+00
3005	1	admin	login	2026-10-30 19:49:54.674057+00
281	1	admin	login	2026-10-28 21:47:07.237787+00
285	1	admin	login	2026-10-28 21:51:10.506006+00
290	1	admin	login	2026-10-28 21:56:14.800611+00
293	1	admin	login	2026-10-28 21:59:17.395372+00
296	1	admin	login	2026-10-28 22:02:19.905839+00
300	1	admin	login	2026-10-28 22:06:23.215311+00
302	1	admin	login	2026-10-28 22:08:24.869003+00
306	1	admin	login	2026-10-28 22:12:28.206942+00
308	1	admin	login	2026-10-28 22:14:29.917678+00
1258	1	admin	login	2026-10-29 14:18:10.893176+00
1266	1	admin	login	2026-10-29 14:26:18.204124+00
1270	1	admin	login	2026-10-29 14:30:21.609017+00
1276	1	admin	login	2026-10-29 14:36:26.881479+00
1279	1	admin	login	2026-10-29 14:39:29.285885+00
1282	1	admin	login	2026-10-29 14:42:31.806739+00
1284	1	admin	login	2026-10-29 14:44:33.583473+00
1286	1	admin	login	2026-10-29 14:46:35.248353+00
1295	1	admin	login	2026-10-29 14:55:43.127999+00
1298	1	admin	login	2026-10-29 14:58:45.655314+00
1306	1	admin	login	2026-10-29 15:06:52.640345+00
1308	1	admin	login	2026-10-29 15:08:54.311648+00
1310	1	admin	login	2026-10-29 15:10:56.074474+00
1312	1	admin	login	2026-10-29 15:12:57.757281+00
1319	1	admin	login	2026-10-29 15:20:03.729055+00
1321	1	admin	login	2026-10-29 15:22:05.38042+00
1326	1	admin	login	2026-10-29 15:27:09.547756+00
1335	1	admin	login	2026-10-29 15:36:17.516982+00
1339	1	admin	login	2026-10-29 15:40:20.967937+00
1341	1	admin	login	2026-10-29 15:42:22.635362+00
1343	1	admin	login	2026-10-29 15:44:24.413183+00
1345	1	admin	login	2026-10-29 15:46:26.163219+00
1346	1	admin	login	2026-10-29 15:47:27.044804+00
1350	1	admin	login	2026-10-29 15:51:30.422288+00
1351	1	admin	login	2026-10-29 15:52:31.23352+00
1354	1	admin	login	2026-10-29 15:55:33.751816+00
1362	1	admin	login	2026-10-29 16:03:40.58482+00
1370	1	admin	login	2026-10-29 16:11:47.375987+00
1372	1	admin	login	2026-10-29 16:13:48.964082+00
1373	1	admin	login	2026-10-29 16:14:49.914983+00
1374	1	admin	login	2026-10-29 16:15:50.848351+00
1377	1	admin	login	2026-10-29 16:18:53.316899+00
1380	1	admin	login	2026-10-29 16:21:56.019851+00
1385	1	admin	login	2026-10-29 16:27:00.272769+00
1389	1	admin	login	2026-10-29 16:31:03.641893+00
1396	1	admin	login	2026-10-29 16:38:09.519749+00
1398	1	admin	login	2026-10-29 16:40:11.219022+00
1404	1	admin	login	2026-10-29 16:46:16.492544+00
1407	1	admin	login	2026-10-29 16:49:19.061449+00
1408	1	admin	login	2026-10-29 16:50:19.95014+00
1409	1	admin	login	2026-10-29 16:51:20.807052+00
1410	1	admin	login	2026-10-29 16:52:21.635233+00
1412	1	admin	login	2026-10-29 16:54:23.287256+00
1421	1	admin	login	2026-10-29 17:03:30.94481+00
2350	1	admin	login	2026-10-30 08:45:29.694339+00
2353	1	admin	login	2026-10-30 08:48:32.283133+00
2355	1	admin	login	2026-10-30 08:50:33.914675+00
2358	1	admin	login	2026-10-30 08:53:36.371508+00
2362	1	admin	login	2026-10-30 08:57:39.860049+00
2366	1	admin	login	2026-10-30 09:01:43.182557+00
2369	1	admin	login	2026-10-30 09:04:45.739161+00
2380	1	admin	login	2026-10-30 09:15:55.069411+00
2390	1	admin	login	2026-10-30 09:26:03.816192+00
2393	1	admin	login	2026-10-30 09:29:06.503574+00
2396	1	admin	login	2026-10-30 09:32:09.084278+00
2403	1	admin	login	2026-10-30 09:39:15.163068+00
2405	1	admin	login	2026-10-30 09:41:16.885664+00
2408	1	admin	login	2026-10-30 09:44:19.436342+00
2410	1	admin	login	2026-10-30 09:46:21.095719+00
2416	1	admin	login	2026-10-30 09:52:26.064907+00
2424	1	admin	login	2026-10-30 10:00:33.053044+00
2429	1	admin	login	2026-10-30 10:05:37.41651+00
2432	1	admin	login	2026-10-30 10:08:40.004729+00
2436	1	admin	login	2026-10-30 10:12:43.417508+00
2438	1	admin	login	2026-10-30 10:14:45.217791+00
2447	1	admin	login	2026-10-30 10:23:53.27003+00
2452	1	admin	login	2026-10-30 10:28:57.521733+00
2454	1	admin	login	2026-10-30 10:30:59.214755+00
2460	1	admin	login	2026-10-30 10:37:04.335438+00
2463	1	admin	login	2026-10-30 10:40:06.842507+00
2465	1	admin	login	2026-10-30 10:42:08.50034+00
2467	1	admin	login	2026-10-30 10:44:10.298064+00
2480	1	admin	login	2026-10-30 10:57:21.650274+00
2484	1	admin	login	2026-10-30 11:01:25.015484+00
2500	1	admin	login	2026-10-30 11:17:38.720668+00
2502	1	admin	login	2026-10-30 11:19:40.453874+00
2505	1	admin	login	2026-10-30 11:22:43.130559+00
2512	1	admin	login	2026-10-30 11:29:49.25155+00
2513	1	admin	login	2026-10-30 11:30:50.198347+00
2515	1	admin	login	2026-10-30 11:32:51.883824+00
2517	1	admin	login	2026-10-30 11:34:53.618155+00
2519	1	admin	login	2026-10-30 11:36:55.247396+00
2522	1	admin	login	2026-10-30 11:39:57.848812+00
2530	1	admin	login	2026-10-30 11:48:04.554679+00
2536	1	admin	login	2026-10-30 11:54:09.778824+00
2544	1	admin	login	2026-10-30 12:02:16.723242+00
2549	1	admin	login	2026-10-30 12:07:21.088362+00
2554	1	admin	login	2026-10-30 12:12:25.459779+00
2556	1	admin	login	2026-10-30 12:14:27.218712+00
2560	1	admin	login	2026-10-30 12:18:30.561153+00
2566	1	admin	login	2026-10-30 12:24:35.533069+00
2569	1	admin	login	2026-10-30 12:27:38.023355+00
2571	1	admin	login	2026-10-30 12:29:39.792213+00
2572	1	admin	login	2026-10-30 12:30:40.683774+00
2589	1	admin	login	2026-10-30 12:47:55.101237+00
2594	1	admin	login	2026-10-30 12:52:59.360863+00
2602	1	admin	login	2026-10-30 13:01:06.245175+00
2604	1	admin	login	2026-10-30 13:03:07.96532+00
2607	1	admin	login	2026-10-30 13:06:10.500194+00
2611	1	admin	login	2026-10-30 13:10:13.778389+00
2936	1	admin	login	2026-10-30 18:39:55.752347+00
2947	1	admin	login	2026-10-30 18:51:05.363482+00
2953	1	admin	login	2026-10-30 18:57:10.435065+00
2956	1	admin	login	2026-10-30 19:00:13.210588+00
2966	1	admin	login	2026-10-30 19:10:21.813639+00
2972	1	admin	login	2026-10-30 19:16:26.590676+00
2975	1	admin	login	2026-10-30 19:19:29.163814+00
2978	1	admin	login	2026-10-30 19:22:31.778183+00
2981	1	admin	login	2026-10-30 19:25:34.308904+00
2983	1	admin	login	2026-10-30 19:27:36.043475+00
2990	1	admin	login	2026-10-30 19:34:41.994129+00
287	1	admin	login	2026-10-28 21:53:12.204042+00
295	1	admin	login	2026-10-28 22:01:19.036183+00
299	1	admin	login	2026-10-28 22:05:22.431323+00
309	1	admin	login	2026-10-28 22:15:30.710613+00
310	1	admin	login	2026-10-28 22:16:31.576721+00
311	1	admin	login	2026-10-28 22:17:32.43218+00
312	1	admin	login	2026-10-28 22:18:33.267294+00
313	1	admin	login	2026-10-28 22:19:34.100586+00
314	1	admin	login	2026-10-28 22:20:34.883577+00
315	1	admin	login	2026-10-28 22:21:35.722409+00
316	1	admin	login	2026-10-28 22:22:36.587782+00
317	1	admin	login	2026-10-28 22:23:37.422158+00
318	1	admin	login	2026-10-28 22:24:38.32616+00
319	1	admin	login	2026-10-28 22:25:39.169768+00
320	1	admin	login	2026-10-28 22:26:40.035988+00
321	1	admin	login	2026-10-28 22:27:40.936043+00
322	1	admin	login	2026-10-28 22:28:41.80317+00
323	1	admin	login	2026-10-28 22:29:42.694636+00
324	1	admin	login	2026-10-28 22:30:43.510498+00
325	1	admin	login	2026-10-28 22:31:44.337045+00
326	1	admin	login	2026-10-28 22:32:45.132139+00
327	1	admin	login	2026-10-28 22:33:45.980006+00
328	1	admin	login	2026-10-28 22:34:46.890352+00
329	1	admin	login	2026-10-28 22:35:47.788196+00
330	1	admin	login	2026-10-28 22:36:48.638168+00
331	1	admin	login	2026-10-28 22:37:49.556804+00
332	1	admin	login	2026-10-28 22:38:50.450047+00
333	1	admin	login	2026-10-28 22:39:51.293037+00
334	1	admin	login	2026-10-28 22:40:52.209226+00
335	1	admin	login	2026-10-28 22:41:53.100044+00
336	1	admin	login	2026-10-28 22:42:53.878843+00
337	1	admin	login	2026-10-28 22:43:54.694301+00
338	1	admin	login	2026-10-28 22:44:55.526446+00
339	1	admin	login	2026-10-28 22:45:56.381022+00
340	1	admin	login	2026-10-28 22:46:57.188977+00
341	1	admin	login	2026-10-28 22:47:58.066103+00
342	1	admin	login	2026-10-28 22:48:58.860544+00
343	1	admin	login	2026-10-28 22:49:59.717527+00
344	1	admin	login	2026-10-28 22:51:00.606195+00
345	1	admin	login	2026-10-28 22:52:01.476734+00
346	1	admin	login	2026-10-28 22:53:02.41134+00
347	1	admin	login	2026-10-28 22:54:03.270675+00
348	1	admin	login	2026-10-28 22:55:04.063154+00
349	1	admin	login	2026-10-28 22:56:04.865397+00
350	1	admin	login	2026-10-28 22:57:05.771428+00
351	1	admin	login	2026-10-28 22:58:06.5861+00
352	1	admin	login	2026-10-28 22:59:07.506099+00
353	1	admin	login	2026-10-28 23:00:08.337082+00
354	1	admin	login	2026-10-28 23:01:09.189385+00
355	1	admin	login	2026-10-28 23:02:10.065197+00
356	1	admin	login	2026-10-28 23:03:10.94331+00
357	1	admin	login	2026-10-28 23:04:11.81361+00
358	1	admin	login	2026-10-28 23:05:12.774563+00
359	1	admin	login	2026-10-28 23:06:13.631065+00
360	1	admin	login	2026-10-28 23:07:14.479995+00
361	1	admin	login	2026-10-28 23:08:15.273363+00
362	1	admin	login	2026-10-28 23:09:16.095582+00
363	1	admin	login	2026-10-28 23:10:17.035753+00
364	1	admin	login	2026-10-28 23:11:17.830663+00
365	1	admin	login	2026-10-28 23:12:18.690745+00
366	1	admin	login	2026-10-28 23:13:19.623614+00
367	1	admin	login	2026-10-28 23:14:20.581565+00
368	1	admin	login	2026-10-28 23:15:21.533799+00
369	1	admin	login	2026-10-28 23:16:22.388708+00
370	1	admin	login	2026-10-28 23:17:23.204709+00
371	1	admin	login	2026-10-28 23:18:24.114645+00
372	1	admin	login	2026-10-28 23:19:25.010781+00
373	1	admin	login	2026-10-28 23:20:25.918606+00
374	1	admin	login	2026-10-28 23:21:26.711665+00
375	1	admin	login	2026-10-28 23:22:27.606065+00
376	1	admin	login	2026-10-28 23:23:28.388858+00
377	1	admin	login	2026-10-28 23:24:29.201947+00
378	1	admin	login	2026-10-28 23:25:30.101802+00
379	1	admin	login	2026-10-28 23:26:31.010975+00
380	1	admin	login	2026-10-28 23:27:31.991087+00
381	1	admin	login	2026-10-28 23:28:32.807184+00
382	1	admin	login	2026-10-28 23:29:33.639866+00
383	1	admin	login	2026-10-28 23:30:34.472272+00
384	1	admin	login	2026-10-28 23:31:35.323463+00
385	1	admin	login	2026-10-28 23:32:36.177576+00
386	1	admin	login	2026-10-28 23:33:37.034552+00
387	1	admin	login	2026-10-28 23:34:37.908765+00
388	1	admin	login	2026-10-28 23:35:38.77932+00
389	1	admin	login	2026-10-28 23:36:39.680864+00
390	1	admin	login	2026-10-28 23:37:40.532155+00
391	1	admin	login	2026-10-28 23:38:41.447195+00
392	1	admin	login	2026-10-28 23:39:42.369006+00
393	1	admin	login	2026-10-28 23:40:43.155269+00
394	1	admin	login	2026-10-28 23:41:44.009302+00
395	1	admin	login	2026-10-28 23:42:44.898455+00
396	1	admin	login	2026-10-28 23:43:45.694592+00
397	1	admin	login	2026-10-28 23:44:46.496199+00
398	1	admin	login	2026-10-28 23:45:47.300463+00
399	1	admin	login	2026-10-28 23:46:48.168891+00
400	1	admin	login	2026-10-28 23:47:48.941778+00
401	1	admin	login	2026-10-28 23:48:49.745612+00
402	1	admin	login	2026-10-28 23:49:50.562704+00
403	1	admin	login	2026-10-28 23:50:51.454041+00
404	1	admin	login	2026-10-28 23:51:52.443834+00
405	1	admin	login	2026-10-28 23:52:53.313052+00
406	1	admin	login	2026-10-28 23:53:54.161418+00
407	1	admin	login	2026-10-28 23:54:55.04887+00
408	1	admin	login	2026-10-28 23:55:55.922943+00
409	1	admin	login	2026-10-28 23:56:56.772483+00
410	1	admin	login	2026-10-28 23:57:57.711334+00
411	1	admin	login	2026-10-28 23:58:58.478325+00
412	1	admin	login	2026-10-28 23:59:59.271289+00
413	1	admin	login	2026-10-29 00:01:00.117372+00
414	1	admin	login	2026-10-29 00:02:00.985162+00
415	1	admin	login	2026-10-29 00:03:01.911586+00
416	1	admin	login	2026-10-29 00:04:02.719356+00
417	1	admin	login	2026-10-29 00:05:03.496599+00
418	1	admin	login	2026-10-29 00:06:04.336205+00
419	1	admin	login	2026-10-29 00:07:05.144238+00
420	1	admin	login	2026-10-29 00:08:06.030503+00
421	1	admin	login	2026-10-29 00:09:06.844963+00
422	1	admin	login	2026-10-29 00:10:07.74194+00
423	1	admin	login	2026-10-29 00:11:08.580136+00
424	1	admin	login	2026-10-29 00:12:09.462484+00
425	1	admin	login	2026-10-29 00:13:10.378156+00
426	1	admin	login	2026-10-29 00:14:11.266721+00
434	1	admin	login	2026-10-29 00:22:17.991652+00
443	1	admin	login	2026-10-29 00:31:25.905645+00
454	1	admin	login	2026-10-29 00:42:35.134599+00
467	1	admin	login	2026-10-29 00:55:46.121175+00
475	1	admin	login	2026-10-29 01:03:52.842739+00
1259	1	admin	login	2026-10-29 14:19:11.717812+00
1264	1	admin	login	2026-10-29 14:24:16.473135+00
1274	1	admin	login	2026-10-29 14:34:25.046324+00
1288	1	admin	login	2026-10-29 14:48:36.943038+00
1290	1	admin	login	2026-10-29 14:50:38.596865+00
1292	1	admin	login	2026-10-29 14:52:40.382041+00
1294	1	admin	login	2026-10-29 14:54:42.183806+00
1314	1	admin	login	2026-10-29 15:14:59.52317+00
1320	1	admin	login	2026-10-29 15:21:04.565613+00
1328	1	admin	login	2026-10-29 15:29:11.284467+00
1329	1	admin	login	2026-10-29 15:30:12.11731+00
1333	1	admin	login	2026-10-29 15:34:15.730148+00
1340	1	admin	login	2026-10-29 15:41:21.826466+00
1347	1	admin	login	2026-10-29 15:48:27.943765+00
1355	1	admin	login	2026-10-29 15:56:34.595654+00
1360	1	admin	login	2026-10-29 16:01:38.847004+00
1361	1	admin	login	2026-10-29 16:02:39.804448+00
1363	1	admin	login	2026-10-29 16:04:41.400992+00
1364	1	admin	login	2026-10-29 16:05:42.201762+00
1366	1	admin	login	2026-10-29 16:07:43.875573+00
1376	1	admin	login	2026-10-29 16:17:52.503265+00
1383	1	admin	login	2026-10-29 16:24:58.559622+00
1384	1	admin	login	2026-10-29 16:25:59.424936+00
1386	1	admin	login	2026-10-29 16:28:01.162896+00
1393	1	admin	login	2026-10-29 16:35:06.993848+00
1397	1	admin	login	2026-10-29 16:39:10.426066+00
1402	1	admin	login	2026-10-29 16:44:14.704792+00
1414	1	admin	login	2026-10-29 16:56:24.963594+00
1415	1	admin	login	2026-10-29 16:57:25.854387+00
1424	1	admin	login	2026-10-29 17:06:33.371197+00
2612	1	admin	login	2026-10-30 13:11:14.641663+00
2617	1	admin	login	2026-10-30 13:16:18.855053+00
2618	1	admin	login	2026-10-30 13:17:19.684306+00
2621	1	admin	login	2026-10-30 13:20:22.268272+00
2623	1	admin	login	2026-10-30 13:22:23.956155+00
2627	1	admin	login	2026-10-30 13:26:27.524842+00
2630	1	admin	login	2026-10-30 13:29:30.121203+00
2633	1	admin	login	2026-10-30 13:32:32.617543+00
2635	1	admin	login	2026-10-30 13:34:34.32852+00
2639	1	admin	login	2026-10-30 13:38:37.680616+00
2640	1	admin	login	2026-10-30 13:39:38.531055+00
2643	1	admin	login	2026-10-30 13:42:41.119953+00
2645	1	admin	login	2026-10-30 13:44:42.903675+00
2656	1	admin	login	2026-10-30 13:55:52.531023+00
2664	1	admin	login	2026-10-30 14:03:59.617509+00
2666	1	admin	login	2026-10-30 14:06:01.48983+00
2673	1	admin	login	2026-10-30 14:13:07.489308+00
2679	1	admin	login	2026-10-30 14:19:12.859071+00
2684	1	admin	login	2026-10-30 14:24:17.046643+00
2686	1	admin	login	2026-10-30 14:26:18.789674+00
2689	1	admin	login	2026-10-30 14:29:21.303135+00
2691	1	admin	login	2026-10-30 14:31:22.925469+00
2694	1	admin	login	2026-10-30 14:34:25.476228+00
2695	1	admin	login	2026-10-30 14:35:26.272164+00
2698	1	admin	login	2026-10-30 14:38:28.873334+00
2704	1	admin	login	2026-10-30 14:44:34.319365+00
2712	1	admin	login	2026-10-30 14:52:41.142221+00
2727	1	admin	login	2026-10-30 15:07:54.131931+00
2937	1	admin	login	2026-10-30 18:40:56.646095+00
2941	1	admin	login	2026-10-30 18:45:00.207062+00
2945	1	admin	login	2026-10-30 18:49:03.585655+00
2950	1	admin	login	2026-10-30 18:54:07.888879+00
2954	1	admin	login	2026-10-30 18:58:11.40441+00
2958	1	admin	login	2026-10-30 19:02:14.99218+00
2973	1	admin	login	2026-10-30 19:17:27.453096+00
2974	1	admin	login	2026-10-30 19:18:28.345326+00
2989	1	admin	login	2026-10-30 19:33:41.090789+00
2992	1	admin	login	2026-10-30 19:36:43.63855+00
2995	1	admin	login	2026-10-30 19:39:46.211695+00
2997	1	admin	login	2026-10-30 19:41:47.81474+00
2999	1	admin	login	2026-10-30 19:43:49.537555+00
3002	1	admin	login	2026-10-30 19:46:52.009481+00
3003	1	admin	login	2026-10-30 19:47:52.846043+00
3008	1	admin	login	2026-10-30 19:52:57.275142+00
3009	1	admin	login	2026-10-30 19:53:58.093489+00
3012	1	admin	login	2026-10-30 19:57:00.555131+00
3013	1	admin	login	2026-10-30 19:58:01.349711+00
3014	1	admin	login	2026-10-30 19:59:02.180959+00
3018	1	admin	login	2026-10-30 20:03:05.752487+00
3034	1	admin	login	2026-10-30 20:19:19.12823+00
3035	1	admin	login	2026-10-30 20:20:20.044159+00
3036	1	admin	login	2026-10-30 20:21:21.005309+00
3042	1	admin	login	2026-10-30 20:27:25.874469+00
3049	1	admin	login	2026-10-30 20:34:31.836041+00
3055	1	admin	login	2026-10-30 20:40:36.911653+00
3062	1	admin	login	2026-10-30 20:47:42.699153+00
3069	1	admin	login	2026-10-30 20:54:48.574458+00
3086	1	admin	login	2026-10-30 21:12:02.827416+00
3091	1	admin	login	2026-10-30 21:17:07.086983+00
3101	1	admin	login	2026-10-30 21:27:15.63646+00
3102	1	admin	login	2026-10-30 21:28:16.473103+00
3113	1	admin	login	2026-10-30 21:39:26.037777+00
3114	1	admin	login	2026-10-30 21:40:26.824923+00
3115	1	admin	login	2026-10-30 21:41:27.736269+00
3116	1	admin	login	2026-10-30 21:42:28.72504+00
3127	1	admin	login	2026-10-30 21:53:37.801478+00
3129	1	admin	login	2026-10-30 21:55:39.425743+00
3131	1	admin	login	2026-10-30 21:57:41.41749+00
3133	1	admin	login	2026-10-30 21:59:43.169581+00
3135	1	admin	login	2026-10-30 22:01:44.781592+00
3138	1	admin	login	2026-10-30 22:04:47.426491+00
3141	1	admin	login	2026-10-30 22:07:49.896261+00
3143	1	admin	login	2026-10-30 22:09:51.643222+00
3153	1	admin	login	2026-10-30 22:20:00.030184+00
3156	1	admin	login	2026-10-30 22:23:02.545524+00
3170	1	admin	login	2026-10-30 22:37:14.3869+00
3172	1	admin	login	2026-10-30 22:39:16.083755+00
3176	1	admin	login	2026-10-30 22:43:19.381761+00
3179	1	admin	login	2026-10-30 22:46:21.926944+00
3180	1	admin	login	2026-10-30 22:47:22.799016+00
3183	1	admin	login	2026-10-30 22:50:25.17684+00
3187	1	admin	login	2026-10-30 22:54:28.341133+00
3189	1	admin	login	2026-10-30 22:56:30.020121+00
3190	1	admin	login	2026-10-30 22:57:30.941893+00
427	1	admin	login	2026-10-29 00:15:12.092821+00
430	1	admin	login	2026-10-29 00:18:14.563021+00
432	1	admin	login	2026-10-29 00:20:16.268405+00
433	1	admin	login	2026-10-29 00:21:17.140246+00
440	1	admin	login	2026-10-29 00:28:23.21271+00
442	1	admin	login	2026-10-29 00:30:25.096596+00
447	1	admin	login	2026-10-29 00:35:29.132204+00
451	1	admin	login	2026-10-29 00:39:32.604952+00
452	1	admin	login	2026-10-29 00:40:33.415704+00
453	1	admin	login	2026-10-29 00:41:34.260206+00
455	1	admin	login	2026-10-29 00:43:36.021157+00
457	1	admin	login	2026-10-29 00:45:37.64346+00
458	1	admin	login	2026-10-29 00:46:38.460647+00
461	1	admin	login	2026-10-29 00:49:40.91662+00
464	1	admin	login	2026-10-29 00:52:43.471833+00
466	1	admin	login	2026-10-29 00:54:45.218245+00
469	1	admin	login	2026-10-29 00:57:47.772514+00
471	1	admin	login	2026-10-29 00:59:49.425689+00
478	1	admin	login	2026-10-29 01:06:55.505323+00
1280	1	admin	login	2026-10-29 14:40:30.188654+00
1283	1	admin	login	2026-10-29 14:43:32.72353+00
1287	1	admin	login	2026-10-29 14:47:36.137639+00
1291	1	admin	login	2026-10-29 14:51:39.449967+00
1293	1	admin	login	2026-10-29 14:53:41.260539+00
1297	1	admin	login	2026-10-29 14:57:44.832624+00
1301	1	admin	login	2026-10-29 15:01:48.176153+00
1304	1	admin	login	2026-10-29 15:04:50.911909+00
1316	1	admin	login	2026-10-29 15:17:01.140868+00
1322	1	admin	login	2026-10-29 15:23:06.198189+00
1323	1	admin	login	2026-10-29 15:24:07.035783+00
1336	1	admin	login	2026-10-29 15:37:18.394156+00
1338	1	admin	login	2026-10-29 15:39:20.10607+00
1342	1	admin	login	2026-10-29 15:43:23.585595+00
1349	1	admin	login	2026-10-29 15:50:29.616414+00
1352	1	admin	login	2026-10-29 15:53:32.061898+00
1353	1	admin	login	2026-10-29 15:54:32.911384+00
1357	1	admin	login	2026-10-29 15:58:36.294874+00
1367	1	admin	login	2026-10-29 16:08:44.765669+00
1378	1	admin	login	2026-10-29 16:19:54.147672+00
1388	1	admin	login	2026-10-29 16:30:02.788681+00
1392	1	admin	login	2026-10-29 16:34:06.170615+00
1399	1	admin	login	2026-10-29 16:41:12.032148+00
1423	1	admin	login	2026-10-29 17:05:32.573742+00
1428	1	admin	login	2026-10-29 17:10:36.73516+00
1430	1	admin	login	2026-10-29 17:12:38.512902+00
2613	1	admin	login	2026-10-30 13:12:15.519735+00
2616	1	admin	login	2026-10-30 13:15:17.952345+00
2620	1	admin	login	2026-10-30 13:19:21.420345+00
2626	1	admin	login	2026-10-30 13:25:26.600788+00
2628	1	admin	login	2026-10-30 13:27:28.546041+00
2631	1	admin	login	2026-10-30 13:30:30.947517+00
2637	1	admin	login	2026-10-30 13:36:36.011822+00
2642	1	admin	login	2026-10-30 13:41:40.322153+00
2653	1	admin	login	2026-10-30 13:52:49.989761+00
2659	1	admin	login	2026-10-30 13:58:55.086764+00
2662	1	admin	login	2026-10-30 14:01:57.821448+00
2665	1	admin	login	2026-10-30 14:05:00.557499+00
2668	1	admin	login	2026-10-30 14:08:03.269795+00
2670	1	admin	login	2026-10-30 14:10:04.981693+00
2675	1	admin	login	2026-10-30 14:15:09.213166+00
2677	1	admin	login	2026-10-30 14:17:11.120963+00
2678	1	admin	login	2026-10-30 14:18:11.96302+00
2681	1	admin	login	2026-10-30 14:21:14.581569+00
2687	1	admin	login	2026-10-30 14:27:19.611168+00
2690	1	admin	login	2026-10-30 14:30:22.144938+00
2692	1	admin	login	2026-10-30 14:32:23.76228+00
2696	1	admin	login	2026-10-30 14:36:27.104051+00
2699	1	admin	login	2026-10-30 14:39:29.717265+00
2708	1	admin	login	2026-10-30 14:48:37.743787+00
2709	1	admin	login	2026-10-30 14:49:38.542032+00
2710	1	admin	login	2026-10-30 14:50:39.368106+00
2711	1	admin	login	2026-10-30 14:51:40.173426+00
2724	1	admin	login	2026-10-30 15:04:51.54897+00
2938	1	admin	login	2026-10-30 18:41:57.606864+00
2940	1	admin	login	2026-10-30 18:43:59.374409+00
2943	1	admin	login	2026-10-30 18:47:01.965466+00
2948	1	admin	login	2026-10-30 18:52:06.156024+00
2949	1	admin	login	2026-10-30 18:53:06.989931+00
2951	1	admin	login	2026-10-30 18:55:08.72473+00
2955	1	admin	login	2026-10-30 18:59:12.388566+00
2960	1	admin	login	2026-10-30 19:04:16.720171+00
2961	1	admin	login	2026-10-30 19:05:17.541056+00
2964	1	admin	login	2026-10-30 19:08:20.100944+00
2968	1	admin	login	2026-10-30 19:12:23.413067+00
2976	1	admin	login	2026-10-30 19:20:29.951389+00
2982	1	admin	login	2026-10-30 19:26:35.169879+00
2988	1	admin	login	2026-10-30 19:32:40.268563+00
2993	1	admin	login	2026-10-30 19:37:44.459371+00
2998	1	admin	login	2026-10-30 19:42:48.690458+00
3001	1	admin	login	2026-10-30 19:45:51.158669+00
3007	1	admin	login	2026-10-30 19:51:56.39927+00
3021	1	admin	login	2026-10-30 20:06:08.283465+00
3022	1	admin	login	2026-10-30 20:07:09.17259+00
3040	1	admin	login	2026-10-30 20:25:24.234014+00
3045	1	admin	login	2026-10-30 20:30:28.354231+00
3050	1	admin	login	2026-10-30 20:35:32.619819+00
3054	1	admin	login	2026-10-30 20:39:36.041424+00
3058	1	admin	login	2026-10-30 20:43:39.346659+00
3059	1	admin	login	2026-10-30 20:44:40.162402+00
3063	1	admin	login	2026-10-30 20:48:43.527539+00
3065	1	admin	login	2026-10-30 20:50:45.18701+00
3070	1	admin	login	2026-10-30 20:55:49.377497+00
3082	1	admin	login	2026-10-30 21:07:59.467293+00
3083	1	admin	login	2026-10-30 21:09:00.32033+00
3085	1	admin	login	2026-10-30 21:11:01.994826+00
3089	1	admin	login	2026-10-30 21:15:05.478755+00
3096	1	admin	login	2026-10-30 21:22:11.302072+00
3100	1	admin	login	2026-10-30 21:26:14.805384+00
3108	1	admin	login	2026-10-30 21:34:21.677872+00
3121	1	admin	login	2026-10-30 21:47:32.948733+00
3123	1	admin	login	2026-10-30 21:49:34.536475+00
3124	1	admin	login	2026-10-30 21:50:35.361702+00
3125	1	admin	login	2026-10-30 21:51:36.179533+00
3134	1	admin	login	2026-10-30 22:00:43.958585+00
3146	1	admin	login	2026-10-30 22:12:54.123071+00
3157	1	admin	login	2026-10-30 22:24:03.378885+00
3160	1	admin	login	2026-10-30 22:27:05.932535+00
3168	1	admin	login	2026-10-30 22:35:12.435985+00
3174	1	admin	login	2026-10-30 22:41:17.748143+00
3182	1	admin	login	2026-10-30 22:49:24.367981+00
428	1	admin	login	2026-10-29 00:16:12.91933+00
431	1	admin	login	2026-10-29 00:19:15.400536+00
435	1	admin	login	2026-10-29 00:23:18.85093+00
438	1	admin	login	2026-10-29 00:26:21.603983+00
441	1	admin	login	2026-10-29 00:29:24.153228+00
445	1	admin	login	2026-10-29 00:33:27.468624+00
460	1	admin	login	2026-10-29 00:48:40.119707+00
462	1	admin	login	2026-10-29 00:50:41.74553+00
470	1	admin	login	2026-10-29 00:58:48.571387+00
474	1	admin	login	2026-10-29 01:02:52.060028+00
476	1	admin	login	2026-10-29 01:04:53.691483+00
1431	1	admin	login	2026-10-29 17:13:39.359803+00
1435	1	admin	login	2026-10-29 17:17:42.897538+00
1438	1	admin	login	2026-10-29 17:20:45.307995+00
1442	1	admin	login	2026-10-29 17:24:48.682535+00
1450	1	admin	login	2026-10-29 17:32:55.452327+00
1454	1	admin	login	2026-10-29 17:36:58.836222+00
1456	1	admin	login	2026-10-29 17:39:00.654085+00
1466	1	admin	login	2026-10-29 17:49:08.913453+00
1468	1	admin	login	2026-10-29 17:51:10.5396+00
1470	1	admin	login	2026-10-29 17:53:12.169454+00
1484	1	admin	login	2026-10-29 18:07:23.948606+00
1490	1	admin	login	2026-10-29 18:13:28.936474+00
1492	1	admin	login	2026-10-29 18:15:30.531715+00
1494	1	admin	login	2026-10-29 18:17:32.353806+00
1497	1	admin	login	2026-10-29 18:20:34.835741+00
1498	1	admin	login	2026-10-29 18:21:35.704612+00
1506	1	admin	login	2026-10-29 18:29:42.243273+00
1512	1	admin	login	2026-10-29 18:35:47.377192+00
1531	1	admin	login	2026-10-29 18:55:03.52828+00
1542	1	admin	login	2026-10-29 19:06:12.761544+00
1547	1	admin	login	2026-10-29 19:11:16.864036+00
1574	1	admin	login	2026-10-29 19:38:39.606404+00
1580	1	admin	login	2026-10-29 19:44:44.801617+00
1583	1	admin	login	2026-10-29 19:47:47.252528+00
1588	1	admin	login	2026-10-29 19:52:51.291864+00
1592	1	admin	login	2026-10-29 19:56:54.790616+00
1595	1	admin	login	2026-10-29 19:59:57.404208+00
1613	1	admin	login	2026-10-29 20:18:12.648664+00
1621	1	admin	login	2026-10-29 20:26:19.211639+00
2614	1	admin	login	2026-10-30 13:13:16.33576+00
2619	1	admin	login	2026-10-30 13:18:20.546384+00
2625	1	admin	login	2026-10-30 13:24:25.781816+00
2634	1	admin	login	2026-10-30 13:33:33.443966+00
2636	1	admin	login	2026-10-30 13:35:35.207386+00
2644	1	admin	login	2026-10-30 13:43:42.021219+00
2655	1	admin	login	2026-10-30 13:54:51.709279+00
2657	1	admin	login	2026-10-30 13:56:53.451606+00
2660	1	admin	login	2026-10-30 13:59:56.038773+00
2661	1	admin	login	2026-10-30 14:00:56.949054+00
2663	1	admin	login	2026-10-30 14:02:58.692229+00
2671	1	admin	login	2026-10-30 14:11:05.806315+00
2674	1	admin	login	2026-10-30 14:14:08.336612+00
2682	1	admin	login	2026-10-30 14:22:15.400255+00
2688	1	admin	login	2026-10-30 14:28:20.521903+00
2693	1	admin	login	2026-10-30 14:33:24.609846+00
2697	1	admin	login	2026-10-30 14:37:27.994004+00
2700	1	admin	login	2026-10-30 14:40:30.525981+00
2702	1	admin	login	2026-10-30 14:42:32.319573+00
2714	1	admin	login	2026-10-30 14:54:42.887143+00
2719	1	admin	login	2026-10-30 14:59:47.262882+00
2939	1	admin	login	2026-10-30 18:42:58.532133+00
2946	1	admin	login	2026-10-30 18:50:04.44973+00
2957	1	admin	login	2026-10-30 19:01:14.045765+00
2959	1	admin	login	2026-10-30 19:03:15.851384+00
2962	1	admin	login	2026-10-30 19:06:18.394062+00
2963	1	admin	login	2026-10-30 19:07:19.263192+00
2965	1	admin	login	2026-10-30 19:09:20.954592+00
2967	1	admin	login	2026-10-30 19:11:22.608248+00
2969	1	admin	login	2026-10-30 19:13:24.217948+00
2977	1	admin	login	2026-10-30 19:21:30.905049+00
2979	1	admin	login	2026-10-30 19:23:32.621716+00
2980	1	admin	login	2026-10-30 19:24:33.474325+00
2996	1	admin	login	2026-10-30 19:40:47.031584+00
3010	1	admin	login	2026-10-30 19:54:58.864855+00
3016	1	admin	login	2026-10-30 20:01:03.982967+00
3017	1	admin	login	2026-10-30 20:02:04.877553+00
3028	1	admin	login	2026-10-30 20:13:14.172881+00
3030	1	admin	login	2026-10-30 20:15:15.80428+00
3032	1	admin	login	2026-10-30 20:17:17.430575+00
3037	1	admin	login	2026-10-30 20:22:21.826011+00
3047	1	admin	login	2026-10-30 20:32:30.202173+00
3060	1	admin	login	2026-10-30 20:45:41.027414+00
3064	1	admin	login	2026-10-30 20:49:44.339988+00
3068	1	admin	login	2026-10-30 20:53:47.694647+00
3071	1	admin	login	2026-10-30 20:56:50.274657+00
3075	1	admin	login	2026-10-30 21:00:53.663826+00
3077	1	admin	login	2026-10-30 21:02:55.324595+00
3079	1	admin	login	2026-10-30 21:04:57.015234+00
3081	1	admin	login	2026-10-30 21:06:58.642534+00
3084	1	admin	login	2026-10-30 21:10:01.14028+00
3087	1	admin	login	2026-10-30 21:13:03.747907+00
3092	1	admin	login	2026-10-30 21:18:07.947043+00
3094	1	admin	login	2026-10-30 21:20:09.636072+00
3097	1	admin	login	2026-10-30 21:23:12.201532+00
3099	1	admin	login	2026-10-30 21:25:13.992794+00
3103	1	admin	login	2026-10-30 21:29:17.333893+00
3105	1	admin	login	2026-10-30 21:31:19.012396+00
3106	1	admin	login	2026-10-30 21:32:19.872499+00
3112	1	admin	login	2026-10-30 21:38:25.218376+00
3118	1	admin	login	2026-10-30 21:44:30.348179+00
3139	1	admin	login	2026-10-30 22:05:48.217477+00
3140	1	admin	login	2026-10-30 22:06:49.023623+00
3144	1	admin	login	2026-10-30 22:10:52.506832+00
3152	1	admin	login	2026-10-30 22:18:59.17842+00
3155	1	admin	login	2026-10-30 22:22:01.743688+00
3158	1	admin	login	2026-10-30 22:25:04.215058+00
3167	1	admin	login	2026-10-30 22:34:11.602244+00
3177	1	admin	login	2026-10-30 22:44:20.22426+00
3181	1	admin	login	2026-10-30 22:48:23.55684+00
3186	1	admin	login	2026-10-30 22:53:27.566754+00
3188	1	admin	login	2026-10-30 22:55:29.163848+00
3193	1	admin	login	2026-10-30 23:00:33.528616+00
3203	1	admin	login	2026-10-30 23:10:41.683747+00
3208	1	admin	login	2026-10-30 23:15:45.928417+00
3212	1	admin	login	2026-10-30 23:19:49.268943+00
3215	1	admin	login	2026-10-30 23:22:51.787317+00
3217	1	admin	login	2026-10-30 23:24:53.467877+00
3222	1	admin	login	2026-10-30 23:29:57.541056+00
3225	1	admin	login	2026-10-30 23:33:00.237844+00
429	1	admin	login	2026-10-29 00:17:13.746269+00
446	1	admin	login	2026-10-29 00:34:28.276037+00
448	1	admin	login	2026-10-29 00:36:29.989261+00
463	1	admin	login	2026-10-29 00:51:42.675624+00
465	1	admin	login	2026-10-29 00:53:44.336097+00
468	1	admin	login	2026-10-29 00:56:46.979209+00
473	1	admin	login	2026-10-29 01:01:51.20157+00
480	1	admin	login	2026-10-29 01:08:57.241814+00
1432	1	admin	login	2026-10-29 17:14:40.238085+00
1434	1	admin	login	2026-10-29 17:16:42.021279+00
1441	1	admin	login	2026-10-29 17:23:47.772629+00
1458	1	admin	login	2026-10-29 17:41:02.310748+00
1462	1	admin	login	2026-10-29 17:45:05.633158+00
1463	1	admin	login	2026-10-29 17:46:06.453819+00
1464	1	admin	login	2026-10-29 17:47:07.305104+00
1465	1	admin	login	2026-10-29 17:48:08.125964+00
1473	1	admin	login	2026-10-29 17:56:14.710446+00
1477	1	admin	login	2026-10-29 18:00:18.149214+00
1486	1	admin	login	2026-10-29 18:09:25.663342+00
1487	1	admin	login	2026-10-29 18:10:26.481732+00
1489	1	admin	login	2026-10-29 18:12:28.02736+00
1493	1	admin	login	2026-10-29 18:16:31.467722+00
1495	1	admin	login	2026-10-29 18:18:33.176047+00
1499	1	admin	login	2026-10-29 18:22:36.511631+00
1505	1	admin	login	2026-10-29 18:28:41.39483+00
1508	1	admin	login	2026-10-29 18:31:44.024803+00
1511	1	admin	login	2026-10-29 18:34:46.560477+00
1515	1	admin	login	2026-10-29 18:38:49.875465+00
1517	1	admin	login	2026-10-29 18:40:51.541026+00
1524	1	admin	login	2026-10-29 18:47:57.521591+00
1525	1	admin	login	2026-10-29 18:48:58.350882+00
1530	1	admin	login	2026-10-29 18:54:02.630478+00
1535	1	admin	login	2026-10-29 18:59:06.847455+00
1538	1	admin	login	2026-10-29 19:02:09.465569+00
1546	1	admin	login	2026-10-29 19:10:16.047083+00
1549	1	admin	login	2026-10-29 19:13:18.601136+00
1551	1	admin	login	2026-10-29 19:15:20.204706+00
1556	1	admin	login	2026-10-29 19:20:24.352144+00
1557	1	admin	login	2026-10-29 19:21:25.186393+00
1562	1	admin	login	2026-10-29 19:26:29.199903+00
1568	1	admin	login	2026-10-29 19:32:34.320802+00
1577	1	admin	login	2026-10-29 19:41:42.112909+00
1579	1	admin	login	2026-10-29 19:43:43.945006+00
1594	1	admin	login	2026-10-29 19:58:56.529623+00
1596	1	admin	login	2026-10-29 20:00:58.213259+00
1598	1	admin	login	2026-10-29 20:02:59.890478+00
1616	1	admin	login	2026-10-29 20:21:15.156195+00
1619	1	admin	login	2026-10-29 20:24:17.596722+00
1620	1	admin	login	2026-10-29 20:25:18.435804+00
2615	1	admin	login	2026-10-30 13:14:17.129814+00
2629	1	admin	login	2026-10-30 13:28:29.340728+00
2641	1	admin	login	2026-10-30 13:40:39.431284+00
2646	1	admin	login	2026-10-30 13:45:43.82791+00
2647	1	admin	login	2026-10-30 13:46:44.763231+00
2648	1	admin	login	2026-10-30 13:47:45.555577+00
2649	1	admin	login	2026-10-30 13:48:46.372472+00
2650	1	admin	login	2026-10-30 13:49:47.225434+00
2651	1	admin	login	2026-10-30 13:50:48.175046+00
2652	1	admin	login	2026-10-30 13:51:49.148689+00
2654	1	admin	login	2026-10-30 13:53:50.856534+00
2658	1	admin	login	2026-10-30 13:57:54.294581+00
2667	1	admin	login	2026-10-30 14:07:02.409702+00
2680	1	admin	login	2026-10-30 14:20:13.781362+00
2701	1	admin	login	2026-10-30 14:41:31.339228+00
2703	1	admin	login	2026-10-30 14:43:33.17991+00
2715	1	admin	login	2026-10-30 14:55:43.815057+00
2721	1	admin	login	2026-10-30 15:01:48.897015+00
2722	1	admin	login	2026-10-30 15:02:49.813557+00
2723	1	admin	login	2026-10-30 15:03:50.682175+00
2991	1	admin	login	2026-10-30 19:35:42.817095+00
2994	1	admin	login	2026-10-30 19:38:45.332431+00
3004	1	admin	login	2026-10-30 19:48:53.861368+00
3006	1	admin	login	2026-10-30 19:50:55.446269+00
3011	1	admin	login	2026-10-30 19:55:59.7075+00
3023	1	admin	login	2026-10-30 20:08:09.948747+00
3026	1	admin	login	2026-10-30 20:11:12.458092+00
3029	1	admin	login	2026-10-30 20:14:14.981989+00
3031	1	admin	login	2026-10-30 20:16:16.637121+00
3039	1	admin	login	2026-10-30 20:24:23.451181+00
3051	1	admin	login	2026-10-30 20:36:33.440444+00
3061	1	admin	login	2026-10-30 20:46:41.846208+00
3066	1	admin	login	2026-10-30 20:51:46.017691+00
3067	1	admin	login	2026-10-30 20:52:46.862776+00
3076	1	admin	login	2026-10-30 21:01:54.526771+00
3080	1	admin	login	2026-10-30 21:05:57.817732+00
3088	1	admin	login	2026-10-30 21:14:04.57651+00
3104	1	admin	login	2026-10-30 21:30:18.151829+00
3109	1	admin	login	2026-10-30 21:35:22.629388+00
3111	1	admin	login	2026-10-30 21:37:24.370202+00
3117	1	admin	login	2026-10-30 21:43:29.519005+00
3119	1	admin	login	2026-10-30 21:45:31.264051+00
3120	1	admin	login	2026-10-30 21:46:32.147402+00
3122	1	admin	login	2026-10-30 21:48:33.751491+00
3126	1	admin	login	2026-10-30 21:52:37.002982+00
3128	1	admin	login	2026-10-30 21:54:38.651618+00
3136	1	admin	login	2026-10-30 22:02:45.692222+00
3142	1	admin	login	2026-10-30 22:08:50.815156+00
3145	1	admin	login	2026-10-30 22:11:53.317779+00
3149	1	admin	login	2026-10-30 22:15:56.599684+00
3150	1	admin	login	2026-10-30 22:16:57.497937+00
3161	1	admin	login	2026-10-30 22:28:06.753802+00
3163	1	admin	login	2026-10-30 22:30:08.42489+00
3165	1	admin	login	2026-10-30 22:32:10.047882+00
3166	1	admin	login	2026-10-30 22:33:10.836521+00
3169	1	admin	login	2026-10-30 22:36:13.517251+00
3191	1	admin	login	2026-10-30 22:58:31.797632+00
3195	1	admin	login	2026-10-30 23:02:35.132605+00
3209	1	admin	login	2026-10-30 23:16:46.714856+00
3211	1	admin	login	2026-10-30 23:18:48.425284+00
3219	1	admin	login	2026-10-30 23:26:55.101057+00
3220	1	admin	login	2026-10-30 23:27:55.912486+00
3232	1	admin	login	2026-10-30 23:40:05.833734+00
3233	1	admin	login	2026-10-30 23:41:06.654859+00
3239	1	admin	login	2026-10-30 23:47:11.595545+00
3240	1	admin	login	2026-10-30 23:48:12.43054+00
3242	1	admin	login	2026-10-30 23:50:14.031124+00
3246	1	admin	login	2026-10-30 23:54:17.488044+00
3254	1	admin	login	2026-10-31 00:02:24.309794+00
3264	1	admin	login	2026-10-31 00:12:32.83088+00
3265	1	admin	login	2026-10-31 00:13:33.64407+00
436	1	admin	login	2026-10-29 00:24:19.691313+00
437	1	admin	login	2026-10-29 00:25:20.728691+00
439	1	admin	login	2026-10-29 00:27:22.401423+00
444	1	admin	login	2026-10-29 00:32:26.692645+00
449	1	admin	login	2026-10-29 00:37:30.820768+00
450	1	admin	login	2026-10-29 00:38:31.723517+00
456	1	admin	login	2026-10-29 00:44:36.820647+00
459	1	admin	login	2026-10-29 00:47:39.28818+00
472	1	admin	login	2026-10-29 01:00:50.28369+00
477	1	admin	login	2026-10-29 01:05:54.601431+00
479	1	admin	login	2026-10-29 01:07:56.367696+00
481	1	admin	login	2026-10-29 01:09:58.054105+00
482	1	admin	login	2026-10-29 01:10:58.895892+00
483	1	admin	login	2026-10-29 01:11:59.691191+00
484	1	admin	login	2026-10-29 01:13:00.574883+00
485	1	admin	login	2026-10-29 01:14:01.388335+00
486	1	admin	login	2026-10-29 01:15:02.245818+00
487	1	admin	login	2026-10-29 01:16:03.133063+00
488	1	admin	login	2026-10-29 01:17:03.95333+00
489	1	admin	login	2026-10-29 01:18:04.935283+00
490	1	admin	login	2026-10-29 01:19:05.725383+00
491	1	admin	login	2026-10-29 01:20:06.647062+00
492	1	admin	login	2026-10-29 01:21:07.51212+00
493	1	admin	login	2026-10-29 01:22:08.38067+00
494	1	admin	login	2026-10-29 01:23:09.205035+00
495	1	admin	login	2026-10-29 01:24:10.089493+00
496	1	admin	login	2026-10-29 01:25:10.9394+00
497	1	admin	login	2026-10-29 01:26:11.846492+00
498	1	admin	login	2026-10-29 01:27:12.684937+00
499	1	admin	login	2026-10-29 01:28:13.507099+00
500	1	admin	login	2026-10-29 01:29:14.317523+00
501	1	admin	login	2026-10-29 01:30:15.12613+00
502	1	admin	login	2026-10-29 01:31:15.934181+00
503	1	admin	login	2026-10-29 01:32:16.778184+00
504	1	admin	login	2026-10-29 01:33:17.694704+00
505	1	admin	login	2026-10-29 01:34:18.507738+00
506	1	admin	login	2026-10-29 01:35:19.358513+00
507	1	admin	login	2026-10-29 01:36:20.191624+00
508	1	admin	login	2026-10-29 01:37:21.070051+00
509	1	admin	login	2026-10-29 01:38:21.945476+00
510	1	admin	login	2026-10-29 01:39:22.828537+00
511	1	admin	login	2026-10-29 01:40:23.717596+00
512	1	admin	login	2026-10-29 01:41:24.643783+00
513	1	admin	login	2026-10-29 01:42:25.461172+00
514	1	admin	login	2026-10-29 01:43:26.251374+00
515	1	admin	login	2026-10-29 01:44:27.118841+00
516	1	admin	login	2026-10-29 01:45:28.010026+00
517	1	admin	login	2026-10-29 01:46:28.869329+00
518	1	admin	login	2026-10-29 01:47:29.746309+00
519	1	admin	login	2026-10-29 01:48:30.638397+00
520	1	admin	login	2026-10-29 01:49:31.54484+00
521	1	admin	login	2026-10-29 01:50:32.363652+00
522	1	admin	login	2026-10-29 01:51:33.211226+00
523	1	admin	login	2026-10-29 01:52:34.084878+00
524	1	admin	login	2026-10-29 01:53:34.922003+00
525	1	admin	login	2026-10-29 01:54:35.815901+00
526	1	admin	login	2026-10-29 01:55:36.643215+00
527	1	admin	login	2026-10-29 01:56:37.525219+00
528	1	admin	login	2026-10-29 01:57:38.409499+00
529	1	admin	login	2026-10-29 01:58:39.255448+00
530	1	admin	login	2026-10-29 01:59:40.118809+00
531	1	admin	login	2026-10-29 02:00:40.948799+00
532	1	admin	login	2026-10-29 02:01:41.834784+00
533	1	admin	login	2026-10-29 02:02:42.713177+00
534	1	admin	login	2026-10-29 02:03:43.52093+00
535	1	admin	login	2026-10-29 02:04:44.46113+00
536	1	admin	login	2026-10-29 02:05:45.331738+00
537	1	admin	login	2026-10-29 02:06:46.169831+00
538	1	admin	login	2026-10-29 02:07:47.051875+00
539	1	admin	login	2026-10-29 02:08:47.899899+00
540	1	admin	login	2026-10-29 02:09:48.721125+00
541	1	admin	login	2026-10-29 02:10:49.585942+00
542	1	admin	login	2026-10-29 02:11:50.463024+00
543	1	admin	login	2026-10-29 02:12:51.355712+00
544	1	admin	login	2026-10-29 02:13:52.142512+00
545	1	admin	login	2026-10-29 02:14:53.015658+00
546	1	admin	login	2026-10-29 02:15:53.844703+00
547	1	admin	login	2026-10-29 02:16:54.76401+00
548	1	admin	login	2026-10-29 02:17:55.592747+00
549	1	admin	login	2026-10-29 02:18:56.463069+00
550	1	admin	login	2026-10-29 02:19:57.409348+00
551	1	admin	login	2026-10-29 02:20:58.34972+00
552	1	admin	login	2026-10-29 02:21:59.166+00
553	1	admin	login	2026-10-29 02:23:00.010357+00
554	1	admin	login	2026-10-29 02:24:00.947135+00
555	1	admin	login	2026-10-29 02:25:01.752288+00
556	1	admin	login	2026-10-29 02:26:02.594744+00
557	1	admin	login	2026-10-29 02:27:03.490034+00
558	1	admin	login	2026-10-29 02:28:04.327728+00
559	1	admin	login	2026-10-29 02:29:05.202993+00
560	1	admin	login	2026-10-29 02:30:05.982438+00
561	1	admin	login	2026-10-29 02:31:06.828777+00
562	1	admin	login	2026-10-29 02:32:07.707489+00
563	1	admin	login	2026-10-29 02:33:08.517079+00
564	1	admin	login	2026-10-29 02:34:09.361559+00
565	1	admin	login	2026-10-29 02:35:10.164339+00
566	1	admin	login	2026-10-29 02:36:10.970579+00
567	1	admin	login	2026-10-29 02:37:11.837391+00
568	1	admin	login	2026-10-29 02:38:12.73998+00
569	1	admin	login	2026-10-29 02:39:13.524415+00
570	1	admin	login	2026-10-29 02:40:14.354205+00
571	1	admin	login	2026-10-29 02:41:15.201594+00
572	1	admin	login	2026-10-29 02:42:16.056173+00
573	1	admin	login	2026-10-29 02:43:16.869146+00
574	1	admin	login	2026-10-29 02:44:17.738266+00
575	1	admin	login	2026-10-29 02:45:18.559941+00
576	1	admin	login	2026-10-29 02:46:19.369895+00
577	1	admin	login	2026-10-29 02:47:20.197764+00
578	1	admin	login	2026-10-29 02:48:21.049769+00
579	1	admin	login	2026-10-29 02:49:21.916205+00
580	1	admin	login	2026-10-29 02:50:22.784123+00
581	1	admin	login	2026-10-29 02:51:23.690479+00
582	1	admin	login	2026-10-29 02:52:24.53177+00
583	1	admin	login	2026-10-29 02:53:25.3775+00
584	1	admin	login	2026-10-29 02:54:26.175894+00
585	1	admin	login	2026-10-29 02:55:26.997906+00
586	1	admin	login	2026-10-29 02:56:27.825218+00
587	1	admin	login	2026-10-29 02:57:28.668568+00
588	1	admin	login	2026-10-29 02:58:29.539691+00
589	1	admin	login	2026-10-29 02:59:30.365067+00
590	1	admin	login	2026-10-29 03:00:31.319659+00
593	1	admin	login	2026-10-29 03:03:33.936879+00
610	1	admin	login	2026-10-29 03:20:48.17956+00
613	1	admin	login	2026-10-29 03:23:50.704644+00
623	1	admin	login	2026-10-29 03:33:59.33628+00
629	1	admin	login	2026-10-29 03:40:04.426183+00
634	1	admin	login	2026-10-29 03:45:08.630373+00
642	1	admin	login	2026-10-29 03:53:15.29026+00
644	1	admin	login	2026-10-29 03:55:17.010162+00
649	1	admin	login	2026-10-29 04:00:21.203539+00
655	1	admin	login	2026-10-29 04:06:26.145629+00
664	1	admin	login	2026-10-29 04:15:33.648379+00
665	1	admin	login	2026-10-29 04:16:34.534681+00
667	1	admin	login	2026-10-29 04:18:36.337266+00
670	1	admin	login	2026-10-29 04:21:38.853161+00
674	1	admin	login	2026-10-29 04:25:42.457425+00
679	1	admin	login	2026-10-29 04:30:46.576174+00
1433	1	admin	login	2026-10-29 17:15:41.064589+00
1436	1	admin	login	2026-10-29 17:18:43.708125+00
1449	1	admin	login	2026-10-29 17:31:54.599972+00
1459	1	admin	login	2026-10-29 17:42:03.135853+00
1472	1	admin	login	2026-10-29 17:55:13.918258+00
1474	1	admin	login	2026-10-29 17:57:15.508513+00
1476	1	admin	login	2026-10-29 17:59:17.307498+00
1479	1	admin	login	2026-10-29 18:02:19.871204+00
1481	1	admin	login	2026-10-29 18:04:21.479611+00
1485	1	admin	login	2026-10-29 18:08:24.8346+00
1488	1	admin	login	2026-10-29 18:11:27.231197+00
1500	1	admin	login	2026-10-29 18:23:37.33094+00
1504	1	admin	login	2026-10-29 18:27:40.599557+00
1510	1	admin	login	2026-10-29 18:33:45.663187+00
1513	1	admin	login	2026-10-29 18:36:48.24082+00
1518	1	admin	login	2026-10-29 18:41:52.394763+00
1520	1	admin	login	2026-10-29 18:43:54.111579+00
1528	1	admin	login	2026-10-29 18:52:00.894943+00
1529	1	admin	login	2026-10-29 18:53:01.804487+00
1532	1	admin	login	2026-10-29 18:56:04.375053+00
1533	1	admin	login	2026-10-29 18:57:05.211899+00
1537	1	admin	login	2026-10-29 19:01:08.508304+00
1539	1	admin	login	2026-10-29 19:03:10.297143+00
1540	1	admin	login	2026-10-29 19:04:11.108271+00
1552	1	admin	login	2026-10-29 19:16:20.999264+00
1553	1	admin	login	2026-10-29 19:17:21.790838+00
1554	1	admin	login	2026-10-29 19:18:22.637716+00
1558	1	admin	login	2026-10-29 19:22:25.999527+00
1561	1	admin	login	2026-10-29 19:25:28.402412+00
1565	1	admin	login	2026-10-29 19:29:31.74453+00
1567	1	admin	login	2026-10-29 19:31:33.438955+00
1569	1	admin	login	2026-10-29 19:33:35.270901+00
1571	1	admin	login	2026-10-29 19:35:37.126129+00
1573	1	admin	login	2026-10-29 19:37:38.765286+00
1576	1	admin	login	2026-10-29 19:40:41.276868+00
1578	1	admin	login	2026-10-29 19:42:43.078431+00
1581	1	admin	login	2026-10-29 19:45:45.633697+00
1584	1	admin	login	2026-10-29 19:48:48.098659+00
1589	1	admin	login	2026-10-29 19:53:52.15564+00
1593	1	admin	login	2026-10-29 19:57:55.615241+00
1602	1	admin	login	2026-10-29 20:07:03.269758+00
1605	1	admin	login	2026-10-29 20:10:05.647704+00
1607	1	admin	login	2026-10-29 20:12:07.459287+00
1610	1	admin	login	2026-10-29 20:15:10.115114+00
1611	1	admin	login	2026-10-29 20:16:11.013665+00
1618	1	admin	login	2026-10-29 20:23:16.778592+00
1622	1	admin	login	2026-10-29 20:27:20.014717+00
2622	1	admin	login	2026-10-30 13:21:23.083106+00
2624	1	admin	login	2026-10-30 13:23:24.829123+00
2632	1	admin	login	2026-10-30 13:31:31.756214+00
2638	1	admin	login	2026-10-30 13:37:36.856741+00
2669	1	admin	login	2026-10-30 14:09:04.102997+00
2672	1	admin	login	2026-10-30 14:12:06.612825+00
2676	1	admin	login	2026-10-30 14:16:10.271202+00
2683	1	admin	login	2026-10-30 14:23:16.2353+00
2685	1	admin	login	2026-10-30 14:25:17.957521+00
2705	1	admin	login	2026-10-30 14:45:35.221293+00
2706	1	admin	login	2026-10-30 14:46:36.092952+00
2707	1	admin	login	2026-10-30 14:47:36.907312+00
2713	1	admin	login	2026-10-30 14:53:42.013677+00
2716	1	admin	login	2026-10-30 14:56:44.657148+00
2717	1	admin	login	2026-10-30 14:57:45.485527+00
2718	1	admin	login	2026-10-30 14:58:46.354685+00
2720	1	admin	login	2026-10-30 15:00:48.050173+00
2725	1	admin	login	2026-10-30 15:05:52.368209+00
2726	1	admin	login	2026-10-30 15:06:53.241782+00
3015	1	admin	login	2026-10-30 20:00:03.090844+00
3019	1	admin	login	2026-10-30 20:04:06.630837+00
3020	1	admin	login	2026-10-30 20:05:07.513928+00
3024	1	admin	login	2026-10-30 20:09:10.767432+00
3025	1	admin	login	2026-10-30 20:10:11.581391+00
3027	1	admin	login	2026-10-30 20:12:13.341048+00
3033	1	admin	login	2026-10-30 20:18:18.300953+00
3038	1	admin	login	2026-10-30 20:23:22.635453+00
3041	1	admin	login	2026-10-30 20:26:25.070358+00
3043	1	admin	login	2026-10-30 20:28:26.648557+00
3044	1	admin	login	2026-10-30 20:29:27.521933+00
3046	1	admin	login	2026-10-30 20:31:29.303599+00
3048	1	admin	login	2026-10-30 20:33:31.001654+00
3052	1	admin	login	2026-10-30 20:37:34.257699+00
3053	1	admin	login	2026-10-30 20:38:35.099246+00
3056	1	admin	login	2026-10-30 20:41:37.712287+00
3057	1	admin	login	2026-10-30 20:42:38.498776+00
3072	1	admin	login	2026-10-30 20:57:51.192002+00
3073	1	admin	login	2026-10-30 20:58:51.977443+00
3074	1	admin	login	2026-10-30 20:59:52.830201+00
3078	1	admin	login	2026-10-30 21:03:56.187931+00
3090	1	admin	login	2026-10-30 21:16:06.270512+00
3093	1	admin	login	2026-10-30 21:19:08.800057+00
3095	1	admin	login	2026-10-30 21:21:10.497401+00
3098	1	admin	login	2026-10-30 21:24:13.057342+00
3107	1	admin	login	2026-10-30 21:33:20.721556+00
3110	1	admin	login	2026-10-30 21:36:23.535667+00
3130	1	admin	login	2026-10-30 21:56:40.250322+00
3132	1	admin	login	2026-10-30 21:58:42.32938+00
3137	1	admin	login	2026-10-30 22:03:46.568032+00
3147	1	admin	login	2026-10-30 22:13:54.976638+00
3148	1	admin	login	2026-10-30 22:14:55.811197+00
3151	1	admin	login	2026-10-30 22:17:58.337619+00
3154	1	admin	login	2026-10-30 22:21:00.906379+00
3159	1	admin	login	2026-10-30 22:26:05.103954+00
3162	1	admin	login	2026-10-30 22:29:07.585692+00
3164	1	admin	login	2026-10-30 22:31:09.247543+00
591	1	admin	login	2026-10-29 03:01:32.294516+00
594	1	admin	login	2026-10-29 03:04:34.759118+00
602	1	admin	login	2026-10-29 03:12:41.656215+00
606	1	admin	login	2026-10-29 03:16:44.893665+00
609	1	admin	login	2026-10-29 03:19:47.352533+00
616	1	admin	login	2026-10-29 03:26:53.390062+00
627	1	admin	login	2026-10-29 03:38:02.641553+00
632	1	admin	login	2026-10-29 03:43:06.95931+00
638	1	admin	login	2026-10-29 03:49:11.926705+00
639	1	admin	login	2026-10-29 03:50:12.763563+00
645	1	admin	login	2026-10-29 03:56:17.86379+00
652	1	admin	login	2026-10-29 04:03:23.681892+00
654	1	admin	login	2026-10-29 04:05:25.352285+00
656	1	admin	login	2026-10-29 04:07:26.949869+00
658	1	admin	login	2026-10-29 04:09:28.652998+00
680	1	admin	login	2026-10-29 04:31:47.393758+00
681	1	admin	login	2026-10-29 04:32:48.292958+00
683	1	admin	login	2026-10-29 04:34:49.870542+00
687	1	admin	login	2026-10-29 04:38:53.362848+00
1437	1	admin	login	2026-10-29 17:19:44.500664+00
1443	1	admin	login	2026-10-29 17:25:49.485362+00
1444	1	admin	login	2026-10-29 17:26:50.385213+00
1445	1	admin	login	2026-10-29 17:27:51.197568+00
1446	1	admin	login	2026-10-29 17:28:52.085343+00
1447	1	admin	login	2026-10-29 17:29:52.885736+00
1448	1	admin	login	2026-10-29 17:30:53.782031+00
1452	1	admin	login	2026-10-29 17:34:57.179386+00
1455	1	admin	login	2026-10-29 17:37:59.724108+00
1461	1	admin	login	2026-10-29 17:44:04.774454+00
1478	1	admin	login	2026-10-29 18:01:19.016548+00
1480	1	admin	login	2026-10-29 18:03:20.666258+00
1482	1	admin	login	2026-10-29 18:05:22.270267+00
1483	1	admin	login	2026-10-29 18:06:23.170276+00
1491	1	admin	login	2026-10-29 18:14:29.755691+00
1501	1	admin	login	2026-10-29 18:24:38.133815+00
1502	1	admin	login	2026-10-29 18:25:38.935988+00
1507	1	admin	login	2026-10-29 18:30:43.20036+00
1521	1	admin	login	2026-10-29 18:44:54.923668+00
1523	1	admin	login	2026-10-29 18:46:56.627538+00
1526	1	admin	login	2026-10-29 18:49:59.230084+00
1536	1	admin	login	2026-10-29 19:00:07.701126+00
1543	1	admin	login	2026-10-29 19:07:13.599685+00
1548	1	admin	login	2026-10-29 19:12:17.751902+00
1559	1	admin	login	2026-10-29 19:23:26.777005+00
1560	1	admin	login	2026-10-29 19:24:27.604026+00
1563	1	admin	login	2026-10-29 19:27:30.079639+00
1566	1	admin	login	2026-10-29 19:30:32.529262+00
1570	1	admin	login	2026-10-29 19:34:36.203676+00
1575	1	admin	login	2026-10-29 19:39:40.454134+00
1582	1	admin	login	2026-10-29 19:46:46.47009+00
1585	1	admin	login	2026-10-29 19:49:48.895592+00
1586	1	admin	login	2026-10-29 19:50:49.675862+00
1587	1	admin	login	2026-10-29 19:51:50.470797+00
1590	1	admin	login	2026-10-29 19:54:53.099652+00
1597	1	admin	login	2026-10-29 20:01:59.09656+00
1599	1	admin	login	2026-10-29 20:04:00.682874+00
1600	1	admin	login	2026-10-29 20:05:01.516329+00
1601	1	admin	login	2026-10-29 20:06:02.426801+00
1606	1	admin	login	2026-10-29 20:11:06.535844+00
1614	1	admin	login	2026-10-29 20:19:13.498335+00
1617	1	admin	login	2026-10-29 20:22:15.962158+00
3171	1	admin	login	2026-10-30 22:38:15.265293+00
3173	1	admin	login	2026-10-30 22:40:16.932178+00
3175	1	admin	login	2026-10-30 22:42:18.545087+00
3178	1	admin	login	2026-10-30 22:45:21.148895+00
3185	1	admin	login	2026-10-30 22:52:26.791773+00
3192	1	admin	login	2026-10-30 22:59:32.664123+00
3202	1	admin	login	2026-10-30 23:09:40.910184+00
3204	1	admin	login	2026-10-30 23:11:42.575641+00
3207	1	admin	login	2026-10-30 23:14:45.147984+00
3218	1	admin	login	2026-10-30 23:25:54.297624+00
3221	1	admin	login	2026-10-30 23:28:56.74809+00
3227	1	admin	login	2026-10-30 23:35:01.837694+00
3230	1	admin	login	2026-10-30 23:38:04.180733+00
3236	1	admin	login	2026-10-30 23:44:09.152028+00
3237	1	admin	login	2026-10-30 23:45:09.996864+00
3249	1	admin	login	2026-10-30 23:57:20.020039+00
3258	1	admin	login	2026-10-31 00:06:27.606469+00
3260	1	admin	login	2026-10-31 00:08:29.322579+00
3261	1	admin	login	2026-10-31 00:09:30.235894+00
3269	1	admin	login	2026-10-31 00:17:36.907529+00
3276	1	admin	login	2026-10-31 00:24:42.886689+00
4046	1	admin	login	2026-10-31 13:24:29.179621+00
4049	1	admin	login	2026-10-31 13:27:32.457213+00
4050	1	admin	login	2026-10-31 13:28:34.022896+00
4051	1	admin	login	2026-10-31 13:29:34.849477+00
4052	1	admin	login	2026-10-31 13:30:36.064857+00
4055	1	admin	login	2026-10-31 13:33:39.027518+00
4065	1	admin	login	2026-10-31 13:43:48.612834+00
4072	1	admin	login	2026-10-31 13:50:54.532514+00
4420	1	admin	login	2026-11-01 10:02:54.388615+00
4437	1	admin	login	2026-11-01 10:20:01.314998+00
4448	1	admin	login	2026-11-01 10:31:05.606289+00
4451	1	admin	login	2026-11-01 10:34:07.062771+00
4453	1	admin	login	2026-11-01 10:36:07.846165+00
4454	1	admin	login	2026-11-01 10:37:08.240596+00
4464	1	admin	login	2026-11-01 10:47:12.129148+00
4471	1	admin	login	2026-11-01 10:54:15.222458+00
4530	1	admin	login	2026-11-01 11:53:40.091256+00
4534	1	admin	login	2026-11-01 11:57:41.7238+00
4538	1	admin	login	2026-11-01 12:01:43.445633+00
4539	1	admin	login	2026-11-01 12:02:43.796665+00
4578	1	admin	login	2026-11-01 12:41:59.611429+00
4586	1	admin	login	2026-11-01 12:50:02.851657+00
4588	1	admin	login	2026-11-01 12:52:03.577326+00
4589	1	admin	login	2026-11-01 12:53:03.955934+00
4603	1	admin	login	2026-11-01 13:07:09.690448+00
4638	1	admin	logout	2026-11-04 22:10:17.451639+00
4653	1	admin	login	2026-11-07 12:39:03.560055+00
4667	1	admin	login	2026-12-18 15:58:21.356465+00
4668	1	admin	login	2026-12-18 15:59:22.484116+00
4672	1	admin	login	2026-12-18 16:03:26.424828+00
4673	1	admin	login	2026-12-18 16:04:27.227396+00
4674	1	admin	login	2026-12-18 16:05:28.0372+00
4679	1	admin	login	2026-12-18 16:10:33.424607+00
4681	1	admin	login	2026-12-18 16:12:41.36305+00
4684	1	admin	login	2026-12-18 16:15:44.742776+00
4690	1	admin	login	2026-12-18 16:21:49.450434+00
592	1	admin	login	2026-10-29 03:02:33.145396+00
595	1	admin	login	2026-10-29 03:05:35.635842+00
596	1	admin	login	2026-10-29 03:06:36.48994+00
597	1	admin	login	2026-10-29 03:07:37.420219+00
598	1	admin	login	2026-10-29 03:08:38.285909+00
599	1	admin	login	2026-10-29 03:09:39.110835+00
600	1	admin	login	2026-10-29 03:10:39.921466+00
605	1	admin	login	2026-10-29 03:15:44.086474+00
608	1	admin	login	2026-10-29 03:18:46.502066+00
614	1	admin	login	2026-10-29 03:24:51.615521+00
615	1	admin	login	2026-10-29 03:25:52.461581+00
618	1	admin	login	2026-10-29 03:28:55.025633+00
619	1	admin	login	2026-10-29 03:29:55.874025+00
620	1	admin	login	2026-10-29 03:30:56.72639+00
622	1	admin	login	2026-10-29 03:32:58.455241+00
624	1	admin	login	2026-10-29 03:35:00.150301+00
625	1	admin	login	2026-10-29 03:36:00.975712+00
626	1	admin	login	2026-10-29 03:37:01.834037+00
628	1	admin	login	2026-10-29 03:39:03.586849+00
630	1	admin	login	2026-10-29 03:41:05.282595+00
631	1	admin	login	2026-10-29 03:42:06.140724+00
633	1	admin	login	2026-10-29 03:44:07.744461+00
636	1	admin	login	2026-10-29 03:47:10.30654+00
637	1	admin	login	2026-10-29 03:48:11.095297+00
641	1	admin	login	2026-10-29 03:52:14.491363+00
646	1	admin	login	2026-10-29 03:57:18.675241+00
648	1	admin	login	2026-10-29 03:59:20.316418+00
650	1	admin	login	2026-10-29 04:01:22.036384+00
651	1	admin	login	2026-10-29 04:02:22.835453+00
653	1	admin	login	2026-10-29 04:04:24.499193+00
659	1	admin	login	2026-10-29 04:10:29.513671+00
660	1	admin	login	2026-10-29 04:11:30.387808+00
661	1	admin	login	2026-10-29 04:12:31.247753+00
662	1	admin	login	2026-10-29 04:13:32.066891+00
663	1	admin	login	2026-10-29 04:14:32.866797+00
669	1	admin	login	2026-10-29 04:20:37.98188+00
671	1	admin	login	2026-10-29 04:22:39.730894+00
673	1	admin	login	2026-10-29 04:24:41.582231+00
676	1	admin	login	2026-10-29 04:27:44.143283+00
677	1	admin	login	2026-10-29 04:28:44.971042+00
678	1	admin	login	2026-10-29 04:29:45.77767+00
682	1	admin	login	2026-10-29 04:33:49.067496+00
684	1	admin	login	2026-10-29 04:35:50.688811+00
685	1	admin	login	2026-10-29 04:36:51.559626+00
686	1	admin	login	2026-10-29 04:37:52.431611+00
1439	1	admin	login	2026-10-29 17:21:46.097093+00
1440	1	admin	login	2026-10-29 17:22:46.979243+00
1451	1	admin	login	2026-10-29 17:33:56.271261+00
1453	1	admin	login	2026-10-29 17:35:57.99891+00
1457	1	admin	login	2026-10-29 17:40:01.482311+00
1460	1	admin	login	2026-10-29 17:43:03.915935+00
1467	1	admin	login	2026-10-29 17:50:09.702657+00
1469	1	admin	login	2026-10-29 17:52:11.350334+00
1471	1	admin	login	2026-10-29 17:54:13.100795+00
1475	1	admin	login	2026-10-29 17:58:16.391682+00
1496	1	admin	login	2026-10-29 18:19:34.044214+00
1503	1	admin	login	2026-10-29 18:26:39.763092+00
1509	1	admin	login	2026-10-29 18:32:44.849256+00
1514	1	admin	login	2026-10-29 18:37:49.112134+00
1516	1	admin	login	2026-10-29 18:39:50.706959+00
1519	1	admin	login	2026-10-29 18:42:53.218188+00
1522	1	admin	login	2026-10-29 18:45:55.762387+00
1527	1	admin	login	2026-10-29 18:51:00.023797+00
1534	1	admin	login	2026-10-29 18:58:06.089408+00
1541	1	admin	login	2026-10-29 19:05:11.923302+00
1544	1	admin	login	2026-10-29 19:08:14.376987+00
1545	1	admin	login	2026-10-29 19:09:15.252315+00
1550	1	admin	login	2026-10-29 19:14:19.429972+00
1555	1	admin	login	2026-10-29 19:19:23.460986+00
1564	1	admin	login	2026-10-29 19:28:30.892752+00
1572	1	admin	login	2026-10-29 19:36:37.932994+00
1591	1	admin	login	2026-10-29 19:55:53.927674+00
1603	1	admin	login	2026-10-29 20:08:04.060497+00
1604	1	admin	login	2026-10-29 20:09:04.85356+00
1608	1	admin	login	2026-10-29 20:13:08.34818+00
1609	1	admin	login	2026-10-29 20:14:09.267649+00
1612	1	admin	login	2026-10-29 20:17:11.823732+00
1615	1	admin	login	2026-10-29 20:20:14.298998+00
1623	1	admin	login	2026-10-29 20:28:20.832094+00
3184	1	admin	login	2026-10-30 22:51:25.984693+00
3194	1	admin	login	2026-10-30 23:01:34.378049+00
3197	1	admin	login	2026-10-30 23:04:36.80563+00
3201	1	admin	login	2026-10-30 23:08:40.157068+00
3205	1	admin	login	2026-10-30 23:12:43.385534+00
3206	1	admin	login	2026-10-30 23:13:44.249838+00
3213	1	admin	login	2026-10-30 23:20:50.068952+00
3214	1	admin	login	2026-10-30 23:21:51.027551+00
3216	1	admin	login	2026-10-30 23:23:52.636038+00
3223	1	admin	login	2026-10-30 23:30:58.492298+00
3224	1	admin	login	2026-10-30 23:31:59.407462+00
3228	1	admin	login	2026-10-30 23:36:02.614601+00
3235	1	admin	login	2026-10-30 23:43:08.25519+00
3238	1	admin	login	2026-10-30 23:46:10.814119+00
3241	1	admin	login	2026-10-30 23:49:13.238695+00
3244	1	admin	login	2026-10-30 23:52:15.737618+00
3248	1	admin	login	2026-10-30 23:56:19.13391+00
3251	1	admin	login	2026-10-30 23:59:21.857382+00
3252	1	admin	login	2026-10-31 00:00:22.682158+00
3255	1	admin	login	2026-10-31 00:03:25.094513+00
3257	1	admin	login	2026-10-31 00:05:26.761155+00
3259	1	admin	login	2026-10-31 00:07:28.451234+00
3271	1	admin	login	2026-10-31 00:19:38.610042+00
3274	1	admin	login	2026-10-31 00:22:41.171807+00
4073	1	admin	login	2026-10-31 13:51:55.335839+00
4079	1	admin	login	2026-10-31 13:58:00.192022+00
4084	1	admin	login	2026-10-31 14:03:04.544023+00
4086	1	admin	login	2026-10-31 14:05:06.165155+00
4087	1	admin	login	2026-10-31 14:06:06.952993+00
4098	1	admin	login	2026-10-31 14:17:16.363881+00
4101	1	admin	login	2026-10-31 14:20:18.899948+00
4102	1	admin	login	2026-10-31 14:21:19.690975+00
4107	1	admin	login	2026-10-31 14:26:25.142168+00
4113	1	admin	login	2026-10-31 14:32:30.101871+00
4118	1	admin	login	2026-10-31 14:37:34.374182+00
4124	1	admin	login	2026-10-31 14:43:39.226468+00
4126	1	admin	login	2026-10-31 14:45:40.828774+00
4128	1	admin	login	2026-10-31 14:47:42.752038+00
4142	1	admin	login	2026-10-31 15:01:54.744987+00
4144	1	admin	login	2026-10-31 15:03:56.447759+00
4147	1	admin	login	2026-10-31 15:06:58.885015+00
601	1	admin	login	2026-10-29 03:11:40.754385+00
603	1	admin	login	2026-10-29 03:13:42.522312+00
604	1	admin	login	2026-10-29 03:14:43.292568+00
607	1	admin	login	2026-10-29 03:17:45.716831+00
611	1	admin	login	2026-10-29 03:21:48.999619+00
612	1	admin	login	2026-10-29 03:22:49.848507+00
617	1	admin	login	2026-10-29 03:27:54.186457+00
621	1	admin	login	2026-10-29 03:31:57.593316+00
635	1	admin	login	2026-10-29 03:46:09.500167+00
640	1	admin	login	2026-10-29 03:51:13.616215+00
643	1	admin	login	2026-10-29 03:54:16.15304+00
647	1	admin	login	2026-10-29 03:58:19.475786+00
657	1	admin	login	2026-10-29 04:08:27.776428+00
666	1	admin	login	2026-10-29 04:17:35.469644+00
668	1	admin	login	2026-10-29 04:19:37.171959+00
672	1	admin	login	2026-10-29 04:23:40.627604+00
675	1	admin	login	2026-10-29 04:26:43.331883+00
688	1	admin	login	2026-10-29 04:39:54.174558+00
689	1	admin	login	2026-10-29 04:40:54.999156+00
690	1	admin	login	2026-10-29 04:41:55.780554+00
691	1	admin	login	2026-10-29 04:42:56.663842+00
692	1	admin	login	2026-10-29 04:43:57.483513+00
693	1	admin	login	2026-10-29 04:44:58.353805+00
694	1	admin	login	2026-10-29 04:45:59.237658+00
695	1	admin	login	2026-10-29 04:47:00.033864+00
696	1	admin	login	2026-10-29 04:48:00.851573+00
697	1	admin	login	2026-10-29 04:49:01.715457+00
698	1	admin	login	2026-10-29 04:50:02.551163+00
699	1	admin	login	2026-10-29 04:51:03.371372+00
700	1	admin	login	2026-10-29 04:52:04.208848+00
701	1	admin	login	2026-10-29 04:53:05.006409+00
702	1	admin	login	2026-10-29 04:54:05.787783+00
703	1	admin	login	2026-10-29 04:55:06.746144+00
704	1	admin	login	2026-10-29 04:56:07.60086+00
705	1	admin	login	2026-10-29 04:57:08.382287+00
706	1	admin	login	2026-10-29 04:58:09.181026+00
707	1	admin	login	2026-10-29 04:59:09.961005+00
708	1	admin	login	2026-10-29 05:00:10.713143+00
709	1	admin	login	2026-10-29 05:01:11.631228+00
710	1	admin	login	2026-10-29 05:02:12.532111+00
711	1	admin	login	2026-10-29 05:03:13.436404+00
712	1	admin	login	2026-10-29 05:04:14.269363+00
713	1	admin	login	2026-10-29 05:05:15.077336+00
714	1	admin	login	2026-10-29 05:06:15.885477+00
715	1	admin	login	2026-10-29 05:07:16.767161+00
716	1	admin	login	2026-10-29 05:08:17.609884+00
717	1	admin	login	2026-10-29 05:09:18.499945+00
718	1	admin	login	2026-10-29 05:10:19.423424+00
719	1	admin	login	2026-10-29 05:11:20.233179+00
720	1	admin	login	2026-10-29 05:12:21.062459+00
721	1	admin	login	2026-10-29 05:13:21.943407+00
722	1	admin	login	2026-10-29 05:14:22.763161+00
723	1	admin	login	2026-10-29 05:15:23.544088+00
724	1	admin	login	2026-10-29 05:16:24.342505+00
725	1	admin	login	2026-10-29 05:17:25.155837+00
726	1	admin	login	2026-10-29 05:18:26.014481+00
727	1	admin	login	2026-10-29 05:19:26.838155+00
728	1	admin	login	2026-10-29 05:20:27.686583+00
729	1	admin	login	2026-10-29 05:21:28.525984+00
730	1	admin	login	2026-10-29 05:22:29.357218+00
731	1	admin	login	2026-10-29 05:23:30.20563+00
732	1	admin	login	2026-10-29 05:24:31.055643+00
733	1	admin	login	2026-10-29 05:25:31.836738+00
734	1	admin	login	2026-10-29 05:26:32.616274+00
735	1	admin	login	2026-10-29 05:27:33.401532+00
736	1	admin	login	2026-10-29 05:28:34.199678+00
737	1	admin	login	2026-10-29 05:29:35.01347+00
738	1	admin	login	2026-10-29 05:30:35.799475+00
739	1	admin	login	2026-10-29 05:31:36.635873+00
740	1	admin	login	2026-10-29 05:32:37.524202+00
741	1	admin	login	2026-10-29 05:33:38.45178+00
742	1	admin	login	2026-10-29 05:34:39.250291+00
743	1	admin	login	2026-10-29 05:35:40.097825+00
744	1	admin	login	2026-10-29 05:36:40.913985+00
745	1	admin	login	2026-10-29 05:37:41.721642+00
746	1	admin	login	2026-10-29 05:38:42.531925+00
747	1	admin	login	2026-10-29 05:39:43.322869+00
748	1	admin	login	2026-10-29 05:40:44.09907+00
749	1	admin	login	2026-10-29 05:41:44.922948+00
750	1	admin	login	2026-10-29 05:42:45.761965+00
751	1	admin	login	2026-10-29 05:43:46.569756+00
752	1	admin	login	2026-10-29 05:44:47.433737+00
753	1	admin	login	2026-10-29 05:45:48.304963+00
754	1	admin	login	2026-10-29 05:46:49.078994+00
755	1	admin	login	2026-10-29 05:47:49.901426+00
756	1	admin	login	2026-10-29 05:48:50.781467+00
757	1	admin	login	2026-10-29 05:49:51.679002+00
758	1	admin	login	2026-10-29 05:50:52.613497+00
759	1	admin	login	2026-10-29 05:51:53.449302+00
760	1	admin	login	2026-10-29 05:52:54.302183+00
761	1	admin	login	2026-10-29 05:53:55.114799+00
762	1	admin	login	2026-10-29 05:54:55.971613+00
763	1	admin	login	2026-10-29 05:55:56.827469+00
764	1	admin	login	2026-10-29 05:56:57.652199+00
765	1	admin	login	2026-10-29 05:57:58.438482+00
766	1	admin	login	2026-10-29 05:58:59.220952+00
767	1	admin	login	2026-10-29 06:00:00.018446+00
768	1	admin	login	2026-10-29 06:01:00.900623+00
769	1	admin	login	2026-10-29 06:02:01.732346+00
770	1	admin	login	2026-10-29 06:03:02.553755+00
771	1	admin	login	2026-10-29 06:04:03.426479+00
772	1	admin	login	2026-10-29 06:05:04.2672+00
773	1	admin	login	2026-10-29 06:06:05.065344+00
774	1	admin	login	2026-10-29 06:07:05.886401+00
775	1	admin	login	2026-10-29 06:08:06.785477+00
776	1	admin	login	2026-10-29 06:09:07.636049+00
777	1	admin	login	2026-10-29 06:10:08.424047+00
778	1	admin	login	2026-10-29 06:11:09.20608+00
779	1	admin	login	2026-10-29 06:12:10.206604+00
780	1	admin	login	2026-10-29 06:13:11.019328+00
781	1	admin	login	2026-10-29 06:14:11.950298+00
782	1	admin	login	2026-10-29 06:15:12.825028+00
783	1	admin	login	2026-10-29 06:16:13.677008+00
784	1	admin	login	2026-10-29 06:17:14.49626+00
785	1	admin	login	2026-10-29 06:18:15.34766+00
786	1	admin	login	2026-10-29 06:19:16.15905+00
787	1	admin	login	2026-10-29 06:20:16.962596+00
788	1	admin	login	2026-10-29 06:21:17.839464+00
789	1	admin	login	2026-10-29 06:22:18.630951+00
790	1	admin	login	2026-10-29 06:23:19.412103+00
791	1	admin	login	2026-10-29 06:24:20.300615+00
796	1	admin	login	2026-10-29 06:29:24.548724+00
806	1	admin	login	2026-10-29 06:39:32.83231+00
1624	1	admin	login	2026-10-29 20:29:21.63402+00
1626	1	admin	login	2026-10-29 20:31:23.278203+00
1633	1	admin	login	2026-10-29 20:38:29.077655+00
1648	1	admin	login	2026-10-29 20:53:41.811991+00
1652	1	admin	login	2026-10-29 20:57:45.189272+00
1658	1	admin	login	2026-10-29 21:03:50.072449+00
1667	1	admin	login	2026-10-29 21:12:57.531168+00
1670	1	admin	login	2026-10-29 21:15:59.946895+00
1674	1	admin	login	2026-10-29 21:20:03.356855+00
1681	1	admin	login	2026-10-29 21:27:09.319743+00
1682	1	admin	login	2026-10-29 21:28:10.268524+00
1689	1	admin	login	2026-10-29 21:35:16.083368+00
1696	1	admin	login	2026-10-29 21:42:22.214258+00
1701	1	admin	login	2026-10-29 21:47:26.390389+00
1711	1	admin	login	2026-10-29 21:57:34.81227+00
1714	1	admin	login	2026-10-29 22:00:37.262232+00
1718	1	admin	login	2026-10-29 22:04:40.645488+00
1719	1	admin	login	2026-10-29 22:05:41.518977+00
1722	1	admin	login	2026-10-29 22:08:44.13423+00
1726	1	admin	login	2026-10-29 22:12:47.326439+00
1736	1	admin	login	2026-10-29 22:22:55.803312+00
1739	1	admin	login	2026-10-29 22:25:58.27991+00
1764	1	admin	login	2026-10-29 22:51:18.709589+00
1768	1	admin	login	2026-10-29 22:55:22.117553+00
1770	1	admin	login	2026-10-29 22:57:23.912237+00
1781	1	admin	login	2026-10-29 23:08:33.267242+00
1783	1	admin	login	2026-10-29 23:10:35.022773+00
1786	1	admin	login	2026-10-29 23:13:37.548429+00
1788	1	admin	login	2026-10-29 23:15:39.229495+00
1790	1	admin	login	2026-10-29 23:17:40.893219+00
1798	1	admin	login	2026-10-29 23:25:47.802071+00
1802	1	admin	login	2026-10-29 23:29:51.03431+00
1803	1	admin	login	2026-10-29 23:30:51.831762+00
1805	1	admin	login	2026-10-29 23:32:53.562496+00
1811	1	admin	login	2026-10-29 23:38:58.317949+00
1812	1	admin	login	2026-10-29 23:39:59.145647+00
1819	1	admin	login	2026-10-29 23:47:04.949666+00
1829	1	admin	login	2026-10-29 23:57:13.197888+00
1831	1	admin	login	2026-10-29 23:59:14.858375+00
3196	1	admin	login	2026-10-30 23:03:36.00632+00
3198	1	admin	login	2026-10-30 23:05:37.611395+00
3199	1	admin	login	2026-10-30 23:06:38.479838+00
3200	1	admin	login	2026-10-30 23:07:39.324061+00
3210	1	admin	login	2026-10-30 23:17:47.54683+00
3245	1	admin	login	2026-10-30 23:53:16.66912+00
3247	1	admin	login	2026-10-30 23:55:18.327518+00
3250	1	admin	login	2026-10-30 23:58:20.89407+00
3253	1	admin	login	2026-10-31 00:01:23.477707+00
3256	1	admin	login	2026-10-31 00:04:25.951706+00
3267	1	admin	login	2026-10-31 00:15:35.197668+00
3268	1	admin	login	2026-10-31 00:16:36.082171+00
4074	1	admin	login	2026-10-31 13:52:56.171463+00
4076	1	admin	login	2026-10-31 13:54:57.83718+00
4082	1	admin	login	2026-10-31 14:01:02.828324+00
4093	1	admin	login	2026-10-31 14:12:12.087335+00
4099	1	admin	login	2026-10-31 14:18:17.274145+00
4105	1	admin	login	2026-10-31 14:24:22.980258+00
4112	1	admin	login	2026-10-31 14:31:29.210898+00
4116	1	admin	login	2026-10-31 14:35:32.649582+00
4122	1	admin	login	2026-10-31 14:41:37.580649+00
4130	1	admin	login	2026-10-31 14:49:44.545396+00
4131	1	admin	login	2026-10-31 14:50:45.504462+00
4132	1	admin	login	2026-10-31 14:51:46.337987+00
4133	1	admin	login	2026-10-31 14:52:47.195302+00
4134	1	admin	login	2026-10-31 14:53:48.052663+00
4135	1	admin	login	2026-10-31 14:54:48.840335+00
4149	1	admin	login	2026-10-31 15:09:00.553574+00
4153	1	admin	login	2026-10-31 15:13:03.790143+00
4157	1	admin	login	2026-10-31 15:17:07.08206+00
4159	1	admin	login	2026-10-31 15:19:08.782668+00
4167	1	admin	login	2026-10-31 15:27:15.658433+00
4172	1	admin	login	2026-10-31 15:32:19.806327+00
4174	1	admin	login	2026-10-31 15:34:21.393539+00
4184	1	admin	login	2026-10-31 15:44:29.693079+00
4187	1	admin	login	2026-10-31 15:47:32.135145+00
4192	1	admin	login	2026-10-31 15:52:36.299636+00
4195	1	admin	login	2026-10-31 15:55:38.827422+00
4197	1	admin	login	2026-10-31 15:57:40.498049+00
4199	1	admin	login	2026-10-31 15:59:42.148529+00
4202	1	admin	login	2026-10-31 16:02:44.608582+00
4210	1	admin	login	2026-10-31 16:10:51.235327+00
4213	1	admin	login	2026-10-31 16:13:53.698365+00
4216	1	admin	login	2026-10-31 16:16:56.398322+00
4217	1	admin	login	2026-10-31 16:17:57.228666+00
4221	1	admin	login	2026-10-31 16:22:00.774373+00
4227	1	admin	login	2026-10-31 16:28:05.83653+00
4229	1	admin	login	2026-10-31 16:30:07.752531+00
4234	1	admin	login	2026-10-31 16:35:11.866687+00
4241	1	admin	login	2026-10-31 16:42:17.655886+00
4257	1	admin	login	2026-10-31 16:58:31.147477+00
4264	1	admin	login	2026-10-31 17:05:37.161543+00
4265	1	admin	login	2026-10-31 17:06:37.987056+00
4267	1	admin	login	2026-10-31 17:08:39.602948+00
4274	1	admin	login	2026-10-31 17:15:45.499885+00
4276	1	admin	login	2026-10-31 17:17:47.109418+00
4278	1	admin	login	2026-10-31 17:19:48.782013+00
4302	1	admin	login	2026-10-31 17:44:09.525137+00
4304	1	admin	login	2026-10-31 17:46:11.207996+00
4307	1	admin	login	2026-10-31 17:49:13.681803+00
4313	1	admin	login	2026-10-31 17:55:18.664355+00
4319	1	admin	login	2026-10-31 18:01:23.501837+00
4331	1	admin	login	2026-10-31 18:13:34.702626+00
4332	1	admin	login	2026-10-31 18:14:35.616183+00
4334	1	admin	login	2026-10-31 18:16:37.33146+00
4338	1	admin	login	2026-10-31 18:20:40.530612+00
4348	1	admin	login	2026-10-31 18:30:49.056684+00
4353	1	admin	login	2026-10-31 18:35:53.246693+00
4433	1	admin	login	2026-11-01 10:15:59.55073+00
4438	1	admin	login	2026-11-01 10:21:01.69046+00
4440	1	admin	login	2026-11-01 10:23:02.451109+00
4442	1	admin	login	2026-11-01 10:25:03.411232+00
4445	1	admin	login	2026-11-01 10:28:04.498123+00
4446	1	admin	login	2026-11-01 10:29:04.848824+00
4450	1	admin	login	2026-11-01 10:33:06.708969+00
4460	1	admin	login	2026-11-01 10:43:10.665346+00
4461	1	admin	login	2026-11-01 10:44:11.030356+00
4466	1	admin	login	2026-11-01 10:49:13.229153+00
792	1	admin	login	2026-10-29 06:25:21.119619+00
794	1	admin	login	2026-10-29 06:27:22.834264+00
795	1	admin	login	2026-10-29 06:28:23.677767+00
799	1	admin	login	2026-10-29 06:32:27.015797+00
803	1	admin	login	2026-10-29 06:36:30.315218+00
1625	1	admin	login	2026-10-29 20:30:22.428196+00
1637	1	admin	login	2026-10-29 20:42:32.447017+00
1643	1	admin	login	2026-10-29 20:48:37.510187+00
1645	1	admin	login	2026-10-29 20:50:39.374048+00
1649	1	admin	login	2026-10-29 20:54:42.661683+00
1653	1	admin	login	2026-10-29 20:58:45.99209+00
1657	1	admin	login	2026-10-29 21:02:49.220969+00
1659	1	admin	login	2026-10-29 21:04:50.868744+00
1660	1	admin	login	2026-10-29 21:05:51.679472+00
1664	1	admin	login	2026-10-29 21:09:54.992155+00
1668	1	admin	login	2026-10-29 21:13:58.353271+00
1671	1	admin	login	2026-10-29 21:17:00.781054+00
1678	1	admin	login	2026-10-29 21:24:06.733424+00
1684	1	admin	login	2026-10-29 21:30:11.893312+00
1685	1	admin	login	2026-10-29 21:31:12.758259+00
1687	1	admin	login	2026-10-29 21:33:14.435127+00
1691	1	admin	login	2026-10-29 21:37:17.707873+00
1692	1	admin	login	2026-10-29 21:38:18.707189+00
1693	1	admin	login	2026-10-29 21:39:19.563879+00
1697	1	admin	login	2026-10-29 21:43:23.067724+00
1699	1	admin	login	2026-10-29 21:45:24.698345+00
1703	1	admin	login	2026-10-29 21:49:28.086256+00
1704	1	admin	login	2026-10-29 21:50:28.915221+00
1713	1	admin	login	2026-10-29 21:59:36.468399+00
1720	1	admin	login	2026-10-29 22:06:42.504961+00
1728	1	admin	login	2026-10-29 22:14:48.945684+00
1730	1	admin	login	2026-10-29 22:16:50.709556+00
1733	1	admin	login	2026-10-29 22:19:53.304602+00
1734	1	admin	login	2026-10-29 22:20:54.130698+00
1740	1	admin	login	2026-10-29 22:26:59.084188+00
1746	1	admin	login	2026-10-29 22:33:04.080392+00
1754	1	admin	login	2026-10-29 22:41:10.402473+00
1756	1	admin	login	2026-10-29 22:43:11.996632+00
1760	1	admin	login	2026-10-29 22:47:15.390435+00
1766	1	admin	login	2026-10-29 22:53:20.378361+00
1771	1	admin	login	2026-10-29 22:58:24.835694+00
1773	1	admin	login	2026-10-29 23:00:26.500849+00
1774	1	admin	login	2026-10-29 23:01:27.350334+00
1777	1	admin	login	2026-10-29 23:04:29.829041+00
1779	1	admin	login	2026-10-29 23:06:31.48919+00
1789	1	admin	login	2026-10-29 23:16:40.074582+00
1801	1	admin	login	2026-10-29 23:28:50.228956+00
1809	1	admin	login	2026-10-29 23:36:56.742361+00
1814	1	admin	login	2026-10-29 23:42:00.83923+00
1817	1	admin	login	2026-10-29 23:45:03.346479+00
1824	1	admin	login	2026-10-29 23:52:08.967073+00
1826	1	admin	login	2026-10-29 23:54:10.663472+00
1832	1	admin	login	2026-10-30 00:00:15.812483+00
1833	1	admin	login	2026-10-30 00:01:16.66886+00
3226	1	admin	login	2026-10-30 23:34:01.060326+00
3229	1	admin	login	2026-10-30 23:37:03.392672+00
3231	1	admin	login	2026-10-30 23:39:04.994909+00
3234	1	admin	login	2026-10-30 23:42:07.470851+00
3243	1	admin	login	2026-10-30 23:51:14.8368+00
3262	1	admin	login	2026-10-31 00:10:31.191752+00
3263	1	admin	login	2026-10-31 00:11:32.013685+00
3266	1	admin	login	2026-10-31 00:14:34.42569+00
3270	1	admin	login	2026-10-31 00:18:37.740245+00
3273	1	admin	login	2026-10-31 00:21:40.257813+00
3275	1	admin	login	2026-10-31 00:23:41.995338+00
3277	1	admin	login	2026-10-31 00:25:43.892869+00
3278	1	admin	login	2026-10-31 00:26:44.835671+00
4075	1	admin	login	2026-10-31 13:53:56.991097+00
4077	1	admin	login	2026-10-31 13:55:58.602152+00
4078	1	admin	login	2026-10-31 13:56:59.401576+00
4080	1	admin	login	2026-10-31 13:59:01.014334+00
4092	1	admin	login	2026-10-31 14:11:11.215309+00
4108	1	admin	login	2026-10-31 14:27:26.056337+00
4109	1	admin	login	2026-10-31 14:28:26.832796+00
4110	1	admin	login	2026-10-31 14:29:27.586338+00
4111	1	admin	login	2026-10-31 14:30:28.379666+00
4115	1	admin	login	2026-10-31 14:34:31.856251+00
4125	1	admin	login	2026-10-31 14:44:40.030137+00
4129	1	admin	login	2026-10-31 14:48:43.711552+00
4139	1	admin	login	2026-10-31 14:58:52.317167+00
4140	1	admin	login	2026-10-31 14:59:53.106342+00
4141	1	admin	login	2026-10-31 15:00:53.888739+00
4143	1	admin	login	2026-10-31 15:02:55.566018+00
4145	1	admin	login	2026-10-31 15:04:57.318724+00
4154	1	admin	login	2026-10-31 15:14:04.559645+00
4162	1	admin	login	2026-10-31 15:22:11.420167+00
4171	1	admin	login	2026-10-31 15:31:19.000706+00
4173	1	admin	login	2026-10-31 15:33:20.618485+00
4175	1	admin	login	2026-10-31 15:35:22.226585+00
4180	1	admin	login	2026-10-31 15:40:26.435897+00
4182	1	admin	login	2026-10-31 15:42:28.142948+00
4191	1	admin	login	2026-10-31 15:51:35.495598+00
4201	1	admin	login	2026-10-31 16:01:43.784591+00
4204	1	admin	login	2026-10-31 16:04:46.292635+00
4209	1	admin	login	2026-10-31 16:09:50.423716+00
4212	1	admin	login	2026-10-31 16:12:52.838746+00
4218	1	admin	login	2026-10-31 16:18:58.076818+00
4226	1	admin	login	2026-10-31 16:27:04.946368+00
4228	1	admin	login	2026-10-31 16:29:06.815033+00
4231	1	admin	login	2026-10-31 16:32:09.386338+00
4240	1	admin	login	2026-10-31 16:41:16.734551+00
4244	1	admin	login	2026-10-31 16:45:20.268256+00
4245	1	admin	login	2026-10-31 16:46:21.113199+00
4246	1	admin	login	2026-10-31 16:47:21.964542+00
4248	1	admin	login	2026-10-31 16:49:23.566766+00
4250	1	admin	login	2026-10-31 16:51:25.232935+00
4252	1	admin	login	2026-10-31 16:53:26.995375+00
4259	1	admin	login	2026-10-31 17:00:32.869841+00
4273	1	admin	login	2026-10-31 17:14:44.682152+00
4291	1	admin	login	2026-10-31 17:33:00.094527+00
4299	1	admin	login	2026-10-31 17:41:07.038899+00
4308	1	admin	login	2026-10-31 17:50:14.498095+00
4312	1	admin	login	2026-10-31 17:54:17.829147+00
4322	1	admin	login	2026-10-31 18:04:26.17322+00
4323	1	admin	login	2026-10-31 18:05:27.008177+00
4326	1	admin	login	2026-10-31 18:08:29.571498+00
4337	1	admin	login	2026-10-31 18:19:39.730198+00
4340	1	admin	login	2026-10-31 18:22:42.349232+00
4349	1	admin	login	2026-10-31 18:31:49.914469+00
4470	1	admin	login	2026-11-01 10:53:14.825001+00
793	1	admin	login	2026-10-29 06:26:21.980317+00
798	1	admin	login	2026-10-29 06:31:26.144172+00
802	1	admin	login	2026-10-29 06:35:29.460057+00
804	1	admin	login	2026-10-29 06:37:31.094114+00
1627	1	admin	login	2026-10-29 20:32:24.08627+00
1631	1	admin	login	2026-10-29 20:36:27.423212+00
1632	1	admin	login	2026-10-29 20:37:28.249125+00
1634	1	admin	login	2026-10-29 20:39:29.900859+00
1635	1	admin	login	2026-10-29 20:40:30.732735+00
1638	1	admin	login	2026-10-29 20:43:33.335277+00
1644	1	admin	login	2026-10-29 20:49:38.417085+00
1647	1	admin	login	2026-10-29 20:52:40.997349+00
1651	1	admin	login	2026-10-29 20:56:44.332321+00
1665	1	admin	login	2026-10-29 21:10:55.853126+00
1676	1	admin	login	2026-10-29 21:22:04.980307+00
1677	1	admin	login	2026-10-29 21:23:05.930089+00
1679	1	admin	login	2026-10-29 21:25:07.648273+00
1688	1	admin	login	2026-10-29 21:34:15.278742+00
1698	1	admin	login	2026-10-29 21:44:23.892153+00
1705	1	admin	login	2026-10-29 21:51:29.804799+00
1706	1	admin	login	2026-10-29 21:52:30.608412+00
1708	1	admin	login	2026-10-29 21:54:32.239408+00
1709	1	admin	login	2026-10-29 21:55:33.150649+00
1716	1	admin	login	2026-10-29 22:02:38.97553+00
1723	1	admin	login	2026-10-29 22:09:44.93845+00
1737	1	admin	login	2026-10-29 22:23:56.675848+00
1743	1	admin	login	2026-10-29 22:30:01.656613+00
1749	1	admin	login	2026-10-29 22:36:06.45082+00
1753	1	admin	login	2026-10-29 22:40:09.631652+00
1758	1	admin	login	2026-10-29 22:45:13.758662+00
1762	1	admin	login	2026-10-29 22:49:17.068993+00
1767	1	admin	login	2026-10-29 22:54:21.261784+00
1784	1	admin	login	2026-10-29 23:11:35.873182+00
1793	1	admin	login	2026-10-29 23:20:43.444854+00
1795	1	admin	login	2026-10-29 23:22:45.200793+00
1797	1	admin	login	2026-10-29 23:24:46.885128+00
1810	1	admin	login	2026-10-29 23:37:57.544372+00
1815	1	admin	login	2026-10-29 23:43:01.697855+00
1822	1	admin	login	2026-10-29 23:50:07.387409+00
1825	1	admin	login	2026-10-29 23:53:09.790328+00
1835	1	admin	login	2026-10-30 00:03:18.330121+00
3272	1	admin	login	2026-10-31 00:20:39.480014+00
4081	1	admin	login	2026-10-31 14:00:01.83688+00
4083	1	admin	login	2026-10-31 14:02:03.757937+00
4085	1	admin	login	2026-10-31 14:04:05.318153+00
4088	1	admin	login	2026-10-31 14:07:07.86289+00
4090	1	admin	login	2026-10-31 14:09:09.508965+00
4091	1	admin	login	2026-10-31 14:10:10.419424+00
4094	1	admin	login	2026-10-31 14:13:12.958937+00
4095	1	admin	login	2026-10-31 14:14:13.842187+00
4097	1	admin	login	2026-10-31 14:16:15.570778+00
4100	1	admin	login	2026-10-31 14:19:18.106589+00
4103	1	admin	login	2026-10-31 14:22:21.296158+00
4106	1	admin	login	2026-10-31 14:25:24.284019+00
4117	1	admin	login	2026-10-31 14:36:33.560808+00
4119	1	admin	login	2026-10-31 14:38:35.171219+00
4120	1	admin	login	2026-10-31 14:39:36.017455+00
4121	1	admin	login	2026-10-31 14:40:36.779276+00
4127	1	admin	login	2026-10-31 14:46:41.852025+00
4146	1	admin	login	2026-10-31 15:05:58.085542+00
4148	1	admin	login	2026-10-31 15:07:59.716475+00
4152	1	admin	login	2026-10-31 15:12:02.966453+00
4158	1	admin	login	2026-10-31 15:18:07.911311+00
4164	1	admin	login	2026-10-31 15:24:13.060617+00
4166	1	admin	login	2026-10-31 15:26:14.811593+00
4170	1	admin	login	2026-10-31 15:30:18.19208+00
4176	1	admin	login	2026-10-31 15:36:23.122834+00
4179	1	admin	login	2026-10-31 15:39:25.600366+00
4188	1	admin	login	2026-10-31 15:48:33.000117+00
4189	1	admin	login	2026-10-31 15:49:33.864193+00
4190	1	admin	login	2026-10-31 15:50:34.677973+00
4194	1	admin	login	2026-10-31 15:54:37.967057+00
4198	1	admin	login	2026-10-31 15:58:41.311455+00
4200	1	admin	login	2026-10-31 16:00:42.980433+00
4206	1	admin	login	2026-10-31 16:06:47.929036+00
4208	1	admin	login	2026-10-31 16:08:49.620491+00
4215	1	admin	login	2026-10-31 16:15:55.55878+00
4219	1	admin	login	2026-10-31 16:19:58.920012+00
4220	1	admin	login	2026-10-31 16:20:59.858016+00
4222	1	admin	login	2026-10-31 16:23:01.621425+00
4223	1	admin	login	2026-10-31 16:24:02.426542+00
4224	1	admin	login	2026-10-31 16:25:03.244564+00
4225	1	admin	login	2026-10-31 16:26:04.123071+00
4232	1	admin	login	2026-10-31 16:33:10.188239+00
4233	1	admin	login	2026-10-31 16:34:11.052382+00
4237	1	admin	login	2026-10-31 16:38:14.297355+00
4238	1	admin	login	2026-10-31 16:39:15.065715+00
4242	1	admin	login	2026-10-31 16:43:18.513877+00
4243	1	admin	login	2026-10-31 16:44:19.271181+00
4261	1	admin	login	2026-10-31 17:02:34.548076+00
4262	1	admin	login	2026-10-31 17:03:35.425482+00
4269	1	admin	login	2026-10-31 17:10:41.324479+00
4271	1	admin	login	2026-10-31 17:12:43.011401+00
4272	1	admin	login	2026-10-31 17:13:43.877894+00
4277	1	admin	login	2026-10-31 17:18:47.913366+00
4281	1	admin	login	2026-10-31 17:22:51.348494+00
4284	1	admin	login	2026-10-31 17:25:54.167079+00
4285	1	admin	login	2026-10-31 17:26:55.008245+00
4288	1	admin	login	2026-10-31 17:29:57.592494+00
4292	1	admin	login	2026-10-31 17:34:00.98809+00
4293	1	admin	login	2026-10-31 17:35:01.97849+00
4294	1	admin	login	2026-10-31 17:36:02.80422+00
4300	1	admin	login	2026-10-31 17:42:07.942165+00
4309	1	admin	login	2026-10-31 17:51:15.291043+00
4311	1	admin	login	2026-10-31 17:53:16.923004+00
4318	1	admin	login	2026-10-31 18:00:22.672026+00
4324	1	admin	login	2026-10-31 18:06:27.839622+00
4327	1	admin	login	2026-10-31 18:09:30.453823+00
4329	1	admin	login	2026-10-31 18:11:32.151139+00
4330	1	admin	login	2026-10-31 18:12:32.927683+00
4346	1	admin	login	2026-10-31 18:28:47.422664+00
4476	1	admin	login	2026-11-01 10:59:17.345835+00
4537	1	admin	login	2026-11-01 12:00:42.8831+00
4583	1	admin	login	2026-11-01 12:47:01.740216+00
4584	1	admin	login	2026-11-01 12:48:02.116143+00
4590	1	admin	login	2026-11-01 12:54:04.333811+00
4591	1	admin	login	2026-11-01 12:55:04.96459+00
4592	1	admin	login	2026-11-01 12:56:05.341095+00
4600	1	admin	login	2026-11-01 13:04:08.555544+00
4604	1	admin	login	2026-11-01 13:08:10.105342+00
797	1	admin	login	2026-10-29 06:30:25.348052+00
805	1	admin	login	2026-10-29 06:38:31.945192+00
1628	1	admin	login	2026-10-29 20:33:24.884092+00
1630	1	admin	login	2026-10-29 20:35:26.601666+00
1640	1	admin	login	2026-10-29 20:45:34.995316+00
1646	1	admin	login	2026-10-29 20:51:40.186377+00
1656	1	admin	login	2026-10-29 21:01:48.428318+00
1663	1	admin	login	2026-10-29 21:08:54.18569+00
1669	1	admin	login	2026-10-29 21:14:59.130415+00
1672	1	admin	login	2026-10-29 21:18:01.603287+00
1673	1	admin	login	2026-10-29 21:19:02.417212+00
1675	1	admin	login	2026-10-29 21:21:04.183555+00
1686	1	admin	login	2026-10-29 21:32:13.633151+00
1694	1	admin	login	2026-10-29 21:40:20.459618+00
1700	1	admin	login	2026-10-29 21:46:25.574494+00
1702	1	admin	login	2026-10-29 21:48:27.227831+00
1712	1	admin	login	2026-10-29 21:58:35.623578+00
1715	1	admin	login	2026-10-29 22:01:38.168792+00
1725	1	admin	login	2026-10-29 22:11:46.532152+00
1727	1	admin	login	2026-10-29 22:13:48.134358+00
1729	1	admin	login	2026-10-29 22:15:49.859426+00
1742	1	admin	login	2026-10-29 22:29:00.8082+00
1747	1	admin	login	2026-10-29 22:34:04.867219+00
1750	1	admin	login	2026-10-29 22:37:07.240147+00
1755	1	admin	login	2026-10-29 22:42:11.203068+00
1761	1	admin	login	2026-10-29 22:48:16.234228+00
1763	1	admin	login	2026-10-29 22:50:17.92149+00
1765	1	admin	login	2026-10-29 22:52:19.499331+00
1769	1	admin	login	2026-10-29 22:56:23.008021+00
1772	1	admin	login	2026-10-29 22:59:25.660212+00
1775	1	admin	login	2026-10-29 23:02:28.194616+00
1776	1	admin	login	2026-10-29 23:03:29.009739+00
1782	1	admin	login	2026-10-29 23:09:34.189786+00
1785	1	admin	login	2026-10-29 23:12:36.711587+00
1792	1	admin	login	2026-10-29 23:19:42.60576+00
1806	1	admin	login	2026-10-29 23:33:54.381389+00
1807	1	admin	login	2026-10-29 23:34:55.163438+00
1808	1	admin	login	2026-10-29 23:35:55.974092+00
1816	1	admin	login	2026-10-29 23:44:02.539774+00
1820	1	admin	login	2026-10-29 23:48:05.806415+00
1827	1	admin	login	2026-10-29 23:55:11.506071+00
1828	1	admin	login	2026-10-29 23:56:12.331638+00
3279	1	admin	login	2026-10-31 00:27:45.662187+00
3281	1	admin	login	2026-10-31 00:29:47.348682+00
3283	1	admin	login	2026-10-31 00:31:49.040317+00
3284	1	admin	login	2026-10-31 00:32:49.913602+00
3286	1	admin	login	2026-10-31 00:34:51.648951+00
3296	1	admin	login	2026-10-31 00:44:59.888275+00
3306	1	admin	login	2026-10-31 00:55:08.27881+00
3312	1	admin	login	2026-10-31 01:01:13.2979+00
3318	1	admin	login	2026-10-31 01:07:18.145354+00
3320	1	admin	login	2026-10-31 01:09:19.949718+00
3324	1	admin	login	2026-10-31 01:13:23.282515+00
3326	1	admin	login	2026-10-31 01:15:24.872438+00
3327	1	admin	login	2026-10-31 01:16:25.648028+00
3331	1	admin	login	2026-10-31 01:20:29.038434+00
3333	1	admin	login	2026-10-31 01:22:30.742795+00
3342	1	admin	login	2026-10-31 01:31:38.361351+00
3345	1	admin	login	2026-10-31 01:34:40.969167+00
3346	1	admin	login	2026-10-31 01:35:41.833205+00
3348	1	admin	login	2026-10-31 01:37:43.38863+00
3357	1	admin	login	2026-10-31 01:46:50.597678+00
3359	1	admin	login	2026-10-31 01:48:52.287064+00
3361	1	admin	login	2026-10-31 01:50:54.115219+00
3362	1	admin	login	2026-10-31 01:51:54.929541+00
3364	1	admin	login	2026-10-31 01:53:56.674445+00
3367	1	admin	login	2026-10-31 01:56:59.137373+00
3372	1	admin	login	2026-10-31 02:02:03.568789+00
3381	1	admin	login	2026-10-31 02:11:11.022523+00
3385	1	admin	login	2026-10-31 02:15:14.52438+00
3392	1	admin	login	2026-10-31 02:22:20.339004+00
3394	1	admin	login	2026-10-31 02:24:21.997078+00
3403	1	admin	login	2026-10-31 02:33:29.606065+00
3405	1	admin	login	2026-10-31 02:35:31.227176+00
3409	1	admin	login	2026-10-31 02:39:34.717046+00
3414	1	admin	login	2026-10-31 02:44:38.985625+00
3421	1	admin	login	2026-10-31 02:51:44.717907+00
3428	1	admin	login	2026-10-31 02:58:50.408862+00
3432	1	admin	login	2026-10-31 03:02:53.819027+00
3437	1	admin	login	2026-10-31 03:07:58.05129+00
3440	1	admin	login	2026-10-31 03:11:00.695785+00
3441	1	admin	login	2026-10-31 03:12:01.677466+00
3447	1	admin	login	2026-10-31 03:18:06.786322+00
3448	1	admin	login	2026-10-31 03:19:07.60486+00
3457	1	admin	login	2026-10-31 03:28:15.039553+00
3460	1	admin	login	2026-10-31 03:31:17.494939+00
3475	1	admin	login	2026-10-31 03:46:30.228979+00
3481	1	admin	login	2026-10-31 03:52:35.32046+00
3482	1	admin	login	2026-10-31 03:53:36.139032+00
3485	1	admin	login	2026-10-31 03:56:38.586095+00
3487	1	admin	login	2026-10-31 03:58:40.178724+00
3489	1	admin	login	2026-10-31 04:00:41.784578+00
3494	1	admin	login	2026-10-31 04:05:46.092884+00
3510	1	admin	login	2026-10-31 04:21:59.469129+00
3512	1	admin	login	2026-10-31 04:24:01.17506+00
3515	1	admin	login	2026-10-31 04:27:03.736063+00
3520	1	admin	login	2026-10-31 04:32:07.851241+00
3521	1	admin	login	2026-10-31 04:33:08.66373+00
3530	1	admin	login	2026-10-31 04:42:16.160468+00
3531	1	admin	login	2026-10-31 04:43:17.03771+00
3535	1	admin	login	2026-10-31 04:47:20.274069+00
3538	1	admin	login	2026-10-31 04:50:22.769932+00
3539	1	admin	login	2026-10-31 04:51:23.653165+00
3549	1	admin	login	2026-10-31 05:01:31.959053+00
3565	1	admin	login	2026-10-31 05:17:45.627941+00
3568	1	admin	login	2026-10-31 05:20:48.067012+00
3570	1	admin	login	2026-10-31 05:22:49.791663+00
3572	1	admin	login	2026-10-31 05:24:51.388164+00
3573	1	admin	login	2026-10-31 05:25:52.247463+00
3574	1	admin	login	2026-10-31 05:26:53.027972+00
3579	1	admin	login	2026-10-31 05:31:57.275527+00
3580	1	admin	login	2026-10-31 05:32:58.084314+00
3583	1	admin	login	2026-10-31 05:36:00.568247+00
3585	1	admin	login	2026-10-31 05:38:02.304792+00
3597	1	admin	login	2026-10-31 05:50:12.424021+00
3601	1	admin	login	2026-10-31 05:54:15.663544+00
3602	1	admin	login	2026-10-31 05:55:16.516619+00
3603	1	admin	login	2026-10-31 05:56:17.292735+00
3604	1	admin	login	2026-10-31 05:57:18.148538+00
3625	1	admin	login	2026-10-31 06:18:35.63352+00
800	1	admin	login	2026-10-29 06:33:27.782756+00
801	1	admin	login	2026-10-29 06:34:28.635827+00
807	1	admin	login	2026-10-29 06:40:33.635567+00
808	1	admin	login	2026-10-29 06:41:34.40966+00
809	1	admin	login	2026-10-29 06:42:35.206988+00
810	1	admin	login	2026-10-29 06:43:35.998653+00
811	1	admin	login	2026-10-29 06:44:36.808395+00
812	1	admin	login	2026-10-29 06:45:37.614821+00
813	1	admin	login	2026-10-29 06:46:38.465775+00
814	1	admin	login	2026-10-29 06:47:39.294635+00
815	1	admin	login	2026-10-29 06:48:40.086716+00
816	1	admin	login	2026-10-29 06:49:40.856316+00
817	1	admin	login	2026-10-29 06:50:41.788219+00
818	1	admin	login	2026-10-29 06:51:42.604737+00
819	1	admin	login	2026-10-29 06:52:43.464784+00
820	1	admin	login	2026-10-29 06:53:44.341189+00
821	1	admin	login	2026-10-29 06:54:45.132725+00
822	1	admin	login	2026-10-29 06:55:45.936451+00
823	1	admin	login	2026-10-29 06:56:46.857501+00
824	1	admin	login	2026-10-29 06:57:47.664057+00
825	1	admin	login	2026-10-29 06:58:48.462144+00
826	1	admin	login	2026-10-29 06:59:49.304668+00
827	1	admin	login	2026-10-29 07:00:50.072699+00
828	1	admin	login	2026-10-29 07:01:50.851963+00
829	1	admin	login	2026-10-29 07:02:51.693436+00
830	1	admin	login	2026-10-29 07:03:52.527948+00
831	1	admin	login	2026-10-29 07:04:53.386221+00
832	1	admin	login	2026-10-29 07:05:54.263365+00
833	1	admin	login	2026-10-29 07:06:55.119022+00
834	1	admin	login	2026-10-29 07:07:55.999849+00
835	1	admin	login	2026-10-29 07:08:56.911032+00
836	1	admin	login	2026-10-29 07:09:57.691266+00
837	1	admin	login	2026-10-29 07:10:58.526452+00
838	1	admin	login	2026-10-29 07:11:59.352565+00
839	1	admin	login	2026-10-29 07:13:00.158196+00
840	1	admin	login	2026-10-29 07:14:01.087165+00
841	1	admin	login	2026-10-29 07:15:01.899435+00
842	1	admin	login	2026-10-29 07:16:02.761353+00
843	1	admin	login	2026-10-29 07:17:03.600524+00
844	1	admin	login	2026-10-29 07:18:04.455998+00
845	1	admin	login	2026-10-29 07:19:05.263798+00
846	1	admin	login	2026-10-29 07:20:06.086899+00
847	1	admin	login	2026-10-29 07:21:06.950409+00
848	1	admin	login	2026-10-29 07:22:07.828949+00
849	1	admin	login	2026-10-29 07:23:08.638055+00
850	1	admin	login	2026-10-29 07:24:09.502481+00
851	1	admin	login	2026-10-29 07:25:10.303825+00
852	1	admin	login	2026-10-29 07:26:11.105012+00
853	1	admin	login	2026-10-29 07:27:11.964056+00
854	1	admin	login	2026-10-29 07:28:12.914826+00
855	1	admin	login	2026-10-29 07:29:13.817242+00
856	1	admin	login	2026-10-29 07:30:14.69147+00
857	1	admin	login	2026-10-29 07:31:15.558004+00
858	1	admin	login	2026-10-29 07:32:16.343954+00
859	1	admin	login	2026-10-29 07:33:17.225664+00
860	1	admin	login	2026-10-29 07:34:18.001533+00
861	1	admin	login	2026-10-29 07:35:18.855296+00
862	1	admin	login	2026-10-29 07:36:19.652052+00
863	1	admin	login	2026-10-29 07:37:20.523541+00
864	1	admin	login	2026-10-29 07:38:21.335027+00
865	1	admin	login	2026-10-29 07:39:22.173288+00
866	1	admin	login	2026-10-29 07:40:22.958827+00
867	1	admin	login	2026-10-29 07:41:23.759533+00
868	1	admin	login	2026-10-29 07:42:24.562159+00
869	1	admin	login	2026-10-29 07:43:25.370585+00
870	1	admin	login	2026-10-29 07:44:26.140833+00
871	1	admin	login	2026-10-29 07:45:26.951334+00
872	1	admin	login	2026-10-29 07:46:27.82545+00
873	1	admin	login	2026-10-29 07:47:28.640419+00
874	1	admin	login	2026-10-29 07:48:29.440257+00
875	1	admin	login	2026-10-29 07:49:30.25075+00
876	1	admin	login	2026-10-29 07:50:31.045719+00
877	1	admin	login	2026-10-29 07:51:31.933314+00
878	1	admin	login	2026-10-29 07:52:32.743048+00
879	1	admin	login	2026-10-29 07:53:33.60017+00
880	1	admin	login	2026-10-29 07:54:34.404938+00
881	1	admin	login	2026-10-29 07:55:35.231727+00
882	1	admin	login	2026-10-29 07:56:36.042824+00
883	1	admin	login	2026-10-29 07:57:36.925475+00
884	1	admin	login	2026-10-29 07:58:38.259127+00
885	1	admin	login	2026-10-29 07:59:39.09538+00
886	1	admin	login	2026-10-29 08:00:39.86928+00
887	1	admin	login	2026-10-29 08:01:40.718052+00
888	1	admin	login	2026-10-29 08:02:42.010554+00
889	1	admin	login	2026-10-29 08:03:42.845119+00
890	1	admin	login	2026-10-29 08:04:43.718863+00
891	1	admin	login	2026-10-29 08:05:45.015842+00
892	1	admin	login	2026-10-29 08:06:46.071877+00
893	1	admin	login	2026-10-29 08:07:46.900848+00
894	1	admin	login	2026-10-29 08:08:47.75922+00
895	1	admin	login	2026-10-29 08:09:49.06387+00
896	1	admin	login	2026-10-29 08:10:49.877808+00
897	1	admin	login	2026-10-29 08:11:50.704113+00
898	1	admin	login	2026-10-29 08:12:51.589947+00
899	1	admin	login	2026-10-29 08:13:52.440166+00
900	1	admin	login	2026-10-29 08:14:53.888925+00
901	1	admin	login	2026-10-29 08:15:54.699998+00
902	1	admin	login	2026-10-29 08:16:55.584237+00
903	1	admin	login	2026-10-29 08:17:56.585044+00
904	1	admin	login	2026-10-29 08:18:57.80294+00
905	1	admin	login	2026-10-29 08:19:58.653849+00
906	1	admin	login	2026-10-29 08:20:59.514954+00
907	1	admin	login	2026-10-29 08:22:01.321854+00
908	1	admin	login	2026-10-29 08:23:02.220361+00
909	1	admin	login	2026-10-29 08:24:03.071132+00
910	1	admin	login	2026-10-29 08:25:04.120207+00
911	1	admin	login	2026-10-29 08:26:05.014129+00
912	1	admin	login	2026-10-29 08:27:05.908116+00
913	1	admin	login	2026-10-29 08:28:06.744211+00
914	1	admin	login	2026-10-29 08:29:07.593352+00
915	1	admin	login	2026-10-29 08:30:08.962755+00
916	1	admin	login	2026-10-29 08:31:09.72928+00
917	1	admin	login	2026-10-29 08:32:10.509359+00
918	1	admin	login	2026-10-29 08:33:11.386251+00
919	1	admin	login	2026-10-29 08:34:12.191138+00
920	1	admin	login	2026-10-29 08:35:13.006212+00
921	1	admin	login	2026-10-29 08:36:14.301709+00
922	1	admin	login	2026-10-29 08:37:15.151501+00
923	1	admin	login	2026-10-29 08:38:15.967085+00
924	1	admin	login	2026-10-29 08:39:16.78738+00
925	1	admin	login	2026-10-29 08:40:18.209301+00
1629	1	admin	login	2026-10-29 20:34:25.778805+00
1636	1	admin	login	2026-10-29 20:41:31.555699+00
1639	1	admin	login	2026-10-29 20:44:34.18394+00
1641	1	admin	login	2026-10-29 20:46:35.783888+00
1642	1	admin	login	2026-10-29 20:47:36.626281+00
1650	1	admin	login	2026-10-29 20:55:43.537641+00
1654	1	admin	login	2026-10-29 20:59:46.761529+00
1655	1	admin	login	2026-10-29 21:00:47.59317+00
1661	1	admin	login	2026-10-29 21:06:52.56086+00
1662	1	admin	login	2026-10-29 21:07:53.372864+00
1666	1	admin	login	2026-10-29 21:11:56.703321+00
1680	1	admin	login	2026-10-29 21:26:08.483809+00
1683	1	admin	login	2026-10-29 21:29:11.094429+00
1690	1	admin	login	2026-10-29 21:36:16.883716+00
1695	1	admin	login	2026-10-29 21:41:21.360316+00
1707	1	admin	login	2026-10-29 21:53:31.419645+00
1710	1	admin	login	2026-10-29 21:56:34.007732+00
1717	1	admin	login	2026-10-29 22:03:39.808246+00
1721	1	admin	login	2026-10-29 22:07:43.328271+00
1724	1	admin	login	2026-10-29 22:10:45.702848+00
1731	1	admin	login	2026-10-29 22:17:51.538538+00
1732	1	admin	login	2026-10-29 22:18:52.4102+00
1735	1	admin	login	2026-10-29 22:21:54.98193+00
1738	1	admin	login	2026-10-29 22:24:57.511536+00
1741	1	admin	login	2026-10-29 22:27:59.96709+00
1744	1	admin	login	2026-10-29 22:31:02.48454+00
1745	1	admin	login	2026-10-29 22:32:03.269885+00
1748	1	admin	login	2026-10-29 22:35:05.660203+00
1751	1	admin	login	2026-10-29 22:38:08.023357+00
1752	1	admin	login	2026-10-29 22:39:08.818469+00
1757	1	admin	login	2026-10-29 22:44:12.935026+00
1759	1	admin	login	2026-10-29 22:46:14.564281+00
1778	1	admin	login	2026-10-29 23:05:30.655248+00
1780	1	admin	login	2026-10-29 23:07:32.384933+00
1787	1	admin	login	2026-10-29 23:14:38.409418+00
1791	1	admin	login	2026-10-29 23:18:41.707977+00
1794	1	admin	login	2026-10-29 23:21:44.332777+00
1796	1	admin	login	2026-10-29 23:23:46.059178+00
1799	1	admin	login	2026-10-29 23:26:48.595926+00
1800	1	admin	login	2026-10-29 23:27:49.384481+00
1804	1	admin	login	2026-10-29 23:31:52.720334+00
1813	1	admin	login	2026-10-29 23:40:59.992827+00
1818	1	admin	login	2026-10-29 23:46:04.160428+00
1821	1	admin	login	2026-10-29 23:49:06.608281+00
1823	1	admin	login	2026-10-29 23:51:08.179405+00
1830	1	admin	login	2026-10-29 23:58:14.06268+00
1834	1	admin	login	2026-10-30 00:02:17.528297+00
1836	1	admin	login	2026-10-30 00:04:19.091704+00
3280	1	admin	login	2026-10-31 00:28:46.516969+00
3287	1	admin	login	2026-10-31 00:35:52.448151+00
3288	1	admin	login	2026-10-31 00:36:53.25879+00
3292	1	admin	login	2026-10-31 00:40:56.622437+00
3297	1	admin	login	2026-10-31 00:46:00.688544+00
3299	1	admin	login	2026-10-31 00:48:02.370749+00
3304	1	admin	login	2026-10-31 00:53:06.592837+00
3309	1	admin	login	2026-10-31 00:58:10.76721+00
3310	1	admin	login	2026-10-31 00:59:11.564151+00
3315	1	admin	login	2026-10-31 01:04:15.745483+00
3319	1	admin	login	2026-10-31 01:08:19.108666+00
3322	1	admin	login	2026-10-31 01:11:21.632381+00
3325	1	admin	login	2026-10-31 01:14:24.082447+00
3330	1	admin	login	2026-10-31 01:19:28.199751+00
3343	1	admin	login	2026-10-31 01:32:39.335585+00
3347	1	admin	login	2026-10-31 01:36:42.611889+00
3354	1	admin	login	2026-10-31 01:43:48.22182+00
3363	1	admin	login	2026-10-31 01:52:55.815117+00
3370	1	admin	login	2026-10-31 02:00:01.829871+00
3373	1	admin	login	2026-10-31 02:03:04.369941+00
3374	1	admin	login	2026-10-31 02:04:05.347136+00
3377	1	admin	login	2026-10-31 02:07:07.78873+00
3383	1	admin	login	2026-10-31 02:13:12.772803+00
3393	1	admin	login	2026-10-31 02:23:21.157838+00
3396	1	admin	login	2026-10-31 02:26:23.64279+00
3398	1	admin	login	2026-10-31 02:28:25.373186+00
3401	1	admin	login	2026-10-31 02:31:27.888464+00
3404	1	admin	login	2026-10-31 02:34:30.403138+00
3410	1	admin	login	2026-10-31 02:40:35.615792+00
3413	1	admin	login	2026-10-31 02:43:38.117671+00
3418	1	admin	login	2026-10-31 02:48:42.36175+00
3425	1	admin	login	2026-10-31 02:55:47.962288+00
3430	1	admin	login	2026-10-31 03:00:52.150306+00
3435	1	admin	login	2026-10-31 03:05:56.314168+00
3449	1	admin	login	2026-10-31 03:20:08.453239+00
3450	1	admin	login	2026-10-31 03:21:09.298722+00
3451	1	admin	login	2026-10-31 03:22:10.153375+00
3458	1	admin	login	2026-10-31 03:29:15.860257+00
3459	1	admin	login	2026-10-31 03:30:16.629435+00
3461	1	admin	login	2026-10-31 03:32:18.322457+00
3463	1	admin	login	2026-10-31 03:34:19.959482+00
3468	1	admin	login	2026-10-31 03:39:24.209022+00
3470	1	admin	login	2026-10-31 03:41:25.919331+00
3471	1	admin	login	2026-10-31 03:42:26.71507+00
3474	1	admin	login	2026-10-31 03:45:29.295172+00
3476	1	admin	login	2026-10-31 03:47:31.102074+00
3477	1	admin	login	2026-10-31 03:48:31.907824+00
3479	1	admin	login	2026-10-31 03:50:33.553504+00
3488	1	admin	login	2026-10-31 03:59:40.968409+00
3495	1	admin	login	2026-10-31 04:06:47.025+00
3511	1	admin	login	2026-10-31 04:23:00.285908+00
3513	1	admin	login	2026-10-31 04:25:02.012684+00
3524	1	admin	login	2026-10-31 04:36:11.211846+00
3525	1	admin	login	2026-10-31 04:37:12.05038+00
3529	1	admin	login	2026-10-31 04:41:15.371822+00
3541	1	admin	login	2026-10-31 04:53:25.45746+00
3543	1	admin	login	2026-10-31 04:55:27.053087+00
3552	1	admin	login	2026-10-31 05:04:34.684331+00
3558	1	admin	login	2026-10-31 05:10:39.695413+00
3561	1	admin	login	2026-10-31 05:13:42.131886+00
3571	1	admin	login	2026-10-31 05:23:50.596418+00
3575	1	admin	login	2026-10-31 05:27:53.88152+00
3592	1	admin	login	2026-10-31 05:45:08.261636+00
3593	1	admin	login	2026-10-31 05:46:09.06119+00
3594	1	admin	login	2026-10-31 05:47:09.951547+00
3596	1	admin	login	2026-10-31 05:49:11.618696+00
3606	1	admin	login	2026-10-31 05:59:19.88449+00
3611	1	admin	login	2026-10-31 06:04:24.190953+00
3621	1	admin	login	2026-10-31 06:14:32.38116+00
3627	1	admin	login	2026-10-31 06:20:37.453048+00
3630	1	admin	login	2026-10-31 06:23:39.939276+00
926	1	admin	login	2026-10-29 08:41:19.087475+00
927	1	admin	login	2026-10-29 08:42:19.97639+00
932	1	admin	login	2026-10-29 08:47:24.839558+00
937	1	admin	login	2026-10-29 08:52:30.180594+00
1837	1	admin	login	2026-10-30 00:05:19.89857+00
1840	1	admin	login	2026-10-30 00:08:22.376665+00
1852	1	admin	login	2026-10-30 00:20:32.315703+00
1854	1	admin	login	2026-10-30 00:22:34.082843+00
1871	1	admin	login	2026-10-30 00:39:48.292769+00
1877	1	admin	login	2026-10-30 00:45:53.31721+00
1882	1	admin	login	2026-10-30 00:50:57.512684+00
1887	1	admin	login	2026-10-30 00:56:01.821988+00
1888	1	admin	login	2026-10-30 00:57:02.63544+00
1890	1	admin	login	2026-10-30 00:59:04.215811+00
1893	1	admin	login	2026-10-30 01:02:06.762689+00
1901	1	admin	login	2026-10-30 01:10:13.486672+00
1903	1	admin	login	2026-10-30 01:12:15.201985+00
1904	1	admin	login	2026-10-30 01:13:16.072193+00
1913	1	admin	login	2026-10-30 01:22:23.773443+00
1924	1	admin	login	2026-10-30 01:33:32.996641+00
1929	1	admin	login	2026-10-30 01:38:37.156031+00
1934	1	admin	login	2026-10-30 01:43:41.459105+00
1943	1	admin	login	2026-10-30 01:52:49.112541+00
1948	1	admin	login	2026-10-30 01:57:53.246046+00
1951	1	admin	login	2026-10-30 02:00:55.761502+00
1973	1	admin	login	2026-10-30 02:23:14.515874+00
1982	1	admin	login	2026-10-30 02:32:22.310634+00
1988	1	admin	login	2026-10-30 02:38:27.665712+00
1995	1	admin	login	2026-10-30 02:45:33.394126+00
1997	1	admin	login	2026-10-30 02:47:35.058546+00
1999	1	admin	login	2026-10-30 02:49:36.74718+00
2004	1	admin	login	2026-10-30 02:54:40.682431+00
2007	1	admin	login	2026-10-30 02:57:43.122988+00
2010	1	admin	login	2026-10-30 03:00:45.570216+00
2012	1	admin	login	2026-10-30 03:02:47.229153+00
2021	1	admin	login	2026-10-30 03:11:54.853388+00
2026	1	admin	login	2026-10-30 03:16:59.022187+00
2027	1	admin	login	2026-10-30 03:17:59.815747+00
2032	1	admin	login	2026-10-30 03:23:04.087327+00
2037	1	admin	login	2026-10-30 03:28:08.269838+00
2057	1	admin	login	2026-10-30 03:48:24.993401+00
2066	1	admin	login	2026-10-30 03:57:32.853995+00
2068	1	admin	login	2026-10-30 03:59:34.487326+00
3282	1	admin	login	2026-10-31 00:30:48.172196+00
3290	1	admin	login	2026-10-31 00:38:54.94698+00
3291	1	admin	login	2026-10-31 00:39:55.840432+00
3293	1	admin	login	2026-10-31 00:41:57.453251+00
3294	1	admin	login	2026-10-31 00:42:58.280909+00
3303	1	admin	login	2026-10-31 00:52:05.791166+00
3305	1	admin	login	2026-10-31 00:54:07.505493+00
3307	1	admin	login	2026-10-31 00:56:09.133882+00
3316	1	admin	login	2026-10-31 01:05:16.564947+00
3332	1	admin	login	2026-10-31 01:21:29.949616+00
3335	1	admin	login	2026-10-31 01:24:32.329121+00
3336	1	admin	login	2026-10-31 01:25:33.196132+00
3338	1	admin	login	2026-10-31 01:27:34.977358+00
3341	1	admin	login	2026-10-31 01:30:37.497969+00
3351	1	admin	login	2026-10-31 01:40:45.740047+00
3352	1	admin	login	2026-10-31 01:41:46.567043+00
3355	1	admin	login	2026-10-31 01:44:49.005192+00
3356	1	admin	login	2026-10-31 01:45:49.785982+00
3387	1	admin	login	2026-10-31 02:17:16.31768+00
3389	1	admin	login	2026-10-31 02:19:17.91108+00
3390	1	admin	login	2026-10-31 02:20:18.697392+00
3391	1	admin	login	2026-10-31 02:21:19.562051+00
3400	1	admin	login	2026-10-31 02:30:27.046505+00
3402	1	admin	login	2026-10-31 02:32:28.790068+00
3406	1	admin	login	2026-10-31 02:36:32.122774+00
3424	1	admin	login	2026-10-31 02:54:47.068955+00
3426	1	admin	login	2026-10-31 02:56:48.797522+00
3434	1	admin	login	2026-10-31 03:04:55.500035+00
3444	1	admin	login	2026-10-31 03:15:04.205066+00
3446	1	admin	login	2026-10-31 03:17:05.946297+00
3464	1	admin	login	2026-10-31 03:35:20.784768+00
3469	1	admin	login	2026-10-31 03:40:25.083989+00
3473	1	admin	login	2026-10-31 03:44:28.479409+00
3483	1	admin	login	2026-10-31 03:54:36.996939+00
3490	1	admin	login	2026-10-31 04:01:42.660924+00
3499	1	admin	login	2026-10-31 04:10:50.367542+00
3502	1	admin	login	2026-10-31 04:13:52.85175+00
3503	1	admin	login	2026-10-31 04:14:53.695977+00
3505	1	admin	login	2026-10-31 04:16:55.339875+00
3507	1	admin	login	2026-10-31 04:18:56.965709+00
3522	1	admin	login	2026-10-31 04:34:09.518832+00
3532	1	admin	login	2026-10-31 04:44:17.889065+00
3534	1	admin	login	2026-10-31 04:46:19.47454+00
3537	1	admin	login	2026-10-31 04:49:21.968666+00
3544	1	admin	login	2026-10-31 04:56:27.863274+00
3554	1	admin	login	2026-10-31 05:06:36.379795+00
3560	1	admin	login	2026-10-31 05:12:41.33989+00
3562	1	admin	login	2026-10-31 05:14:43.06496+00
3564	1	admin	login	2026-10-31 05:16:44.783095+00
3569	1	admin	login	2026-10-31 05:21:48.917841+00
3581	1	admin	login	2026-10-31 05:33:58.917315+00
3586	1	admin	login	2026-10-31 05:39:03.082884+00
3598	1	admin	login	2026-10-31 05:51:13.219379+00
3605	1	admin	login	2026-10-31 05:58:18.971853+00
3609	1	admin	login	2026-10-31 06:02:22.516368+00
3612	1	admin	login	2026-10-31 06:05:25.04976+00
3614	1	admin	login	2026-10-31 06:07:26.64102+00
3616	1	admin	login	2026-10-31 06:09:28.291179+00
3618	1	admin	login	2026-10-31 06:11:29.941183+00
3619	1	admin	login	2026-10-31 06:12:30.730744+00
3622	1	admin	login	2026-10-31 06:15:33.176178+00
3628	1	admin	login	2026-10-31 06:21:38.321644+00
3634	1	admin	login	2026-10-31 06:27:43.279418+00
3638	1	admin	login	2026-10-31 06:31:46.561745+00
3645	1	admin	login	2026-10-31 06:38:52.449349+00
3654	1	admin	login	2026-10-31 06:47:59.857434+00
4089	1	admin	login	2026-10-31 14:08:08.673723+00
4096	1	admin	login	2026-10-31 14:15:14.678614+00
4104	1	admin	login	2026-10-31 14:23:22.119122+00
4114	1	admin	login	2026-10-31 14:33:30.980149+00
4123	1	admin	login	2026-10-31 14:42:38.404875+00
4136	1	admin	login	2026-10-31 14:55:49.770105+00
4137	1	admin	login	2026-10-31 14:56:50.584878+00
4138	1	admin	login	2026-10-31 14:57:51.412185+00
4150	1	admin	login	2026-10-31 15:10:01.353308+00
4156	1	admin	login	2026-10-31 15:16:06.260332+00
4160	1	admin	login	2026-10-31 15:20:09.699633+00
928	1	admin	login	2026-10-29 08:43:20.87477+00
933	1	admin	login	2026-10-29 08:48:26.282065+00
1838	1	admin	login	2026-10-30 00:06:20.708012+00
1839	1	admin	login	2026-10-30 00:07:21.564787+00
1843	1	admin	login	2026-10-30 00:11:24.79214+00
1846	1	admin	login	2026-10-30 00:14:27.3184+00
1850	1	admin	login	2026-10-30 00:18:30.643843+00
1855	1	admin	login	2026-10-30 00:23:34.945687+00
1856	1	admin	login	2026-10-30 00:24:35.744285+00
1859	1	admin	login	2026-10-30 00:27:38.100095+00
1861	1	admin	login	2026-10-30 00:29:39.841892+00
1865	1	admin	login	2026-10-30 00:33:43.139151+00
1867	1	admin	login	2026-10-30 00:35:44.776007+00
1873	1	admin	login	2026-10-30 00:41:49.943178+00
1879	1	admin	login	2026-10-30 00:47:55.063482+00
1891	1	admin	login	2026-10-30 01:00:05.035709+00
1895	1	admin	login	2026-10-30 01:04:08.39607+00
1897	1	admin	login	2026-10-30 01:06:10.062307+00
1900	1	admin	login	2026-10-30 01:09:12.643498+00
1905	1	admin	login	2026-10-30 01:14:16.913727+00
1907	1	admin	login	2026-10-30 01:16:18.794323+00
1915	1	admin	login	2026-10-30 01:24:25.447634+00
1918	1	admin	login	2026-10-30 01:27:27.96573+00
1921	1	admin	login	2026-10-30 01:30:30.470415+00
1925	1	admin	login	2026-10-30 01:34:33.852954+00
1926	1	admin	login	2026-10-30 01:35:34.701053+00
1930	1	admin	login	2026-10-30 01:39:38.005512+00
1932	1	admin	login	2026-10-30 01:41:39.634486+00
1941	1	admin	login	2026-10-30 01:50:47.396454+00
1944	1	admin	login	2026-10-30 01:53:50.055462+00
1945	1	admin	login	2026-10-30 01:54:50.872022+00
1952	1	admin	login	2026-10-30 02:01:56.617577+00
1956	1	admin	login	2026-10-30 02:05:59.982621+00
1958	1	admin	login	2026-10-30 02:08:01.822006+00
1961	1	admin	login	2026-10-30 02:11:04.444137+00
1965	1	admin	login	2026-10-30 02:15:07.854303+00
1968	1	admin	login	2026-10-30 02:18:10.251296+00
1977	1	admin	login	2026-10-30 02:27:18.063224+00
1993	1	admin	login	2026-10-30 02:43:31.726796+00
1998	1	admin	login	2026-10-30 02:48:35.842996+00
2000	1	admin	login	2026-10-30 02:50:37.546786+00
2006	1	admin	login	2026-10-30 02:56:42.25628+00
2009	1	admin	login	2026-10-30 02:59:44.74088+00
2011	1	admin	login	2026-10-30 03:01:46.374096+00
2014	1	admin	login	2026-10-30 03:04:48.915007+00
2016	1	admin	login	2026-10-30 03:06:50.519022+00
2018	1	admin	login	2026-10-30 03:08:52.145364+00
2029	1	admin	login	2026-10-30 03:20:01.546499+00
2031	1	admin	login	2026-10-30 03:22:03.203779+00
2033	1	admin	login	2026-10-30 03:24:04.889883+00
2034	1	admin	login	2026-10-30 03:25:05.709894+00
2035	1	admin	login	2026-10-30 03:26:06.561175+00
2047	1	admin	login	2026-10-30 03:38:16.678591+00
2048	1	admin	login	2026-10-30 03:39:17.525459+00
2054	1	admin	login	2026-10-30 03:45:22.471328+00
2060	1	admin	login	2026-10-30 03:51:27.611679+00
2067	1	admin	login	2026-10-30 03:58:33.651836+00
2069	1	admin	login	2026-10-30 04:00:35.35862+00
2071	1	admin	login	2026-10-30 04:02:37.038444+00
3285	1	admin	login	2026-10-31 00:33:50.749739+00
3301	1	admin	login	2026-10-31 00:50:04.12602+00
3311	1	admin	login	2026-10-31 01:00:12.432723+00
3314	1	admin	login	2026-10-31 01:03:14.961308+00
3321	1	admin	login	2026-10-31 01:10:20.796277+00
3328	1	admin	login	2026-10-31 01:17:26.50418+00
3334	1	admin	login	2026-10-31 01:23:31.509123+00
3337	1	admin	login	2026-10-31 01:26:34.146069+00
3339	1	admin	login	2026-10-31 01:28:35.832061+00
3349	1	admin	login	2026-10-31 01:38:44.176341+00
3350	1	admin	login	2026-10-31 01:39:44.925658+00
3353	1	admin	login	2026-10-31 01:42:47.398663+00
3358	1	admin	login	2026-10-31 01:47:51.395061+00
3365	1	admin	login	2026-10-31 01:54:57.480186+00
3369	1	admin	login	2026-10-31 01:59:00.841513+00
3375	1	admin	login	2026-10-31 02:05:06.156786+00
3376	1	admin	login	2026-10-31 02:06:06.916992+00
3382	1	admin	login	2026-10-31 02:12:11.86433+00
3388	1	admin	login	2026-10-31 02:18:17.112159+00
3395	1	admin	login	2026-10-31 02:25:22.817216+00
3408	1	admin	login	2026-10-31 02:38:33.914406+00
3412	1	admin	login	2026-10-31 02:42:37.290037+00
3416	1	admin	login	2026-10-31 02:46:40.643299+00
3423	1	admin	login	2026-10-31 02:53:46.302502+00
3427	1	admin	login	2026-10-31 02:57:49.589457+00
3431	1	admin	login	2026-10-31 03:01:52.956703+00
3436	1	admin	login	2026-10-31 03:06:57.234+00
3445	1	admin	login	2026-10-31 03:16:05.081887+00
3453	1	admin	login	2026-10-31 03:24:11.802254+00
3456	1	admin	login	2026-10-31 03:27:14.246441+00
3465	1	admin	login	2026-10-31 03:36:21.70416+00
3467	1	admin	login	2026-10-31 03:38:23.38654+00
3478	1	admin	login	2026-10-31 03:49:32.747312+00
3484	1	admin	login	2026-10-31 03:55:37.78088+00
3492	1	admin	login	2026-10-31 04:03:44.359638+00
3496	1	admin	login	2026-10-31 04:07:47.904094+00
3498	1	admin	login	2026-10-31 04:09:49.580769+00
3500	1	admin	login	2026-10-31 04:11:51.149061+00
3501	1	admin	login	2026-10-31 04:12:52.048188+00
3504	1	admin	login	2026-10-31 04:15:54.505168+00
3509	1	admin	login	2026-10-31 04:20:58.646348+00
3514	1	admin	login	2026-10-31 04:26:02.895415+00
3516	1	admin	login	2026-10-31 04:28:04.524355+00
3517	1	admin	login	2026-10-31 04:29:05.33941+00
3518	1	admin	login	2026-10-31 04:30:06.226965+00
3519	1	admin	login	2026-10-31 04:31:07.052784+00
3523	1	admin	login	2026-10-31 04:35:10.415952+00
3533	1	admin	login	2026-10-31 04:45:18.713774+00
3536	1	admin	login	2026-10-31 04:48:21.157549+00
3542	1	admin	login	2026-10-31 04:54:26.2389+00
3545	1	admin	login	2026-10-31 04:57:28.696167+00
3550	1	admin	login	2026-10-31 05:02:32.825011+00
3555	1	admin	login	2026-10-31 05:07:37.203856+00
3556	1	admin	login	2026-10-31 05:08:38.011987+00
3557	1	admin	login	2026-10-31 05:09:38.836651+00
3559	1	admin	login	2026-10-31 05:11:40.512587+00
3563	1	admin	login	2026-10-31 05:15:43.881256+00
3576	1	admin	login	2026-10-31 05:28:54.661562+00
3577	1	admin	login	2026-10-31 05:29:55.553724+00
3578	1	admin	login	2026-10-31 05:30:56.464517+00
3582	1	admin	login	2026-10-31 05:34:59.747975+00
929	1	admin	login	2026-10-29 08:44:22.302595+00
934	1	admin	login	2026-10-29 08:49:27.121658+00
936	1	admin	login	2026-10-29 08:51:29.024136+00
1841	1	admin	login	2026-10-30 00:09:23.14712+00
1844	1	admin	login	2026-10-30 00:12:25.635633+00
3289	1	admin	login	2026-10-31 00:37:54.091453+00
3295	1	admin	login	2026-10-31 00:43:59.091179+00
3298	1	admin	login	2026-10-31 00:47:01.54496+00
3300	1	admin	login	2026-10-31 00:49:03.258119+00
3302	1	admin	login	2026-10-31 00:51:04.90123+00
3308	1	admin	login	2026-10-31 00:57:09.950276+00
3313	1	admin	login	2026-10-31 01:02:14.135073+00
3317	1	admin	login	2026-10-31 01:06:17.327947+00
3323	1	admin	login	2026-10-31 01:12:22.441191+00
3329	1	admin	login	2026-10-31 01:18:27.360269+00
3340	1	admin	login	2026-10-31 01:29:36.637966+00
3344	1	admin	login	2026-10-31 01:33:40.155319+00
3360	1	admin	login	2026-10-31 01:49:53.283662+00
3366	1	admin	login	2026-10-31 01:55:58.255054+00
3368	1	admin	login	2026-10-31 01:58:00.062388+00
3371	1	admin	login	2026-10-31 02:01:02.807267+00
3378	1	admin	login	2026-10-31 02:08:08.590531+00
3379	1	admin	login	2026-10-31 02:09:09.414797+00
3380	1	admin	login	2026-10-31 02:10:10.184957+00
3384	1	admin	login	2026-10-31 02:14:13.624981+00
3386	1	admin	login	2026-10-31 02:16:15.446227+00
3397	1	admin	login	2026-10-31 02:27:24.455111+00
3399	1	admin	login	2026-10-31 02:29:26.205948+00
3407	1	admin	login	2026-10-31 02:37:32.965061+00
3411	1	admin	login	2026-10-31 02:41:36.432575+00
3415	1	admin	login	2026-10-31 02:45:39.759108+00
3417	1	admin	login	2026-10-31 02:47:41.474777+00
3419	1	admin	login	2026-10-31 02:49:43.176223+00
3420	1	admin	login	2026-10-31 02:50:43.945535+00
3422	1	admin	login	2026-10-31 02:52:45.521736+00
3429	1	admin	login	2026-10-31 02:59:51.240006+00
3433	1	admin	login	2026-10-31 03:03:54.697608+00
3438	1	admin	login	2026-10-31 03:08:58.943575+00
3439	1	admin	login	2026-10-31 03:09:59.806597+00
3442	1	admin	login	2026-10-31 03:13:02.550503+00
3443	1	admin	login	2026-10-31 03:14:03.430712+00
3452	1	admin	login	2026-10-31 03:23:10.972645+00
3454	1	admin	login	2026-10-31 03:25:12.615711+00
3455	1	admin	login	2026-10-31 03:26:13.42206+00
3462	1	admin	login	2026-10-31 03:33:19.100389+00
3466	1	admin	login	2026-10-31 03:37:22.490145+00
3472	1	admin	login	2026-10-31 03:43:27.583816+00
3480	1	admin	login	2026-10-31 03:51:34.460096+00
3486	1	admin	login	2026-10-31 03:57:39.371948+00
3491	1	admin	login	2026-10-31 04:02:43.572082+00
3493	1	admin	login	2026-10-31 04:04:45.209479+00
3497	1	admin	login	2026-10-31 04:08:48.753759+00
3506	1	admin	login	2026-10-31 04:17:56.138518+00
3508	1	admin	login	2026-10-31 04:19:57.811778+00
3526	1	admin	login	2026-10-31 04:38:12.960545+00
3527	1	admin	login	2026-10-31 04:39:13.822607+00
3528	1	admin	login	2026-10-31 04:40:14.586435+00
3540	1	admin	login	2026-10-31 04:52:24.572325+00
3546	1	admin	login	2026-10-31 04:58:29.558662+00
3547	1	admin	login	2026-10-31 04:59:30.363172+00
3548	1	admin	login	2026-10-31 05:00:31.157815+00
3551	1	admin	login	2026-10-31 05:03:33.741349+00
3553	1	admin	login	2026-10-31 05:05:35.511587+00
3566	1	admin	login	2026-10-31 05:18:46.431129+00
3567	1	admin	login	2026-10-31 05:19:47.256102+00
3584	1	admin	login	2026-10-31 05:37:01.453291+00
3587	1	admin	login	2026-10-31 05:40:03.952899+00
3589	1	admin	login	2026-10-31 05:42:05.691077+00
3590	1	admin	login	2026-10-31 05:43:06.663178+00
3595	1	admin	login	2026-10-31 05:48:10.787871+00
3599	1	admin	login	2026-10-31 05:52:13.995831+00
3608	1	admin	login	2026-10-31 06:01:21.582386+00
3613	1	admin	login	2026-10-31 06:06:25.816325+00
3615	1	admin	login	2026-10-31 06:08:27.455808+00
3623	1	admin	login	2026-10-31 06:16:34.030869+00
3631	1	admin	login	2026-10-31 06:24:40.779666+00
3635	1	admin	login	2026-10-31 06:28:44.081085+00
3637	1	admin	login	2026-10-31 06:30:45.731166+00
3639	1	admin	login	2026-10-31 06:32:47.363426+00
3640	1	admin	login	2026-10-31 06:33:48.19451+00
3642	1	admin	login	2026-10-31 06:35:49.870431+00
3643	1	admin	login	2026-10-31 06:36:50.752241+00
3650	1	admin	login	2026-10-31 06:43:56.643168+00
3655	1	admin	login	2026-10-31 06:49:00.65972+00
4151	1	admin	login	2026-10-31 15:11:02.169346+00
4155	1	admin	login	2026-10-31 15:15:05.366169+00
4163	1	admin	login	2026-10-31 15:23:12.247152+00
4165	1	admin	login	2026-10-31 15:25:13.915702+00
4177	1	admin	login	2026-10-31 15:37:23.925495+00
4186	1	admin	login	2026-10-31 15:46:31.264794+00
4196	1	admin	login	2026-10-31 15:56:39.644585+00
4205	1	admin	login	2026-10-31 16:05:47.089849+00
4207	1	admin	login	2026-10-31 16:07:48.778853+00
4239	1	admin	login	2026-10-31 16:40:15.88372+00
4247	1	admin	login	2026-10-31 16:48:22.723205+00
4254	1	admin	login	2026-10-31 16:55:28.674127+00
4268	1	admin	login	2026-10-31 17:09:40.493716+00
4279	1	admin	login	2026-10-31 17:20:49.690516+00
4287	1	admin	login	2026-10-31 17:28:56.77973+00
4305	1	admin	login	2026-10-31 17:47:12.066753+00
4306	1	admin	login	2026-10-31 17:48:12.898117+00
4310	1	admin	login	2026-10-31 17:52:16.064079+00
4314	1	admin	login	2026-10-31 17:56:19.447476+00
4316	1	admin	login	2026-10-31 17:58:21.039856+00
4320	1	admin	login	2026-10-31 18:02:24.480833+00
4325	1	admin	login	2026-10-31 18:07:28.629013+00
4328	1	admin	login	2026-10-31 18:10:31.36349+00
4335	1	admin	login	2026-10-31 18:17:38.097705+00
4342	1	admin	login	2026-10-31 18:24:44.018742+00
4345	1	admin	login	2026-10-31 18:27:46.566066+00
4350	1	admin	login	2026-10-31 18:32:50.699962+00
4351	1	admin	login	2026-10-31 18:33:51.486408+00
4352	1	admin	login	2026-10-31 18:34:52.412294+00
4477	1	admin	login	2026-11-01 11:00:17.767567+00
4488	1	admin	login	2026-11-01 11:11:22.834816+00
4489	1	admin	login	2026-11-01 11:12:23.213079+00
4504	1	admin	login	2026-11-01 11:27:29.284573+00
4509	1	admin	login	2026-11-01 11:32:31.346214+00
4512	1	admin	login	2026-11-01 11:35:32.458593+00
4513	1	admin	login	2026-11-01 11:36:32.888459+00
930	1	admin	login	2026-10-29 08:45:23.161158+00
931	1	admin	login	2026-10-29 08:46:24.045263+00
935	1	admin	login	2026-10-29 08:50:27.901147+00
938	1	admin	login	2026-10-29 08:53:31.029898+00
939	1	admin	login	2026-10-29 08:54:31.837539+00
940	1	admin	login	2026-10-29 08:55:32.925203+00
941	1	admin	login	2026-10-29 08:56:34.067371+00
942	1	admin	login	2026-10-29 08:57:34.902883+00
943	1	admin	login	2026-10-29 08:58:35.724988+00
944	1	admin	login	2026-10-29 08:59:36.537425+00
945	1	admin	login	2026-10-29 09:00:37.77661+00
946	1	admin	login	2026-10-29 09:01:38.657046+00
947	1	admin	login	2026-10-29 09:02:39.490495+00
948	1	admin	login	2026-10-29 09:03:40.343538+00
949	1	admin	login	2026-10-29 09:04:41.679734+00
950	1	admin	login	2026-10-29 09:05:42.577733+00
951	1	admin	login	2026-10-29 09:06:43.382268+00
952	1	admin	login	2026-10-29 09:07:44.245704+00
953	1	admin	login	2026-10-29 09:08:45.593468+00
954	1	admin	login	2026-10-29 09:09:46.435628+00
955	1	admin	login	2026-10-29 09:10:47.32698+00
956	1	admin	login	2026-10-29 09:11:48.124653+00
957	1	admin	login	2026-10-29 09:12:48.930834+00
958	1	admin	login	2026-10-29 09:13:49.775528+00
959	1	admin	login	2026-10-29 09:14:50.581457+00
960	1	admin	login	2026-10-29 09:15:51.360833+00
961	1	admin	login	2026-10-29 09:16:52.156159+00
962	1	admin	login	2026-10-29 09:17:53.109937+00
963	1	admin	login	2026-10-29 09:18:53.957766+00
964	1	admin	login	2026-10-29 09:19:54.753165+00
965	1	admin	login	2026-10-29 09:20:55.560343+00
966	1	admin	login	2026-10-29 09:21:56.365893+00
967	1	admin	login	2026-10-29 09:22:57.260179+00
968	1	admin	login	2026-10-29 09:23:58.085076+00
969	1	admin	login	2026-10-29 09:24:58.975462+00
970	1	admin	login	2026-10-29 09:25:59.814139+00
971	1	admin	login	2026-10-29 09:27:00.683888+00
972	1	admin	login	2026-10-29 09:28:01.501401+00
973	1	admin	login	2026-10-29 09:29:02.37844+00
974	1	admin	login	2026-10-29 09:30:03.229355+00
975	1	admin	login	2026-10-29 09:31:04.029135+00
976	1	admin	login	2026-10-29 09:32:04.803615+00
977	1	admin	login	2026-10-29 09:33:05.591844+00
978	1	admin	login	2026-10-29 09:34:06.398055+00
979	1	admin	login	2026-10-29 09:35:07.261092+00
980	1	admin	login	2026-10-29 09:36:08.03815+00
981	1	admin	login	2026-10-29 09:37:08.851993+00
982	1	admin	login	2026-10-29 09:38:09.76185+00
983	1	admin	login	2026-10-29 09:39:10.606274+00
984	1	admin	login	2026-10-29 09:40:11.431109+00
985	1	admin	login	2026-10-29 09:41:12.274997+00
986	1	admin	login	2026-10-29 09:42:13.051141+00
987	1	admin	login	2026-10-29 09:43:13.934876+00
988	1	admin	login	2026-10-29 09:44:14.699173+00
989	1	admin	login	2026-10-29 09:45:15.538129+00
990	1	admin	login	2026-10-29 09:46:16.375828+00
991	1	admin	login	2026-10-29 09:47:17.209566+00
992	1	admin	login	2026-10-29 09:48:18.033732+00
993	1	admin	login	2026-10-29 09:49:18.820486+00
994	1	admin	login	2026-10-29 09:50:19.626138+00
995	1	admin	login	2026-10-29 09:51:20.459033+00
996	1	admin	login	2026-10-29 09:52:21.275153+00
997	1	admin	login	2026-10-29 09:53:22.08209+00
998	1	admin	login	2026-10-29 09:54:22.898015+00
999	1	admin	login	2026-10-29 09:55:23.817446+00
1000	1	admin	login	2026-10-29 09:56:24.686757+00
1001	1	admin	login	2026-10-29 09:57:25.469113+00
1002	1	admin	login	2026-10-29 09:58:26.36688+00
1003	1	admin	login	2026-10-29 09:59:27.22428+00
1004	1	admin	login	2026-10-29 10:00:28.142565+00
1005	1	admin	login	2026-10-29 10:01:29.053009+00
1006	1	admin	login	2026-10-29 10:02:29.919711+00
1007	1	admin	login	2026-10-29 10:03:30.721003+00
1008	1	admin	login	2026-10-29 10:04:31.606708+00
1009	1	admin	login	2026-10-29 10:05:32.478134+00
1010	1	admin	login	2026-10-29 10:06:33.302399+00
1011	1	admin	login	2026-10-29 10:07:34.07929+00
1012	1	admin	login	2026-10-29 10:08:34.926288+00
1013	1	admin	login	2026-10-29 10:09:35.713738+00
1014	1	admin	login	2026-10-29 10:10:36.510596+00
1015	1	admin	login	2026-10-29 10:11:37.332258+00
1016	1	admin	login	2026-10-29 10:12:38.216739+00
1017	1	admin	login	2026-10-29 10:13:39.113527+00
1018	1	admin	login	2026-10-29 10:14:39.937661+00
1019	1	admin	login	2026-10-29 10:15:40.762177+00
1020	1	admin	login	2026-10-29 10:16:41.586169+00
1021	1	admin	login	2026-10-29 10:17:42.394357+00
1022	1	admin	login	2026-10-29 10:18:43.208325+00
1023	1	admin	login	2026-10-29 10:19:44.15881+00
1024	1	admin	login	2026-10-29 10:20:45.048716+00
1025	1	admin	login	2026-10-29 10:21:46.44517+00
1026	1	admin	login	2026-10-29 10:22:47.345691+00
1027	1	admin	login	2026-10-29 10:23:48.218568+00
1028	1	admin	login	2026-10-29 10:24:49.117026+00
1029	1	admin	login	2026-10-29 10:25:50.572395+00
1030	1	admin	login	2026-10-29 10:26:51.425094+00
1031	1	admin	login	2026-10-29 10:27:52.348027+00
1032	1	admin	login	2026-10-29 10:28:53.155967+00
1033	1	admin	login	2026-10-29 10:29:54.485044+00
1034	1	admin	login	2026-10-29 10:30:55.449003+00
1035	1	admin	login	2026-10-29 10:31:56.300337+00
1036	1	admin	login	2026-10-29 10:32:57.141083+00
1037	1	admin	login	2026-10-29 10:33:57.954019+00
1038	1	admin	login	2026-10-29 10:34:58.72937+00
1039	1	admin	login	2026-10-29 10:35:59.64677+00
1040	1	admin	login	2026-10-29 10:37:01.229646+00
1041	1	admin	login	2026-10-29 10:38:02.237752+00
1042	1	admin	login	2026-10-29 10:39:03.17324+00
1043	1	admin	login	2026-10-29 10:40:04.026432+00
1044	1	admin	login	2026-10-29 10:41:04.805515+00
1045	1	admin	login	2026-10-29 10:42:05.864044+00
1046	1	admin	login	2026-10-29 10:43:06.771587+00
1047	1	admin	login	2026-10-29 10:44:07.640948+00
1048	1	admin	login	2026-10-29 10:45:08.545476+00
1049	1	admin	login	2026-10-29 10:46:09.369951+00
1050	1	admin	login	2026-10-29 10:47:10.254978+00
1051	1	admin	login	2026-10-29 10:48:11.66944+00
1052	1	admin	login	2026-10-29 10:49:12.558133+00
1053	1	admin	login	2026-10-29 10:50:13.444885+00
1054	1	admin	login	2026-10-29 10:51:14.313992+00
1055	1	admin	login	2026-10-29 10:52:15.812039+00
1061	1	admin	login	2026-10-29 10:58:21.571805+00
1062	1	admin	login	2026-10-29 10:59:22.386872+00
1065	1	admin	login	2026-10-29 11:02:25.486211+00
1070	1	admin	login	2026-10-29 11:07:29.737676+00
1072	1	admin	login	2026-10-29 11:09:31.522902+00
1078	1	admin	login	2026-10-29 11:15:36.397679+00
1080	1	admin	login	2026-10-29 11:17:38.030746+00
1842	1	admin	login	2026-10-30 00:10:23.986427+00
1853	1	admin	login	2026-10-30 00:21:33.26548+00
1860	1	admin	login	2026-10-30 00:28:38.938698+00
1863	1	admin	login	2026-10-30 00:31:41.493488+00
1875	1	admin	login	2026-10-30 00:43:51.669195+00
1876	1	admin	login	2026-10-30 00:44:52.510663+00
1878	1	admin	login	2026-10-30 00:46:54.190561+00
1881	1	admin	login	2026-10-30 00:49:56.671151+00
1883	1	admin	login	2026-10-30 00:51:58.358154+00
1886	1	admin	login	2026-10-30 00:55:01.024559+00
1896	1	admin	login	2026-10-30 01:05:09.266195+00
1898	1	admin	login	2026-10-30 01:07:10.904586+00
1908	1	admin	login	2026-10-30 01:17:19.581029+00
1911	1	admin	login	2026-10-30 01:20:22.043182+00
1919	1	admin	login	2026-10-30 01:28:28.776233+00
1922	1	admin	login	2026-10-30 01:31:31.378455+00
1935	1	admin	login	2026-10-30 01:44:42.381476+00
1938	1	admin	login	2026-10-30 01:47:44.896347+00
1940	1	admin	login	2026-10-30 01:49:46.594904+00
1959	1	admin	login	2026-10-30 02:09:02.724699+00
1966	1	admin	login	2026-10-30 02:16:08.660989+00
1976	1	admin	login	2026-10-30 02:26:17.207158+00
1979	1	admin	login	2026-10-30 02:29:19.664894+00
1984	1	admin	login	2026-10-30 02:34:24.052053+00
1986	1	admin	login	2026-10-30 02:36:25.975881+00
1990	1	admin	login	2026-10-30 02:40:29.268184+00
1994	1	admin	login	2026-10-30 02:44:32.594168+00
1996	1	admin	login	2026-10-30 02:46:34.193849+00
2002	1	admin	login	2026-10-30 02:52:39.095885+00
2013	1	admin	login	2026-10-30 03:03:48.088428+00
2019	1	admin	login	2026-10-30 03:09:53.049867+00
2022	1	admin	login	2026-10-30 03:12:55.754611+00
2023	1	admin	login	2026-10-30 03:13:56.596356+00
2024	1	admin	login	2026-10-30 03:14:57.406475+00
2025	1	admin	login	2026-10-30 03:15:58.174211+00
2036	1	admin	login	2026-10-30 03:27:07.430547+00
2038	1	admin	login	2026-10-30 03:29:09.040127+00
2040	1	admin	login	2026-10-30 03:31:10.897551+00
2041	1	admin	login	2026-10-30 03:32:11.676948+00
2042	1	admin	login	2026-10-30 03:33:12.521443+00
2050	1	admin	login	2026-10-30 03:41:19.183719+00
2053	1	admin	login	2026-10-30 03:44:21.662767+00
2059	1	admin	login	2026-10-30 03:50:26.772346+00
2064	1	admin	login	2026-10-30 03:55:31.092109+00
2070	1	admin	login	2026-10-30 04:01:36.198602+00
3588	1	admin	login	2026-10-31 05:41:04.878741+00
3591	1	admin	login	2026-10-31 05:44:07.473467+00
3600	1	admin	login	2026-10-31 05:53:14.771693+00
3607	1	admin	login	2026-10-31 06:00:20.721824+00
3610	1	admin	login	2026-10-31 06:03:23.300156+00
3617	1	admin	login	2026-10-31 06:10:29.189433+00
3620	1	admin	login	2026-10-31 06:13:31.556978+00
3624	1	admin	login	2026-10-31 06:17:34.837279+00
3626	1	admin	login	2026-10-31 06:19:36.512069+00
3629	1	admin	login	2026-10-31 06:22:39.160346+00
3632	1	admin	login	2026-10-31 06:25:41.577101+00
3641	1	admin	login	2026-10-31 06:34:49.060784+00
3649	1	admin	login	2026-10-31 06:42:55.83876+00
3652	1	admin	login	2026-10-31 06:45:58.278799+00
3656	1	admin	login	2026-10-31 06:50:01.458287+00
4161	1	admin	login	2026-10-31 15:21:10.572455+00
4168	1	admin	login	2026-10-31 15:28:16.464901+00
4169	1	admin	login	2026-10-31 15:29:17.373487+00
4178	1	admin	login	2026-10-31 15:38:24.726103+00
4181	1	admin	login	2026-10-31 15:41:27.350264+00
4183	1	admin	login	2026-10-31 15:43:28.943636+00
4185	1	admin	login	2026-10-31 15:45:30.488241+00
4193	1	admin	login	2026-10-31 15:53:37.177935+00
4203	1	admin	login	2026-10-31 16:03:45.398391+00
4211	1	admin	login	2026-10-31 16:11:52.046284+00
4214	1	admin	login	2026-10-31 16:14:54.54605+00
4230	1	admin	login	2026-10-31 16:31:08.521668+00
4235	1	admin	login	2026-10-31 16:36:12.716237+00
4236	1	admin	login	2026-10-31 16:37:13.532192+00
4249	1	admin	login	2026-10-31 16:50:24.419787+00
4251	1	admin	login	2026-10-31 16:52:26.063499+00
4253	1	admin	login	2026-10-31 16:54:27.833516+00
4255	1	admin	login	2026-10-31 16:56:29.488518+00
4256	1	admin	login	2026-10-31 16:57:30.301761+00
4258	1	admin	login	2026-10-31 16:59:32.043845+00
4260	1	admin	login	2026-10-31 17:01:33.721736+00
4263	1	admin	login	2026-10-31 17:04:36.243213+00
4266	1	admin	login	2026-10-31 17:07:38.77015+00
4270	1	admin	login	2026-10-31 17:11:42.169378+00
4275	1	admin	login	2026-10-31 17:16:46.291034+00
4280	1	admin	login	2026-10-31 17:21:50.486787+00
4282	1	admin	login	2026-10-31 17:23:52.210641+00
4283	1	admin	login	2026-10-31 17:24:53.145023+00
4286	1	admin	login	2026-10-31 17:27:55.890213+00
4289	1	admin	login	2026-10-31 17:30:58.501534+00
4290	1	admin	login	2026-10-31 17:31:59.320776+00
4295	1	admin	login	2026-10-31 17:37:03.705739+00
4296	1	admin	login	2026-10-31 17:38:04.480673+00
4297	1	admin	login	2026-10-31 17:39:05.34821+00
4298	1	admin	login	2026-10-31 17:40:06.243283+00
4301	1	admin	login	2026-10-31 17:43:08.724755+00
4303	1	admin	login	2026-10-31 17:45:10.36131+00
4315	1	admin	login	2026-10-31 17:57:20.20257+00
4317	1	admin	login	2026-10-31 17:59:21.848996+00
4321	1	admin	login	2026-10-31 18:03:25.291053+00
4333	1	admin	login	2026-10-31 18:15:36.487998+00
4336	1	admin	login	2026-10-31 18:18:38.915161+00
4339	1	admin	login	2026-10-31 18:21:41.449375+00
4341	1	admin	login	2026-10-31 18:23:43.211225+00
4343	1	admin	login	2026-10-31 18:25:44.843583+00
4344	1	admin	login	2026-10-31 18:26:45.700123+00
4347	1	admin	login	2026-10-31 18:29:48.214691+00
4478	1	admin	login	2026-11-01 11:01:18.138143+00
4480	1	admin	login	2026-11-01 11:03:19.258703+00
4483	1	admin	login	2026-11-01 11:06:20.614419+00
4486	1	admin	login	2026-11-01 11:09:22.12382+00
4487	1	admin	login	2026-11-01 11:10:22.459824+00
1056	1	admin	login	2026-10-29 10:53:16.659242+00
1058	1	admin	login	2026-10-29 10:55:18.439563+00
1063	1	admin	login	2026-10-29 11:00:23.269631+00
1064	1	admin	login	2026-10-29 11:01:24.569537+00
1071	1	admin	login	2026-10-29 11:08:30.664721+00
1074	1	admin	login	2026-10-29 11:11:33.111445+00
1077	1	admin	login	2026-10-29 11:14:35.549231+00
1079	1	admin	login	2026-10-29 11:16:37.225189+00
1081	1	admin	login	2026-10-29 11:18:38.869044+00
1845	1	admin	login	2026-10-30 00:13:26.560722+00
1847	1	admin	login	2026-10-30 00:15:28.113864+00
1849	1	admin	login	2026-10-30 00:17:29.876663+00
1851	1	admin	login	2026-10-30 00:19:31.496878+00
1858	1	admin	login	2026-10-30 00:26:37.341029+00
1862	1	admin	login	2026-10-30 00:30:40.667033+00
1866	1	admin	login	2026-10-30 00:34:43.906901+00
1868	1	admin	login	2026-10-30 00:36:45.657682+00
1870	1	admin	login	2026-10-30 00:38:47.430177+00
1874	1	admin	login	2026-10-30 00:42:50.743666+00
1880	1	admin	login	2026-10-30 00:48:55.86346+00
1884	1	admin	login	2026-10-30 00:52:59.218466+00
1885	1	admin	login	2026-10-30 00:54:00.091189+00
1889	1	admin	login	2026-10-30 00:58:03.4245+00
1892	1	admin	login	2026-10-30 01:01:05.913052+00
1894	1	admin	login	2026-10-30 01:03:07.564828+00
1902	1	admin	login	2026-10-30 01:11:14.353883+00
1906	1	admin	login	2026-10-30 01:15:17.922668+00
1909	1	admin	login	2026-10-30 01:18:20.405843+00
1916	1	admin	login	2026-10-30 01:25:26.243979+00
1920	1	admin	login	2026-10-30 01:29:29.639897+00
1928	1	admin	login	2026-10-30 01:37:36.331122+00
1931	1	admin	login	2026-10-30 01:40:38.794022+00
1937	1	admin	login	2026-10-30 01:46:44.062766+00
1942	1	admin	login	2026-10-30 01:51:48.291773+00
1946	1	admin	login	2026-10-30 01:55:51.687319+00
1947	1	admin	login	2026-10-30 01:56:52.464465+00
1949	1	admin	login	2026-10-30 01:58:54.104013+00
1954	1	admin	login	2026-10-30 02:03:58.352682+00
1957	1	admin	login	2026-10-30 02:07:00.857561+00
1960	1	admin	login	2026-10-30 02:10:03.599252+00
1962	1	admin	login	2026-10-30 02:12:05.283586+00
1963	1	admin	login	2026-10-30 02:13:06.159828+00
1969	1	admin	login	2026-10-30 02:19:11.06607+00
1970	1	admin	login	2026-10-30 02:20:11.903218+00
1974	1	admin	login	2026-10-30 02:24:15.443065+00
1975	1	admin	login	2026-10-30 02:25:16.312993+00
1978	1	admin	login	2026-10-30 02:28:18.846324+00
1980	1	admin	login	2026-10-30 02:30:20.527317+00
1981	1	admin	login	2026-10-30 02:31:21.357202+00
1985	1	admin	login	2026-10-30 02:35:25.079364+00
1987	1	admin	login	2026-10-30 02:37:26.858987+00
1991	1	admin	login	2026-10-30 02:41:30.098793+00
2003	1	admin	login	2026-10-30 02:53:39.89597+00
2005	1	admin	login	2026-10-30 02:55:41.45573+00
2015	1	admin	login	2026-10-30 03:05:49.711337+00
2028	1	admin	login	2026-10-30 03:19:00.723781+00
2030	1	admin	login	2026-10-30 03:21:02.42183+00
2044	1	admin	login	2026-10-30 03:35:14.138617+00
2045	1	admin	login	2026-10-30 03:36:14.990309+00
2049	1	admin	login	2026-10-30 03:40:18.395744+00
2051	1	admin	login	2026-10-30 03:42:20.041582+00
2052	1	admin	login	2026-10-30 03:43:20.880075+00
2056	1	admin	login	2026-10-30 03:47:24.128593+00
2061	1	admin	login	2026-10-30 03:52:28.534228+00
2062	1	admin	login	2026-10-30 03:53:29.409452+00
2063	1	admin	login	2026-10-30 03:54:30.216302+00
2065	1	admin	login	2026-10-30 03:56:31.907122+00
3633	1	admin	login	2026-10-31 06:26:42.482632+00
3636	1	admin	login	2026-10-31 06:29:44.909389+00
3644	1	admin	login	2026-10-31 06:37:51.595002+00
3647	1	admin	login	2026-10-31 06:40:54.154072+00
3648	1	admin	login	2026-10-31 06:41:54.936323+00
3653	1	admin	login	2026-10-31 06:46:59.076845+00
4354	1	admin	login	2026-11-01 08:57:10.459381+00
4359	1	admin	login	2026-11-01 09:01:31.423487+00
4368	1	admin	login	2026-11-01 09:10:34.328318+00
4380	1	admin	login	2026-11-01 09:22:37.951285+00
4382	1	admin	login	2026-11-01 09:24:38.468135+00
4383	1	admin	login	2026-11-01 09:25:39.074001+00
4389	1	admin	login	2026-11-01 09:31:41.505733+00
4390	1	admin	login	2026-11-01 09:32:42.069268+00
4392	1	admin	login	2026-11-01 09:34:42.862349+00
4396	1	admin	login	2026-11-01 09:38:44.406251+00
4401	1	admin	login	2026-11-01 09:43:46.54703+00
4403	1	admin	login	2026-11-01 09:45:47.36259+00
4404	1	admin	login	2026-11-01 09:46:47.792055+00
4408	1	admin	login	2026-11-01 09:50:49.444186+00
4415	1	admin	login	2026-11-01 09:57:52.228746+00
4479	1	admin	login	2026-11-01 11:02:18.862939+00
4491	1	admin	login	2026-11-01 11:14:23.96222+00
4503	1	admin	login	2026-11-01 11:26:28.934131+00
4510	1	admin	login	2026-11-01 11:33:31.7526+00
4516	1	admin	login	2026-11-01 11:39:34.365456+00
4541	1	admin	login	2026-11-01 12:04:44.532233+00
4544	1	admin	login	2026-11-01 12:07:45.686458+00
4545	1	admin	login	2026-11-01 12:08:46.327072+00
4548	1	admin	login	2026-11-01 12:11:47.396564+00
4549	1	admin	login	2026-11-01 12:12:47.782709+00
4555	1	admin	login	2026-11-01 12:18:50.34413+00
4556	1	admin	login	2026-11-01 12:19:50.725418+00
4557	1	admin	login	2026-11-01 12:20:51.111478+00
4559	1	admin	login	2026-11-01 12:22:51.846954+00
4560	1	admin	login	2026-11-01 12:23:52.405752+00
4561	1	admin	login	2026-11-01 12:24:52.889135+00
4593	1	admin	login	2026-11-01 12:57:05.743507+00
4597	1	admin	login	2026-11-01 13:01:07.246514+00
4639	1	admin	logout	2026-11-07 10:59:24.766063+00
4655	1	admin	login	2026-11-07 12:41:04.593145+00
4669	1	admin	login	2026-12-18 16:00:23.914607+00
4670	1	admin	login	2026-12-18 16:01:24.730073+00
4678	1	admin	login	2026-12-18 16:09:32.138413+00
4682	1	admin	login	2026-12-18 16:13:42.220639+00
4683	1	admin	login	2026-12-18 16:14:43.928257+00
4691	1	admin	login	2026-12-18 16:22:50.19527+00
1057	1	admin	login	2026-10-29 10:54:17.556507+00
1059	1	admin	login	2026-10-29 10:56:19.86922+00
1060	1	admin	login	2026-10-29 10:57:20.702947+00
1066	1	admin	login	2026-10-29 11:03:26.301223+00
1073	1	admin	login	2026-10-29 11:10:32.305509+00
1082	1	admin	login	2026-10-29 11:19:39.7051+00
1848	1	admin	login	2026-10-30 00:16:29.039218+00
1857	1	admin	login	2026-10-30 00:25:36.533999+00
1864	1	admin	login	2026-10-30 00:32:42.273247+00
1869	1	admin	login	2026-10-30 00:37:46.657941+00
1872	1	admin	login	2026-10-30 00:40:49.14422+00
1899	1	admin	login	2026-10-30 01:08:11.779482+00
1910	1	admin	login	2026-10-30 01:19:21.20999+00
1912	1	admin	login	2026-10-30 01:21:22.925768+00
1914	1	admin	login	2026-10-30 01:23:24.600994+00
1917	1	admin	login	2026-10-30 01:26:27.072195+00
1923	1	admin	login	2026-10-30 01:32:32.170416+00
1927	1	admin	login	2026-10-30 01:36:35.463898+00
1933	1	admin	login	2026-10-30 01:42:40.589589+00
1936	1	admin	login	2026-10-30 01:45:43.210099+00
1939	1	admin	login	2026-10-30 01:48:45.782149+00
1950	1	admin	login	2026-10-30 01:59:54.960907+00
1953	1	admin	login	2026-10-30 02:02:57.5638+00
1955	1	admin	login	2026-10-30 02:04:59.182474+00
1964	1	admin	login	2026-10-30 02:14:06.998533+00
1967	1	admin	login	2026-10-30 02:17:09.491121+00
1971	1	admin	login	2026-10-30 02:21:12.750172+00
1972	1	admin	login	2026-10-30 02:22:13.660334+00
1983	1	admin	login	2026-10-30 02:33:23.133165+00
1989	1	admin	login	2026-10-30 02:39:28.435178+00
1992	1	admin	login	2026-10-30 02:42:30.919256+00
2001	1	admin	login	2026-10-30 02:51:38.310575+00
2008	1	admin	login	2026-10-30 02:58:43.953506+00
2017	1	admin	login	2026-10-30 03:07:51.343239+00
2020	1	admin	login	2026-10-30 03:10:53.973075+00
2039	1	admin	login	2026-10-30 03:30:09.980798+00
2043	1	admin	login	2026-10-30 03:34:13.304192+00
2046	1	admin	login	2026-10-30 03:37:15.852868+00
2055	1	admin	login	2026-10-30 03:46:23.25518+00
2058	1	admin	login	2026-10-30 03:49:25.811139+00
3646	1	admin	login	2026-10-31 06:39:53.245126+00
3651	1	admin	login	2026-10-31 06:44:57.419094+00
3657	1	admin	login	2026-10-31 06:51:02.342168+00
4355	1	admin	login	2026-11-01 08:57:29.653363+00
4356	1	admin	login	2026-11-01 08:58:30.042123+00
4360	1	admin	login	2026-11-01 09:02:31.805907+00
4364	1	admin	login	2026-11-01 09:06:33.12833+00
4366	1	admin	login	2026-11-01 09:08:33.809196+00
4373	1	admin	login	2026-11-01 09:15:35.795641+00
4374	1	admin	login	2026-11-01 09:16:36.095024+00
4381	1	admin	login	2026-11-01 09:23:38.208033+00
4384	1	admin	login	2026-11-01 09:26:39.354862+00
4385	1	admin	login	2026-11-01 09:27:40.070705+00
4387	1	admin	login	2026-11-01 09:29:40.777666+00
4400	1	admin	login	2026-11-01 09:42:46.123672+00
4410	1	admin	login	2026-11-01 09:52:50.162996+00
4412	1	admin	login	2026-11-01 09:54:51.117024+00
4481	1	admin	login	2026-11-01 11:04:19.685954+00
4484	1	admin	login	2026-11-01 11:07:21.131522+00
4490	1	admin	login	2026-11-01 11:13:23.604256+00
4498	1	admin	login	2026-11-01 11:21:26.878728+00
4501	1	admin	login	2026-11-01 11:24:28.197058+00
4505	1	admin	login	2026-11-01 11:28:29.632818+00
4506	1	admin	login	2026-11-01 11:29:29.975603+00
4507	1	admin	login	2026-11-01 11:30:30.334059+00
4521	1	admin	login	2026-11-01 11:44:36.303065+00
4542	1	admin	login	2026-11-01 12:05:44.896519+00
4543	1	admin	login	2026-11-01 12:06:45.276756+00
4550	1	admin	login	2026-11-01 12:13:48.170129+00
4553	1	admin	login	2026-11-01 12:16:49.605466+00
4563	1	admin	login	2026-11-01 12:26:53.635083+00
4571	1	admin	login	2026-11-01 12:34:56.904711+00
4572	1	admin	login	2026-11-01 12:35:57.255109+00
4599	1	admin	login	2026-11-01 13:03:08.201786+00
4602	1	admin	login	2026-11-01 13:06:09.310212+00
4610	1	admin	login	2026-11-01 13:14:12.656943+00
4611	1	admin	login	2026-11-01 13:15:13.054197+00
4621	1	admin	login	2026-11-01 13:25:17.189419+00
4629	1	admin	login	2026-11-01 13:33:20.448649+00
4640	1	admin	logout	2026-11-07 12:28:14.365179+00
4657	1	admin	login	2026-11-11 23:12:09.135679+00
4658	1	admin	login	2026-11-16 11:05:20.246279+00
4660	1	admin	login	2026-12-06 17:29:48.362066+00
4661	1	admin	login	2026-12-10 00:55:31.06688+00
4662	1	admin	login	2026-12-17 21:08:21.582862+00
4671	1	admin	login	2026-12-18 16:02:25.64529+00
4677	1	admin	login	2026-12-18 16:08:30.882393+00
4687	1	admin	login	2026-12-18 16:18:47.022151+00
4692	1	admin	login	2026-12-18 16:23:51.037323+00
1067	1	admin	login	2026-10-29 11:04:27.129683+00
1076	1	admin	login	2026-10-29 11:13:34.751683+00
2072	1	admin	login	2026-10-30 04:03:37.872906+00
2073	1	admin	login	2026-10-30 04:04:38.668137+00
2074	1	admin	login	2026-10-30 04:05:39.465085+00
2082	1	admin	login	2026-10-30 04:13:46.013417+00
2084	1	admin	login	2026-10-30 04:15:47.734205+00
2090	1	admin	login	2026-10-30 04:21:52.516868+00
2092	1	admin	login	2026-10-30 04:23:54.145025+00
2098	1	admin	login	2026-10-30 04:29:59.389047+00
2099	1	admin	login	2026-10-30 04:31:00.241706+00
2104	1	admin	login	2026-10-30 04:36:04.425222+00
2107	1	admin	login	2026-10-30 04:39:06.848139+00
2126	1	admin	login	2026-10-30 04:58:22.787824+00
2128	1	admin	login	2026-10-30 05:00:24.411124+00
2131	1	admin	login	2026-10-30 05:03:26.928179+00
2132	1	admin	login	2026-10-30 05:04:27.836903+00
2136	1	admin	login	2026-10-30 05:08:31.070119+00
2145	1	admin	login	2026-10-30 05:17:38.426031+00
2151	1	admin	login	2026-10-30 05:23:43.35463+00
2158	1	admin	login	2026-10-30 05:30:49.085369+00
2164	1	admin	login	2026-10-30 05:36:53.867923+00
2168	1	admin	login	2026-10-30 05:40:57.159089+00
2177	1	admin	login	2026-10-30 05:50:04.55495+00
2181	1	admin	login	2026-10-30 05:54:07.961523+00
2186	1	admin	login	2026-10-30 05:59:12.084326+00
2189	1	admin	login	2026-10-30 06:02:14.56634+00
2194	1	admin	login	2026-10-30 06:07:18.707832+00
2197	1	admin	login	2026-10-30 06:10:21.1792+00
2201	1	admin	login	2026-10-30 06:14:24.399516+00
2207	1	admin	login	2026-10-30 06:20:29.387078+00
2212	1	admin	login	2026-10-30 06:25:33.656274+00
2219	1	admin	login	2026-10-30 06:32:39.325049+00
2221	1	admin	login	2026-10-30 06:34:40.966093+00
2225	1	admin	login	2026-10-30 06:38:44.309619+00
2234	1	admin	login	2026-10-30 06:47:51.79417+00
2239	1	admin	login	2026-10-30 06:52:55.937705+00
2253	1	admin	login	2026-10-30 07:07:07.742622+00
2257	1	admin	login	2026-10-30 07:11:11.133502+00
2263	1	admin	login	2026-10-30 07:17:16.181693+00
2271	1	admin	login	2026-10-30 07:25:22.695042+00
2273	1	admin	login	2026-10-30 07:27:24.349828+00
2276	1	admin	login	2026-10-30 07:30:26.821049+00
2279	1	admin	login	2026-10-30 07:33:29.253513+00
3658	1	admin	login	2026-10-31 06:52:03.151491+00
3661	1	admin	login	2026-10-31 06:55:05.647411+00
3664	1	admin	login	2026-10-31 06:58:08.046759+00
3672	1	admin	login	2026-10-31 07:06:14.990988+00
3679	1	admin	login	2026-10-31 07:13:20.651954+00
3681	1	admin	login	2026-10-31 07:15:22.285369+00
3684	1	admin	login	2026-10-31 07:18:24.710673+00
3686	1	admin	login	2026-10-31 07:20:26.366359+00
3690	1	admin	login	2026-10-31 07:24:29.718287+00
3691	1	admin	login	2026-10-31 07:25:30.499287+00
3696	1	admin	login	2026-10-31 07:30:34.591297+00
3705	1	admin	login	2026-10-31 07:39:42.001332+00
3712	1	admin	login	2026-10-31 07:46:47.970654+00
3725	1	admin	login	2026-10-31 07:59:58.598879+00
3729	1	admin	login	2026-10-31 08:04:01.952971+00
3740	1	admin	login	2026-10-31 08:15:11.025614+00
3742	1	admin	login	2026-10-31 08:17:12.770048+00
3744	1	admin	login	2026-10-31 08:19:14.628838+00
3754	1	admin	login	2026-10-31 08:29:22.758454+00
3760	1	admin	login	2026-10-31 08:35:27.82676+00
3761	1	admin	login	2026-10-31 08:36:28.663404+00
3764	1	admin	login	2026-10-31 08:39:31.207634+00
3776	1	admin	login	2026-10-31 08:51:41.570948+00
3780	1	admin	login	2026-10-31 08:55:45.191665+00
3783	1	admin	login	2026-10-31 08:58:47.932079+00
3789	1	admin	login	2026-10-31 09:04:52.830717+00
3791	1	admin	login	2026-10-31 09:06:54.535946+00
3795	1	admin	login	2026-10-31 09:10:57.913125+00
3800	1	admin	login	2026-10-31 09:16:02.178683+00
3804	1	admin	login	2026-10-31 09:20:05.365231+00
3813	1	admin	login	2026-10-31 09:29:13.082174+00
3816	1	admin	login	2026-10-31 09:32:15.67564+00
3821	1	admin	login	2026-10-31 09:37:19.879045+00
3834	1	admin	login	2026-10-31 09:50:30.80198+00
3838	1	admin	login	2026-10-31 09:54:34.082684+00
3840	1	admin	login	2026-10-31 09:56:35.720041+00
3842	1	admin	login	2026-10-31 09:58:37.394625+00
3849	1	admin	login	2026-10-31 10:05:43.224794+00
3863	1	admin	login	2026-10-31 10:19:55.306071+00
3866	1	admin	login	2026-10-31 10:22:57.737754+00
3871	1	admin	login	2026-10-31 10:28:01.855254+00
3872	1	admin	login	2026-10-31 10:29:02.616999+00
3874	1	admin	login	2026-10-31 10:31:04.258677+00
3875	1	admin	login	2026-10-31 10:32:05.055974+00
3878	1	admin	login	2026-10-31 10:35:07.608151+00
3884	1	admin	login	2026-10-31 10:41:12.620233+00
3887	1	admin	login	2026-10-31 10:44:15.116389+00
3892	1	admin	login	2026-10-31 10:49:19.341503+00
3903	1	admin	login	2026-10-31 11:00:28.535833+00
3905	1	admin	login	2026-10-31 11:02:30.23387+00
3907	1	admin	login	2026-10-31 11:04:31.95509+00
3910	1	admin	login	2026-10-31 11:07:34.484493+00
3912	1	admin	login	2026-10-31 11:09:36.176146+00
3913	1	admin	login	2026-10-31 11:10:36.976509+00
3915	1	admin	login	2026-10-31 11:12:38.633245+00
3918	1	admin	login	2026-10-31 11:15:41.201901+00
3938	1	admin	login	2026-10-31 11:35:58.205054+00
3947	1	admin	login	2026-10-31 11:45:05.493034+00
3950	1	admin	login	2026-10-31 11:48:08.039707+00
3951	1	admin	login	2026-10-31 11:49:08.881603+00
3954	1	admin	login	2026-10-31 11:52:11.244472+00
3955	1	admin	login	2026-10-31 11:53:12.140558+00
3959	1	admin	login	2026-10-31 11:57:15.544025+00
3966	1	admin	login	2026-10-31 12:04:21.372213+00
3974	1	admin	login	2026-10-31 12:12:28.113519+00
3977	1	admin	login	2026-10-31 12:15:30.635002+00
3978	1	admin	login	2026-10-31 12:16:31.452148+00
3983	1	admin	login	2026-10-31 12:21:35.590045+00
3991	1	admin	login	2026-10-31 12:29:42.368504+00
3992	1	admin	login	2026-10-31 12:30:43.20643+00
3995	1	admin	login	2026-10-31 12:33:45.59415+00
4001	1	admin	login	2026-10-31 12:39:50.62212+00
4002	1	admin	login	2026-10-31 12:40:51.405143+00
4007	1	admin	login	2026-10-31 12:45:55.449431+00
4009	1	admin	login	2026-10-31 12:47:57.211479+00
4012	1	admin	login	2026-10-31 12:50:59.906315+00
1068	1	admin	login	2026-10-29 11:05:27.996045+00
1069	1	admin	login	2026-10-29 11:06:28.809391+00
1075	1	admin	login	2026-10-29 11:12:33.895426+00
1083	1	admin	login	2026-10-29 11:20:40.549758+00
1084	1	admin	login	2026-10-29 11:21:41.374612+00
1085	1	admin	login	2026-10-29 11:22:42.223499+00
1086	1	admin	login	2026-10-29 11:23:43.095039+00
1087	1	admin	login	2026-10-29 11:24:43.95049+00
1088	1	admin	login	2026-10-29 11:25:44.82381+00
1089	1	admin	login	2026-10-29 11:26:45.747458+00
1090	1	admin	login	2026-10-29 11:27:46.6518+00
1091	1	admin	login	2026-10-29 11:28:47.474787+00
1092	1	admin	login	2026-10-29 11:29:48.301005+00
1093	1	admin	login	2026-10-29 11:30:49.088539+00
1094	1	admin	login	2026-10-29 11:31:49.88786+00
1095	1	admin	login	2026-10-29 11:32:50.757562+00
1096	1	admin	login	2026-10-29 11:33:51.72662+00
1097	1	admin	login	2026-10-29 11:34:52.539284+00
1098	1	admin	login	2026-10-29 11:35:53.405613+00
1099	1	admin	login	2026-10-29 11:36:54.197382+00
1100	1	admin	login	2026-10-29 11:37:55.0255+00
1101	1	admin	login	2026-10-29 11:38:55.876961+00
1102	1	admin	login	2026-10-29 11:39:56.665314+00
1103	1	admin	login	2026-10-29 11:40:57.541237+00
1104	1	admin	login	2026-10-29 11:41:58.357128+00
1105	1	admin	login	2026-10-29 11:42:59.170005+00
1106	1	admin	login	2026-10-29 11:44:00.015481+00
1107	1	admin	login	2026-10-29 11:45:00.841883+00
1108	1	admin	login	2026-10-29 11:46:01.798125+00
1109	1	admin	login	2026-10-29 11:47:02.697047+00
1110	1	admin	login	2026-10-29 11:48:03.565486+00
1111	1	admin	login	2026-10-29 11:49:04.505991+00
1112	1	admin	login	2026-10-29 11:50:05.332769+00
1113	1	admin	login	2026-10-29 11:51:06.189844+00
1114	1	admin	login	2026-10-29 11:52:07.058806+00
1115	1	admin	login	2026-10-29 11:53:07.903664+00
1116	1	admin	login	2026-10-29 11:54:08.780989+00
1117	1	admin	login	2026-10-29 11:55:09.591142+00
1118	1	admin	login	2026-10-29 11:56:10.397893+00
1119	1	admin	login	2026-10-29 11:57:11.25689+00
1120	1	admin	login	2026-10-29 11:58:12.115998+00
1121	1	admin	login	2026-10-29 11:59:13.010498+00
1122	1	admin	login	2026-10-29 12:00:13.881324+00
1123	1	admin	login	2026-10-29 12:01:14.774823+00
1124	1	admin	login	2026-10-29 12:02:15.599293+00
1125	1	admin	login	2026-10-29 12:03:16.459595+00
1126	1	admin	login	2026-10-29 12:04:17.362058+00
1127	1	admin	login	2026-10-29 12:05:18.305943+00
1128	1	admin	login	2026-10-29 12:06:19.163815+00
1129	1	admin	login	2026-10-29 12:07:20.053868+00
1130	1	admin	login	2026-10-29 12:08:20.912941+00
1131	1	admin	login	2026-10-29 12:09:21.707009+00
1132	1	admin	login	2026-10-29 12:10:22.489253+00
1133	1	admin	login	2026-10-29 12:11:23.311088+00
1134	1	admin	login	2026-10-29 12:12:24.166427+00
1135	1	admin	login	2026-10-29 12:13:25.046976+00
1136	1	admin	login	2026-10-29 12:14:25.916063+00
1137	1	admin	login	2026-10-29 12:15:26.721472+00
1138	1	admin	login	2026-10-29 12:16:27.550845+00
1139	1	admin	login	2026-10-29 12:17:28.335189+00
1140	1	admin	login	2026-10-29 12:18:29.141908+00
1141	1	admin	login	2026-10-29 12:19:29.982606+00
1142	1	admin	login	2026-10-29 12:20:30.818777+00
1143	1	admin	login	2026-10-29 12:21:31.671439+00
1144	1	admin	login	2026-10-29 12:22:32.465866+00
1145	1	admin	login	2026-10-29 12:23:33.351177+00
1146	1	admin	login	2026-10-29 12:24:34.223861+00
1147	1	admin	login	2026-10-29 12:25:35.192467+00
1148	1	admin	login	2026-10-29 12:26:36.104182+00
1149	1	admin	login	2026-10-29 12:27:36.998673+00
1150	1	admin	login	2026-10-29 12:28:37.850285+00
1151	1	admin	login	2026-10-29 12:29:38.744472+00
1152	1	admin	login	2026-10-29 12:30:39.548747+00
1153	1	admin	login	2026-10-29 12:31:40.375314+00
1154	1	admin	login	2026-10-29 12:32:41.257946+00
1155	1	admin	login	2026-10-29 12:33:42.12509+00
1156	1	admin	login	2026-10-29 12:34:42.952577+00
1157	1	admin	login	2026-10-29 12:35:43.818251+00
1158	1	admin	login	2026-10-29 12:36:44.640667+00
1159	1	admin	login	2026-10-29 12:37:45.477468+00
1160	1	admin	login	2026-10-29 12:38:46.40735+00
1161	1	admin	login	2026-10-29 12:39:47.291656+00
1162	1	admin	login	2026-10-29 12:40:48.158467+00
1163	1	admin	login	2026-10-29 12:41:49.012365+00
1164	1	admin	login	2026-10-29 12:42:49.818469+00
1165	1	admin	login	2026-10-29 12:43:50.645383+00
1166	1	admin	login	2026-10-29 12:44:51.479147+00
1167	1	admin	login	2026-10-29 12:45:52.372896+00
1168	1	admin	login	2026-10-29 12:46:53.18988+00
1169	1	admin	login	2026-10-29 12:47:54.033872+00
1170	1	admin	login	2026-10-29 12:48:54.891711+00
1171	1	admin	login	2026-10-29 12:49:55.730054+00
1172	1	admin	login	2026-10-29 12:50:56.616829+00
1173	1	admin	login	2026-10-29 12:51:57.486669+00
1174	1	admin	login	2026-10-29 12:52:58.336774+00
1175	1	admin	login	2026-10-29 12:53:59.164337+00
1176	1	admin	login	2026-10-29 12:54:59.983107+00
1177	1	admin	login	2026-10-29 12:56:00.88165+00
1178	1	admin	login	2026-10-29 12:57:01.67429+00
1179	1	admin	login	2026-10-29 12:58:02.556581+00
1180	1	admin	login	2026-10-29 12:59:03.366043+00
1181	1	admin	login	2026-10-29 13:00:04.198129+00
1182	1	admin	login	2026-10-29 13:01:05.029802+00
1183	1	admin	login	2026-10-29 13:02:05.828305+00
1184	1	admin	login	2026-10-29 13:03:06.671154+00
1185	1	admin	login	2026-10-29 13:04:07.629053+00
1186	1	admin	login	2026-10-29 13:05:08.59769+00
1187	1	admin	login	2026-10-29 13:06:09.495112+00
1188	1	admin	login	2026-10-29 13:07:10.399392+00
1189	1	admin	login	2026-10-29 13:08:11.273734+00
1190	1	admin	login	2026-10-29 13:09:12.155797+00
1191	1	admin	login	2026-10-29 13:10:13.018301+00
1192	1	admin	login	2026-10-29 13:11:13.93689+00
1193	1	admin	login	2026-10-29 13:12:14.730725+00
1194	1	admin	login	2026-10-29 13:13:15.522016+00
1195	1	admin	login	2026-10-29 13:14:16.334788+00
1196	1	admin	login	2026-10-29 13:15:17.247058+00
1197	1	admin	login	2026-10-29 13:16:18.156363+00
1198	1	admin	login	2026-10-29 13:17:19.058905+00
1199	1	admin	login	2026-10-29 13:18:20.003613+00
1200	1	admin	login	2026-10-29 13:19:20.852503+00
1204	1	admin	login	2026-10-29 13:23:24.241151+00
1206	1	admin	login	2026-10-29 13:25:25.987665+00
1210	1	admin	login	2026-10-29 13:29:29.315637+00
1211	1	admin	login	2026-10-29 13:30:30.183977+00
2075	1	admin	login	2026-10-30 04:06:40.285215+00
2079	1	admin	login	2026-10-30 04:10:43.635015+00
2081	1	admin	login	2026-10-30 04:12:45.220534+00
2083	1	admin	login	2026-10-30 04:14:46.879993+00
2085	1	admin	login	2026-10-30 04:16:48.526774+00
2088	1	admin	login	2026-10-30 04:19:50.900746+00
2093	1	admin	login	2026-10-30 04:24:54.990092+00
2097	1	admin	login	2026-10-30 04:28:58.580797+00
2101	1	admin	login	2026-10-30 04:33:02.017998+00
2109	1	admin	login	2026-10-30 04:41:08.471577+00
2111	1	admin	login	2026-10-30 04:43:10.059966+00
2112	1	admin	login	2026-10-30 04:44:10.854166+00
2117	1	admin	login	2026-10-30 04:49:15.328781+00
2118	1	admin	login	2026-10-30 04:50:16.18416+00
2122	1	admin	login	2026-10-30 04:54:19.531303+00
2125	1	admin	login	2026-10-30 04:57:21.984635+00
2130	1	admin	login	2026-10-30 05:02:26.092197+00
2139	1	admin	login	2026-10-30 05:11:33.471773+00
2141	1	admin	login	2026-10-30 05:13:35.15614+00
2144	1	admin	login	2026-10-30 05:16:37.591242+00
2152	1	admin	login	2026-10-30 05:24:44.143598+00
2153	1	admin	login	2026-10-30 05:25:44.962407+00
2154	1	admin	login	2026-10-30 05:26:45.746237+00
2160	1	admin	login	2026-10-30 05:32:50.629999+00
2163	1	admin	login	2026-10-30 05:35:53.103414+00
2167	1	admin	login	2026-10-30 05:39:56.338135+00
2170	1	admin	login	2026-10-30 05:42:58.908154+00
2174	1	admin	login	2026-10-30 05:47:02.161515+00
2184	1	admin	login	2026-10-30 05:57:10.490281+00
2185	1	admin	login	2026-10-30 05:58:11.305135+00
2193	1	admin	login	2026-10-30 06:06:17.909906+00
2200	1	admin	login	2026-10-30 06:13:23.635811+00
2206	1	admin	login	2026-10-30 06:19:28.406281+00
2208	1	admin	login	2026-10-30 06:21:30.332928+00
2211	1	admin	login	2026-10-30 06:24:32.852865+00
2217	1	admin	login	2026-10-30 06:30:37.744659+00
2218	1	admin	login	2026-10-30 06:31:38.525851+00
2222	1	admin	login	2026-10-30 06:35:41.821885+00
2227	1	admin	login	2026-10-30 06:40:46.014277+00
2230	1	admin	login	2026-10-30 06:43:48.423347+00
2232	1	admin	login	2026-10-30 06:45:50.099249+00
2238	1	admin	login	2026-10-30 06:51:55.141268+00
2241	1	admin	login	2026-10-30 06:54:57.558237+00
2243	1	admin	login	2026-10-30 06:56:59.260067+00
2246	1	admin	login	2026-10-30 07:00:01.850288+00
2248	1	admin	login	2026-10-30 07:02:03.675295+00
2251	1	admin	login	2026-10-30 07:05:06.147842+00
2252	1	admin	login	2026-10-30 07:06:06.943725+00
2262	1	admin	login	2026-10-30 07:16:15.379218+00
2269	1	admin	login	2026-10-30 07:23:21.102592+00
2275	1	admin	login	2026-10-30 07:29:25.962006+00
2277	1	admin	login	2026-10-30 07:31:27.612782+00
2280	1	admin	login	2026-10-30 07:34:30.153938+00
2282	1	admin	login	2026-10-30 07:36:31.899261+00
2285	1	admin	login	2026-10-30 07:39:34.674748+00
2288	1	admin	login	2026-10-30 07:42:37.278335+00
2292	1	admin	login	2026-10-30 07:46:40.531857+00
2293	1	admin	login	2026-10-30 07:47:41.37079+00
2294	1	admin	login	2026-10-30 07:48:42.185951+00
2298	1	admin	login	2026-10-30 07:52:45.639669+00
2306	1	admin	login	2026-10-30 08:00:52.497269+00
2311	1	admin	login	2026-10-30 08:05:56.771114+00
2325	1	admin	login	2026-10-30 08:20:08.617796+00
2328	1	admin	login	2026-10-30 08:23:11.271412+00
3659	1	admin	login	2026-10-31 06:53:03.971711+00
3666	1	admin	login	2026-10-31 07:00:09.841663+00
3668	1	admin	login	2026-10-31 07:02:11.57031+00
3670	1	admin	login	2026-10-31 07:04:13.335812+00
3674	1	admin	login	2026-10-31 07:08:16.575725+00
3676	1	admin	login	2026-10-31 07:10:18.228017+00
3682	1	admin	login	2026-10-31 07:16:23.09388+00
3685	1	admin	login	2026-10-31 07:19:25.521235+00
3689	1	admin	login	2026-10-31 07:23:28.853438+00
3692	1	admin	login	2026-10-31 07:26:31.328266+00
3697	1	admin	login	2026-10-31 07:31:35.352348+00
3700	1	admin	login	2026-10-31 07:34:37.746135+00
3701	1	admin	login	2026-10-31 07:35:38.56129+00
3704	1	admin	login	2026-10-31 07:38:41.254587+00
3706	1	admin	login	2026-10-31 07:40:42.878775+00
3708	1	admin	login	2026-10-31 07:42:44.628449+00
3710	1	admin	login	2026-10-31 07:44:46.234742+00
3713	1	admin	login	2026-10-31 07:47:48.827324+00
3715	1	admin	login	2026-10-31 07:49:50.47907+00
3716	1	admin	login	2026-10-31 07:50:51.327784+00
3717	1	admin	login	2026-10-31 07:51:52.121018+00
3722	1	admin	login	2026-10-31 07:56:56.103084+00
3726	1	admin	login	2026-10-31 08:00:59.437487+00
3728	1	admin	login	2026-10-31 08:03:01.157201+00
3734	1	admin	login	2026-10-31 08:09:06.037947+00
3741	1	admin	login	2026-10-31 08:16:11.913558+00
3758	1	admin	login	2026-10-31 08:33:26.190017+00
3771	1	admin	login	2026-10-31 08:46:37.235901+00
3775	1	admin	login	2026-10-31 08:50:40.720171+00
3786	1	admin	login	2026-10-31 09:01:50.420067+00
3796	1	admin	login	2026-10-31 09:11:58.710068+00
3802	1	admin	login	2026-10-31 09:18:03.705908+00
3808	1	admin	login	2026-10-31 09:24:08.758765+00
3817	1	admin	login	2026-10-31 09:33:16.535+00
3823	1	admin	login	2026-10-31 09:39:21.58781+00
3830	1	admin	login	2026-10-31 09:46:27.375364+00
3832	1	admin	login	2026-10-31 09:48:29.041726+00
3833	1	admin	login	2026-10-31 09:49:29.919478+00
3835	1	admin	login	2026-10-31 09:51:31.609827+00
3837	1	admin	login	2026-10-31 09:53:33.249724+00
3841	1	admin	login	2026-10-31 09:57:36.596579+00
3852	1	admin	login	2026-10-31 10:08:45.876811+00
4357	1	admin	login	2026-11-01 08:59:30.395241+00
4358	1	admin	login	2026-11-01 09:00:31.02412+00
4362	1	admin	login	2026-11-01 09:04:32.506557+00
4367	1	admin	login	2026-11-01 09:09:34.071569+00
4369	1	admin	login	2026-11-01 09:11:34.57282+00
4371	1	admin	login	2026-11-01 09:13:35.077689+00
4375	1	admin	login	2026-11-01 09:17:36.385681+00
4377	1	admin	login	2026-11-01 09:19:37.147731+00
4393	1	admin	login	2026-11-01 09:35:43.24595+00
1201	1	admin	login	2026-10-29 13:20:21.727579+00
1202	1	admin	login	2026-10-29 13:21:22.612726+00
2076	1	admin	login	2026-10-30 04:07:41.09963+00
2087	1	admin	login	2026-10-30 04:18:50.089685+00
2094	1	admin	login	2026-10-30 04:25:55.99571+00
2096	1	admin	login	2026-10-30 04:27:57.740652+00
2102	1	admin	login	2026-10-30 04:34:02.79749+00
2105	1	admin	login	2026-10-30 04:37:05.263664+00
2110	1	admin	login	2026-10-30 04:42:09.252208+00
2119	1	admin	login	2026-10-30 04:51:16.986552+00
2121	1	admin	login	2026-10-30 04:53:18.641261+00
2123	1	admin	login	2026-10-30 04:55:20.360245+00
2127	1	admin	login	2026-10-30 04:59:23.604118+00
2134	1	admin	login	2026-10-30 05:06:29.474468+00
2137	1	admin	login	2026-10-30 05:09:31.82916+00
2138	1	admin	login	2026-10-30 05:10:32.623068+00
2143	1	admin	login	2026-10-30 05:15:36.78691+00
2156	1	admin	login	2026-10-30 05:28:47.389104+00
2157	1	admin	login	2026-10-30 05:29:48.216779+00
2161	1	admin	login	2026-10-30 05:33:51.449888+00
2165	1	admin	login	2026-10-30 05:37:54.728298+00
2179	1	admin	login	2026-10-30 05:52:06.295295+00
2180	1	admin	login	2026-10-30 05:53:07.151017+00
2182	1	admin	login	2026-10-30 05:55:08.795198+00
2190	1	admin	login	2026-10-30 06:03:15.4159+00
2196	1	admin	login	2026-10-30 06:09:20.365114+00
2203	1	admin	login	2026-10-30 06:16:25.937267+00
2205	1	admin	login	2026-10-30 06:18:27.595084+00
2209	1	admin	login	2026-10-30 06:22:31.197267+00
2215	1	admin	login	2026-10-30 06:28:36.16018+00
2223	1	admin	login	2026-10-30 06:36:42.629043+00
2233	1	admin	login	2026-10-30 06:46:50.981529+00
2240	1	admin	login	2026-10-30 06:53:56.743318+00
2247	1	admin	login	2026-10-30 07:01:02.79133+00
2249	1	admin	login	2026-10-30 07:03:04.473057+00
2264	1	admin	login	2026-10-30 07:18:17.004244+00
2265	1	admin	login	2026-10-30 07:19:17.865462+00
2268	1	admin	login	2026-10-30 07:22:20.282253+00
2274	1	admin	login	2026-10-30 07:28:25.12337+00
2281	1	admin	login	2026-10-30 07:35:31.02665+00
2283	1	admin	login	2026-10-30 07:37:32.995035+00
2290	1	admin	login	2026-10-30 07:44:38.891037+00
2295	1	admin	login	2026-10-30 07:49:43.013252+00
3660	1	admin	login	2026-10-31 06:54:04.847889+00
3663	1	admin	login	2026-10-31 06:57:07.196446+00
3665	1	admin	login	2026-10-31 06:59:08.993876+00
3667	1	admin	login	2026-10-31 07:01:10.719104+00
3669	1	admin	login	2026-10-31 07:03:12.525483+00
3671	1	admin	login	2026-10-31 07:05:14.143986+00
3673	1	admin	login	2026-10-31 07:07:15.773547+00
3675	1	admin	login	2026-10-31 07:09:17.406295+00
3677	1	admin	login	2026-10-31 07:11:19.017495+00
3688	1	admin	login	2026-10-31 07:22:27.948276+00
3695	1	admin	login	2026-10-31 07:29:33.811907+00
3703	1	admin	login	2026-10-31 07:37:40.327273+00
3707	1	admin	login	2026-10-31 07:41:43.800997+00
3709	1	admin	login	2026-10-31 07:43:45.42954+00
3730	1	admin	login	2026-10-31 08:05:02.770279+00
3738	1	admin	login	2026-10-31 08:13:09.369255+00
3745	1	admin	login	2026-10-31 08:20:15.412566+00
3746	1	admin	login	2026-10-31 08:21:16.18917+00
3753	1	admin	login	2026-10-31 08:28:21.891683+00
3765	1	admin	login	2026-10-31 08:40:32.077897+00
3766	1	admin	login	2026-10-31 08:41:32.954138+00
3767	1	admin	login	2026-10-31 08:42:33.80917+00
3770	1	admin	login	2026-10-31 08:45:36.360057+00
3777	1	admin	login	2026-10-31 08:52:42.449217+00
3779	1	admin	login	2026-10-31 08:54:44.256176+00
3782	1	admin	login	2026-10-31 08:57:46.977096+00
3790	1	admin	login	2026-10-31 09:05:53.698489+00
3793	1	admin	login	2026-10-31 09:08:56.167487+00
3797	1	admin	login	2026-10-31 09:12:59.616363+00
3798	1	admin	login	2026-10-31 09:14:00.530688+00
3809	1	admin	login	2026-10-31 09:25:09.684743+00
3812	1	admin	login	2026-10-31 09:28:12.243992+00
3822	1	admin	login	2026-10-31 09:38:20.736977+00
3824	1	admin	login	2026-10-31 09:40:22.495148+00
3826	1	admin	login	2026-10-31 09:42:24.065122+00
3827	1	admin	login	2026-10-31 09:43:24.812237+00
3847	1	admin	login	2026-10-31 10:03:41.450783+00
3850	1	admin	login	2026-10-31 10:06:44.046828+00
3854	1	admin	login	2026-10-31 10:10:47.66251+00
3856	1	admin	login	2026-10-31 10:12:49.469626+00
3857	1	admin	login	2026-10-31 10:13:50.339956+00
3864	1	admin	login	2026-10-31 10:20:56.102287+00
3867	1	admin	login	2026-10-31 10:23:58.546022+00
3889	1	admin	login	2026-10-31 10:46:16.820309+00
3895	1	admin	login	2026-10-31 10:52:21.920246+00
3899	1	admin	login	2026-10-31 10:56:25.209515+00
3901	1	admin	login	2026-10-31 10:58:26.851842+00
3906	1	admin	login	2026-10-31 11:03:31.108712+00
3914	1	admin	login	2026-10-31 11:11:37.806472+00
3917	1	admin	login	2026-10-31 11:14:40.363139+00
3920	1	admin	login	2026-10-31 11:17:42.878216+00
3922	1	admin	login	2026-10-31 11:19:44.508307+00
3926	1	admin	login	2026-10-31 11:23:47.965334+00
3937	1	admin	login	2026-10-31 11:34:57.413388+00
3943	1	admin	login	2026-10-31 11:41:02.270172+00
3946	1	admin	login	2026-10-31 11:44:04.712158+00
3957	1	admin	login	2026-10-31 11:55:13.799816+00
3962	1	admin	login	2026-10-31 12:00:17.963123+00
3972	1	admin	login	2026-10-31 12:10:26.478649+00
3985	1	admin	login	2026-10-31 12:23:37.330569+00
3986	1	admin	login	2026-10-31 12:24:38.173999+00
3989	1	admin	login	2026-10-31 12:27:40.667499+00
4006	1	admin	login	2026-10-31 12:44:54.664449+00
4008	1	admin	login	2026-10-31 12:46:56.385587+00
4026	1	admin	login	2026-10-31 13:05:11.580842+00
4027	1	admin	login	2026-10-31 13:06:12.407808+00
4032	1	admin	login	2026-10-31 13:11:16.571135+00
4033	1	admin	login	2026-10-31 13:12:15.415712+00
4035	1	admin	login	2026-10-31 13:13:18.316412+00
4361	1	admin	login	2026-11-01 09:03:32.208833+00
4363	1	admin	login	2026-11-01 09:05:32.815402+00
4365	1	admin	login	2026-11-01 09:07:33.43542+00
4376	1	admin	login	2026-11-01 09:18:36.67933+00
4379	1	admin	login	2026-11-01 09:21:37.675976+00
4386	1	admin	login	2026-11-01 09:28:40.362+00
4388	1	admin	login	2026-11-01 09:30:41.139514+00
4391	1	admin	login	2026-11-01 09:33:42.4707+00
1203	1	admin	login	2026-10-29 13:22:23.447834+00
1207	1	admin	login	2026-10-29 13:26:26.830672+00
1214	1	admin	login	2026-10-29 13:33:32.793892+00
1215	1	admin	login	2026-10-29 13:34:33.639268+00
1218	1	admin	login	2026-10-29 13:37:36.320739+00
2077	1	admin	login	2026-10-30 04:08:41.959222+00
2086	1	admin	login	2026-10-30 04:17:49.304242+00
2089	1	admin	login	2026-10-30 04:20:51.697867+00
2095	1	admin	login	2026-10-30 04:26:56.930245+00
2106	1	admin	login	2026-10-30 04:38:06.028605+00
2108	1	admin	login	2026-10-30 04:40:07.665216+00
2113	1	admin	login	2026-10-30 04:45:11.741265+00
2114	1	admin	login	2026-10-30 04:46:12.619887+00
2116	1	admin	login	2026-10-30 04:48:14.392132+00
2124	1	admin	login	2026-10-30 04:56:21.176851+00
2135	1	admin	login	2026-10-30 05:07:30.252354+00
2146	1	admin	login	2026-10-30 05:18:39.232849+00
2159	1	admin	login	2026-10-30 05:31:49.864073+00
2169	1	admin	login	2026-10-30 05:41:58.049777+00
2178	1	admin	login	2026-10-30 05:51:05.417887+00
2183	1	admin	login	2026-10-30 05:56:09.673996+00
2188	1	admin	login	2026-10-30 06:01:13.755271+00
2191	1	admin	login	2026-10-30 06:04:16.251587+00
2195	1	admin	login	2026-10-30 06:08:19.542732+00
2198	1	admin	login	2026-10-30 06:11:22.029628+00
2204	1	admin	login	2026-10-30 06:17:26.734578+00
3662	1	admin	login	2026-10-31 06:56:06.438375+00
3678	1	admin	login	2026-10-31 07:12:19.851587+00
3680	1	admin	login	2026-10-31 07:14:21.507337+00
3687	1	admin	login	2026-10-31 07:21:27.129247+00
3698	1	admin	login	2026-10-31 07:32:36.149882+00
3702	1	admin	login	2026-10-31 07:36:39.398927+00
3719	1	admin	login	2026-10-31 07:53:53.733862+00
3721	1	admin	login	2026-10-31 07:55:55.270227+00
3723	1	admin	login	2026-10-31 07:57:56.948503+00
3732	1	admin	login	2026-10-31 08:07:04.430262+00
3737	1	admin	login	2026-10-31 08:12:08.5109+00
3747	1	admin	login	2026-10-31 08:22:16.975158+00
3748	1	admin	login	2026-10-31 08:23:17.779787+00
3749	1	admin	login	2026-10-31 08:24:18.616909+00
3750	1	admin	login	2026-10-31 08:25:19.414461+00
3751	1	admin	login	2026-10-31 08:26:20.258626+00
3752	1	admin	login	2026-10-31 08:27:21.061879+00
3755	1	admin	login	2026-10-31 08:30:23.632617+00
3756	1	admin	login	2026-10-31 08:31:24.52966+00
3762	1	admin	login	2026-10-31 08:37:29.626701+00
3768	1	admin	login	2026-10-31 08:43:34.696177+00
3773	1	admin	login	2026-10-31 08:48:38.995872+00
3778	1	admin	login	2026-10-31 08:53:43.308264+00
3781	1	admin	login	2026-10-31 08:56:46.122523+00
3785	1	admin	login	2026-10-31 09:00:49.593476+00
3794	1	admin	login	2026-10-31 09:09:57.011191+00
3799	1	admin	login	2026-10-31 09:15:01.339116+00
3801	1	admin	login	2026-10-31 09:17:02.942181+00
3810	1	admin	login	2026-10-31 09:26:10.519248+00
3811	1	admin	login	2026-10-31 09:27:11.354183+00
3814	1	admin	login	2026-10-31 09:30:14.012932+00
3820	1	admin	login	2026-10-31 09:36:19.050735+00
3831	1	admin	login	2026-10-31 09:47:28.157152+00
3836	1	admin	login	2026-10-31 09:52:32.387659+00
3839	1	admin	login	2026-10-31 09:55:34.892062+00
3843	1	admin	login	2026-10-31 09:59:38.195149+00
3845	1	admin	login	2026-10-31 10:01:39.796991+00
3858	1	admin	login	2026-10-31 10:14:51.247564+00
3860	1	admin	login	2026-10-31 10:16:52.802766+00
3865	1	admin	login	2026-10-31 10:21:56.900128+00
3880	1	admin	login	2026-10-31 10:37:09.211938+00
3885	1	admin	login	2026-10-31 10:42:13.390311+00
3891	1	admin	login	2026-10-31 10:48:18.486108+00
3893	1	admin	login	2026-10-31 10:50:20.217527+00
3908	1	admin	login	2026-10-31 11:05:32.768798+00
3911	1	admin	login	2026-10-31 11:08:35.38246+00
3919	1	admin	login	2026-10-31 11:16:42.065995+00
3923	1	admin	login	2026-10-31 11:20:45.395962+00
3929	1	admin	login	2026-10-31 11:26:50.658484+00
3931	1	admin	login	2026-10-31 11:28:52.290146+00
3940	1	admin	login	2026-10-31 11:37:59.861366+00
3945	1	admin	login	2026-10-31 11:43:03.885247+00
3958	1	admin	login	2026-10-31 11:56:14.676139+00
3960	1	admin	login	2026-10-31 11:58:16.395124+00
3964	1	admin	login	2026-10-31 12:02:19.736753+00
3967	1	admin	login	2026-10-31 12:05:22.181824+00
3968	1	admin	login	2026-10-31 12:06:23.037408+00
3969	1	admin	login	2026-10-31 12:07:23.854238+00
3982	1	admin	login	2026-10-31 12:20:34.782495+00
3984	1	admin	login	2026-10-31 12:22:36.39281+00
3988	1	admin	login	2026-10-31 12:26:39.833185+00
3990	1	admin	login	2026-10-31 12:28:41.573036+00
3994	1	admin	login	2026-10-31 12:32:44.790215+00
3997	1	admin	login	2026-10-31 12:35:47.296224+00
3998	1	admin	login	2026-10-31 12:36:48.195408+00
3999	1	admin	login	2026-10-31 12:37:49.039227+00
4003	1	admin	login	2026-10-31 12:41:52.197516+00
4010	1	admin	login	2026-10-31 12:48:58.199814+00
4017	1	admin	login	2026-10-31 12:56:04.216865+00
4019	1	admin	login	2026-10-31 12:58:05.902687+00
4020	1	admin	login	2026-10-31 12:59:06.687381+00
4022	1	admin	login	2026-10-31 13:01:08.341568+00
4028	1	admin	login	2026-10-31 13:07:13.258652+00
4031	1	admin	login	2026-10-31 13:10:15.693838+00
4370	1	admin	login	2026-11-01 09:12:34.818167+00
4372	1	admin	login	2026-11-01 09:14:35.392043+00
4378	1	admin	login	2026-11-01 09:20:37.415814+00
4394	1	admin	login	2026-11-01 09:36:43.631016+00
4399	1	admin	login	2026-11-01 09:41:45.735937+00
4402	1	admin	login	2026-11-01 09:44:46.955891+00
4413	1	admin	login	2026-11-01 09:55:51.482058+00
4482	1	admin	login	2026-11-01 11:05:20.181543+00
4485	1	admin	login	2026-11-01 11:08:21.739097+00
4492	1	admin	login	2026-11-01 11:15:24.351404+00
4494	1	admin	login	2026-11-01 11:17:25.277071+00
4495	1	admin	login	2026-11-01 11:18:25.679772+00
4499	1	admin	login	2026-11-01 11:22:27.257691+00
4500	1	admin	login	2026-11-01 11:23:27.726854+00
4508	1	admin	login	2026-11-01 11:31:30.95449+00
4511	1	admin	login	2026-11-01 11:34:32.112281+00
4514	1	admin	login	2026-11-01 11:37:33.277993+00
4517	1	admin	login	2026-11-01 11:40:34.735205+00
4518	1	admin	login	2026-11-01 11:41:35.123502+00
4520	1	admin	login	2026-11-01 11:43:35.926608+00
1205	1	admin	login	2026-10-29 13:24:25.077753+00
1208	1	admin	login	2026-10-29 13:27:27.6638+00
1209	1	admin	login	2026-10-29 13:28:28.473198+00
1217	1	admin	login	2026-10-29 13:36:35.398958+00
2078	1	admin	login	2026-10-30 04:09:42.810393+00
2080	1	admin	login	2026-10-30 04:11:44.444157+00
2091	1	admin	login	2026-10-30 04:22:53.353208+00
3683	1	admin	login	2026-10-31 07:17:23.919316+00
3693	1	admin	login	2026-10-31 07:27:32.137435+00
3694	1	admin	login	2026-10-31 07:28:32.98779+00
3699	1	admin	login	2026-10-31 07:33:36.951624+00
3711	1	admin	login	2026-10-31 07:45:47.063624+00
3714	1	admin	login	2026-10-31 07:48:49.609492+00
3718	1	admin	login	2026-10-31 07:52:52.949473+00
3720	1	admin	login	2026-10-31 07:54:54.513825+00
3724	1	admin	login	2026-10-31 07:58:57.726787+00
3727	1	admin	login	2026-10-31 08:02:00.25988+00
3731	1	admin	login	2026-10-31 08:06:03.647855+00
3733	1	admin	login	2026-10-31 08:08:05.240981+00
3735	1	admin	login	2026-10-31 08:10:06.895818+00
3736	1	admin	login	2026-10-31 08:11:07.680477+00
3739	1	admin	login	2026-10-31 08:14:10.256852+00
3743	1	admin	login	2026-10-31 08:18:13.699359+00
3757	1	admin	login	2026-10-31 08:32:25.400737+00
3759	1	admin	login	2026-10-31 08:34:27.024005+00
3763	1	admin	login	2026-10-31 08:38:30.403951+00
3769	1	admin	login	2026-10-31 08:44:35.505847+00
3772	1	admin	login	2026-10-31 08:47:38.069306+00
3774	1	admin	login	2026-10-31 08:49:39.840676+00
3784	1	admin	login	2026-10-31 08:59:48.821582+00
3787	1	admin	login	2026-10-31 09:02:51.237021+00
3788	1	admin	login	2026-10-31 09:03:52.016569+00
3792	1	admin	login	2026-10-31 09:07:55.374861+00
3803	1	admin	login	2026-10-31 09:19:04.55598+00
3805	1	admin	login	2026-10-31 09:21:06.132993+00
3806	1	admin	login	2026-10-31 09:22:07.011629+00
3807	1	admin	login	2026-10-31 09:23:07.86713+00
3815	1	admin	login	2026-10-31 09:31:14.796739+00
3818	1	admin	login	2026-10-31 09:34:17.486283+00
3819	1	admin	login	2026-10-31 09:35:18.283353+00
3825	1	admin	login	2026-10-31 09:41:23.282017+00
3828	1	admin	login	2026-10-31 09:44:25.674281+00
3829	1	admin	login	2026-10-31 09:45:26.43266+00
3844	1	admin	login	2026-10-31 10:00:39.01063+00
3846	1	admin	login	2026-10-31 10:02:40.616549+00
3848	1	admin	login	2026-10-31 10:04:42.384079+00
3851	1	admin	login	2026-10-31 10:07:45.018607+00
3855	1	admin	login	2026-10-31 10:11:48.492071+00
3861	1	admin	login	2026-10-31 10:17:53.606564+00
3869	1	admin	login	2026-10-31 10:26:00.125119+00
3870	1	admin	login	2026-10-31 10:27:01.000133+00
3873	1	admin	login	2026-10-31 10:30:03.427138+00
3876	1	admin	login	2026-10-31 10:33:05.921184+00
3877	1	admin	login	2026-10-31 10:34:06.715943+00
3881	1	admin	login	2026-10-31 10:38:10.129135+00
3883	1	admin	login	2026-10-31 10:40:11.786782+00
3890	1	admin	login	2026-10-31 10:47:17.717783+00
3896	1	admin	login	2026-10-31 10:53:22.686575+00
3898	1	admin	login	2026-10-31 10:55:24.347729+00
3916	1	admin	login	2026-10-31 11:13:39.470655+00
3921	1	admin	login	2026-10-31 11:18:43.658722+00
3924	1	admin	login	2026-10-31 11:21:46.215085+00
3933	1	admin	login	2026-10-31 11:30:54.111104+00
3941	1	admin	login	2026-10-31 11:39:00.678603+00
3952	1	admin	login	2026-10-31 11:50:09.648981+00
3956	1	admin	login	2026-10-31 11:54:12.941865+00
3963	1	admin	login	2026-10-31 12:01:18.857694+00
3971	1	admin	login	2026-10-31 12:09:25.550688+00
3973	1	admin	login	2026-10-31 12:11:27.276665+00
3979	1	admin	login	2026-10-31 12:17:32.255145+00
3980	1	admin	login	2026-10-31 12:18:33.137962+00
3981	1	admin	login	2026-10-31 12:19:33.998831+00
3993	1	admin	login	2026-10-31 12:31:43.987772+00
3996	1	admin	login	2026-10-31 12:34:46.469406+00
4013	1	admin	login	2026-10-31 12:52:00.75243+00
4015	1	admin	login	2026-10-31 12:54:02.418516+00
4024	1	admin	login	2026-10-31 13:03:09.89707+00
4395	1	admin	login	2026-11-01 09:37:43.984056+00
4407	1	admin	login	2026-11-01 09:49:49.11214+00
4411	1	admin	login	2026-11-01 09:53:50.524849+00
4493	1	admin	login	2026-11-01 11:16:24.89447+00
4496	1	admin	login	2026-11-01 11:19:26.046358+00
4497	1	admin	login	2026-11-01 11:20:26.47709+00
4502	1	admin	login	2026-11-01 11:25:28.543616+00
4515	1	admin	login	2026-11-01 11:38:33.722065+00
4519	1	admin	login	2026-11-01 11:42:35.520737+00
4546	1	admin	login	2026-11-01 12:09:46.698751+00
4551	1	admin	login	2026-11-01 12:14:48.597906+00
4554	1	admin	login	2026-11-01 12:17:49.961126+00
4558	1	admin	login	2026-11-01 12:21:51.478019+00
4566	1	admin	login	2026-11-01 12:29:54.782583+00
4568	1	admin	login	2026-11-01 12:31:55.766504+00
4569	1	admin	login	2026-11-01 12:32:56.170488+00
4601	1	admin	login	2026-11-01 13:05:08.956975+00
4605	1	admin	login	2026-11-01 13:09:10.493195+00
4608	1	admin	login	2026-11-01 13:12:11.881037+00
4609	1	admin	login	2026-11-01 13:13:12.267985+00
4617	1	admin	login	2026-11-01 13:21:15.506336+00
4622	1	admin	login	2026-11-01 13:26:17.537572+00
4623	1	admin	login	2026-11-01 13:27:18.035873+00
4636	1	admin	login	2026-11-01 13:40:23.261626+00
4641	1	admin	login	2026-11-07 12:29:58.598029+00
4659	1	admin	login	2026-11-18 08:32:46.33126+00
4663	1	admin	login	2026-12-18 00:40:22.280519+00
4675	1	admin	login	2026-12-18 16:06:28.856219+00
4685	1	admin	login	2026-12-18 16:16:45.503311+00
4686	1	admin	login	2026-12-18 16:17:46.230527+00
4688	1	admin	login	2026-12-18 16:19:47.817618+00
1212	1	admin	login	2026-10-29 13:31:31.029286+00
1213	1	admin	login	2026-10-29 13:32:31.836731+00
1216	1	admin	login	2026-10-29 13:35:34.489776+00
2100	1	admin	login	2026-10-30 04:32:01.183929+00
2103	1	admin	login	2026-10-30 04:35:03.634323+00
2115	1	admin	login	2026-10-30 04:47:13.523142+00
2120	1	admin	login	2026-10-30 04:52:17.781271+00
2129	1	admin	login	2026-10-30 05:01:25.205817+00
2133	1	admin	login	2026-10-30 05:05:28.705669+00
2140	1	admin	login	2026-10-30 05:12:34.288314+00
2142	1	admin	login	2026-10-30 05:14:35.993305+00
2147	1	admin	login	2026-10-30 05:19:40.04019+00
2148	1	admin	login	2026-10-30 05:20:40.917113+00
2149	1	admin	login	2026-10-30 05:21:41.759894+00
2150	1	admin	login	2026-10-30 05:22:42.556748+00
2155	1	admin	login	2026-10-30 05:27:46.545647+00
2162	1	admin	login	2026-10-30 05:34:52.25368+00
2166	1	admin	login	2026-10-30 05:38:55.532688+00
2171	1	admin	login	2026-10-30 05:43:59.73724+00
2172	1	admin	login	2026-10-30 05:45:00.54465+00
2173	1	admin	login	2026-10-30 05:46:01.359626+00
2175	1	admin	login	2026-10-30 05:48:02.949632+00
2176	1	admin	login	2026-10-30 05:49:03.75788+00
2187	1	admin	login	2026-10-30 06:00:12.902324+00
2192	1	admin	login	2026-10-30 06:05:17.064237+00
2199	1	admin	login	2026-10-30 06:12:22.843709+00
2202	1	admin	login	2026-10-30 06:15:25.15789+00
2216	1	admin	login	2026-10-30 06:29:36.934751+00
2226	1	admin	login	2026-10-30 06:39:45.169218+00
2228	1	admin	login	2026-10-30 06:41:46.831695+00
2229	1	admin	login	2026-10-30 06:42:47.623504+00
2236	1	admin	login	2026-10-30 06:49:53.448772+00
2242	1	admin	login	2026-10-30 06:55:58.35695+00
2250	1	admin	login	2026-10-30 07:04:05.301175+00
2254	1	admin	login	2026-10-30 07:08:08.575438+00
2258	1	admin	login	2026-10-30 07:12:11.954077+00
2261	1	admin	login	2026-10-30 07:15:14.492755+00
2266	1	admin	login	2026-10-30 07:20:18.690557+00
2270	1	admin	login	2026-10-30 07:24:21.919716+00
2286	1	admin	login	2026-10-30 07:40:35.485961+00
2289	1	admin	login	2026-10-30 07:43:38.091943+00
2296	1	admin	login	2026-10-30 07:50:43.834376+00
2301	1	admin	login	2026-10-30 07:55:48.154593+00
2302	1	admin	login	2026-10-30 07:56:48.948401+00
2307	1	admin	login	2026-10-30 08:01:53.304708+00
2310	1	admin	login	2026-10-30 08:04:55.918637+00
2315	1	admin	login	2026-10-30 08:10:00.28769+00
2317	1	admin	login	2026-10-30 08:12:02.042059+00
2327	1	admin	login	2026-10-30 08:22:10.404551+00
3853	1	admin	login	2026-10-31 10:09:46.820726+00
3859	1	admin	login	2026-10-31 10:15:52.040822+00
3862	1	admin	login	2026-10-31 10:18:54.424218+00
3868	1	admin	login	2026-10-31 10:24:59.358085+00
3879	1	admin	login	2026-10-31 10:36:08.363139+00
3882	1	admin	login	2026-10-31 10:39:10.943079+00
3886	1	admin	login	2026-10-31 10:43:14.285175+00
3888	1	admin	login	2026-10-31 10:45:16.031153+00
3894	1	admin	login	2026-10-31 10:51:21.046111+00
3897	1	admin	login	2026-10-31 10:54:23.46983+00
3900	1	admin	login	2026-10-31 10:57:26.039655+00
3902	1	admin	login	2026-10-31 10:59:27.700006+00
3904	1	admin	login	2026-10-31 11:01:29.346496+00
3909	1	admin	login	2026-10-31 11:06:33.599665+00
3925	1	admin	login	2026-10-31 11:22:47.056469+00
3927	1	admin	login	2026-10-31 11:24:48.888771+00
3928	1	admin	login	2026-10-31 11:25:49.76576+00
3930	1	admin	login	2026-10-31 11:27:51.431412+00
3932	1	admin	login	2026-10-31 11:29:53.232437+00
3934	1	admin	login	2026-10-31 11:31:55.021482+00
3935	1	admin	login	2026-10-31 11:32:55.806849+00
3936	1	admin	login	2026-10-31 11:33:56.591068+00
3939	1	admin	login	2026-10-31 11:36:59.023819+00
3942	1	admin	login	2026-10-31 11:40:01.499608+00
3944	1	admin	login	2026-10-31 11:42:03.041273+00
3948	1	admin	login	2026-10-31 11:46:06.351156+00
3949	1	admin	login	2026-10-31 11:47:07.210332+00
3953	1	admin	login	2026-10-31 11:51:10.417099+00
3961	1	admin	login	2026-10-31 11:59:17.190787+00
3965	1	admin	login	2026-10-31 12:03:20.511189+00
3970	1	admin	login	2026-10-31 12:08:24.743009+00
3975	1	admin	login	2026-10-31 12:13:28.918873+00
3976	1	admin	login	2026-10-31 12:14:29.703709+00
3987	1	admin	login	2026-10-31 12:25:38.994627+00
4000	1	admin	login	2026-10-31 12:38:49.812163+00
4004	1	admin	login	2026-10-31 12:42:52.984301+00
4005	1	admin	login	2026-10-31 12:43:53.794819+00
4011	1	admin	login	2026-10-31 12:49:59.077665+00
4014	1	admin	login	2026-10-31 12:53:01.627187+00
4016	1	admin	login	2026-10-31 12:55:03.363488+00
4023	1	admin	login	2026-10-31 13:02:09.103241+00
4025	1	admin	login	2026-10-31 13:04:10.696429+00
4029	1	admin	login	2026-10-31 13:08:14.036536+00
4030	1	admin	login	2026-10-31 13:09:14.810653+00
4034	1	admin	login	2026-10-31 13:12:17.408679+00
4397	1	admin	login	2026-11-01 09:39:44.94946+00
4398	1	admin	login	2026-11-01 09:40:45.340156+00
4405	1	admin	login	2026-11-01 09:47:48.395978+00
4406	1	admin	login	2026-11-01 09:48:48.739084+00
4409	1	admin	login	2026-11-01 09:51:49.792766+00
4522	1	admin	login	2026-11-01 11:45:36.744169+00
4547	1	admin	login	2026-11-01 12:10:47.052674+00
4562	1	admin	login	2026-11-01 12:25:53.235033+00
4564	1	admin	login	2026-11-01 12:27:54.039068+00
4573	1	admin	login	2026-11-01 12:36:57.600726+00
4574	1	admin	login	2026-11-01 12:37:57.966304+00
4606	1	admin	login	2026-11-01 13:10:11.097343+00
4615	1	admin	login	2026-11-01 13:19:14.763055+00
4616	1	admin	login	2026-11-01 13:20:15.129809+00
4624	1	admin	login	2026-11-01 13:28:18.418927+00
4628	1	admin	login	2026-11-01 13:32:19.853452+00
4633	1	admin	login	2026-11-01 13:37:21.986136+00
4635	1	admin	login	2026-11-01 13:39:22.747054+00
4642	1	admin	logout	2026-11-07 12:30:54.471894+00
4645	1	admin	logout	2026-11-07 12:31:05.504731+00
4648	1	admin	login	2026-11-07 12:34:00.742741+00
4664	1	admin	login	2026-12-18 10:25:29.155949+00
4676	1	admin	login	2026-12-18 16:07:30.085494+00
4680	1	admin	login	2026-12-18 16:11:37.722035+00
4689	1	admin	login	2026-12-18 16:20:48.657514+00
\.


--
-- TOC entry 4490 (class 0 OID 0)
-- Dependencies: 302
-- Name: agent_anomalies_id_seq; Type: SEQUENCE SET; Schema: public; Owner: swautomorph
--

SELECT pg_catalog.setval('public.agent_anomalies_id_seq', 1, false);


--
-- TOC entry 4491 (class 0 OID 0)
-- Dependencies: 316
-- Name: agent_baselines_id_seq; Type: SEQUENCE SET; Schema: public; Owner: swautomorph
--

SELECT pg_catalog.setval('public.agent_baselines_id_seq', 1, false);


--
-- TOC entry 4492 (class 0 OID 0)
-- Dependencies: 314
-- Name: agent_behavior_rules_id_seq; Type: SEQUENCE SET; Schema: public; Owner: swautomorph
--

SELECT pg_catalog.setval('public.agent_behavior_rules_id_seq', 1, false);


--
-- TOC entry 4493 (class 0 OID 0)
-- Dependencies: 306
-- Name: agent_cost_records_id_seq; Type: SEQUENCE SET; Schema: public; Owner: swautomorph
--

SELECT pg_catalog.setval('public.agent_cost_records_id_seq', 1, false);


--
-- TOC entry 4494 (class 0 OID 0)
-- Dependencies: 276
-- Name: agent_credentials_id_seq; Type: SEQUENCE SET; Schema: public; Owner: swautomorph
--

SELECT pg_catalog.setval('public.agent_credentials_id_seq', 1, false);


--
-- TOC entry 4495 (class 0 OID 0)
-- Dependencies: 274
-- Name: agent_events_id_seq; Type: SEQUENCE SET; Schema: public; Owner: swautomorph
--

SELECT pg_catalog.setval('public.agent_events_id_seq', 22, true);


--
-- TOC entry 4496 (class 0 OID 0)
-- Dependencies: 286
-- Name: agent_executions_id_seq; Type: SEQUENCE SET; Schema: public; Owner: swautomorph
--

SELECT pg_catalog.setval('public.agent_executions_id_seq', 6, true);


--
-- TOC entry 4497 (class 0 OID 0)
-- Dependencies: 312
-- Name: agent_ingest_tokens_id_seq; Type: SEQUENCE SET; Schema: public; Owner: swautomorph
--

SELECT pg_catalog.setval('public.agent_ingest_tokens_id_seq', 1, false);


--
-- TOC entry 4498 (class 0 OID 0)
-- Dependencies: 292
-- Name: agent_permissions_id_seq; Type: SEQUENCE SET; Schema: public; Owner: swautomorph
--

SELECT pg_catalog.setval('public.agent_permissions_id_seq', 1, false);


--
-- TOC entry 4499 (class 0 OID 0)
-- Dependencies: 280
-- Name: agent_runtimes_id_seq; Type: SEQUENCE SET; Schema: public; Owner: swautomorph
--

SELECT pg_catalog.setval('public.agent_runtimes_id_seq', 2, true);


--
-- TOC entry 4500 (class 0 OID 0)
-- Dependencies: 278
-- Name: agent_scoped_tokens_id_seq; Type: SEQUENCE SET; Schema: public; Owner: swautomorph
--

SELECT pg_catalog.setval('public.agent_scoped_tokens_id_seq', 1, false);


--
-- TOC entry 4501 (class 0 OID 0)
-- Dependencies: 288
-- Name: agent_tasks_id_seq; Type: SEQUENCE SET; Schema: public; Owner: swautomorph
--

SELECT pg_catalog.setval('public.agent_tasks_id_seq', 1, false);


--
-- TOC entry 4502 (class 0 OID 0)
-- Dependencies: 284
-- Name: agents_id_seq; Type: SEQUENCE SET; Schema: public; Owner: swautomorph
--

SELECT pg_catalog.setval('public.agents_id_seq', 2, true);


--
-- TOC entry 4503 (class 0 OID 0)
-- Dependencies: 232
-- Name: application_costs_id_seq; Type: SEQUENCE SET; Schema: public; Owner: swautomorph
--

SELECT pg_catalog.setval('public.application_costs_id_seq', 5, true);


--
-- TOC entry 4504 (class 0 OID 0)
-- Dependencies: 222
-- Name: applications_id_seq; Type: SEQUENCE SET; Schema: public; Owner: swautomorph
--

SELECT pg_catalog.setval('public.applications_id_seq', 451, true);


--
-- TOC entry 4505 (class 0 OID 0)
-- Dependencies: 296
-- Name: approval_requests_id_seq; Type: SEQUENCE SET; Schema: public; Owner: swautomorph
--

SELECT pg_catalog.setval('public.approval_requests_id_seq', 1, false);


--
-- TOC entry 4506 (class 0 OID 0)
-- Dependencies: 224
-- Name: auth_tokens_id_seq; Type: SEQUENCE SET; Schema: public; Owner: swautomorph
--

SELECT pg_catalog.setval('public.auth_tokens_id_seq', 4686, true);


--
-- TOC entry 4507 (class 0 OID 0)
-- Dependencies: 234
-- Name: billing_activities_id_seq; Type: SEQUENCE SET; Schema: public; Owner: swautomorph
--

SELECT pg_catalog.setval('public.billing_activities_id_seq', 14, true);


--
-- TOC entry 4508 (class 0 OID 0)
-- Dependencies: 242
-- Name: configuration_param_id_seq; Type: SEQUENCE SET; Schema: public; Owner: swautomorph
--

SELECT pg_catalog.setval('public.configuration_param_id_seq', 3, true);


--
-- TOC entry 4509 (class 0 OID 0)
-- Dependencies: 260
-- Name: deploy_templates_id_seq; Type: SEQUENCE SET; Schema: public; Owner: swautomorph
--

SELECT pg_catalog.setval('public.deploy_templates_id_seq', 1344, true);


--
-- TOC entry 4510 (class 0 OID 0)
-- Dependencies: 230
-- Name: deployments_id_seq; Type: SEQUENCE SET; Schema: public; Owner: swautomorph
--

SELECT pg_catalog.setval('public.deployments_id_seq', 5, true);


--
-- TOC entry 4511 (class 0 OID 0)
-- Dependencies: 282
-- Name: execution_environments_id_seq; Type: SEQUENCE SET; Schema: public; Owner: swautomorph
--

SELECT pg_catalog.setval('public.execution_environments_id_seq', 1, false);


--
-- TOC entry 4512 (class 0 OID 0)
-- Dependencies: 294
-- Name: governance_decisions_id_seq; Type: SEQUENCE SET; Schema: public; Owner: swautomorph
--

SELECT pg_catalog.setval('public.governance_decisions_id_seq', 1, false);


--
-- TOC entry 4513 (class 0 OID 0)
-- Dependencies: 290
-- Name: governance_policies_id_seq; Type: SEQUENCE SET; Schema: public; Owner: swautomorph
--

SELECT pg_catalog.setval('public.governance_policies_id_seq', 1, false);


--
-- TOC entry 4514 (class 0 OID 0)
-- Dependencies: 246
-- Name: instances_id_seq; Type: SEQUENCE SET; Schema: public; Owner: swautomorph
--

SELECT pg_catalog.setval('public.instances_id_seq', 1, false);


--
-- TOC entry 4515 (class 0 OID 0)
-- Dependencies: 240
-- Name: invoicing_id_seq; Type: SEQUENCE SET; Schema: public; Owner: swautomorph
--

SELECT pg_catalog.setval('public.invoicing_id_seq', 1, false);


--
-- TOC entry 4516 (class 0 OID 0)
-- Dependencies: 298
-- Name: mcp_servers_id_seq; Type: SEQUENCE SET; Schema: public; Owner: swautomorph
--

SELECT pg_catalog.setval('public.mcp_servers_id_seq', 1, false);


--
-- TOC entry 4517 (class 0 OID 0)
-- Dependencies: 300
-- Name: mcp_tools_id_seq; Type: SEQUENCE SET; Schema: public; Owner: swautomorph
--

SELECT pg_catalog.setval('public.mcp_tools_id_seq', 1, false);


--
-- TOC entry 4518 (class 0 OID 0)
-- Dependencies: 258
-- Name: mig_instances_id_seq; Type: SEQUENCE SET; Schema: public; Owner: swautomorph
--

SELECT pg_catalog.setval('public.mig_instances_id_seq', 1, false);


--
-- TOC entry 4519 (class 0 OID 0)
-- Dependencies: 256
-- Name: mig_profiles_id_seq; Type: SEQUENCE SET; Schema: public; Owner: swautomorph
--

SELECT pg_catalog.setval('public.mig_profiles_id_seq', 1, false);


--
-- TOC entry 4520 (class 0 OID 0)
-- Dependencies: 248
-- Name: password_reset_tokens_id_seq; Type: SEQUENCE SET; Schema: public; Owner: swautomorph
--

SELECT pg_catalog.setval('public.password_reset_tokens_id_seq', 1, false);


--
-- TOC entry 4521 (class 0 OID 0)
-- Dependencies: 238
-- Name: payment_modes_id_seq; Type: SEQUENCE SET; Schema: public; Owner: swautomorph
--

SELECT pg_catalog.setval('public.payment_modes_id_seq', 1, true);


--
-- TOC entry 4522 (class 0 OID 0)
-- Dependencies: 266
-- Name: runtime_anomalies_id_seq; Type: SEQUENCE SET; Schema: public; Owner: swautomorph
--

SELECT pg_catalog.setval('public.runtime_anomalies_id_seq', 1, false);


--
-- TOC entry 4523 (class 0 OID 0)
-- Dependencies: 262
-- Name: runtime_containers_id_seq; Type: SEQUENCE SET; Schema: public; Owner: swautomorph
--

SELECT pg_catalog.setval('public.runtime_containers_id_seq', 1, false);


--
-- TOC entry 4524 (class 0 OID 0)
-- Dependencies: 264
-- Name: runtime_observations_id_seq; Type: SEQUENCE SET; Schema: public; Owner: swautomorph
--

SELECT pg_catalog.setval('public.runtime_observations_id_seq', 1, false);


--
-- TOC entry 4525 (class 0 OID 0)
-- Dependencies: 268
-- Name: runtime_scan_runs_id_seq; Type: SEQUENCE SET; Schema: public; Owner: swautomorph
--

SELECT pg_catalog.setval('public.runtime_scan_runs_id_seq', 1, false);


--
-- TOC entry 4526 (class 0 OID 0)
-- Dependencies: 304
-- Name: security_incidents_id_seq; Type: SEQUENCE SET; Schema: public; Owner: swautomorph
--

SELECT pg_catalog.setval('public.security_incidents_id_seq', 1, false);


--
-- TOC entry 4527 (class 0 OID 0)
-- Dependencies: 253
-- Name: serverless_job_logs_id_seq; Type: SEQUENCE SET; Schema: public; Owner: swautomorph
--

SELECT pg_catalog.setval('public.serverless_job_logs_id_seq', 1, false);


--
-- TOC entry 4528 (class 0 OID 0)
-- Dependencies: 228
-- Name: servers_id_seq; Type: SEQUENCE SET; Schema: public; Owner: swautomorph
--

SELECT pg_catalog.setval('public.servers_id_seq', 1, true);


--
-- TOC entry 4529 (class 0 OID 0)
-- Dependencies: 244
-- Name: services_id_seq; Type: SEQUENCE SET; Schema: public; Owner: swautomorph
--

SELECT pg_catalog.setval('public.services_id_seq', 1, false);


--
-- TOC entry 4530 (class 0 OID 0)
-- Dependencies: 308
-- Name: supervisor_delegations_id_seq; Type: SEQUENCE SET; Schema: public; Owner: swautomorph
--

SELECT pg_catalog.setval('public.supervisor_delegations_id_seq', 1, false);


--
-- TOC entry 4531 (class 0 OID 0)
-- Dependencies: 310
-- Name: supervisor_roles_id_seq; Type: SEQUENCE SET; Schema: public; Owner: swautomorph
--

SELECT pg_catalog.setval('public.supervisor_roles_id_seq', 1, false);


--
-- TOC entry 4532 (class 0 OID 0)
-- Dependencies: 272
-- Name: tenant_members_id_seq; Type: SEQUENCE SET; Schema: public; Owner: swautomorph
--

SELECT pg_catalog.setval('public.tenant_members_id_seq', 453, true);


--
-- TOC entry 4533 (class 0 OID 0)
-- Dependencies: 270
-- Name: tenants_id_seq; Type: SEQUENCE SET; Schema: public; Owner: swautomorph
--

SELECT pg_catalog.setval('public.tenants_id_seq', 163, true);


--
-- TOC entry 4534 (class 0 OID 0)
-- Dependencies: 250
-- Name: twofa_email_codes_id_seq; Type: SEQUENCE SET; Schema: public; Owner: swautomorph
--

SELECT pg_catalog.setval('public.twofa_email_codes_id_seq', 1, false);


--
-- TOC entry 4535 (class 0 OID 0)
-- Dependencies: 226
-- Name: user_applications_id_seq; Type: SEQUENCE SET; Schema: public; Owner: swautomorph
--

SELECT pg_catalog.setval('public.user_applications_id_seq', 14, true);


--
-- TOC entry 4536 (class 0 OID 0)
-- Dependencies: 220
-- Name: users_id_seq; Type: SEQUENCE SET; Schema: public; Owner: swautomorph
--

SELECT pg_catalog.setval('public.users_id_seq', 3, true);


--
-- TOC entry 4537 (class 0 OID 0)
-- Dependencies: 236
-- Name: users_logs_id_seq; Type: SEQUENCE SET; Schema: public; Owner: swautomorph
--

SELECT pg_catalog.setval('public.users_logs_id_seq', 4692, true);


--
-- TOC entry 4069 (class 2606 OID 24315)
-- Name: agent_anomalies agent_anomalies_pkey; Type: CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.agent_anomalies
    ADD CONSTRAINT agent_anomalies_pkey PRIMARY KEY (id);


--
-- TOC entry 4101 (class 2606 OID 26522)
-- Name: agent_baselines agent_baselines_pkey; Type: CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.agent_baselines
    ADD CONSTRAINT agent_baselines_pkey PRIMARY KEY (id);


--
-- TOC entry 4097 (class 2606 OID 26482)
-- Name: agent_behavior_rules agent_behavior_rules_pkey; Type: CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.agent_behavior_rules
    ADD CONSTRAINT agent_behavior_rules_pkey PRIMARY KEY (id);


--
-- TOC entry 4078 (class 2606 OID 24614)
-- Name: agent_cost_records agent_cost_records_pkey; Type: CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.agent_cost_records
    ADD CONSTRAINT agent_cost_records_pkey PRIMARY KEY (id);


--
-- TOC entry 3995 (class 2606 OID 23842)
-- Name: agent_credentials agent_credentials_pkey; Type: CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.agent_credentials
    ADD CONSTRAINT agent_credentials_pkey PRIMARY KEY (id);


--
-- TOC entry 3980 (class 2606 OID 23808)
-- Name: agent_events agent_events_pkey; Type: CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.agent_events
    ADD CONSTRAINT agent_events_pkey PRIMARY KEY (id);


--
-- TOC entry 4025 (class 2606 OID 24043)
-- Name: agent_executions agent_executions_pkey; Type: CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.agent_executions
    ADD CONSTRAINT agent_executions_pkey PRIMARY KEY (id);


--
-- TOC entry 4091 (class 2606 OID 26439)
-- Name: agent_ingest_tokens agent_ingest_tokens_pkey; Type: CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.agent_ingest_tokens
    ADD CONSTRAINT agent_ingest_tokens_pkey PRIMARY KEY (id);


--
-- TOC entry 4093 (class 2606 OID 26441)
-- Name: agent_ingest_tokens agent_ingest_tokens_token_hash_key; Type: CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.agent_ingest_tokens
    ADD CONSTRAINT agent_ingest_tokens_token_hash_key UNIQUE (token_hash);


--
-- TOC entry 4046 (class 2606 OID 24160)
-- Name: agent_permissions agent_permissions_pkey; Type: CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.agent_permissions
    ADD CONSTRAINT agent_permissions_pkey PRIMARY KEY (id);


--
-- TOC entry 4007 (class 2606 OID 23918)
-- Name: agent_runtimes agent_runtimes_pkey; Type: CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.agent_runtimes
    ADD CONSTRAINT agent_runtimes_pkey PRIMARY KEY (id);


--
-- TOC entry 4001 (class 2606 OID 23871)
-- Name: agent_scoped_tokens agent_scoped_tokens_pkey; Type: CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.agent_scoped_tokens
    ADD CONSTRAINT agent_scoped_tokens_pkey PRIMARY KEY (id);


--
-- TOC entry 4003 (class 2606 OID 23873)
-- Name: agent_scoped_tokens agent_scoped_tokens_token_hash_key; Type: CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.agent_scoped_tokens
    ADD CONSTRAINT agent_scoped_tokens_token_hash_key UNIQUE (token_hash);


--
-- TOC entry 4032 (class 2606 OID 24096)
-- Name: agent_tasks agent_tasks_pkey; Type: CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.agent_tasks
    ADD CONSTRAINT agent_tasks_pkey PRIMARY KEY (id);


--
-- TOC entry 4017 (class 2606 OID 23997)
-- Name: agents agents_pkey; Type: CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.agents
    ADD CONSTRAINT agents_pkey PRIMARY KEY (id);


--
-- TOC entry 3888 (class 2606 OID 22024)
-- Name: application_costs application_costs_pkey; Type: CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.application_costs
    ADD CONSTRAINT application_costs_pkey PRIMARY KEY (id);


--
-- TOC entry 3860 (class 2606 OID 21916)
-- Name: applications applications_name_key; Type: CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.applications
    ADD CONSTRAINT applications_name_key UNIQUE (name);


--
-- TOC entry 3862 (class 2606 OID 21914)
-- Name: applications applications_pkey; Type: CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.applications
    ADD CONSTRAINT applications_pkey PRIMARY KEY (id);


--
-- TOC entry 4055 (class 2606 OID 24218)
-- Name: approval_requests approval_requests_pkey; Type: CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.approval_requests
    ADD CONSTRAINT approval_requests_pkey PRIMARY KEY (id);


--
-- TOC entry 3865 (class 2606 OID 21928)
-- Name: auth_tokens auth_tokens_pkey; Type: CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.auth_tokens
    ADD CONSTRAINT auth_tokens_pkey PRIMARY KEY (id);


--
-- TOC entry 3867 (class 2606 OID 21930)
-- Name: auth_tokens auth_tokens_token_hash_key; Type: CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.auth_tokens
    ADD CONSTRAINT auth_tokens_token_hash_key UNIQUE (token_hash);


--
-- TOC entry 3890 (class 2606 OID 22041)
-- Name: billing_activities billing_activities_pkey; Type: CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.billing_activities
    ADD CONSTRAINT billing_activities_pkey PRIMARY KEY (id);


--
-- TOC entry 3903 (class 2606 OID 22120)
-- Name: configuration configuration_pkey; Type: CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.configuration
    ADD CONSTRAINT configuration_pkey PRIMARY KEY (param_id);


--
-- TOC entry 3948 (class 2606 OID 22403)
-- Name: deploy_templates deploy_templates_pkey; Type: CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.deploy_templates
    ADD CONSTRAINT deploy_templates_pkey PRIMARY KEY (id);


--
-- TOC entry 3950 (class 2606 OID 22405)
-- Name: deploy_templates deploy_templates_template_id_key; Type: CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.deploy_templates
    ADD CONSTRAINT deploy_templates_template_id_key UNIQUE (template_id);


--
-- TOC entry 3881 (class 2606 OID 21997)
-- Name: deployments deployments_pkey; Type: CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.deployments
    ADD CONSTRAINT deployments_pkey PRIMARY KEY (id);


--
-- TOC entry 4012 (class 2606 OID 23960)
-- Name: execution_environments execution_environments_pkey; Type: CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.execution_environments
    ADD CONSTRAINT execution_environments_pkey PRIMARY KEY (id);


--
-- TOC entry 4051 (class 2606 OID 24191)
-- Name: governance_decisions governance_decisions_pkey; Type: CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.governance_decisions
    ADD CONSTRAINT governance_decisions_pkey PRIMARY KEY (id);


--
-- TOC entry 4041 (class 2606 OID 24139)
-- Name: governance_policies governance_policies_pkey; Type: CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.governance_policies
    ADD CONSTRAINT governance_policies_pkey PRIMARY KEY (id);


--
-- TOC entry 3914 (class 2606 OID 22161)
-- Name: instances instances_pkey; Type: CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.instances
    ADD CONSTRAINT instances_pkey PRIMARY KEY (id);


--
-- TOC entry 3916 (class 2606 OID 22163)
-- Name: instances instances_service_id_instance_id_key; Type: CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.instances
    ADD CONSTRAINT instances_service_id_instance_id_key UNIQUE (service_id, instance_id);


--
-- TOC entry 3901 (class 2606 OID 22100)
-- Name: invoicing invoicing_pkey; Type: CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.invoicing
    ADD CONSTRAINT invoicing_pkey PRIMARY KEY (id);


--
-- TOC entry 4060 (class 2606 OID 24249)
-- Name: mcp_servers mcp_servers_pkey; Type: CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.mcp_servers
    ADD CONSTRAINT mcp_servers_pkey PRIMARY KEY (id);


--
-- TOC entry 4065 (class 2606 OID 24278)
-- Name: mcp_tools mcp_tools_pkey; Type: CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.mcp_tools
    ADD CONSTRAINT mcp_tools_pkey PRIMARY KEY (id);


--
-- TOC entry 3944 (class 2606 OID 22348)
-- Name: mig_instances mig_instances_pkey; Type: CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.mig_instances
    ADD CONSTRAINT mig_instances_pkey PRIMARY KEY (id);


--
-- TOC entry 3946 (class 2606 OID 22350)
-- Name: mig_instances mig_instances_server_id_instance_uuid_key; Type: CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.mig_instances
    ADD CONSTRAINT mig_instances_server_id_instance_uuid_key UNIQUE (server_id, instance_uuid);


--
-- TOC entry 3939 (class 2606 OID 22326)
-- Name: mig_profiles mig_profiles_pkey; Type: CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.mig_profiles
    ADD CONSTRAINT mig_profiles_pkey PRIMARY KEY (id);


--
-- TOC entry 3941 (class 2606 OID 22328)
-- Name: mig_profiles mig_profiles_server_id_profile_name_key; Type: CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.mig_profiles
    ADD CONSTRAINT mig_profiles_server_id_profile_name_key UNIQUE (server_id, profile_name);


--
-- TOC entry 3920 (class 2606 OID 22212)
-- Name: password_reset_tokens password_reset_tokens_pkey; Type: CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.password_reset_tokens
    ADD CONSTRAINT password_reset_tokens_pkey PRIMARY KEY (id);


--
-- TOC entry 3922 (class 2606 OID 22214)
-- Name: password_reset_tokens password_reset_tokens_token_hash_key; Type: CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.password_reset_tokens
    ADD CONSTRAINT password_reset_tokens_token_hash_key UNIQUE (token_hash);


--
-- TOC entry 3899 (class 2606 OID 22082)
-- Name: payment_modes payment_modes_pkey; Type: CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.payment_modes
    ADD CONSTRAINT payment_modes_pkey PRIMARY KEY (id);


--
-- TOC entry 3965 (class 2606 OID 22488)
-- Name: runtime_anomalies runtime_anomalies_pkey; Type: CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.runtime_anomalies
    ADD CONSTRAINT runtime_anomalies_pkey PRIMARY KEY (id);


--
-- TOC entry 3956 (class 2606 OID 22435)
-- Name: runtime_containers runtime_containers_pkey; Type: CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.runtime_containers
    ADD CONSTRAINT runtime_containers_pkey PRIMARY KEY (id);


--
-- TOC entry 3961 (class 2606 OID 22461)
-- Name: runtime_observations runtime_observations_pkey; Type: CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.runtime_observations
    ADD CONSTRAINT runtime_observations_pkey PRIMARY KEY (id);


--
-- TOC entry 3968 (class 2606 OID 22508)
-- Name: runtime_scan_runs runtime_scan_runs_pkey; Type: CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.runtime_scan_runs
    ADD CONSTRAINT runtime_scan_runs_pkey PRIMARY KEY (id);


--
-- TOC entry 4076 (class 2606 OID 24347)
-- Name: security_incidents security_incidents_pkey; Type: CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.security_incidents
    ADD CONSTRAINT security_incidents_pkey PRIMARY KEY (id);


--
-- TOC entry 3934 (class 2606 OID 22291)
-- Name: serverless_job_logs serverless_job_logs_pkey; Type: CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.serverless_job_logs
    ADD CONSTRAINT serverless_job_logs_pkey PRIMARY KEY (id);


--
-- TOC entry 3936 (class 2606 OID 22306)
-- Name: serverless_job_results serverless_job_results_pkey; Type: CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.serverless_job_results
    ADD CONSTRAINT serverless_job_results_pkey PRIMARY KEY (job_id);


--
-- TOC entry 3931 (class 2606 OID 22263)
-- Name: serverless_jobs serverless_jobs_pkey; Type: CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.serverless_jobs
    ADD CONSTRAINT serverless_jobs_pkey PRIMARY KEY (id);


--
-- TOC entry 3877 (class 2606 OID 21978)
-- Name: servers servers_pkey; Type: CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.servers
    ADD CONSTRAINT servers_pkey PRIMARY KEY (id);


--
-- TOC entry 3879 (class 2606 OID 21980)
-- Name: servers servers_server_ip_key; Type: CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.servers
    ADD CONSTRAINT servers_server_ip_key UNIQUE (server_ip);


--
-- TOC entry 3906 (class 2606 OID 22139)
-- Name: services services_name_user_id_key; Type: CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.services
    ADD CONSTRAINT services_name_user_id_key UNIQUE (name, user_id);


--
-- TOC entry 3908 (class 2606 OID 22137)
-- Name: services services_pkey; Type: CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.services
    ADD CONSTRAINT services_pkey PRIMARY KEY (id);


--
-- TOC entry 4086 (class 2606 OID 24642)
-- Name: supervisor_delegations supervisor_delegations_pkey; Type: CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.supervisor_delegations
    ADD CONSTRAINT supervisor_delegations_pkey PRIMARY KEY (id);


--
-- TOC entry 4088 (class 2606 OID 24672)
-- Name: supervisor_roles supervisor_roles_pkey; Type: CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.supervisor_roles
    ADD CONSTRAINT supervisor_roles_pkey PRIMARY KEY (id);


--
-- TOC entry 3976 (class 2606 OID 23767)
-- Name: tenant_members tenant_members_pkey; Type: CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.tenant_members
    ADD CONSTRAINT tenant_members_pkey PRIMARY KEY (id);


--
-- TOC entry 3970 (class 2606 OID 23749)
-- Name: tenants tenants_pkey; Type: CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.tenants
    ADD CONSTRAINT tenants_pkey PRIMARY KEY (id);


--
-- TOC entry 3972 (class 2606 OID 23751)
-- Name: tenants tenants_slug_key; Type: CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.tenants
    ADD CONSTRAINT tenants_slug_key UNIQUE (slug);


--
-- TOC entry 3926 (class 2606 OID 22236)
-- Name: twofa_email_codes twofa_email_codes_pkey; Type: CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.twofa_email_codes
    ADD CONSTRAINT twofa_email_codes_pkey PRIMARY KEY (id);


--
-- TOC entry 4103 (class 2606 OID 26524)
-- Name: agent_baselines uq_agent_baseline; Type: CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.agent_baselines
    ADD CONSTRAINT uq_agent_baseline UNIQUE (tenant_id, agent_id, metric);


--
-- TOC entry 3999 (class 2606 OID 23844)
-- Name: agent_credentials uq_agent_credential_name; Type: CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.agent_credentials
    ADD CONSTRAINT uq_agent_credential_name UNIQUE (tenant_id, name);


--
-- TOC entry 3992 (class 2606 OID 23810)
-- Name: agent_events uq_agent_event; Type: CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.agent_events
    ADD CONSTRAINT uq_agent_event UNIQUE (tenant_id, event_id);


--
-- TOC entry 4030 (class 2606 OID 24045)
-- Name: agent_executions uq_agent_execution_ref; Type: CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.agent_executions
    ADD CONSTRAINT uq_agent_execution_ref UNIQUE (tenant_id, execution_ref);


--
-- TOC entry 4021 (class 2606 OID 23999)
-- Name: agents uq_agent_identity; Type: CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.agents
    ADD CONSTRAINT uq_agent_identity UNIQUE (tenant_id, identity);


--
-- TOC entry 4023 (class 2606 OID 24001)
-- Name: agents uq_agent_name; Type: CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.agents
    ADD CONSTRAINT uq_agent_name UNIQUE (tenant_id, name);


--
-- TOC entry 4049 (class 2606 OID 24162)
-- Name: agent_permissions uq_agent_permission; Type: CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.agent_permissions
    ADD CONSTRAINT uq_agent_permission UNIQUE (tenant_id, agent_id, action_glob);


--
-- TOC entry 4010 (class 2606 OID 23920)
-- Name: agent_runtimes uq_agent_runtime; Type: CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.agent_runtimes
    ADD CONSTRAINT uq_agent_runtime UNIQUE (tenant_id, identifier);


--
-- TOC entry 4039 (class 2606 OID 24098)
-- Name: agent_tasks uq_agent_task_ref; Type: CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.agent_tasks
    ADD CONSTRAINT uq_agent_task_ref UNIQUE (tenant_id, task_ref);


--
-- TOC entry 4015 (class 2606 OID 23962)
-- Name: execution_environments uq_execution_environment; Type: CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.execution_environments
    ADD CONSTRAINT uq_execution_environment UNIQUE (tenant_id, name);


--
-- TOC entry 4044 (class 2606 OID 24141)
-- Name: governance_policies uq_governance_policy_version; Type: CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.governance_policies
    ADD CONSTRAINT uq_governance_policy_version UNIQUE (tenant_id, name, version);


--
-- TOC entry 4062 (class 2606 OID 24251)
-- Name: mcp_servers uq_mcp_server; Type: CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.mcp_servers
    ADD CONSTRAINT uq_mcp_server UNIQUE (tenant_id, name);


--
-- TOC entry 4067 (class 2606 OID 24280)
-- Name: mcp_tools uq_mcp_tool; Type: CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.mcp_tools
    ADD CONSTRAINT uq_mcp_tool UNIQUE (tenant_id, server_id, tool_name);


--
-- TOC entry 3958 (class 2606 OID 22437)
-- Name: runtime_containers uq_runtime_container; Type: CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.runtime_containers
    ADD CONSTRAINT uq_runtime_container UNIQUE (server_id, container_id);


--
-- TOC entry 3978 (class 2606 OID 23769)
-- Name: tenant_members uq_tenant_member; Type: CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.tenant_members
    ADD CONSTRAINT uq_tenant_member UNIQUE (tenant_id, user_id);


--
-- TOC entry 3873 (class 2606 OID 21949)
-- Name: user_applications user_applications_pkey; Type: CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.user_applications
    ADD CONSTRAINT user_applications_pkey PRIMARY KEY (id);


--
-- TOC entry 3875 (class 2606 OID 21951)
-- Name: user_applications user_applications_user_id_application_id_key; Type: CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.user_applications
    ADD CONSTRAINT user_applications_user_id_application_id_key UNIQUE (user_id, application_id);


--
-- TOC entry 3854 (class 2606 OID 21901)
-- Name: users users_email_key; Type: CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_email_key UNIQUE (email);


--
-- TOC entry 3897 (class 2606 OID 22063)
-- Name: users_logs users_logs_pkey; Type: CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.users_logs
    ADD CONSTRAINT users_logs_pkey PRIMARY KEY (id);


--
-- TOC entry 3856 (class 2606 OID 21897)
-- Name: users users_pkey; Type: CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_pkey PRIMARY KEY (id);


--
-- TOC entry 3858 (class 2606 OID 21899)
-- Name: users users_username_key; Type: CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_username_key UNIQUE (username);


--
-- TOC entry 4070 (class 1259 OID 24322)
-- Name: idx_agent_anomalies_agent; Type: INDEX; Schema: public; Owner: swautomorph
--

CREATE INDEX idx_agent_anomalies_agent ON public.agent_anomalies USING btree (tenant_id, agent_identity);


--
-- TOC entry 4071 (class 1259 OID 26540)
-- Name: idx_agent_anomalies_agent_db; Type: INDEX; Schema: public; Owner: swautomorph
--

CREATE INDEX idx_agent_anomalies_agent_db ON public.agent_anomalies USING btree (tenant_id, agent_db_id, detected_at DESC);


--
-- TOC entry 4072 (class 1259 OID 24321)
-- Name: idx_agent_anomalies_tenant; Type: INDEX; Schema: public; Owner: swautomorph
--

CREATE INDEX idx_agent_anomalies_tenant ON public.agent_anomalies USING btree (tenant_id, detected_at DESC);


--
-- TOC entry 4098 (class 1259 OID 26503)
-- Name: idx_agent_behavior_rules_agent; Type: INDEX; Schema: public; Owner: swautomorph
--

CREATE INDEX idx_agent_behavior_rules_agent ON public.agent_behavior_rules USING btree (tenant_id, agent_id);


--
-- TOC entry 4099 (class 1259 OID 26502)
-- Name: idx_agent_behavior_rules_tenant; Type: INDEX; Schema: public; Owner: swautomorph
--

CREATE INDEX idx_agent_behavior_rules_tenant ON public.agent_behavior_rules USING btree (tenant_id, rule_key);


--
-- TOC entry 4079 (class 1259 OID 24622)
-- Name: idx_agent_cost_records_delegation; Type: INDEX; Schema: public; Owner: swautomorph
--

CREATE INDEX idx_agent_cost_records_delegation ON public.agent_cost_records USING btree (tenant_id, delegation_id);


--
-- TOC entry 4080 (class 1259 OID 24621)
-- Name: idx_agent_cost_records_parent; Type: INDEX; Schema: public; Owner: swautomorph
--

CREATE INDEX idx_agent_cost_records_parent ON public.agent_cost_records USING btree (tenant_id, parent_task_id);


--
-- TOC entry 4081 (class 1259 OID 24620)
-- Name: idx_agent_cost_records_tenant; Type: INDEX; Schema: public; Owner: swautomorph
--

CREATE INDEX idx_agent_cost_records_tenant ON public.agent_cost_records USING btree (tenant_id, created_at DESC);


--
-- TOC entry 3996 (class 1259 OID 23851)
-- Name: idx_agent_credentials_agent; Type: INDEX; Schema: public; Owner: swautomorph
--

CREATE INDEX idx_agent_credentials_agent ON public.agent_credentials USING btree (tenant_id, agent_id);


--
-- TOC entry 3997 (class 1259 OID 23850)
-- Name: idx_agent_credentials_tenant; Type: INDEX; Schema: public; Owner: swautomorph
--

CREATE INDEX idx_agent_credentials_tenant ON public.agent_credentials USING btree (tenant_id);


--
-- TOC entry 3981 (class 1259 OID 23817)
-- Name: idx_agent_events_agent; Type: INDEX; Schema: public; Owner: swautomorph
--

CREATE INDEX idx_agent_events_agent ON public.agent_events USING btree (tenant_id, agent_id, occurred_at DESC);


--
-- TOC entry 3982 (class 1259 OID 26420)
-- Name: idx_agent_events_agent_category; Type: INDEX; Schema: public; Owner: swautomorph
--

CREATE INDEX idx_agent_events_agent_category ON public.agent_events USING btree (tenant_id, agent_id, category, occurred_at DESC);


--
-- TOC entry 3983 (class 1259 OID 23818)
-- Name: idx_agent_events_correlation; Type: INDEX; Schema: public; Owner: swautomorph
--

CREATE INDEX idx_agent_events_correlation ON public.agent_events USING btree (correlation_id);


--
-- TOC entry 3984 (class 1259 OID 26418)
-- Name: idx_agent_events_session; Type: INDEX; Schema: public; Owner: swautomorph
--

CREATE INDEX idx_agent_events_session ON public.agent_events USING btree (tenant_id, session_id, occurred_at) WHERE (session_id IS NOT NULL);


--
-- TOC entry 3985 (class 1259 OID 23820)
-- Name: idx_agent_events_severity; Type: INDEX; Schema: public; Owner: swautomorph
--

CREATE INDEX idx_agent_events_severity ON public.agent_events USING btree (tenant_id, severity);


--
-- TOC entry 3986 (class 1259 OID 26419)
-- Name: idx_agent_events_severity_time; Type: INDEX; Schema: public; Owner: swautomorph
--

CREATE INDEX idx_agent_events_severity_time ON public.agent_events USING btree (tenant_id, severity, occurred_at DESC);


--
-- TOC entry 3987 (class 1259 OID 23816)
-- Name: idx_agent_events_tenant_time; Type: INDEX; Schema: public; Owner: swautomorph
--

CREATE INDEX idx_agent_events_tenant_time ON public.agent_events USING btree (tenant_id, occurred_at DESC);


--
-- TOC entry 3988 (class 1259 OID 26417)
-- Name: idx_agent_events_trace; Type: INDEX; Schema: public; Owner: swautomorph
--

CREATE INDEX idx_agent_events_trace ON public.agent_events USING btree (tenant_id, trace_id) WHERE (trace_id IS NOT NULL);


--
-- TOC entry 3989 (class 1259 OID 23819)
-- Name: idx_agent_events_type; Type: INDEX; Schema: public; Owner: swautomorph
--

CREATE INDEX idx_agent_events_type ON public.agent_events USING btree (tenant_id, event_type);


--
-- TOC entry 3990 (class 1259 OID 26544)
-- Name: idx_agent_events_unsealed; Type: INDEX; Schema: public; Owner: swautomorph
--

CREATE INDEX idx_agent_events_unsealed ON public.agent_events USING btree (tenant_id, id) WHERE (record_hash IS NULL);


--
-- TOC entry 4026 (class 1259 OID 24061)
-- Name: idx_agent_executions_agent; Type: INDEX; Schema: public; Owner: swautomorph
--

CREATE INDEX idx_agent_executions_agent ON public.agent_executions USING btree (agent_id, started_at DESC);


--
-- TOC entry 4027 (class 1259 OID 26408)
-- Name: idx_agent_executions_running; Type: INDEX; Schema: public; Owner: swautomorph
--

CREATE INDEX idx_agent_executions_running ON public.agent_executions USING btree (tenant_id, status) WHERE ((status)::text = 'RUNNING'::text);


--
-- TOC entry 4028 (class 1259 OID 24062)
-- Name: idx_agent_executions_tenant; Type: INDEX; Schema: public; Owner: swautomorph
--

CREATE INDEX idx_agent_executions_tenant ON public.agent_executions USING btree (tenant_id, status);


--
-- TOC entry 4094 (class 1259 OID 26457)
-- Name: idx_agent_ingest_tokens_agent; Type: INDEX; Schema: public; Owner: swautomorph
--

CREATE INDEX idx_agent_ingest_tokens_agent ON public.agent_ingest_tokens USING btree (tenant_id, agent_id);


--
-- TOC entry 4095 (class 1259 OID 26458)
-- Name: idx_agent_ingest_tokens_expiry; Type: INDEX; Schema: public; Owner: swautomorph
--

CREATE INDEX idx_agent_ingest_tokens_expiry ON public.agent_ingest_tokens USING btree (expires_at);


--
-- TOC entry 4047 (class 1259 OID 24173)
-- Name: idx_agent_permissions_agent; Type: INDEX; Schema: public; Owner: swautomorph
--

CREATE INDEX idx_agent_permissions_agent ON public.agent_permissions USING btree (tenant_id, agent_id);


--
-- TOC entry 4008 (class 1259 OID 23926)
-- Name: idx_agent_runtimes_tenant; Type: INDEX; Schema: public; Owner: swautomorph
--

CREATE INDEX idx_agent_runtimes_tenant ON public.agent_runtimes USING btree (tenant_id);


--
-- TOC entry 4004 (class 1259 OID 23884)
-- Name: idx_agent_scoped_tokens_cred; Type: INDEX; Schema: public; Owner: swautomorph
--

CREATE INDEX idx_agent_scoped_tokens_cred ON public.agent_scoped_tokens USING btree (credential_id);


--
-- TOC entry 4005 (class 1259 OID 23885)
-- Name: idx_agent_scoped_tokens_expiry; Type: INDEX; Schema: public; Owner: swautomorph
--

CREATE INDEX idx_agent_scoped_tokens_expiry ON public.agent_scoped_tokens USING btree (expires_at);


--
-- TOC entry 4033 (class 1259 OID 24116)
-- Name: idx_agent_tasks_agent; Type: INDEX; Schema: public; Owner: swautomorph
--

CREATE INDEX idx_agent_tasks_agent ON public.agent_tasks USING btree (tenant_id, agent_id, created_at DESC);


--
-- TOC entry 4034 (class 1259 OID 24115)
-- Name: idx_agent_tasks_claim; Type: INDEX; Schema: public; Owner: swautomorph
--

CREATE INDEX idx_agent_tasks_claim ON public.agent_tasks USING btree (status, priority, created_at) WHERE ((status)::text = 'pending'::text);


--
-- TOC entry 4035 (class 1259 OID 26409)
-- Name: idx_agent_tasks_lease; Type: INDEX; Schema: public; Owner: swautomorph
--

CREATE INDEX idx_agent_tasks_lease ON public.agent_tasks USING btree (status, lease_expires_at) WHERE ((status)::text = ANY ((ARRAY['claimed'::character varying, 'running'::character varying])::text[]));


--
-- TOC entry 4036 (class 1259 OID 24625)
-- Name: idx_agent_tasks_parent; Type: INDEX; Schema: public; Owner: swautomorph
--

CREATE INDEX idx_agent_tasks_parent ON public.agent_tasks USING btree (tenant_id, parent_task_id) WHERE (parent_task_id IS NOT NULL);


--
-- TOC entry 4018 (class 1259 OID 24023)
-- Name: idx_agents_status; Type: INDEX; Schema: public; Owner: swautomorph
--

CREATE INDEX idx_agents_status ON public.agents USING btree (tenant_id, status);


--
-- TOC entry 4019 (class 1259 OID 24022)
-- Name: idx_agents_tenant; Type: INDEX; Schema: public; Owner: swautomorph
--

CREATE INDEX idx_agents_tenant ON public.agents USING btree (tenant_id);


--
-- TOC entry 3863 (class 1259 OID 22182)
-- Name: idx_applications_url; Type: INDEX; Schema: public; Owner: swautomorph
--

CREATE INDEX idx_applications_url ON public.applications USING btree (url);


--
-- TOC entry 4056 (class 1259 OID 26542)
-- Name: idx_approval_requests_binding; Type: INDEX; Schema: public; Owner: swautomorph
--

CREATE INDEX idx_approval_requests_binding ON public.approval_requests USING btree (tenant_id, params_hash, status) WHERE (consumed_at IS NULL);


--
-- TOC entry 4057 (class 1259 OID 24230)
-- Name: idx_approval_requests_hash; Type: INDEX; Schema: public; Owner: swautomorph
--

CREATE INDEX idx_approval_requests_hash ON public.approval_requests USING btree (tenant_id, params_hash);


--
-- TOC entry 4058 (class 1259 OID 24229)
-- Name: idx_approval_requests_tenant; Type: INDEX; Schema: public; Owner: swautomorph
--

CREATE INDEX idx_approval_requests_tenant ON public.approval_requests USING btree (tenant_id, status, created_at DESC);


--
-- TOC entry 3868 (class 1259 OID 22181)
-- Name: idx_auth_tokens_expires_at; Type: INDEX; Schema: public; Owner: swautomorph
--

CREATE INDEX idx_auth_tokens_expires_at ON public.auth_tokens USING btree (expires_at);


--
-- TOC entry 3869 (class 1259 OID 22180)
-- Name: idx_auth_tokens_user_id; Type: INDEX; Schema: public; Owner: swautomorph
--

CREATE INDEX idx_auth_tokens_user_id ON public.auth_tokens USING btree (user_id);


--
-- TOC entry 3891 (class 1259 OID 22191)
-- Name: idx_billing_activities_application_id; Type: INDEX; Schema: public; Owner: swautomorph
--

CREATE INDEX idx_billing_activities_application_id ON public.billing_activities USING btree (application_id);


--
-- TOC entry 3892 (class 1259 OID 22192)
-- Name: idx_billing_activities_created_at; Type: INDEX; Schema: public; Owner: swautomorph
--

CREATE INDEX idx_billing_activities_created_at ON public.billing_activities USING btree (created_at);


--
-- TOC entry 3893 (class 1259 OID 22190)
-- Name: idx_billing_activities_user_id; Type: INDEX; Schema: public; Owner: swautomorph
--

CREATE INDEX idx_billing_activities_user_id ON public.billing_activities USING btree (user_id);


--
-- TOC entry 3951 (class 1259 OID 22406)
-- Name: idx_deploy_templates_type; Type: INDEX; Schema: public; Owner: swautomorph
--

CREATE INDEX idx_deploy_templates_type ON public.deploy_templates USING btree (app_type);


--
-- TOC entry 3882 (class 1259 OID 22186)
-- Name: idx_deployments_application_id; Type: INDEX; Schema: public; Owner: swautomorph
--

CREATE INDEX idx_deployments_application_id ON public.deployments USING btree (application_id);


--
-- TOC entry 3883 (class 1259 OID 22189)
-- Name: idx_deployments_backups_history; Type: INDEX; Schema: public; Owner: swautomorph
--

CREATE INDEX idx_deployments_backups_history ON public.deployments USING gin (backups_history);


--
-- TOC entry 3884 (class 1259 OID 22187)
-- Name: idx_deployments_server_id; Type: INDEX; Schema: public; Owner: swautomorph
--

CREATE INDEX idx_deployments_server_id ON public.deployments USING btree (server_id);


--
-- TOC entry 3885 (class 1259 OID 22188)
-- Name: idx_deployments_status; Type: INDEX; Schema: public; Owner: swautomorph
--

CREATE INDEX idx_deployments_status ON public.deployments USING btree (status);


--
-- TOC entry 3886 (class 1259 OID 22185)
-- Name: idx_deployments_user_id; Type: INDEX; Schema: public; Owner: swautomorph
--

CREATE INDEX idx_deployments_user_id ON public.deployments USING btree (user_id);


--
-- TOC entry 4013 (class 1259 OID 23968)
-- Name: idx_execution_environments_tenant; Type: INDEX; Schema: public; Owner: swautomorph
--

CREATE INDEX idx_execution_environments_tenant ON public.execution_environments USING btree (tenant_id);


--
-- TOC entry 4052 (class 1259 OID 24198)
-- Name: idx_governance_decisions_agent; Type: INDEX; Schema: public; Owner: swautomorph
--

CREATE INDEX idx_governance_decisions_agent ON public.governance_decisions USING btree (tenant_id, agent_identity);


--
-- TOC entry 4053 (class 1259 OID 24197)
-- Name: idx_governance_decisions_tenant; Type: INDEX; Schema: public; Owner: swautomorph
--

CREATE INDEX idx_governance_decisions_tenant ON public.governance_decisions USING btree (tenant_id, decided_at DESC);


--
-- TOC entry 4042 (class 1259 OID 24147)
-- Name: idx_governance_policies_tenant; Type: INDEX; Schema: public; Owner: swautomorph
--

CREATE INDEX idx_governance_policies_tenant ON public.governance_policies USING btree (tenant_id, enabled);


--
-- TOC entry 3909 (class 1259 OID 25345)
-- Name: idx_instances_needs_attention; Type: INDEX; Schema: public; Owner: swautomorph
--

CREATE INDEX idx_instances_needs_attention ON public.instances USING btree (needs_attention);


--
-- TOC entry 3910 (class 1259 OID 22177)
-- Name: idx_instances_server_id; Type: INDEX; Schema: public; Owner: swautomorph
--

CREATE INDEX idx_instances_server_id ON public.instances USING btree (server_id);


--
-- TOC entry 3911 (class 1259 OID 22176)
-- Name: idx_instances_service_id; Type: INDEX; Schema: public; Owner: swautomorph
--

CREATE INDEX idx_instances_service_id ON public.instances USING btree (service_id);


--
-- TOC entry 3912 (class 1259 OID 22178)
-- Name: idx_instances_status; Type: INDEX; Schema: public; Owner: swautomorph
--

CREATE INDEX idx_instances_status ON public.instances USING btree (status);


--
-- TOC entry 4063 (class 1259 OID 24291)
-- Name: idx_mcp_tools_tenant; Type: INDEX; Schema: public; Owner: swautomorph
--

CREATE INDEX idx_mcp_tools_tenant ON public.mcp_tools USING btree (tenant_id, server_id);


--
-- TOC entry 3942 (class 1259 OID 22356)
-- Name: idx_mig_instances_server_id; Type: INDEX; Schema: public; Owner: swautomorph
--

CREATE INDEX idx_mig_instances_server_id ON public.mig_instances USING btree (server_id);


--
-- TOC entry 3937 (class 1259 OID 22334)
-- Name: idx_mig_profiles_server_id; Type: INDEX; Schema: public; Owner: swautomorph
--

CREATE INDEX idx_mig_profiles_server_id ON public.mig_profiles USING btree (server_id);


--
-- TOC entry 3917 (class 1259 OID 22221)
-- Name: idx_password_reset_tokens_expires_at; Type: INDEX; Schema: public; Owner: swautomorph
--

CREATE INDEX idx_password_reset_tokens_expires_at ON public.password_reset_tokens USING btree (expires_at);


--
-- TOC entry 3918 (class 1259 OID 22220)
-- Name: idx_password_reset_tokens_user_id; Type: INDEX; Schema: public; Owner: swautomorph
--

CREATE INDEX idx_password_reset_tokens_user_id ON public.password_reset_tokens USING btree (user_id);


--
-- TOC entry 3962 (class 1259 OID 22494)
-- Name: idx_runtime_anomalies_container; Type: INDEX; Schema: public; Owner: swautomorph
--

CREATE INDEX idx_runtime_anomalies_container ON public.runtime_anomalies USING btree (container_pk, detected_at);


--
-- TOC entry 3963 (class 1259 OID 22495)
-- Name: idx_runtime_anomalies_status; Type: INDEX; Schema: public; Owner: swautomorph
--

CREATE INDEX idx_runtime_anomalies_status ON public.runtime_anomalies USING btree (status);


--
-- TOC entry 3952 (class 1259 OID 22445)
-- Name: idx_runtime_containers_classification; Type: INDEX; Schema: public; Owner: swautomorph
--

CREATE INDEX idx_runtime_containers_classification ON public.runtime_containers USING btree (classification);


--
-- TOC entry 3953 (class 1259 OID 22443)
-- Name: idx_runtime_containers_server; Type: INDEX; Schema: public; Owner: swautomorph
--

CREATE INDEX idx_runtime_containers_server ON public.runtime_containers USING btree (server_id);


--
-- TOC entry 3954 (class 1259 OID 22444)
-- Name: idx_runtime_containers_state; Type: INDEX; Schema: public; Owner: swautomorph
--

CREATE INDEX idx_runtime_containers_state ON public.runtime_containers USING btree (state);


--
-- TOC entry 3959 (class 1259 OID 22467)
-- Name: idx_runtime_observations_container; Type: INDEX; Schema: public; Owner: swautomorph
--

CREATE INDEX idx_runtime_observations_container ON public.runtime_observations USING btree (container_pk, observed_at);


--
-- TOC entry 3966 (class 1259 OID 22514)
-- Name: idx_runtime_scan_runs_server; Type: INDEX; Schema: public; Owner: swautomorph
--

CREATE INDEX idx_runtime_scan_runs_server ON public.runtime_scan_runs USING btree (server_id, started_at);


--
-- TOC entry 4074 (class 1259 OID 24353)
-- Name: idx_security_incidents_tenant; Type: INDEX; Schema: public; Owner: swautomorph
--

CREATE INDEX idx_security_incidents_tenant ON public.security_incidents USING btree (tenant_id, created_at DESC);


--
-- TOC entry 3932 (class 1259 OID 22297)
-- Name: idx_serverless_job_logs_job_id; Type: INDEX; Schema: public; Owner: swautomorph
--

CREATE INDEX idx_serverless_job_logs_job_id ON public.serverless_job_logs USING btree (job_id, created_at);


--
-- TOC entry 3927 (class 1259 OID 22276)
-- Name: idx_serverless_jobs_pending; Type: INDEX; Schema: public; Owner: swautomorph
--

CREATE INDEX idx_serverless_jobs_pending ON public.serverless_jobs USING btree (status, created_at) WHERE (status = 'pending'::text);


--
-- TOC entry 3928 (class 1259 OID 22274)
-- Name: idx_serverless_jobs_status; Type: INDEX; Schema: public; Owner: swautomorph
--

CREATE INDEX idx_serverless_jobs_status ON public.serverless_jobs USING btree (status);


--
-- TOC entry 3929 (class 1259 OID 22275)
-- Name: idx_serverless_jobs_user_id; Type: INDEX; Schema: public; Owner: swautomorph
--

CREATE INDEX idx_serverless_jobs_user_id ON public.serverless_jobs USING btree (user_id);


--
-- TOC entry 3904 (class 1259 OID 22175)
-- Name: idx_services_name; Type: INDEX; Schema: public; Owner: swautomorph
--

CREATE INDEX idx_services_name ON public.services USING btree (name);


--
-- TOC entry 4082 (class 1259 OID 24655)
-- Name: idx_supervisor_delegations_child; Type: INDEX; Schema: public; Owner: swautomorph
--

CREATE INDEX idx_supervisor_delegations_child ON public.supervisor_delegations USING btree (tenant_id, child_task_id);


--
-- TOC entry 4083 (class 1259 OID 24653)
-- Name: idx_supervisor_delegations_parent; Type: INDEX; Schema: public; Owner: swautomorph
--

CREATE INDEX idx_supervisor_delegations_parent ON public.supervisor_delegations USING btree (tenant_id, parent_task_id);


--
-- TOC entry 4084 (class 1259 OID 24654)
-- Name: idx_supervisor_delegations_ref; Type: INDEX; Schema: public; Owner: swautomorph
--

CREATE INDEX idx_supervisor_delegations_ref ON public.supervisor_delegations USING btree (tenant_id, delegation_ref);


--
-- TOC entry 3973 (class 1259 OID 23781)
-- Name: idx_tenant_members_tenant; Type: INDEX; Schema: public; Owner: swautomorph
--

CREATE INDEX idx_tenant_members_tenant ON public.tenant_members USING btree (tenant_id);


--
-- TOC entry 3974 (class 1259 OID 23780)
-- Name: idx_tenant_members_user; Type: INDEX; Schema: public; Owner: swautomorph
--

CREATE INDEX idx_tenant_members_user ON public.tenant_members USING btree (user_id);


--
-- TOC entry 3923 (class 1259 OID 22243)
-- Name: idx_twofa_email_codes_expires_at; Type: INDEX; Schema: public; Owner: swautomorph
--

CREATE INDEX idx_twofa_email_codes_expires_at ON public.twofa_email_codes USING btree (expires_at);


--
-- TOC entry 3924 (class 1259 OID 22242)
-- Name: idx_twofa_email_codes_user_id; Type: INDEX; Schema: public; Owner: swautomorph
--

CREATE INDEX idx_twofa_email_codes_user_id ON public.twofa_email_codes USING btree (user_id);


--
-- TOC entry 3870 (class 1259 OID 22184)
-- Name: idx_user_applications_application_id; Type: INDEX; Schema: public; Owner: swautomorph
--

CREATE INDEX idx_user_applications_application_id ON public.user_applications USING btree (application_id);


--
-- TOC entry 3871 (class 1259 OID 22183)
-- Name: idx_user_applications_user_id; Type: INDEX; Schema: public; Owner: swautomorph
--

CREATE INDEX idx_user_applications_user_id ON public.user_applications USING btree (user_id);


--
-- TOC entry 3851 (class 1259 OID 22179)
-- Name: idx_users_email; Type: INDEX; Schema: public; Owner: swautomorph
--

CREATE INDEX idx_users_email ON public.users USING btree (email);


--
-- TOC entry 3894 (class 1259 OID 22194)
-- Name: idx_users_logs_datetime; Type: INDEX; Schema: public; Owner: swautomorph
--

CREATE INDEX idx_users_logs_datetime ON public.users_logs USING btree (datetime);


--
-- TOC entry 3895 (class 1259 OID 22193)
-- Name: idx_users_logs_user_id; Type: INDEX; Schema: public; Owner: swautomorph
--

CREATE INDEX idx_users_logs_user_id ON public.users_logs USING btree (user_id);


--
-- TOC entry 3852 (class 1259 OID 22174)
-- Name: idx_users_username; Type: INDEX; Schema: public; Owner: swautomorph
--

CREATE INDEX idx_users_username ON public.users USING btree (username);


--
-- TOC entry 4073 (class 1259 OID 26541)
-- Name: uq_agent_anomalies_dedupe; Type: INDEX; Schema: public; Owner: swautomorph
--

CREATE UNIQUE INDEX uq_agent_anomalies_dedupe ON public.agent_anomalies USING btree (tenant_id, dedupe_key) WHERE (dedupe_key IS NOT NULL);


--
-- TOC entry 3993 (class 1259 OID 26543)
-- Name: uq_agent_events_chain_seq; Type: INDEX; Schema: public; Owner: swautomorph
--

CREATE UNIQUE INDEX uq_agent_events_chain_seq ON public.agent_events USING btree (tenant_id, chain_seq) WHERE (chain_seq IS NOT NULL);


--
-- TOC entry 4037 (class 1259 OID 24114)
-- Name: uq_agent_task_idempotency; Type: INDEX; Schema: public; Owner: swautomorph
--

CREATE UNIQUE INDEX uq_agent_task_idempotency ON public.agent_tasks USING btree (tenant_id, idempotency_key) WHERE (idempotency_key IS NOT NULL);


--
-- TOC entry 4089 (class 1259 OID 24678)
-- Name: uq_supervisor_roles_name; Type: INDEX; Schema: public; Owner: swautomorph
--

CREATE UNIQUE INDEX uq_supervisor_roles_name ON public.supervisor_roles USING btree (tenant_id, name);


--
-- TOC entry 4178 (class 2620 OID 28467)
-- Name: agent_events trg_agent_events_guard_update; Type: TRIGGER; Schema: public; Owner: swautomorph
--

CREATE TRIGGER trg_agent_events_guard_update BEFORE UPDATE ON public.agent_events FOR EACH ROW EXECUTE FUNCTION public.agent_events_guard_update();


--
-- TOC entry 4175 (class 2620 OID 22197)
-- Name: application_costs update_application_costs_updated_at; Type: TRIGGER; Schema: public; Owner: swautomorph
--

CREATE TRIGGER update_application_costs_updated_at BEFORE UPDATE ON public.application_costs FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();


--
-- TOC entry 4174 (class 2620 OID 22196)
-- Name: deployments update_deployments_updated_at; Type: TRIGGER; Schema: public; Owner: swautomorph
--

CREATE TRIGGER update_deployments_updated_at BEFORE UPDATE ON public.deployments FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();


--
-- TOC entry 4177 (class 2620 OID 22199)
-- Name: instances update_instances_updated_at; Type: TRIGGER; Schema: public; Owner: swautomorph
--

CREATE TRIGGER update_instances_updated_at BEFORE UPDATE ON public.instances FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();


--
-- TOC entry 4176 (class 2620 OID 22198)
-- Name: services update_services_updated_at; Type: TRIGGER; Schema: public; Owner: swautomorph
--

CREATE TRIGGER update_services_updated_at BEFORE UPDATE ON public.services FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();


--
-- TOC entry 4159 (class 2606 OID 24316)
-- Name: agent_anomalies agent_anomalies_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.agent_anomalies
    ADD CONSTRAINT agent_anomalies_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id) ON DELETE CASCADE;


--
-- TOC entry 4171 (class 2606 OID 26530)
-- Name: agent_baselines agent_baselines_agent_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.agent_baselines
    ADD CONSTRAINT agent_baselines_agent_id_fkey FOREIGN KEY (agent_id) REFERENCES public.agents(id) ON DELETE CASCADE;


--
-- TOC entry 4172 (class 2606 OID 26535)
-- Name: agent_baselines agent_baselines_reset_by_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.agent_baselines
    ADD CONSTRAINT agent_baselines_reset_by_user_id_fkey FOREIGN KEY (reset_by_user_id) REFERENCES public.users(id) ON DELETE SET NULL;


--
-- TOC entry 4173 (class 2606 OID 26525)
-- Name: agent_baselines agent_baselines_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.agent_baselines
    ADD CONSTRAINT agent_baselines_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id) ON DELETE CASCADE;


--
-- TOC entry 4168 (class 2606 OID 26488)
-- Name: agent_behavior_rules agent_behavior_rules_agent_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.agent_behavior_rules
    ADD CONSTRAINT agent_behavior_rules_agent_id_fkey FOREIGN KEY (agent_id) REFERENCES public.agents(id) ON DELETE CASCADE;


--
-- TOC entry 4169 (class 2606 OID 26493)
-- Name: agent_behavior_rules agent_behavior_rules_created_by_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.agent_behavior_rules
    ADD CONSTRAINT agent_behavior_rules_created_by_user_id_fkey FOREIGN KEY (created_by_user_id) REFERENCES public.users(id) ON DELETE SET NULL;


--
-- TOC entry 4170 (class 2606 OID 26483)
-- Name: agent_behavior_rules agent_behavior_rules_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.agent_behavior_rules
    ADD CONSTRAINT agent_behavior_rules_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id) ON DELETE CASCADE;


--
-- TOC entry 4161 (class 2606 OID 24615)
-- Name: agent_cost_records agent_cost_records_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.agent_cost_records
    ADD CONSTRAINT agent_cost_records_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id) ON DELETE CASCADE;


--
-- TOC entry 4135 (class 2606 OID 23845)
-- Name: agent_credentials agent_credentials_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.agent_credentials
    ADD CONSTRAINT agent_credentials_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id) ON DELETE CASCADE;


--
-- TOC entry 4134 (class 2606 OID 23811)
-- Name: agent_events agent_events_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.agent_events
    ADD CONSTRAINT agent_events_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id) ON DELETE CASCADE;


--
-- TOC entry 4144 (class 2606 OID 24051)
-- Name: agent_executions agent_executions_agent_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.agent_executions
    ADD CONSTRAINT agent_executions_agent_id_fkey FOREIGN KEY (agent_id) REFERENCES public.agents(id) ON DELETE CASCADE;


--
-- TOC entry 4145 (class 2606 OID 24056)
-- Name: agent_executions agent_executions_server_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.agent_executions
    ADD CONSTRAINT agent_executions_server_id_fkey FOREIGN KEY (server_id) REFERENCES public.servers(id) ON DELETE SET NULL;


--
-- TOC entry 4146 (class 2606 OID 24046)
-- Name: agent_executions agent_executions_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.agent_executions
    ADD CONSTRAINT agent_executions_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id) ON DELETE CASCADE;


--
-- TOC entry 4165 (class 2606 OID 26447)
-- Name: agent_ingest_tokens agent_ingest_tokens_agent_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.agent_ingest_tokens
    ADD CONSTRAINT agent_ingest_tokens_agent_id_fkey FOREIGN KEY (agent_id) REFERENCES public.agents(id) ON DELETE CASCADE;


--
-- TOC entry 4166 (class 2606 OID 26452)
-- Name: agent_ingest_tokens agent_ingest_tokens_created_by_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.agent_ingest_tokens
    ADD CONSTRAINT agent_ingest_tokens_created_by_user_id_fkey FOREIGN KEY (created_by_user_id) REFERENCES public.users(id) ON DELETE SET NULL;


--
-- TOC entry 4167 (class 2606 OID 26442)
-- Name: agent_ingest_tokens agent_ingest_tokens_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.agent_ingest_tokens
    ADD CONSTRAINT agent_ingest_tokens_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id) ON DELETE CASCADE;


--
-- TOC entry 4151 (class 2606 OID 24168)
-- Name: agent_permissions agent_permissions_agent_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.agent_permissions
    ADD CONSTRAINT agent_permissions_agent_id_fkey FOREIGN KEY (agent_id) REFERENCES public.agents(id) ON DELETE CASCADE;


--
-- TOC entry 4152 (class 2606 OID 24163)
-- Name: agent_permissions agent_permissions_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.agent_permissions
    ADD CONSTRAINT agent_permissions_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id) ON DELETE CASCADE;


--
-- TOC entry 4138 (class 2606 OID 23921)
-- Name: agent_runtimes agent_runtimes_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.agent_runtimes
    ADD CONSTRAINT agent_runtimes_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id) ON DELETE CASCADE;


--
-- TOC entry 4136 (class 2606 OID 23879)
-- Name: agent_scoped_tokens agent_scoped_tokens_credential_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.agent_scoped_tokens
    ADD CONSTRAINT agent_scoped_tokens_credential_id_fkey FOREIGN KEY (credential_id) REFERENCES public.agent_credentials(id) ON DELETE CASCADE;


--
-- TOC entry 4137 (class 2606 OID 23874)
-- Name: agent_scoped_tokens agent_scoped_tokens_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.agent_scoped_tokens
    ADD CONSTRAINT agent_scoped_tokens_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id) ON DELETE CASCADE;


--
-- TOC entry 4147 (class 2606 OID 24104)
-- Name: agent_tasks agent_tasks_agent_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.agent_tasks
    ADD CONSTRAINT agent_tasks_agent_id_fkey FOREIGN KEY (agent_id) REFERENCES public.agents(id) ON DELETE CASCADE;


--
-- TOC entry 4148 (class 2606 OID 24109)
-- Name: agent_tasks agent_tasks_initiator_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.agent_tasks
    ADD CONSTRAINT agent_tasks_initiator_user_id_fkey FOREIGN KEY (initiator_user_id) REFERENCES public.users(id) ON DELETE SET NULL;


--
-- TOC entry 4149 (class 2606 OID 24099)
-- Name: agent_tasks agent_tasks_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.agent_tasks
    ADD CONSTRAINT agent_tasks_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id) ON DELETE CASCADE;


--
-- TOC entry 4140 (class 2606 OID 24012)
-- Name: agents agents_environment_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.agents
    ADD CONSTRAINT agents_environment_id_fkey FOREIGN KEY (environment_id) REFERENCES public.execution_environments(id) ON DELETE SET NULL;


--
-- TOC entry 4141 (class 2606 OID 24017)
-- Name: agents agents_owner_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.agents
    ADD CONSTRAINT agents_owner_user_id_fkey FOREIGN KEY (owner_user_id) REFERENCES public.users(id) ON DELETE SET NULL;


--
-- TOC entry 4142 (class 2606 OID 24007)
-- Name: agents agents_runtime_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.agents
    ADD CONSTRAINT agents_runtime_id_fkey FOREIGN KEY (runtime_id) REFERENCES public.agent_runtimes(id) ON DELETE RESTRICT;


--
-- TOC entry 4143 (class 2606 OID 24002)
-- Name: agents agents_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.agents
    ADD CONSTRAINT agents_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id) ON DELETE CASCADE;


--
-- TOC entry 4110 (class 2606 OID 28448)
-- Name: application_costs application_costs_application_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.application_costs
    ADD CONSTRAINT application_costs_application_id_fkey FOREIGN KEY (application_id) REFERENCES public.applications(id) ON DELETE CASCADE DEFERRABLE;


--
-- TOC entry 4154 (class 2606 OID 24224)
-- Name: approval_requests approval_requests_approver_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.approval_requests
    ADD CONSTRAINT approval_requests_approver_user_id_fkey FOREIGN KEY (approver_user_id) REFERENCES public.users(id) ON DELETE SET NULL;


--
-- TOC entry 4155 (class 2606 OID 24219)
-- Name: approval_requests approval_requests_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.approval_requests
    ADD CONSTRAINT approval_requests_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id) ON DELETE CASCADE;


--
-- TOC entry 4104 (class 2606 OID 21931)
-- Name: auth_tokens auth_tokens_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.auth_tokens
    ADD CONSTRAINT auth_tokens_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- TOC entry 4111 (class 2606 OID 28453)
-- Name: billing_activities billing_activities_application_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.billing_activities
    ADD CONSTRAINT billing_activities_application_id_fkey FOREIGN KEY (application_id) REFERENCES public.applications(id) ON DELETE CASCADE DEFERRABLE;


--
-- TOC entry 4112 (class 2606 OID 22042)
-- Name: billing_activities billing_activities_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.billing_activities
    ADD CONSTRAINT billing_activities_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- TOC entry 4107 (class 2606 OID 28443)
-- Name: deployments deployments_application_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.deployments
    ADD CONSTRAINT deployments_application_id_fkey FOREIGN KEY (application_id) REFERENCES public.applications(id) ON DELETE SET NULL DEFERRABLE;


--
-- TOC entry 4108 (class 2606 OID 22008)
-- Name: deployments deployments_server_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.deployments
    ADD CONSTRAINT deployments_server_id_fkey FOREIGN KEY (server_id) REFERENCES public.servers(id) ON DELETE SET NULL;


--
-- TOC entry 4109 (class 2606 OID 21998)
-- Name: deployments deployments_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.deployments
    ADD CONSTRAINT deployments_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- TOC entry 4139 (class 2606 OID 23963)
-- Name: execution_environments execution_environments_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.execution_environments
    ADD CONSTRAINT execution_environments_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id) ON DELETE CASCADE;


--
-- TOC entry 4122 (class 2606 OID 22269)
-- Name: serverless_jobs fk_user; Type: FK CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.serverless_jobs
    ADD CONSTRAINT fk_user FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- TOC entry 4153 (class 2606 OID 24192)
-- Name: governance_decisions governance_decisions_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.governance_decisions
    ADD CONSTRAINT governance_decisions_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id) ON DELETE CASCADE;


--
-- TOC entry 4150 (class 2606 OID 24142)
-- Name: governance_policies governance_policies_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.governance_policies
    ADD CONSTRAINT governance_policies_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id) ON DELETE CASCADE;


--
-- TOC entry 4118 (class 2606 OID 22164)
-- Name: instances instances_server_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.instances
    ADD CONSTRAINT instances_server_id_fkey FOREIGN KEY (server_id) REFERENCES public.servers(id);


--
-- TOC entry 4119 (class 2606 OID 22169)
-- Name: instances instances_service_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.instances
    ADD CONSTRAINT instances_service_id_fkey FOREIGN KEY (service_id) REFERENCES public.services(id) ON DELETE CASCADE;


--
-- TOC entry 4115 (class 2606 OID 22106)
-- Name: invoicing invoicing_payment_mode_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.invoicing
    ADD CONSTRAINT invoicing_payment_mode_id_fkey FOREIGN KEY (payment_mode_id) REFERENCES public.payment_modes(id) ON DELETE SET NULL;


--
-- TOC entry 4116 (class 2606 OID 22101)
-- Name: invoicing invoicing_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.invoicing
    ADD CONSTRAINT invoicing_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- TOC entry 4156 (class 2606 OID 24252)
-- Name: mcp_servers mcp_servers_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.mcp_servers
    ADD CONSTRAINT mcp_servers_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id) ON DELETE CASCADE;


--
-- TOC entry 4157 (class 2606 OID 24286)
-- Name: mcp_tools mcp_tools_server_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.mcp_tools
    ADD CONSTRAINT mcp_tools_server_id_fkey FOREIGN KEY (server_id) REFERENCES public.mcp_servers(id) ON DELETE CASCADE;


--
-- TOC entry 4158 (class 2606 OID 24281)
-- Name: mcp_tools mcp_tools_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.mcp_tools
    ADD CONSTRAINT mcp_tools_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id) ON DELETE CASCADE;


--
-- TOC entry 4127 (class 2606 OID 22351)
-- Name: mig_instances mig_instances_server_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.mig_instances
    ADD CONSTRAINT mig_instances_server_id_fkey FOREIGN KEY (server_id) REFERENCES public.servers(id) ON DELETE CASCADE;


--
-- TOC entry 4126 (class 2606 OID 22329)
-- Name: mig_profiles mig_profiles_server_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.mig_profiles
    ADD CONSTRAINT mig_profiles_server_id_fkey FOREIGN KEY (server_id) REFERENCES public.servers(id) ON DELETE CASCADE;


--
-- TOC entry 4120 (class 2606 OID 22215)
-- Name: password_reset_tokens password_reset_tokens_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.password_reset_tokens
    ADD CONSTRAINT password_reset_tokens_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- TOC entry 4114 (class 2606 OID 22083)
-- Name: payment_modes payment_modes_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.payment_modes
    ADD CONSTRAINT payment_modes_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- TOC entry 4130 (class 2606 OID 22489)
-- Name: runtime_anomalies runtime_anomalies_container_pk_fkey; Type: FK CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.runtime_anomalies
    ADD CONSTRAINT runtime_anomalies_container_pk_fkey FOREIGN KEY (container_pk) REFERENCES public.runtime_containers(id) ON DELETE CASCADE;


--
-- TOC entry 4128 (class 2606 OID 22438)
-- Name: runtime_containers runtime_containers_server_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.runtime_containers
    ADD CONSTRAINT runtime_containers_server_id_fkey FOREIGN KEY (server_id) REFERENCES public.servers(id) ON DELETE CASCADE;


--
-- TOC entry 4129 (class 2606 OID 22462)
-- Name: runtime_observations runtime_observations_container_pk_fkey; Type: FK CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.runtime_observations
    ADD CONSTRAINT runtime_observations_container_pk_fkey FOREIGN KEY (container_pk) REFERENCES public.runtime_containers(id) ON DELETE CASCADE;


--
-- TOC entry 4131 (class 2606 OID 22509)
-- Name: runtime_scan_runs runtime_scan_runs_server_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.runtime_scan_runs
    ADD CONSTRAINT runtime_scan_runs_server_id_fkey FOREIGN KEY (server_id) REFERENCES public.servers(id) ON DELETE SET NULL;


--
-- TOC entry 4160 (class 2606 OID 24348)
-- Name: security_incidents security_incidents_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.security_incidents
    ADD CONSTRAINT security_incidents_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id) ON DELETE CASCADE;


--
-- TOC entry 4124 (class 2606 OID 22292)
-- Name: serverless_job_logs serverless_job_logs_job_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.serverless_job_logs
    ADD CONSTRAINT serverless_job_logs_job_id_fkey FOREIGN KEY (job_id) REFERENCES public.serverless_jobs(id) ON DELETE CASCADE;


--
-- TOC entry 4125 (class 2606 OID 22307)
-- Name: serverless_job_results serverless_job_results_job_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.serverless_job_results
    ADD CONSTRAINT serverless_job_results_job_id_fkey FOREIGN KEY (job_id) REFERENCES public.serverless_jobs(id) ON DELETE CASCADE;


--
-- TOC entry 4123 (class 2606 OID 22264)
-- Name: serverless_jobs serverless_jobs_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.serverless_jobs
    ADD CONSTRAINT serverless_jobs_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- TOC entry 4117 (class 2606 OID 22140)
-- Name: services services_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.services
    ADD CONSTRAINT services_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- TOC entry 4162 (class 2606 OID 24648)
-- Name: supervisor_delegations supervisor_delegations_child_task_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.supervisor_delegations
    ADD CONSTRAINT supervisor_delegations_child_task_id_fkey FOREIGN KEY (child_task_id) REFERENCES public.agent_tasks(id) ON DELETE CASCADE;


--
-- TOC entry 4163 (class 2606 OID 24643)
-- Name: supervisor_delegations supervisor_delegations_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.supervisor_delegations
    ADD CONSTRAINT supervisor_delegations_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id) ON DELETE CASCADE;


--
-- TOC entry 4164 (class 2606 OID 24673)
-- Name: supervisor_roles supervisor_roles_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.supervisor_roles
    ADD CONSTRAINT supervisor_roles_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id) ON DELETE CASCADE;


--
-- TOC entry 4132 (class 2606 OID 23770)
-- Name: tenant_members tenant_members_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.tenant_members
    ADD CONSTRAINT tenant_members_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id) ON DELETE CASCADE;


--
-- TOC entry 4133 (class 2606 OID 23775)
-- Name: tenant_members tenant_members_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.tenant_members
    ADD CONSTRAINT tenant_members_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- TOC entry 4121 (class 2606 OID 22237)
-- Name: twofa_email_codes twofa_email_codes_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.twofa_email_codes
    ADD CONSTRAINT twofa_email_codes_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- TOC entry 4105 (class 2606 OID 28438)
-- Name: user_applications user_applications_application_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.user_applications
    ADD CONSTRAINT user_applications_application_id_fkey FOREIGN KEY (application_id) REFERENCES public.applications(id) ON DELETE CASCADE DEFERRABLE;


--
-- TOC entry 4106 (class 2606 OID 21952)
-- Name: user_applications user_applications_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.user_applications
    ADD CONSTRAINT user_applications_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- TOC entry 4113 (class 2606 OID 22064)
-- Name: users_logs users_logs_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: swautomorph
--

ALTER TABLE ONLY public.users_logs
    ADD CONSTRAINT users_logs_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


-- Completed on 2026-12-18 16:24:21 UTC

--
-- PostgreSQL database dump complete
--

\unrestrict t4AEIddEtdveLVRDNTWcMaz6HVFt9GeRbLCK5nfOUE8TTqD405HGatGIaQOwAvn

