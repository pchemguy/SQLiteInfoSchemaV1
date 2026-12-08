DROP VIEW  IF EXISTS collection_picture_paths;
DROP TABLE IF EXISTS collections_pictures;
DROP TABLE IF EXISTS collections;
DROP TABLE IF EXISTS pictures;
DROP TABLE IF EXISTS sources;
DROP TABLE IF EXISTS handle_types;


CREATE TABLE handle_types (
    name TEXT PRIMARY KEY DESC ON CONFLICT FAIL COLLATE NOCASE NOT NULL
) WITHOUT ROWID, STRICT;


CREATE TABLE sources (
	id   INTEGER PRIMARY KEY AUTOINCREMENT,
    name TEXT COLLATE NOCASE NOT NULL UNIQUE
) STRICT;


CREATE TABLE pictures (
	id          INTEGER PRIMARY KEY AUTOINCREMENT,
	disk        TEXT COLLATE NOCASE NOT NULL DEFAULT (''),
	parent_path TEXT COLLATE NOCASE NOT NULL DEFAULT (''),
	name        TEXT COLLATE NOCASE NOT NULL
	            CHECK (length(name) > 0 AND instr(name, '/') = 0 AND instr(name, char(92)) = 0),
	ext         TEXT COLLATE NOCASE NOT NULL CHECK (length(ext) > 0),
    handle_type TEXT COLLATE NOCASE REFERENCES handle_types,
    handle      TEXT COLLATE NOCASE UNIQUE,
    source      TEXT COLLATE NOCASE REFERENCES sources(name),
	timestamp   TEXT COLLATE NOCASE,
    ascii_id    TEXT NOT NULL UNIQUE COLLATE BINARY
                GENERATED ALWAYS AS (printf('%016x', id)) VIRTUAL,
    path        TEXT COLLATE NOCASE NOT NULL UNIQUE
                GENERATED ALWAYS AS (
                    disk || '/' || iif(parent_path <> '', parent_path || '/', '')
                    || name || '.' || ext
                ) STORED,
    CHECK (
		handle IS NOT NULL AND handle_type IS NOT NULL OR
		handle IS NULL AND handle_type IS NULL
	),
	UNIQUE (disk, parent_path, name, ext)
) STRICT;

CREATE UNIQUE INDEX pictures__handle_type_handle ON pictures (handle_type, handle)
       WHERE handle_type IS NOT NULL AND handle IS NOT NULL;

CREATE TRIGGER pictures__validate_insert_name
BEFORE INSERT ON pictures
WHEN instr(NEW.name, '/') > 0 OR instr(NEW.name, char(92)) > 0
BEGIN
    SELECT RAISE(ABORT, 'picture name must not contain slashes');
END;

-- SQLite triggers cannot assign to NEW. Redirect only rows that need a rewrite.
-- The BEFORE INSERT rowid placeholder -1 requests an automatic id here.
-- Read redirected rows with SELECT. They are outside the outer INSERT's RETURNING.

CREATE TRIGGER pictures__normalize_insert
BEFORE INSERT ON pictures
WHEN (NEW.disk, NEW.parent_path, NEW.ext) IS NOT (
    rtrim(NEW.disk, '/' || char(92)),
    trim(replace(NEW.parent_path, char(92), '/'), '/') COLLATE BINARY,
    ltrim(NEW.ext, '.')
)
BEGIN
    INSERT INTO pictures (id, disk, parent_path, name, ext, handle_type, handle, timestamp)
    VALUES (
        nullif(NEW.id, -1),
        rtrim(NEW.disk, '/' || char(92)),
        trim(replace(NEW.parent_path, char(92), '/'), '/'),
        NEW.name,
        ltrim(NEW.ext, '.'),
        NEW.handle_type,
        NEW.handle,
        NEW.timestamp
    );
    SELECT RAISE(IGNORE);
END;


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

CREATE UNIQUE INDEX collections_pictures__disk_parent_path_name_ext_collection
       ON collections_pictures (disk, parent_path, name, ext, collection);


CREATE VIEW collection_picture_paths AS
SELECT cp.collection, cp.disk, cp.parent_path, cp.name, cp.ext,
       p.path, p.name || '.' || p.ext AS file_name
FROM collections_pictures AS cp
JOIN pictures AS p USING (disk, parent_path, name, ext);


CREATE TRIGGER collection_picture_paths__delete
INSTEAD OF DELETE ON collection_picture_paths
BEGIN
    DELETE FROM collections_pictures
    WHERE (collection, disk, parent_path, name, ext)
        = (OLD.collection, OLD.disk, OLD.parent_path, OLD.name, OLD.ext);
END;


DROP TABLE IF EXISTS pictures_fts;
CREATE VIRTUAL TABLE pictures_fts USING fts5(caption);
