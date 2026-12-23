-- One line for each right that the site's three users have in this database, however they got it: a grant, PUBLIC, a role or an attribute.
WITH person AS (
    SELECT oid, rolname, rolsuper, rolcreatedb, rolcreaterole, rolreplication, rolbypassrls
    FROM pg_roles
    WHERE rolname IN ('rdvba_site', 'rdvba_open', 'rdvba_blog')
), space AS (
    SELECT oid, nspname
    FROM pg_namespace
    WHERE nspname !~ '^pg_' AND nspname <> 'information_schema'
), relation AS (
    SELECT c.oid, c.relkind, format('%I.%I', s.nspname, c.relname) AS name
    FROM pg_class AS c JOIN space AS s ON s.oid = c.relnamespace
)
SELECT concat_ws(' ', p.rolname, r.verb, 'database', d.datname)
FROM person AS p, pg_database AS d, unnest(ARRAY['CONNECT', 'CREATE', 'TEMPORARY']) AS r (verb)
WHERE d.datname = current_database() AND has_database_privilege(p.oid, d.oid, r.verb)
UNION ALL
SELECT concat_ws(' ', p.rolname, r.verb, 'schema', s.nspname)
FROM person AS p, space AS s, unnest(ARRAY['USAGE', 'CREATE']) AS r (verb)
WHERE has_schema_privilege(p.oid, s.oid, r.verb)
UNION ALL
SELECT concat_ws(' ', p.rolname, r.verb, t.name)
FROM person AS p, relation AS t,
    unnest(ARRAY['SELECT', 'INSERT', 'UPDATE', 'DELETE', 'TRUNCATE', 'REFERENCES', 'TRIGGER', 'MAINTAIN']) AS r (verb)
WHERE t.relkind IN ('r', 'p', 'v', 'm', 'f') AND has_table_privilege(p.oid, t.oid, r.verb)
UNION ALL
SELECT concat_ws(' ', p.rolname, r.verb, 'column', format('%s.%I', t.name, a.attname))
FROM person AS p, relation AS t, pg_attribute AS a, unnest(ARRAY['SELECT', 'INSERT', 'UPDATE', 'REFERENCES']) AS r (verb)
WHERE t.relkind IN ('r', 'p', 'v', 'm', 'f') AND a.attrelid = t.oid AND a.attnum > 0 AND NOT a.attisdropped
    AND has_column_privilege(p.oid, t.oid, a.attnum, r.verb) AND NOT has_table_privilege(p.oid, t.oid, r.verb)
UNION ALL
SELECT concat_ws(' ', p.rolname, r.verb, 'sequence', t.name)
FROM person AS p, relation AS t, unnest(ARRAY['USAGE', 'SELECT', 'UPDATE']) AS r (verb)
WHERE CASE WHEN t.relkind = 'S' THEN has_sequence_privilege(p.oid, t.oid, r.verb) ELSE false END
UNION ALL
SELECT concat_ws(' ', p.rolname, 'EXECUTE', 'function', format('%I.%I(%s)', s.nspname, f.proname, pg_get_function_identity_arguments(f.oid)))
FROM person AS p, pg_proc AS f JOIN space AS s ON s.oid = f.pronamespace
WHERE has_function_privilege(p.oid, f.oid, 'EXECUTE')
UNION ALL
SELECT concat_ws(' ', p.rolname, 'MEMBER', 'role', g.rolname)
FROM person AS p JOIN pg_auth_members AS m ON m.member = p.oid JOIN pg_roles AS g ON g.oid = m.roleid
UNION ALL
SELECT concat_ws(' ', p.rolname, 'IS', a.attribute)
FROM person AS p, LATERAL (VALUES
    ('superuser', p.rolsuper), ('createdb', p.rolcreatedb), ('createrole', p.rolcreaterole),
    ('replication', p.rolreplication), ('bypassrls', p.rolbypassrls)) AS a (attribute, held)
WHERE a.held;
