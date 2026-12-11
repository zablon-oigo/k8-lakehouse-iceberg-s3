\set ON_ERROR_STOP on

-- 1. Initialize Fashion Database

BEGIN;

CREATE TABLE IF NOT EXISTS bootstrap_status (
    id INTEGER PRIMARY KEY,
    initialized BOOLEAN NOT NULL DEFAULT FALSE
);

SELECT EXISTS (
    SELECT 1
    FROM bootstrap_status
    WHERE id = 1
      AND initialized = TRUE
) AS already_initialized \gset

\if :already_initialized

    \echo 'Fashion database already initialized. Skipping.'

\else

    \echo 'Initializing fashion database...'

    \i /scripts/init.sql

    INSERT INTO bootstrap_status (id, initialized)
    VALUES (1, TRUE)
    ON CONFLICT (id)
    DO UPDATE SET initialized = TRUE;

    \echo 'Fashion database initialization completed.'

\endif

COMMIT;


-- Create Nessie User

SELECT EXISTS (
    SELECT 1
    FROM pg_roles
    WHERE rolname = 'nessie'
) AS user_exists \gset

\if :user_exists

    \echo 'Nessie user already exists. Skipping.'

\else

    CREATE USER nessie WITH PASSWORD 'password';

    \echo 'Nessie user created.'

\endif


-- Create Nessie Database

SELECT EXISTS (
    SELECT 1
    FROM pg_database
    WHERE datname = 'nessie'
) AS database_exists \gset

\if :database_exists

    \echo 'Nessie database already exists. Skipping.'

\else

    CREATE DATABASE nessie OWNER nessie;

    \echo 'Nessie database created.'

\endif


-- Create Nessie Schema

\connect nessie

CREATE SCHEMA IF NOT EXISTS nessie AUTHORIZATION nessie;

ALTER SCHEMA nessie OWNER TO nessie;

\echo 'Nessie database initialization completed.'
