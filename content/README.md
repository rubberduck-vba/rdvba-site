# Content

The texts of the site's pages, in Markdown, and the message that every page shows. The page and the message here are placeholders, with invented texts.

- Each page is two files of the same name, English and French side by side: `en/faq.md` and `fr/faq.md`. A page is complete only with both.
- A page is served when its name is in the `Names` constant of [`Pages.bas`](../backend/site/Pages.bas).
- The texts are not under the licence of the code: [NOTICE.md](../NOTICE.md) says what covers them.

## A page

A page starts with its title, its version and the date of that version, in this order:

```
---
title: Frequently asked questions
version: 1.0
updated: 2026-12-23
---
```

## The message

`message.json` has the message in both languages. `activation` and `expiration` are in UTC, to the second, with a `Z`. The message shows from its activation, and no longer at its expiration.

## Publishing

```powershell
./tools/Publish-Content.ps1 -Destination <release folder>
```

The script checks the texts, then writes what the backend reads in the `content` folder of the release: a JSON file for each page and language, with the text as HTML, and the message. Without `-Destination`, it checks only. When it finds a problem, it names each one and writes nothing:

- a page of the list without both files, or a file that is not a page of the list;
- two halves of a page with another version, another date, or headings that differ in number or level;
- an empty title or text;
- HTML other than what Markdown makes, such as a script;
- a link that is not `https`, `mailto`, an address of the site that starts with `/`, or a heading of the page;
- an image that is not in the repository: `/assets/logo.svg` is the file `assets/logo.svg`;
- a message without one of its texts, with a member it does not have, or with a date written another way.
