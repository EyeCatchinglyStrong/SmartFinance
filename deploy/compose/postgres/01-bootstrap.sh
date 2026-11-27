#!/usr/bin/env bash
# Postgres first-boot hook for the local stack (002 T033).
#
# The official postgres image runs executable *.sh files from
# /docker-entrypoint-initdb.d once, when the data directory is created. This
# one applies scripts/db/bootstrap.sql (roles, schemas, grants) and hands it
# the four role passwords from the container environment as psql variables.
#
# Passwords are never printed: no `set -x`, no echo of values, and error
# messages name the variable only.
#
# BOOTSTRAP_SQL points at the SQL file. Compose (002 T035) should mount
# scripts/db/bootstrap.sql at that path and NOT under
# /docker-entrypoint-initdb.d/, because the entrypoint would also run any .sql
# file there on its own, without the passwords.
set -euo pipefail

sql_file=${BOOTSTRAP_SQL:-/opt/smartfinance/bootstrap.sql}
db_user=${POSTGRES_USER:-postgres}
db_name=${POSTGRES_DB:-$db_user}

for name in SF_CORE_PASSWORD SF_CORE_APP_PASSWORD SF_AI_PASSWORD SF_AI_APP_PASSWORD; do
  if [ -z "${!name:-}" ]; then
    echo "01-bootstrap.sh: $name must be set and non-empty" >&2
    exit 1
  fi
done

if [ ! -f "$sql_file" ]; then
  echo "01-bootstrap.sh: SQL file not found: $sql_file" >&2
  exit 1
fi

psql -v ON_ERROR_STOP=1 \
  --username "$db_user" --dbname "$db_name" \
  -v sf_core_password="$SF_CORE_PASSWORD" \
  -v sf_core_app_password="$SF_CORE_APP_PASSWORD" \
  -v sf_ai_password="$SF_AI_PASSWORD" \
  -v sf_ai_app_password="$SF_AI_APP_PASSWORD" \
  -f "$sql_file"

# The AI migrator runs `CREATE SCHEMA IF NOT EXISTS ai` (storage/database.py), which Postgres
# rejects for a role without CREATE on the database even when the schema already exists.
# Grant it to the migrator role only (sf_ai_app, the runtime role, stays without it).
# TODO: drop this once the AI migrator checks pg_namespace before creating the schema.
psql -v ON_ERROR_STOP=1 --username "$db_user" --dbname "$db_name" \
  -c "GRANT CREATE ON DATABASE \"$db_name\" TO sf_ai"
