-- scripts/db/bootstrap.sql
-- SmartFinance database bootstrap script
-- Sets up isolated schemas (core and ai), owner and runtime roles,
-- default privileges, and revokes public schema access.
-- References: 001/T014, 003/T028, INV-5, Rubric #58

-- Role passwords can be passed via psql variables or default to dev values.
\if :{?sf_core_password}
\else
  \set sf_core_password 'sf_core_dev'
\endif

\if :{?sf_core_app_password}
\else
  \set sf_core_app_password 'sf_core_app_dev'
\endif

\if :{?sf_ai_password}
\else
  \set sf_ai_password 'sf_ai_dev'
\endif

\if :{?sf_ai_app_password}
\else
  \set sf_ai_app_password 'sf_ai_app_dev'
\endif

-- 1. Create Roles
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'sf_core') THEN
        CREATE ROLE sf_core WITH LOGIN;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'sf_core_app') THEN
        CREATE ROLE sf_core_app WITH LOGIN;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'sf_ai') THEN
        CREATE ROLE sf_ai WITH LOGIN;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'sf_ai_app') THEN
        CREATE ROLE sf_ai_app WITH LOGIN;
    END IF;
END $$;

ALTER ROLE sf_core WITH PASSWORD :'sf_core_password';
ALTER ROLE sf_core_app WITH PASSWORD :'sf_core_app_password';
ALTER ROLE sf_ai WITH PASSWORD :'sf_ai_password';
ALTER ROLE sf_ai_app WITH PASSWORD :'sf_ai_app_password';

-- 2. Schemas and Ownership
CREATE SCHEMA IF NOT EXISTS core AUTHORIZATION sf_core;
CREATE SCHEMA IF NOT EXISTS ai AUTHORIZATION sf_ai;

-- 3. Search Paths
ALTER ROLE sf_core SET search_path = core, public;
ALTER ROLE sf_core_app SET search_path = core, public;
ALTER ROLE sf_ai SET search_path = ai, public;
ALTER ROLE sf_ai_app SET search_path = ai, public;

-- 4. Schema USAGE Grants for runtime roles
GRANT USAGE ON SCHEMA core TO sf_core_app;
GRANT USAGE ON SCHEMA ai TO sf_ai_app;

-- 5. Default Privileges for sf_core in schema core (sf_core_app gets DML + sequences)
ALTER DEFAULT PRIVILEGES FOR ROLE sf_core IN SCHEMA core
    GRANT SELECT, INSERT, UPDATE, DELETE ON TABLES TO sf_core_app;

ALTER DEFAULT PRIVILEGES FOR ROLE sf_core IN SCHEMA core
    GRANT USAGE, SELECT ON SEQUENCES TO sf_core_app;

-- 6. Default Privileges for sf_ai in schema ai (sf_ai_app gets DML + sequences)
ALTER DEFAULT PRIVILEGES FOR ROLE sf_ai IN SCHEMA ai
    GRANT SELECT, INSERT, UPDATE, DELETE ON TABLES TO sf_ai_app;

ALTER DEFAULT PRIVILEGES FOR ROLE sf_ai IN SCHEMA ai
    GRANT USAGE, SELECT ON SEQUENCES TO sf_ai_app;

-- 7. Revoke public permissions (least privilege)
REVOKE ALL ON SCHEMA public FROM PUBLIC;

-- 8. Enable pgvector in ai schema if extension is available
DO $$
BEGIN
    CREATE EXTENSION IF NOT EXISTS vector SCHEMA ai;
EXCEPTION WHEN OTHERS THEN
    RAISE NOTICE 'pgvector extension not installed or could not be loaded: %', SQLERRM;
END $$;
