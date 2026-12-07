DROP TABLE IF EXISTS collections_pictures;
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
	timestamp   TEXT COLLATE NOCASE ,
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
						disk || '/' 
				        ||  iif(parent_path <> '', parent_path || '/', '') 
				        || "name" || '.' || ext 
					) STORED,
    CHECK (
		handle IS NOT NULL AND handle_type IS NOT NULL OR
		handle IS NULL AND handle_type IS NULL
	),
	UNIQUE (disk, parent_path, name, ext)
) STRICT;

CREATE UNIQUE INDEX pictures__handle_type_handle ON pictures (handle_type, handle)
       WHERE handle_type IS NOT NULL AND handle IS NOT NULL;


CREATE TABLE collections (
    name TEXT PRIMARY KEY DESC ON CONFLICT FAIL COLLATE NOCASE NOT NULL
) WITHOUT ROWID, STRICT;


CREATE TABLE collections_pictures (
    collection  TEXT COLLATE NOCASE NOT NULL REFERENCES collections(name),
	disk        TEXT COLLATE NOCASE NOT NULL,
	parent_path TEXT COLLATE NOCASE NOT NULL,
	name        TEXT COLLATE NOCASE NOT NULL,
	ext         TEXT COLLATE NOCASE NOT NULL,
	PRIMARY KEY (collection, disk, parent_path, name, ext),
	CONSTRAINT pictures__disk_parent_path_name_ext 
	    FOREIGN KEY (disk, parent_path, name, ext)
	    REFERENCES pictures(disk, parent_path, name, ext)
	    ON UPDATE CASCADE ON DELETE RESTRICT
) WITHOUT ROWID;

CREATE INDEX collections_pictures__disk_parent_path_name_ext
       ON collections_pictures (disk, parent_path, name, ext);
