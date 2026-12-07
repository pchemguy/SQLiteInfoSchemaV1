-- Run after schema.sql on a SQLite connection with FTS5.
DROP TABLE IF EXISTS pictures_fts;
CREATE VIRTUAL TABLE pictures_fts USING fts5(caption);
