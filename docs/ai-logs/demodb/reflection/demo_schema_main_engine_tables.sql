-- DEMO Schema


DROP TABLE IF EXISTS main.functions_main;
DROP TABLE IF EXISTS main.pragmas_main;
DROP TABLE IF EXISTS main.collations_main;
DROP TABLE IF EXISTS main.modules_main;
DROP TABLE IF EXISTS main.compile_options_main;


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
