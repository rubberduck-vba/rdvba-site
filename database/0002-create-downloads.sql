-- The downloads page. Each version of a file is a row of its own, with the same file_name. A title is in both languages, and so is a description, or it is
-- empty in both.
CREATE TABLE site.download_category (
    id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    key text NOT NULL UNIQUE CHECK (key ~ '^[a-z0-9]+(-[a-z0-9]+)*$'),
    title_en text NOT NULL,
    title_fr text NOT NULL,
    description_en text NOT NULL,
    description_fr text NOT NULL,
    position integer NOT NULL,
    CHECK (title_en ~ '\S' AND title_fr ~ '\S'),
    CHECK ((description_en ~ '\S') = (description_fr ~ '\S'))
);

CREATE TABLE site.download (
    id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    category_id integer NOT NULL REFERENCES site.download_category,
    title_en text NOT NULL,
    title_fr text NOT NULL,
    description_en text NOT NULL,
    description_fr text NOT NULL,
    version text NOT NULL CHECK (version ~ '\S'),
    released_on date,
    url text NOT NULL CHECK (url ~ '^https://(github\.com|rubberduckvba\.ca)/'),
    file_name text NOT NULL CHECK (file_name ~ '^[A-Za-z0-9][A-Za-z0-9._-]*$'),
    size_bytes bigint CHECK (size_bytes > 0),
    sha256 text CHECK (sha256 ~ '^[0-9a-f]{64}$'),
    position integer NOT NULL DEFAULT 0,
    is_published boolean NOT NULL DEFAULT false,
    UNIQUE (file_name, version),
    CHECK (title_en ~ '\S' AND title_fr ~ '\S'),
    CHECK ((description_en ~ '\S') = (description_fr ~ '\S')),
    CHECK (NOT is_published OR (size_bytes IS NOT NULL AND sha256 IS NOT NULL))
);
CREATE INDEX ON site.download (category_id);

-- what visitors can read: no draft, and no category that has only drafts.
CREATE VIEW pub.download WITH (security_barrier) AS
    SELECT id, category_id, title_en, title_fr, description_en, description_fr, version, released_on, url, file_name, size_bytes, sha256, position
    FROM site.download
    WHERE is_published;

CREATE VIEW pub.download_category WITH (security_barrier) AS
    SELECT id, key, title_en, title_fr, description_en, description_fr, position
    FROM site.download_category AS category
    WHERE EXISTS (SELECT FROM site.download WHERE category_id = category.id AND is_published);
