\set ON_ERROR_STOP on

-- 1. Create superset role if it doesn't exist
SELECT format(
    'CREATE ROLE superset LOGIN PASSWORD %L',
    :'superset_password'
)
WHERE NOT EXISTS (
    SELECT 1
    FROM pg_roles
    WHERE rolname = 'superset'
)
\gexec

-- 2. Ensure the superset password is up to date
SELECT format(
    'ALTER ROLE superset WITH LOGIN PASSWORD %L',
    :'superset_password'
)
\gexec
-- 3. Create superset database if it doesn't exist
SELECT format(
    'CREATE DATABASE superset OWNER superset'
)
WHERE NOT EXISTS (
    SELECT 1
    FROM pg_database
    WHERE datname = 'superset'
)
\gexec

\echo 'Superset PostgreSQL initialization completed successfully.'