# Roadmap

## Goal

Show HTML pages kept in a project's git repository inside Redmine: a list of pages per project, each with its status,
shown in a sandboxed frame and embeddable in wiki pages and tickets.

## Done

- The thumbnail.
- The public GitHub repository, published from Gitea on every push.
- 1.0.0 released on 2026-12-01 (release commit `aa60b1f`), on GitHub and listed on redmine.org.
- 1.1.0 released on 2026-12-01 (release commit `b255614`): filters, columns, saved queries and Redmine search on the page
  list, the "Exported on" date, and "Run JavaScript in pages" (off by default). On GitHub and listed on redmine.org.
- 1.1.1 released on 2026-12-03 (release commit `dd5b5c0`): a page reference can be up to 255 characters. On GitHub and
  listed on redmine.org.
- 1.2.0 released on 2026-12-03 (release commit `c83c48f`): parent pages, and links between pages with
  `html-page:slug`. On GitHub and listed on redmine.org.

## Next

1. Serve files next to a page (images, CSS) linked by a relative path.
