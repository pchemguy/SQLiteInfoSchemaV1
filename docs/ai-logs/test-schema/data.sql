-- Load after schema.sql. Seed pictures use demo/YYYY/subject directories.

PRAGMA foreign_keys = ON;

BEGIN;

INSERT INTO collections (name)
VALUES ('Architecture'), ('Coast'), ('Forest'), ('Mountains'), ('Wildlife'),
       ('2021'), ('2022'), ('2023'), ('2024'), ('2025')
ON CONFLICT (name) DO NOTHING;

WITH 
    shots (shot, name, ext, handle_type) AS (
        VALUES (1, 'demo-overview', 'jpg', 'camera'),
               (2, 'demo-detail', 'heic', 'phone'),
               (3, 'demo-overview', 'webp', NULL),
               (4, 'demo-detail', 'png', NULL)
    ),
    seed (year, subject, shot, disk, parent_path, name, ext, handle_type) AS (
        SELECT y.name, lower(s.name), shots.shot,
               CASE WHEN y.name < '2024' THEN 'D:' ELSE 'E:' END,
               printf('demo/%s/%s', y.name, lower(s.name)),
               shots.name, shots.ext, shots.handle_type
        FROM collections AS y
        CROSS JOIN collections AS s
        CROSS JOIN shots
        WHERE y.name GLOB '202[1-5]'
          AND s.name IN ('Architecture', 'Coast', 'Forest', 'Mountains', 'Wildlife')
    )
INSERT INTO pictures (disk, parent_path, name, ext, handle_type, handle, timestamp)
SELECT disk, parent_path, name, ext, handle_type,
       CASE WHEN handle_type IS NOT NULL
            THEN printf('demo-%s-%s-%02d', year, subject, shot)
       END,
       printf('%s-06-%02dT10:00:00Z', year, shot)
FROM seed
WHERE NOT EXISTS (
              SELECT 1 FROM pictures AS p
              WHERE (p.disk, p.parent_path, p.name, p.ext) =
                    (seed.disk, seed.parent_path, seed.name, seed.ext)
          )
ORDER BY year, subject, shot;

-- Each picture belongs to the year and subject in its directory.

INSERT INTO collections_pictures (collection, disk, parent_path, name, ext)
SELECT c.name, p.disk, p.parent_path, p.name, p.ext
FROM pictures AS p
JOIN collections AS c
ON c.name IN (substr(p.parent_path, 6, 4), substr(p.parent_path, 11))
WHERE p.parent_path GLOB 'demo/202[1-5]/*'
  AND p.name IN ('demo-overview', 'demo-detail')
ON CONFLICT (collection, disk, parent_path, name, ext) DO NOTHING;

COMMIT;
