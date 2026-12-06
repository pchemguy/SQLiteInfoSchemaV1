-- DEMO Schema


DROP TABLE IF EXISTS main.functions_dummy;
DROP TABLE IF EXISTS main.pragmas_dummy;
DROP TABLE IF EXISTS main.collations_dummy;
DROP TABLE IF EXISTS main.modules_dummy;
DROP TABLE IF EXISTS main.compile_options_dummy;
DROP TABLE IF EXISTS main.config_dummy;


-- CONFIG

CREATE TABLE main.config_dummy (
    id       INTEGER PRIMARY KEY AUTOINCREMENT,
    property TEXT COLLATE NOCASE NOT NULL UNIQUE CHECK (length(property) > 0),
    value    ANY
) STRICT;

INSERT INTO main.config_dummy(property, value) VALUES ('hide_system', 1);


-- FUNCTIONS

CREATE TABLE main.functions_dummy (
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

INSERT INTO main.functions_dummy(name, builtin, type, enc, narg, flags)
SELECT name, builtin, type, enc, narg, flags
FROM pragma_function_list
ORDER BY builtin, name, narg;

CREATE INDEX main.functions_dummy_name_sys ON functions_dummy(name) WHERE builtin = 1;
CREATE INDEX main.functions_dummy_name_ext ON functions_dummy(name) WHERE builtin = 0;


-- PRAGMAS

CREATE TABLE main.pragmas_dummy (
    name TEXT PRIMARY KEY COLLATE NOCASE NOT NULL CHECK (length(name) > 0)
) WITHOUT ROWID, STRICT;

INSERT INTO main.pragmas_dummy(name)
SELECT name FROM pragma_pragma_list ORDER BY name;


-- COLLATIONS

CREATE TABLE main.collations_dummy (
    name TEXT PRIMARY KEY COLLATE NOCASE NOT NULL CHECK (length(name) > 0)
) WITHOUT ROWID, STRICT;

INSERT INTO main.collations_dummy(name)
SELECT name FROM pragma_collation_list ORDER BY name;


-- MODULES

CREATE TABLE main.modules_dummy (
    name TEXT PRIMARY KEY COLLATE NOCASE NOT NULL CHECK (length(name) > 0)
) WITHOUT ROWID, STRICT;

INSERT INTO main.modules_dummy(name)
SELECT name
FROM pragma_module_list
WHERE name NOT GLOB 'pragma_*'
ORDER BY name;


-- COMPILE OPTIONS

CREATE TABLE main.compile_options_dummy (
    id    INTEGER PRIMARY KEY AUTOINCREMENT,
    name  TEXT COLLATE NOCASE NOT NULL UNIQUE CHECK (length(name) > 0),
    value ANY
) STRICT;

INSERT INTO main.compile_options_dummy(name, value)
SELECT
    iif(pos, substr(name, 1, pos - 1), name) AS name,
    iif(pos, substr(name, pos + 1), NULL) AS value
FROM (
    SELECT compile_options AS name, instr(compile_options, '=') AS pos
    FROM pragma_compile_options
) AS raw
ORDER BY name;
