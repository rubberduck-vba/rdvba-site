-- site holds the tables, and apply-database.sh has already made it. pub holds the views that visitors' answers are read from.
CREATE SCHEMA pub;

GRANT USAGE ON SCHEMA site TO rdvba_site, rdvba_blog;
GRANT USAGE ON SCHEMA pub TO rdvba_site, rdvba_open;

-- everything in pub is public, so each view made there can be read. A table in site gives no right until its own change grants one.
ALTER DEFAULT PRIVILEGES IN SCHEMA pub GRANT SELECT ON TABLES TO rdvba_site, rdvba_open;

-- PostgreSQL lets everyone run a new function. Here, its own change says who can.
ALTER DEFAULT PRIVILEGES REVOKE EXECUTE ON FUNCTIONS FROM PUBLIC;
