--
-- PostgreSQL database dump
--

\restrict RqWXKKW9xVwDXhmyu1k2j65uEFPGZZXgUs9mD5xJhcfT0iRnEARywtSN8trFH0f

-- Dumped from database version 18.7 (Ubuntu 18.7-0ubuntu0.26.04.1)
-- Dumped by pg_dump version 18.7 (Ubuntu 18.7-0ubuntu0.26.04.1)

-- Started on 2026-12-17 20:33:18 UTC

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
-- TOC entry 4331 (class 0 OID 0)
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
-- TOC entry 4332 (class 0 OID 0)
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
-- TOC entry 4333 (class 0 OID 0)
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
-- TOC entry 4334 (class 0 OID 0)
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
-- TOC entry 4335 (class 0 OID 0)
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
-- TOC entry 4336 (class 0 OID 0)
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
-- TOC entry 4337 (class 0 OID 0)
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
-- TOC entry 4338 (class 0 OID 0)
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
-- TOC entry 4339 (class 0 OID 0)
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
-- TOC entry 4340 (class 0 OID 0)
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
-- TOC entry 4341 (class 0 OID 0)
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
-- TOC entry 4342 (class 0 OID 0)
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
-- TOC entry 4343 (class 0 OID 0)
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
-- TOC entry 4344 (class 0 OID 0)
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
-- TOC entry 4345 (class 0 OID 0)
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
-- TOC entry 4346 (class 0 OID 0)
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
-- TOC entry 4347 (class 0 OID 0)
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
-- TOC entry 4348 (class 0 OID 0)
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
-- TOC entry 4349 (class 0 OID 0)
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
-- TOC entry 4350 (class 0 OID 0)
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
-- TOC entry 4351 (class 0 OID 0)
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
-- TOC entry 4352 (class 0 OID 0)
-- Dependencies: 231
-- Name: COLUMN deployments.modification_history; Type: COMMENT; Schema: public; Owner: swautomorph
--

COMMENT ON COLUMN public.deployments.modification_history IS 'JSON array containing modification history with branch names and Gitea URLs';


--
-- TOC entry 4353 (class 0 OID 0)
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
-- TOC entry 4354 (class 0 OID 0)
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
-- TOC entry 4355 (class 0 OID 0)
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
-- TOC entry 4356 (class 0 OID 0)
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
-- TOC entry 4357 (class 0 OID 0)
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
-- TOC entry 4358 (class 0 OID 0)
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
-- TOC entry 4359 (class 0 OID 0)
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
-- TOC entry 4360 (class 0 OID 0)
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
-- TOC entry 4361 (class 0 OID 0)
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
-- TOC entry 4362 (class 0 OID 0)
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
-- TOC entry 4363 (class 0 OID 0)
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
-- TOC entry 4364 (class 0 OID 0)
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
-- TOC entry 4365 (class 0 OID 0)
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
-- TOC entry 4366 (class 0 OID 0)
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
-- TOC entry 4367 (class 0 OID 0)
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
-- TOC entry 4368 (class 0 OID 0)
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
-- TOC entry 4369 (class 0 OID 0)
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
-- TOC entry 4370 (class 0 OID 0)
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
-- TOC entry 4371 (class 0 OID 0)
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
-- TOC entry 4372 (class 0 OID 0)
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
-- TOC entry 4373 (class 0 OID 0)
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
-- TOC entry 4374 (class 0 OID 0)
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
-- TOC entry 4375 (class 0 OID 0)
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
-- TOC entry 4376 (class 0 OID 0)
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
-- TOC entry 4377 (class 0 OID 0)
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
-- TOC entry 4378 (class 0 OID 0)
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
-- TOC entry 4379 (class 0 OID 0)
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
-- TOC entry 4380 (class 0 OID 0)
-- Dependencies: 227
-- Name: COLUMN user_applications.http_port3; Type: COMMENT; Schema: public; Owner: swautomorph
--

COMMENT ON COLUMN public.user_applications.http_port3 IS 'Third HTTP port allocated to the application';


--
-- TOC entry 4381 (class 0 OID 0)
-- Dependencies: 227
-- Name: COLUMN user_applications.https_port3; Type: COMMENT; Schema: public; Owner: swautomorph
--

COMMENT ON COLUMN public.user_applications.https_port3 IS 'Third HTTPS port allocated to the application';


--
-- TOC entry 4382 (class 0 OID 0)
-- Dependencies: 227
-- Name: COLUMN user_applications.http_port4; Type: COMMENT; Schema: public; Owner: swautomorph
--

COMMENT ON COLUMN public.user_applications.http_port4 IS 'Fourth HTTP port allocated to the application';


--
-- TOC entry 4383 (class 0 OID 0)
-- Dependencies: 227
-- Name: COLUMN user_applications.https_port4; Type: COMMENT; Schema: public; Owner: swautomorph
--

COMMENT ON COLUMN public.user_applications.https_port4 IS 'Fourth HTTPS port allocated to the application';


--
-- TOC entry 4384 (class 0 OID 0)
-- Dependencies: 227
-- Name: COLUMN user_applications.http_port5; Type: COMMENT; Schema: public; Owner: swautomorph
--

COMMENT ON COLUMN public.user_applications.http_port5 IS 'Fifth HTTP port allocated to the application';


--
-- TOC entry 4385 (class 0 OID 0)
-- Dependencies: 227
-- Name: COLUMN user_applications.https_port5; Type: COMMENT; Schema: public; Owner: swautomorph
--

COMMENT ON COLUMN public.user_applications.https_port5 IS 'Fifth HTTPS port allocated to the application';


--
-- TOC entry 4386 (class 0 OID 0)
-- Dependencies: 227
-- Name: COLUMN user_applications.http_port6; Type: COMMENT; Schema: public; Owner: swautomorph
--

COMMENT ON COLUMN public.user_applications.http_port6 IS 'Sixth HTTP port allocated to the application';


--
-- TOC entry 4387 (class 0 OID 0)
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
-- TOC entry 4388 (class 0 OID 0)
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
-- TOC entry 4389 (class 0 OID 0)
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
-- TOC entry 4390 (class 0 OID 0)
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
-- TOC entry 4178 (class 2620 OID 28017)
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
-- TOC entry 4110 (class 2606 OID 27998)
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
-- TOC entry 4111 (class 2606 OID 28003)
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
-- TOC entry 4107 (class 2606 OID 27993)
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
-- TOC entry 4105 (class 2606 OID 27988)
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


-- Completed on 2026-12-17 20:33:18 UTC

--
-- PostgreSQL database dump complete
--

\unrestrict RqWXKKW9xVwDXhmyu1k2j65uEFPGZZXgUs9mD5xJhcfT0iRnEARywtSN8trFH0f

