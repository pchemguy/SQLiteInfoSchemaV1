DROP TABLE IF EXISTS pictures_collections;
DROP TABLE IF EXISTS collections;
DROP TABLE IF EXISTS pictures;


CREATE TABLE pictures (
	id          INTEGER PRIMARY KEY AUTOINCREMENT,
	disk        TEXT COLLATE NOCASE NOT NULL DEFAULT (''),
	parent_path TEXT COLLATE NOCASE NOT NULL DEFAULT (''),
	name        TEXT COLLATE NOCASE NOT NULL CHECK (length(name) > 0)
					CHECK (
						NOT instr(name, ':') AND
						NOT instr(name, ',') AND
						NOT instr(name, '"') AND
						NOT instr(name, '/') AND
						NOT instr(name, char(0x5C)) AND -- '\'
						NOT instr(name, char(0x0A)) AND
						NOT instr(name, char(0x0D)) AND
						NOT instr(name, char(0x09)) AND
						length(name) > 0
					),
	ext         TEXT COLLATE NOCASE NOT NULL CHECK (length(ext) > 0),
    handle_type TEXT COLLATE NOCASE,
    handle      TEXT COLLATE NOCASE UNIQUE,
	timestamp   TEXT COLLATE NOCASE 
    ascii_id    TEXT NOT NULL UNIQUE COLLATE BINARY
					GENERATED ALWAYS AS (
						char(
							(abs(id) >> 8 * 7) & 255,
							(abs(id) >> 8 * 6) & 255,
							(abs(id) >> 8 * 5) & 255,
							(abs(id) >> 8 * 4) & 255,
							(abs(id) >> 8 * 3) & 255,
							(abs(id) >> 8 * 2) & 255,
							(abs(id) >> 8 * 1) & 255,
							(abs(id) >> 8 * 0) & 255
						)
					) VIRTUAL,
    path        TEXT COLLATE NOCASE NOT NULL UNIQUE
					GENERATED ALWAYS AS (
						disk || '/' ||  iif(parent_path <> '', parent_path || '/', '') || '/' || "name"
					),
    CHECK (
		handle IS NOT NULL AND handle_type IS NOT NULL OR
		handle IS NULL AND handle_type IS NULL
	),
) STRICT;
