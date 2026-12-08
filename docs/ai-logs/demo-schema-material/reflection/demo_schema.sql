-- DEMO Schema

ATTACH ':memory:' AS demodb;


DROP VIEW IF EXISTS demodb.views_demo;
DROP VIEW IF EXISTS demodb.tables_demo;

DROP TABLE IF EXISTS demodb.functions_demo;
DROP TABLE IF EXISTS demodb.pragmas_demo;
DROP TABLE IF EXISTS demodb.collations_demo;
DROP TABLE IF EXISTS demodb.modules_demo;
DROP TABLE IF EXISTS demodb.compile_options_demo;
DROP TABLE IF EXISTS demodb.config_demo;


--------------------------------------------------------------------------------
---------------------------------- TABLES --------------------------------------
--------------------------------------------------------------------------------


-- CONFIG

CREATE TABLE demodb.config_demo (
    id       INTEGER PRIMARY KEY AUTOINCREMENT,
    property TEXT COLLATE NOCASE NOT NULL UNIQUE CHECK (length(property) > 0),
    value    ANY
) STRICT;

INSERT INTO demodb.config_demo(property, value) VALUES ('hide_system', 1);


-- FUNCTIONS

CREATE TABLE demodb.functions_demo (
    id                  INTEGER PRIMARY KEY AUTOINCREMENT,
    name                TEXT COLLATE NOCASE NOT NULL CHECK (typeof(name) = 'text'),
    builtin             INTEGER NOT NULL CHECK (builtin IN (0, 1)),
    type                TEXT COLLATE NOCASE NOT NULL CHECK (type IN ('a', 's', 'w')),
    enc                 TEXT COLLATE NOCASE NOT NULL CHECK (enc IN ('utf8')),
    narg                INTEGER NOT NULL CHECK (typeof(narg) = 'integer'),
    flags               INTEGER NOT NULL CHECK (typeof(flags) = 'integer' AND flags >= 0),
    determenistic       GENERATED ALWAYS AS (iif(flags & 0x000000800, 'True', 'False')) VIRTUAL,
    directonly          GENERATED ALWAYS AS (iif(flags & 0x000080000, 'True', 'False')) VIRTUAL,
    subtype             GENERATED ALWAYS AS (iif(flags & 0x000100000, 'True', 'False')) VIRTUAL,
    innocuous           GENERATED ALWAYS AS (iif(flags & 0x000200000, 'True', 'False')) VIRTUAL
);

INSERT INTO demodb.functions_demo(name, builtin, type, enc, narg, flags)
SELECT name, builtin, type, enc, narg, flags
FROM pragma_function_list
ORDER BY builtin, name, narg;

CREATE INDEX demodb.functions_demo_name_sys ON functions_demo(name) WHERE builtin = 1;
CREATE INDEX demodb.functions_demo_name_ext ON functions_demo(name) WHERE builtin = 0;


-- PRAGMAS

CREATE TABLE demodb.pragmas_demo (
    name TEXT PRIMARY KEY COLLATE NOCASE NOT NULL CHECK (length(name) > 0)
) WITHOUT ROWID, STRICT;

INSERT INTO demodb.pragmas_demo(name)
SELECT name FROM pragma_pragma_list ORDER BY name;


-- COLLATIONS

CREATE TABLE demodb.collations_demo (
    name TEXT PRIMARY KEY COLLATE NOCASE NOT NULL CHECK (length(name) > 0)
) WITHOUT ROWID, STRICT;

INSERT INTO demodb.collations_demo(name)
SELECT name FROM pragma_collation_list ORDER BY name;


-- MODULES

CREATE TABLE demodb.modules_demo (
    name TEXT PRIMARY KEY COLLATE NOCASE NOT NULL CHECK (length(name) > 0)
) WITHOUT ROWID, STRICT;

INSERT INTO demodb.modules_demo(name)
SELECT name
FROM pragma_module_list
WHERE name NOT GLOB 'pragma_*'
ORDER BY name;


-- COMPILE OPTIONS

CREATE TABLE demodb.compile_options_demo (
    id    INTEGER PRIMARY KEY AUTOINCREMENT,
    name  TEXT COLLATE NOCASE NOT NULL UNIQUE CHECK (length(name) > 0),
    value ANY
) STRICT;

INSERT INTO demodb.compile_options_demo(name, value)
SELECT
    iif(pos, substr(name, 1, pos - 1), name) AS name,
    iif(pos, substr(name, pos + 1), NULL) AS value
FROM (
    SELECT compile_options AS name, instr(compile_options, '=') AS pos
    FROM pragma_compile_options
) AS raw
ORDER BY name;


--------------------------------------------------------------------------------
---------------------------------- VIEWS ---------------------------------------
--------------------------------------------------------------------------------


-- SCHEMA

CREATE VIEW demodb.schema_demo AS
SELECT s.type, s.name, s.tbl_name, s.sql
FROM demodb.sqlite_schema AS s


-- TABLES

CREATE VIEW demodb.tables_demo AS
SELECT p.name, p.type, p.ncol, p.wr, p.strict, s.sql
FROM pragma_table_list AS p
JOIN demodb.sqlite_schema AS s ON p.name = s.name
WHERE p.schema = 'demodb' AND s.type = 'table' 
  AND (
      EXISTS (
          SELECT 1 FROM demodb.config_demo AS c
          WHERE c.property = 'hide_system'
            AND value IN (0, '0')
      )
      OR s.name NOT GLOB 'sqlite_*'
  )
ORDER BY p.type, p.name;


-- VIEWS

CREATE VIEW demodb.views_demo AS
SELECT p.name, p.type, p.ncol, p.wr, p.strict, s.sql
FROM pragma_table_list AS p
JOIN demodb.sqlite_schema AS s ON p.name = s.name
WHERE p.schema = 'demodb' AND s.type = 'view' 
ORDER BY p.type, p.name;


-- TABLE COLUMNS

