-- DEMO Schema


DROP VIEW IF EXISTS main.collations_demo;
DROP VIEW IF EXISTS main.compile_options_demo;
DROP VIEW IF EXISTS main.functions_demo;
DROP VIEW IF EXISTS main.modules_demo;
DROP VIEW IF EXISTS main.pragmas_demo;

DROP VIEW IF EXISTS main.main_schema_demo;
DROP VIEW IF EXISTS main.stats_demo;

DROP VIEW IF EXISTS main.databases_demo;
DROP VIEW IF EXISTS main.tables_demo;
DROP VIEW IF EXISTS main.tables_columns_demo;
DROP VIEW IF EXISTS main.views_demo;
DROP VIEW IF EXISTS main.views_columns_demo;
DROP VIEW IF EXISTS main.indexes_demo;
DROP VIEW IF EXISTS main.triggers_demo;
DROP VIEW IF EXISTS main.fkeys_demo;

DROP VIEW IF EXISTS main._demo;
DROP VIEW IF EXISTS main._demo;

DROP TABLE IF EXISTS main.functions_main;
DROP TABLE IF EXISTS main.pragmas_main;
DROP TABLE IF EXISTS main.collations_main;
DROP TABLE IF EXISTS main.modules_main;
DROP TABLE IF EXISTS main.compile_options_main;
DROP TABLE IF EXISTS main.config_main;


--------------------------------------------------------------------------------
---------------------------------- TABLES --------------------------------------
--------------------------------------------------------------------------------


-- CONFIG

CREATE TABLE main.config_main (
    id       INTEGER PRIMARY KEY AUTOINCREMENT,
    property TEXT COLLATE NOCASE NOT NULL UNIQUE CHECK (length(property) > 0),
    value    ANY
) STRICT;

INSERT INTO main.config_main(property, value) VALUES ('hide_system', 1);


-- COLLATIONS

CREATE TABLE main.collations_main (
    name TEXT PRIMARY KEY COLLATE NOCASE NOT NULL CHECK (length(name) > 0)
) WITHOUT ROWID, STRICT;

INSERT INTO main.collations_main(name)
SELECT name FROM pragma_collation_list ORDER BY name;


-- COMPILE OPTIONS

CREATE TABLE main.compile_options_main (
    id    INTEGER PRIMARY KEY AUTOINCREMENT,
    name  TEXT COLLATE NOCASE NOT NULL UNIQUE CHECK (length(name) > 0),
    value ANY
) STRICT;

INSERT INTO main.compile_options_main(name, value)
SELECT
    iif(pos, substr(name, 1, pos - 1), name) AS name,
    iif(pos, substr(name, pos + 1), NULL) AS value
FROM (
    SELECT compile_options AS name, instr(compile_options, '=') AS pos
    FROM pragma_compile_options
) AS raw
ORDER BY name;


-- FUNCTIONS

CREATE TABLE main.functions_main (
    id                  INTEGER PRIMARY KEY AUTOINCREMENT,
    name                TEXT COLLATE NOCASE NOT NULL CHECK (typeof(name) = 'text'),
    builtin             INTEGER NOT NULL CHECK (builtin IN (0, 1)),
    type                TEXT COLLATE NOCASE NOT NULL CHECK (type IN ('a', 's', 'w')),
    enc                 TEXT COLLATE NOCASE NOT NULL CHECK (enc IN ('utf8')),
    narg                INTEGER NOT NULL CHECK (typeof(narg) = 'integer'),
    flags               INTEGER NOT NULL CHECK (typeof(flags) = 'integer' AND flags >= 0),
    determenistic       TEXT COLLATE NOCASE NOT NULL GENERATED ALWAYS AS (iif(flags & 0x000000800, 'True', 'False')) VIRTUAL,
    directonly          TEXT COLLATE NOCASE NOT NULL GENERATED ALWAYS AS (iif(flags & 0x000080000, 'True', 'False')) VIRTUAL,
    subtype             TEXT COLLATE NOCASE NOT NULL GENERATED ALWAYS AS (iif(flags & 0x000100000, 'True', 'False')) VIRTUAL,
    innocuous           TEXT COLLATE NOCASE NOT NULL GENERATED ALWAYS AS (iif(flags & 0x000200000, 'True', 'False')) VIRTUAL
);

INSERT INTO main.functions_main(name, builtin, type, enc, narg, flags)
SELECT name, builtin, type, enc, narg, flags
FROM pragma_function_list
ORDER BY builtin, name, narg;

CREATE INDEX main.functions_main_name_sys ON functions_main(name) WHERE builtin = 1;
CREATE INDEX main.functions_main_name_ext ON functions_main(name) WHERE builtin = 0;


-- MODULES

CREATE TABLE main.modules_main (
    name TEXT PRIMARY KEY COLLATE NOCASE NOT NULL CHECK (length(name) > 0)
) WITHOUT ROWID, STRICT;

INSERT INTO main.modules_main(name)
SELECT name
FROM pragma_module_list
WHERE name NOT GLOB 'pragma_*'
ORDER BY name;


-- PRAGMAS

CREATE TABLE main.pragmas_main (
    name TEXT PRIMARY KEY COLLATE NOCASE NOT NULL CHECK (length(name) > 0)
) WITHOUT ROWID, STRICT;

INSERT INTO main.pragmas_main(name)
SELECT name FROM pragma_pragma_list ORDER BY name;


--------------------------------------------------------------------------------
---------------------------------- VIEWS ---------------------------------------
--------------------------------------------------------------------------------


-- SCHEMA

CREATE VIEW main.main_schema_demo AS
SELECT s.type, s.name, s.tbl_name, s.sql
FROM main.sqlite_schema AS s
ORDER BY s.type, s.tbl_name, s.name;


-- COLLATIONS

CREATE VIEW main.collations_demo AS
SELECT name FROM pragma_collation_list ORDER BY name;


-- COMPILE OPTIONS

CREATE VIEW main.compile_options_demo AS
SELECT
    iif(pos, substr(name, 1, pos - 1), name) AS name,
    iif(pos, substr(name, pos + 1), NULL) AS value
FROM (
    SELECT compile_options AS name, instr(compile_options, '=') AS pos
    FROM pragma_compile_options
) AS raw
ORDER BY name;


-- FUNCTIONS

CREATE VIEW main.functions_demo AS
SELECT name, builtin, type, enc, narg, flags
FROM pragma_function_list
ORDER BY builtin, name, narg;


-- MODULES

CREATE VIEW main.modules_demo AS
SELECT name
FROM pragma_module_list
WHERE name NOT GLOB 'pragma_*'
ORDER BY name;


-- PRAGMAS

CREATE VIEW main.pragmas_demo AS
SELECT name FROM pragma_pragma_list ORDER BY name;


-- DATABASES

CREATE VIEW main.databases_demo AS
SELECT seq, name, file FROM pragma_database_list
ORDER BY seq;


-- STATS

CREATE VIEW main.stats_demo (name, value) AS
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

CREATE VIEW main.tables_demo AS
SELECT s.tbl_name, p.type, p.ncol, p.wr, p.strict, s.sql
FROM pragma_table_list AS p
JOIN main.sqlite_schema AS s ON p.name = s.name
WHERE p.schema = 'main' AND s.type = 'table' 
  AND (
      EXISTS (
          SELECT 1 FROM main.config_main AS c
          WHERE c.property = 'hide_system'
            AND value IN (0, '0')
      )
      OR s.name NOT GLOB 'sqlite_*'
  )
ORDER BY p.type, s.tbl_name;


-- TABLE COLUMNS

CREATE VIEW main.tables_columns_demo AS
SELECT t.tbl_name, c.cid, c.name, c.type, c."notnull", c.dflt_value, c.pk,
       CASE c.hidden
           WHEN 0 THEN 'normal'
           WHEN 1 THEN 'hidden'
           WHEN 2 THEN 'dynamic'
           WHEN 1 THEN 'stored'
           ELSE        NULL
       END AS hidden
FROM main.tables_demo AS t, pragma_table_xinfo(t.tbl_name) AS c;


-- VIEWS

CREATE VIEW main.views_demo AS
SELECT s.tbl_name, p.type, p.ncol, p.wr, p.strict, s.sql
FROM pragma_table_list AS p
JOIN main.sqlite_schema AS s ON p.name = s.name
WHERE p.schema = 'main' AND s.type = 'view' 
ORDER BY p.type, s.tbl_name;


-- VIEW COLUMNS

CREATE VIEW main.views_columns_demo AS
SELECT v.tbl_name, c.cid, c.name, c.type, c."notnull", c.dflt_value, c.pk,
       CASE c.hidden
           WHEN 0 THEN 'normal'
           WHEN 1 THEN 'hidden'
           WHEN 2 THEN 'dynamic'
           WHEN 1 THEN 'stored'
           ELSE        NULL
       END AS hidden
FROM main.views_demo AS v, pragma_table_xinfo(v.tbl_name) AS c;


-- TRIGGERS

CREATE VIEW main.triggers_demo AS
SELECT s.name, s.tbl_name, s.sql
FROM main.sqlite_schema AS s
WHERE s.type = 'trigger' 
ORDER BY s.tbl_name, s.name;


-- INDEXES

CREATE VIEW main.indexes_demo AS
SELECT il.seq, il.name, tidx.tbl_name, il."unique", il.origin, il.partial, s.sql
FROM
	(SELECT tbl_name FROM main.sqlite_schema WHERE type = 'index' GROUP BY tbl_name) AS tidx,
	pragma_index_list(tidx.tbl_name) AS il,
	main.sqlite_schema AS s
WHERE s.name = il.name;


-- FOREIGN KEYS

CREATE VIEW main.fkeys_demo AS
SELECT t.tbl_name AS src_table, json_group_array(fk."from" ORDER BY fk.seq) AS src_cols,
	   fk."table" AS dst_table, json_group_array(fk."to"   ORDER BY fk.seq) AS dst_cols,
	   fk.on_update, fk.on_delete, fk.id AS fk_id
FROM main.tables_demo AS t,
	 pragma_foreign_key_list(t.tbl_name) AS fk
GROUP BY src_table, fk_id
ORDER BY src_table, dst_table;
