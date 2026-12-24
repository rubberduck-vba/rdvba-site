-- The blog's recent posts, as its feed had them when it was last read. A job of the server writes them, and visitors read them.
CREATE TABLE site.blog_post (
    url text PRIMARY KEY CHECK (url ~ '^https://rubberduckvba\.blog/[A-Za-z0-9._~:/?#@!$&''()*+,;=%-]*$' AND char_length(url) <= 2000),
    title text NOT NULL CHECK (title ~ '\S' AND title !~ '[[:cntrl:]]' AND char_length(title) <= 300),
    posted_at timestamptz NOT NULL
);

CREATE VIEW pub.blog_post WITH (security_barrier) AS
    SELECT url, title, posted_at
    FROM site.blog_post;

GRANT SELECT, INSERT, UPDATE, DELETE ON site.blog_post TO rdvba_blog;
