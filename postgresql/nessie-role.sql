\set ON_ERROR_STOP on

-- Get Nessie password from the environment
\getenv nessie_password NESSIE_PASSWORD

-- 1. Create Nessie role if it doesn't exist
SELECT format(
    'CREATE ROLE nessie LOGIN PASSWORD %L',
    :'password'
)
WHERE NOT EXISTS (
    SELECT 1
    FROM pg_roles
    WHERE rolname = 'nessie'
)
\gexec

-- 2. Ensure the Nessie password is up to date
SELECT format(
    'ALTER ROLE nessie WITH LOGIN PASSWORD %L',
    :'nessie_password'
)
\gexec

-- 3. Create Nessie database if it doesn't exist
SELECT format(
    'CREATE DATABASE nessie OWNER nessie'
)
WHERE NOT EXISTS (
    SELECT 1
    FROM pg_database
    WHERE datname = 'nessie'
)
\gexec

-- 4. Connect to Nessie database
\connect nessie

-- 5. Create Nessie schema
CREATE SCHEMA IF NOT EXISTS nessie AUTHORIZATION nessie;

-- 6. Ensure Nessie owns its schema
ALTER SCHEMA nessie OWNER TO nessie;

-- 7. Grant required database privileges
GRANT ALL PRIVILEGES ON DATABASE nessie TO nessie;

\echo 'Nessie PostgreSQL initialization completed successfully.'