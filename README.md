<p><img src="docs/thumbnail.png" alt="Rubylode HTML Pages plugin" width="160"></p>

# Rubylode HTML Pages for Redmine

![Redmine](https://img.shields.io/badge/Redmine-7.0-b22222)

Version 1.2.0. The zip is on the [releases page](https://github.com/rubylode/redmine-rubylode-html-pages/releases).

TL;DR: write a page as plain HTML, commit it to the project's git repository, and [Redmine](https://www.redmine.org) shows it.
Each project gets a list of pages with a status and an optional reference and source link. A page opens in a sandboxed frame, and a
wiki page or a ticket can embed it with a macro.

> [!WARNING]
> **Page scripts are off unless an administrator turns on "Run JavaScript in pages"** in the plugin settings. With it off, a
> page is shown as plain HTML and CSS: its scripts, inline handlers and `javascript:` links are blocked by the browser.
> **With it on, a page runs its own JavaScript in the browser of everyone who opens it.** The sandbox keeps those scripts
> away from Redmine's cookies, session and tab, but anything else a script does inside its frame (call other sites, show a
> form, send what someone types into it) is up to whoever wrote the page. The plugin does not check or clean the HTML.
> **Whoever can push to the repository decides what runs**, so guard push access the way you guard production code; it
> matters most when page scripts are on. See [Security](#security).

The plugin only reads the repository. It needs Redmine 7.0 or newer. `docs/roadmap/ROADMAP.md` lists what is not done.

Contents:

- [What it does](#what-it-does)
- [Install](#install)
- [Settings](#settings)
- [Repository layout](#repository-layout)
- [Wiki and tickets](#wiki-and-tickets)
- [JSON API](#json-api)
- [Security](#security)
- [Tests](#tests)
- [License](#license)

## What it does

```mermaid
flowchart LR
    people["People with push access<br/>write page.html"] -- git push --> repository[("Project git repository<br/><b>the security boundary</b>")]
    repository -- read --> redmine["Redmine with HTML Pages<br/>list, macros, API<br/>checks 'View HTML pages'"]
    redmine -- serve --> frame["Sandboxed frame in the browser<br/><b>the page's JavaScript runs here<br/>when an administrator turns it on</b>"]
    style repository fill:#fef3c7,stroke:#d97706,stroke-width:2px,color:#0f172a
    style frame fill:#fee2e2,stroke:#dc2626,stroke-width:2px,stroke-dasharray:6 4,color:#0f172a
```

- The list of pages is stored in the Redmine database (table `html_pages`).
- The HTML of a page is a file in a git repository that is attached to the Redmine project. Redmine's own repository mirror does the reading.
- The page is shown in a sandboxed iframe that grows to the height of the page, so a long page scrolls with Redmine instead of inside a box. A page whose file is missing gives a 404. A repository that cannot be read gives a 503 with a one-line message.
- A page should carry everything it needs: CSS in `<style>` or `style=""`, images inline (SVG, or `data:` URLs) or from a full `https://` address, fonts from a web font service. Its own JavaScript runs too, when an administrator has turned on "Run JavaScript in pages". A relative link to a file next to the page (`<img src="diagram.png">`) does not work yet.
- An "HTML pages" tab in the project menu, after Wiki, with the list, one view per page, and forms to add, edit and delete pages.
- Two macros for wiki pages, tickets and the other places Redmine formats text, and a JSON API.

A page has a name, a slug (lowercase letters, digits and single dashes, unique in the project), a status (`draft`, `in_review`, `approved`, `outdated`), the path of its HTML file in the repository, and optionally a repository (empty means the project's default one), a reference such as `DOC-001` (unique in the project, up to 255 characters) and a source link (any `https://` URL) and an "Exported on" date. Use the date when a page copies something that lives elsewhere (a vendor setting, a dashboard): the list shows how old each copy is. The date is optional and hidden when empty. The project's list works like the issue list: filters (status, name, reference, exported on, file, last change), a choice of columns, sortable headers (the default is name, ascending) and saved queries, private or shared, in the sidebar. Saving a query needs Redmine's "Save queries" permission. The `{{html_pages}}` list has plain headers.

Pages can nest. Pick a "Parent page" in the form, and the page sits under it: an overview diagram on top, the pages it explains below. The list shows the tree, children indented under their parent, as long as it is sorted by name (the default); sorted by any other column it is flat. A page's heading shows the pages above it, and the sidebar lists its child pages. Deleting a page moves its children to the top.

Pages can link to each other. In the page's HTML, write the other page's slug after `html-page:`, or a project identifier and a slug for a page in another project:

```html
<a href="html-page:release-process">Release process</a>
<a href="html-page:other-project:architecture">Architecture</a>
```

A click opens that page in Redmine, in the whole window, not inside the frame; Ctrl, Cmd or a middle click opens it in a new tab. Redmine checks the permission on the page as usual.

Pages also show up in Redmine's search, found by name and reference, with an "HTML pages" checkbox next to Issues and Wiki. The text of a page is not searched: it lives in git.

## Install

Needs Redmine 7.0 or newer. The migration is written for Rails 8.1, so it is only tested on Redmine 7.

1. Put the folder in Redmine's `plugins/` as `redmine_rubylode_html_pages` (the folder name must match).
2. Run `bundle exec rake redmine:plugins:migrate RAILS_ENV=production`. It creates the `html_pages` table, or updates it on an upgrade.
3. Restart Redmine.
4. In the project, Settings, Modules, tick "Rubylode HTML Pages".
5. In Administration, Roles and permissions, give the roles "View HTML pages" and, for the people who edit, "Manage HTML pages".
6. In the project, Settings, Repositories, attach the git repository that holds the pages. Leave a page's repository empty to use the project's default one.

To remove it (this also deletes the saved page queries): `bundle exec rake redmine:plugins:migrate NAME=redmine_rubylode_html_pages VERSION=0 RAILS_ENV=production`, delete the folder, restart.

## Settings

Go to Administration, Plugins, Rubylode HTML Pages, Configure.

- **Menu and page title.** The tab and the page title say "HTML pages"; type another name here to change them (for example "Runbooks"). Leave it empty for the default.
- **Run JavaScript in pages.** Off by default. Off, a page's own scripts, inline handlers (`onclick=""`) and `javascript:` links are blocked, and so are frames and objects inside a page (an embedded video, for example); the page is still shown and still resizes. On, they run in the page's sandboxed frame. Turn it on only when everyone who can push to the repositories is trusted, and after an upgrade from 1.0.0 for pages that need their scripts.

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

The list is `{"html_pages": [...]}`. Each page has `slug`, `name`, `status`, `reference`, `source_url`, `exported_on`, `path`, `created_on` and `updated_on`, and a page with a parent has `parent` (its `slug` and `name`). `.xml` works too.

## Security

A page is code, and when an administrator turns on "Run JavaScript in pages" it runs. The plugin's job is to show whatever HTML and JavaScript is in the file, so it never rewrites,
filters or approves a page. The security of a page comes from the repository it lives in, not from the plugin.

### Who can change what runs

- **Page scripts are off by default.** Turn on "Run JavaScript in pages" only for a Redmine where push access is controlled as below.
- **Push access is the real permission.** Anyone who can push to a repository attached to the project can change what is shown, and with page scripts on, what runs in
  every reader's browser. Keep that list short, use personal accounts (no shared logins), and remove people when they leave.
- **Lock down SSH.** One key per person, protected by a passphrase, removed when that person leaves. A deploy key used to mirror
  the repository for Redmine should be read-only. Turn off password logins on the git server where you can.
- **Protect the branch Redmine reads.** No force pushes; changes come in through reviewed merges.
- **Review page changes like code changes**, especially `<script>` blocks and scripts loaded from other sites. A script from
  another address runs whatever that address serves on the day it is opened, so copy it into the page or pin a fixed version.
- **"Manage HTML pages" picks the file.** A role with it can point a page at any `.html` file in the project's repositories, so
  give it only to people you would trust to add one.

### What the sandbox stops, and what it does not

With page scripts off, none of a page's own scripts run. One gap stays: a link in a page opens its target inside the frame,
and the frame has to allow scripts for the plugin's height script, so a website a page links to runs its own scripts there
(still in the sandbox, away from Redmine's cookies and session). Review the links in a page as you would its scripts.

With page scripts on, the sandbox stops a page's scripts from reading Redmine's cookies or session, calling Redmine as the reader, or navigating the Redmine
tab. It does not stop a page from calling other sites, opening pop-ups, or showing a convincing fake form, such as a login
box that sends what is typed to somebody else. Only the review of what goes into the repository stops that.

### How it works

- The page is served from `/projects/<project>/html_pages/<slug>/content` with `Content-Security-Policy: sandbox allow-scripts allow-popups allow-popups-to-escape-sandbox` and `X-Content-Type-Options: nosniff`, and the iframe carries the same sandbox. With "Run JavaScript in pages" off (the default) the header also has `script-src 'sha256-...'`, the hash of the plugin's frame script (it reports the page's height and hands `html-page:` links to Redmine), so only that exact script runs and the page's own scripts, inline handlers and `javascript:` links are blocked. It also has `object-src 'none'; frame-src 'none'; base-uri 'none'`: a frame or object inside a page would load another document whose scripts run, so those are blocked too, and so is `<base>`. Forms stay blocked by the sandbox in both modes. With it on, scripts in a page run, but in an origin of their own: never `allow-same-origin`, so they cannot reach Redmine, its cookies or its session, and they cannot navigate the Redmine tab.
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
