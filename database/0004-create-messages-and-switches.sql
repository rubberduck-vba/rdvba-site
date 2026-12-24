-- The message that every page shows between two moments, and the switches that turn parts of the site on and off. A text is in both languages. Visitors
-- read both.
CREATE TABLE site.message (
    key text PRIMARY KEY CHECK (key ~ '\S'),
    text_en text NOT NULL,
    text_fr text NOT NULL,
    kind text NOT NULL CHECK (kind IN ('info', 'success', 'warning', 'danger')),
    starts_at timestamptz NOT NULL,
    ends_at timestamptz NOT NULL,
    is_shown boolean NOT NULL DEFAULT false,
    CHECK (text_en ~ '\S' AND text_fr ~ '\S'),
    CHECK (ends_at > starts_at)
);

-- A switch's row comes with the change that brings the code which asks for its key. A key with no row is off. off_ and on_ are what the pages say.
CREATE TABLE site.switch (
    key text PRIMARY KEY CHECK (key ~ '\S'),
    is_on boolean NOT NULL DEFAULT false,
    title_en text NOT NULL,
    title_fr text NOT NULL,
    off_en text NOT NULL,
    off_fr text NOT NULL,
    on_en text NOT NULL,
    on_fr text NOT NULL,
    CHECK (title_en ~ '\S' AND title_fr ~ '\S'),
    CHECK (off_en ~ '\S' AND off_fr ~ '\S'),
    CHECK (on_en ~ '\S' AND on_fr ~ '\S')
);

-- what visitors can read: the messages that show now, by the database's clock, and every switch.
CREATE VIEW pub.message WITH (security_barrier) AS
    SELECT key, text_en, text_fr, kind, starts_at
    FROM site.message
    WHERE is_shown AND starts_at <= now() AND now() < ends_at;

CREATE VIEW pub.switch WITH (security_barrier) AS
    SELECT key, is_on, title_en, title_fr, off_en, off_fr, on_en, on_fr
    FROM site.switch;

INSERT INTO site.switch (key, is_on, title_en, title_fr, off_en, off_fr, on_en, on_fr) VALUES
    ('downloads', true, 'Downloads', 'Téléchargements',
        'Site downloads are currently not available.', 'Les téléchargements ne sont présentement pas disponibles sur le site.',
        'Download links are enabled.', 'Les liens de téléchargement sont disponibles.'),
    ('signups', false, 'Sign-ups', 'Inscriptions',
        'New accounts cannot currently be created.', 'Il n''est présentement pas possible de créer un compte.',
        'New accounts can be created.', 'Il est possible de créer un compte.'),
    ('github', false, 'GitHub accounts', 'Comptes GitHub',
        'GitHub accounts cannot currently be linked.', 'Il n''est présentement pas possible de lier un compte GitHub.',
        'GitHub accounts can be linked.', 'Il est possible de lier un compte GitHub.');
