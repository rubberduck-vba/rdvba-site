-- The database and its four users. PostgreSQL's administrator runs it with psql, and can run it again: it puts the same settings back.
-- No user has a password: pg_hba.conf and pg_ident.conf say which system user is which database user.
\set ON_ERROR_STOP on

SELECT format('CREATE ROLE %I', wanted.name)
FROM (VALUES ('rdvba_owner'), ('rdvba_site'), ('rdvba_open'), ('rdvba_blog')) AS wanted (name)
WHERE NOT EXISTS (SELECT FROM pg_roles WHERE rolname = wanted.name)
\gexec

ALTER ROLE rdvba_owner LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOREPLICATION NOBYPASSRLS PASSWORD NULL;
ALTER ROLE rdvba_site LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOREPLICATION NOBYPASSRLS PASSWORD NULL;
ALTER ROLE rdvba_open LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOREPLICATION NOBYPASSRLS PASSWORD NULL;
ALTER ROLE rdvba_blog LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOREPLICATION NOBYPASSRLS PASSWORD NULL;

ALTER ROLE rdvba_site SET statement_timeout = '5s';
ALTER ROLE rdvba_open SET statement_timeout = '5s';
ALTER ROLE rdvba_blog SET statement_timeout = '5s';
ALTER ROLE rdvba_site SET lock_timeout = '2s';
ALTER ROLE rdvba_open SET lock_timeout = '2s';
ALTER ROLE rdvba_blog SET lock_timeout = '2s';

-- PostgreSQL's own locale: lower case and sorting stay the same when the system changes.
SELECT 'CREATE DATABASE rdvba OWNER rdvba_owner TEMPLATE template0 ENCODING ''UTF8'' LOCALE_PROVIDER builtin LOCALE ''C.UTF-8'''
WHERE NOT EXISTS (SELECT FROM pg_database WHERE datname = 'rdvba')
\gexec

-- PUBLIC is every user. By default it can connect and make temporary tables.
REVOKE ALL ON DATABASE rdvba FROM PUBLIC;
GRANT CONNECT ON DATABASE rdvba TO rdvba_site, rdvba_open, rdvba_blog;

\connect rdvba

REVOKE ALL ON SCHEMA public FROM PUBLIC;

-- a large object is made by a function, which no right on a schema stops.
REVOKE EXECUTE ON FUNCTION pg_catalog.lo_creat(integer), pg_catalog.lo_create(oid), pg_catalog.lo_from_bytea(oid, bytea) FROM PUBLIC;
