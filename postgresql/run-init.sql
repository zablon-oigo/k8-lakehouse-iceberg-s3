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
