<p><img src="docs/thumbnail.png" alt="Rubylode HTML Pages plugin" width="160"></p>

# Rubylode HTML Pages for Redmine

![Redmine](https://img.shields.io/badge/Redmine-7.0-b22222)

Version 1.0.0. The zip is on the [releases page](https://github.com/rubylode/redmine-rubylode-html-pages/releases).

TL;DR: write a page as plain HTML, commit it to the project's git repository, and [Redmine](https://www.redmine.org) shows it.
Each project gets a list of pages with a status and an optional reference and source link. A page opens in a sandboxed frame, and a
wiki page or a ticket can embed it with a macro.

The plugin only reads the repository. It needs Redmine 7.0 or newer. `docs/roadmap/ROADMAP.md` lists what is not done.

Contents:

- [What it does](#what-it-does)
- [Install](#install)
- [Menu label](#menu-label)
- [Repository layout](#repository-layout)
- [Wiki and tickets](#wiki-and-tickets)
- [JSON API](#json-api)
- [Security](#security)
- [Tests](#tests)
- [License](#license)

## What it does

- The list of pages is stored in the Redmine database (table `html_pages`).
- The HTML of a page is a file in a git repository that is attached to the Redmine project. Redmine's own repository mirror does the reading.
- The page is shown in a sandboxed iframe that grows to the height of the page, so a long page scrolls with Redmine instead of inside a box. A page whose file is missing gives a 404. A repository that cannot be read gives a 503 with a one-line message.
- A page should carry everything it needs: CSS in `<style>` or `style=""`, images inline (SVG, or `data:` URLs) or from a full `https://` address, fonts from a web font service. Its own JavaScript runs too. A relative link to a file next to the page (`<img src="diagram.png">`) does not work yet.
- An "HTML pages" tab in the project menu, after Wiki, with the list, one view per page, and forms to add, edit and delete pages.
- Two macros for wiki pages, tickets and the other places Redmine formats text, and a JSON API.

A page has a name, a slug (lowercase letters, digits and single dashes, unique in the project), a status (`draft`, `in_review`, `approved`, `outdated`), the path of its HTML file in the repository, and optionally a repository (empty means the project's default one), a reference such as `DOC-001` (unique in the project, up to 30 characters) and a source link (any `https://` URL).

## Install

Needs Redmine 7.0 or newer. The migration is written for Rails 8.1, so it is only tested on Redmine 7.

1. Put the folder in Redmine's `plugins/` as `redmine_rubylode_html_pages` (the folder name must match).
2. Run `bundle exec rake redmine:plugins:migrate RAILS_ENV=production`. It creates the `html_pages` table.
3. Restart Redmine.
4. In the project, Settings, Modules, tick "Rubylode HTML Pages".
5. In Administration, Roles and permissions, give the roles "View HTML pages" and, for the people who edit, "Manage HTML pages".
6. In the project, Settings, Repositories, attach the git repository that holds the pages. Leave a page's repository empty to use the project's default one.

To remove it: `bundle exec rake redmine:plugins:migrate NAME=redmine_rubylode_html_pages VERSION=0 RAILS_ENV=production`, delete the folder, restart.

## Menu label

The tab and the page title say "HTML pages". To change that, go to Administration, Plugins, Rubylode HTML Pages, Configure, and type a name in "Menu and page title" (for example "Runbooks"). Leave it empty for the default.

## Repository layout

A page is one HTML file, and its path in the repository is what you type in the form:

```
docs/pages/release-process.html
docs/pages/architecture.html
```

The path has to end in `.html` or `.htm`. It may hold upper and lower case letters, digits, `.`, `_`, `-` and `/`. It may not start with `/` or contain `..`.

## Wiki and tickets

The list of the current project's pages:

```
{{html_pages}}
```

One page, by its slug, with a line of facts and the page itself below it:

```
{{html_page(release-process)}}
```

Both macros take a project identifier to look in another project: `{{html_page(other-project:release-process)}}` and
`{{html_pages(other-project)}}`. Without one, they use the project of the wiki page, ticket or news item they are written in.

The permission "View HTML pages" is checked on the project the macro looks in. A user without it sees a short note, and an
unknown project identifier shows the same note, so it does not tell which projects exist. An unknown slug shows "No page named ...".

## JSON API

Turn on the REST API in Administration, Settings, API. Then, with an API key:

```
GET /projects/<project>/html_pages.json
GET /projects/<project>/html_pages/<slug>.json
```

The list is `{"html_pages": [...]}`. Each page has `slug`, `name`, `status`, `reference`, `source_url`, `path`, `created_on` and `updated_on`. `.xml` works too.

## Security

- The page is served from `/projects/<project>/html_pages/<slug>/content` with `Content-Security-Policy: sandbox allow-scripts allow-popups allow-popups-to-escape-sandbox` and `X-Content-Type-Options: nosniff`, and the iframe carries the same sandbox. Scripts in a page run, but in an origin of their own: never `allow-same-origin`, so they cannot reach Redmine, its cookies or its session, and they cannot navigate the Redmine tab.
- The plugin adds one small script to each page that sends its height to the Redmine page around it (`postMessage`). The Redmine page only resizes the frame the message came from and caps the height at 50,000 pixels.
- The path is checked on save: no `..`, no leading `/`, only `.html` and `.htm` files. The file is read through Redmine's repository, so it cannot leave the repository.
- The source link has to start with `https://`, so `javascript:` links are refused.
- Viewing needs the "View HTML pages" permission on the project, in the list, the page, the macros and the API alike.

## Tests

`bin/test` builds a Redmine 7 image with its test gems, mounts the plugin, migrates a throwaway SQLite database and runs the suite. It never touches a real database. It needs Docker.

```
bin/test
bin/test test/unit/html_page_test.rb
```

To try it by hand, `bin/demo up` starts a throwaway Redmine 7 on http://127.0.0.1:3022 with a project "Demo project", a git repository of HTML pages, three pages and a ticket that embeds one. Sign in as admin / admin. `bin/demo reset` wipes it.

From a Redmine checkout with the plugin installed you can also run `bin/rails test plugins/redmine_rubylode_html_pages/test`.

## License

GPL v2 or later, the same as Redmine. See `LICENSE`.
