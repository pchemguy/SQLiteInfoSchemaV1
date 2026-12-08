-- DEMO Schema


DROP VIEW IF EXISTS main.collations__demo;
DROP VIEW IF EXISTS main.compile_options__demo;
DROP VIEW IF EXISTS main.functions__demo;
DROP VIEW IF EXISTS main.modules__demo;
DROP VIEW IF EXISTS main.pragmas__demo;

DROP VIEW IF EXISTS main.stats__demo;

DROP VIEW IF EXISTS main.tables_nosqlite__demo;
DROP VIEW IF EXISTS main.tables_columns__demo;
DROP VIEW IF EXISTS main.tables__demo;
DROP VIEW IF EXISTS main.views_columns__demo;
DROP VIEW IF EXISTS main.views__demo;
DROP VIEW IF EXISTS main.triggers__demo;
DROP VIEW IF EXISTS main.fkey_src_indexes__demo;
DROP VIEW IF EXISTS main.indexes_nosqlite__demo;
DROP VIEW IF EXISTS main.indexes__demo;
DROP VIEW IF EXISTS main.fkeys__demo;

DROP VIEW IF EXISTS main.databases__demo;
DROP VIEW IF EXISTS main.main_schema__demo;

DROP TABLE IF EXISTS main.config__demo;


-- CONFIG

CREATE TABLE main.config__demo (
    property TEXT COLLATE NOCASE NOT NULL UNIQUE CHECK (length(property) > 0),
    value    ANY
) STRICT;

INSERT INTO main.config__demo(property, value) VALUES ('hide_system', 1);


-- COLLATIONS

CREATE VIEW main.collations__demo AS
SELECT name FROM pragma_collation_list ORDER BY name;


-- COMPILE OPTIONS

CREATE VIEW main.compile_options__demo AS
SELECT
    iif(pos, substr(name, 1, pos - 1), name) AS name,
    iif(pos, substr(name, pos + 1), NULL) AS value
FROM (
    SELECT compile_options AS name, instr(compile_options, '=') AS pos
    FROM pragma_compile_options
) AS raw
ORDER BY name;


-- FUNCTIONS

CREATE VIEW main.functions__demo AS
SELECT name, builtin, type, enc, narg, flags
FROM pragma_function_list
ORDER BY builtin, name, narg;


-- MODULES

CREATE VIEW main.modules__demo AS
SELECT name
FROM pragma_module_list
WHERE name NOT GLOB 'pragma_*'
ORDER BY name;


-- PRAGMAS

CREATE VIEW main.pragmas__demo AS
SELECT name FROM pragma_pragma_list ORDER BY name;


-- DATABASES

CREATE VIEW main.databases__demo AS
SELECT seq, name, file FROM pragma_database_list
ORDER BY seq;


-- MAIN SCHEMA

CREATE VIEW main.main_schema__demo AS
SELECT s.type, s.name, s.tbl_name, s.sql
FROM main.sqlite_schema AS s
ORDER BY s.type, s.tbl_name, s.name;


-- STATS

CREATE VIEW main.stats__demo (name, value) AS
          SELECT 'sqlite_version',     sqlite_version()
UNION ALL SELECT 'source_id',          sqlite_source_id()
UNION ALL SELECT 'schema_version',     schema_version       FROM pragma_schema_version
UNION ALL SELECT 'application_id',     application_id       FROM pragma_application_id
UNION ALL SELECT 'user_version',       user_version         FROM pragma_user_version
UNION ALL SELECT 'journal_mode',       journal_mode         FROM pragma_journal_mode
UNION ALL SELECT 'databases',          count(*)             FROM pragma_database_list
UNION ALL SELECT 'functions_distinct', count(DISTINCT name) FROM pragma_function_list
UNION ALL SELECT 'collations',         count(*)             FROM pragma_collation_list
UNION ALL SELECT 'modules',            count(*)             FROM pragma_module_list WHERE name NOT GLOB 'pragma_*'
UNION ALL SELECT 'pragmas',            count(*)             FROM pragma_pragma_list
UNION ALL SELECT 'compile_options',    count(*)             FROM pragma_compile_options
UNION ALL SELECT * FROM (
    SELECT s.type || iif(s.type <> 'index', 's', 'es'), count(*)
    FROM main.sqlite_schema AS s GROUP BY s.type ORDER BY s.type);


-- TABLES

CREATE VIEW main.tables__demo AS
SELECT s.tbl_name, p.type, p.ncol, p.wr, p.strict, s.sql
FROM pragma_table_list AS p
JOIN main.sqlite_schema AS s ON p.name = s.name
WHERE p.schema = 'main' AND s.type = 'table' 
  AND (
      EXISTS (
          SELECT 1 FROM main.config__demo AS c
          WHERE c.property = 'hide_system'
            AND value IN (0, '0')
      )
      OR s.name NOT GLOB 'sqlite_*'
  )
ORDER BY p.type, s.tbl_name;


-- TABLE COLUMNS

CREATE VIEW main.tables_columns__demo AS
SELECT t.tbl_name, c.cid, c.name, c.type, c."notnull", c.dflt_value, c.pk,
       CASE c.hidden
           WHEN 0 THEN 'normal'
           WHEN 1 THEN 'hidden'
           WHEN 2 THEN 'dynamic'
           WHEN 3 THEN 'stored'
           ELSE        NULL
       END AS hidden
FROM main.tables__demo AS t, pragma_table_xinfo(t.tbl_name) AS c;


-- VIEWS

CREATE VIEW main.views__demo AS
SELECT s.tbl_name, p.type, p.ncol, NULL AS wr, NULL AS strict, s.sql
FROM pragma_table_list AS p
JOIN main.sqlite_schema AS s ON p.name = s.name
WHERE p.schema = 'main' AND s.type = 'view' 
ORDER BY p.type, s.tbl_name;


-- VIEW COLUMNS

CREATE VIEW main.views_columns__demo AS
SELECT v.tbl_name, c.cid, c.name, c.type, NULL AS "notnull", c.dflt_value, NULL AS pk, NULL AS hidden
FROM main.views__demo AS v, pragma_table_xinfo(v.tbl_name) AS c;


-- TRIGGERS

CREATE VIEW main.triggers__demo AS
SELECT s.name, s.tbl_name, s.sql
FROM main.sqlite_schema AS s
WHERE s.type = 'trigger' 
ORDER BY s.tbl_name, s.name;


-- INDEXES

CREATE VIEW main.indexes__demo AS
WITH
    index_list AS (
        SELECT t.tbl_name, p.name, p."unique", p.origin, p.partial
        FROM
			main.tables__demo AS t,
			pragma_index_list(t.tbl_name) AS p
        WHERE EXISTS (
                  SELECT 1 FROM main.config__demo AS c
                  WHERE c.property = 'hide_system' AND value IN (0, '0')
              )
           OR p.name NOT GLOB 'sqlite_*'
    ),
    index_columns AS (
        SELECT
			il.tbl_name, il.name, il."unique", il.origin, il.partial,
			p.name AS columns, p.seqno, p."desc", p.coll
        FROM index_list AS il, pragma_index_xinfo(il.name) AS p
		WHERE p."key" = 1
        ORDER BY il.tbl_name, p.name, p.seqno
    ),
    index_nosql AS (
        SELECT ic.tbl_name, ic.name, ic."unique", ic.origin, ic.partial,
               json_group_array(ic.columns ORDER BY seqno) AS columns,
               json_group_array(ic."desc" ORDER BY seqno) AS "desc",
               json_group_array(ic.coll ORDER BY seqno) AS coll
        FROM index_columns AS ic
        GROUP BY name
    ),
    indexes AS (
        SELECT i.tbl_name, i.name, i."unique", i.origin, i.partial,
               i.columns, i."desc", i.coll, ss.sql
        FROM index_nosql AS i
        LEFT JOIN main.main_schema__demo AS ss
        ON ss.name = i.name AND ss.type = 'index'
        ORDER BY i.tbl_name, i.name
    )
SELECT * FROM indexes;


-- FOREIGN KEYS

CREATE VIEW main.fkeys__demo AS
SELECT t.tbl_name AS src_table, json_group_array(fk."from" ORDER BY fk.seq) AS src_cols,
	   fk."table" AS dst_table, json_group_array(fk."to"   ORDER BY fk.seq) AS dst_cols,
	   fk.on_update, fk.on_delete, fk.id AS fk_id
FROM main.tables__demo AS t,
	 pragma_foreign_key_list(t.tbl_name) AS fk
GROUP BY src_table, fk_id
ORDER BY src_table, dst_table;


-- FOREIGN KEY SOURCE INDEXES

CREATE VIEW main.fkey_src_indexes__demo AS
SELECT
    f.src_table, f.src_cols,
    i.name AS candidate_index, i.columns AS index_columns
FROM main.fkeys__demo AS f
LEFT JOIN main.indexes__demo AS i
ON f.src_table = i.tbl_name AND substr(f.src_cols, 1, length(f.src_cols) - 1) = 
                                substr(i.columns,  1, length(f.src_cols) - 1)
ORDER BY f.src_table, i.name, f.src_cols;
