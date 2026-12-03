# Changelog

All notable changes to this plugin. The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

## [Unreleased]

## [1.2.0] - 2026-12-03

Upgrading: one migration, which adds the parent page column; run `bundle exec rake redmine:plugins:migrate RAILS_ENV=production` and restart Redmine.

### Added

- Parent pages. A page can sit under another page of its project, to any depth. The list shows the tree when it is sorted by name, a page's heading shows the pages above it, and the sidebar lists its child pages. The API gives each page's `parent`. Deleting a page moves its children to the top.
- Links between pages: `<a href="html-page:slug">` in a page, or `html-page:project:slug` for another project, opens that page in Redmine. It works with page scripts off, and the sandbox is unchanged.

## [1.1.1] - 2026-12-03

### Changed

- A page reference can be up to 255 characters, up from 30, so it can say what the page is for.

## [1.1.0] - 2026-12-01

Upgrading: two migrations, one adds the `exported_on` column and one only acts on uninstall, where it deletes saved page queries; run `bundle exec rake redmine:plugins:migrate RAILS_ENV=production` and restart Redmine. Pages that rely on their own scripts stop running them after the upgrade from 1.0.0: turn on "Run JavaScript in pages" in the plugin settings for them.

### Added

- An optional "Exported on" date per page, for a page that copies something kept elsewhere. It is shown in the list, on the page, in the line above an embedded page and in the API (`exported_on`), and hidden when empty.
- The project's list works like the issue list: filters (status, name, reference, exported on, file, last change), a choice of columns, sortable headers and saved queries in the sidebar. The default stays name, ascending.
- Pages show up in Redmine's search, by name and reference, with an "HTML pages" checkbox.
- The plugin setting "Run JavaScript in pages", off by default.

### Changed

- A page's own scripts, inline handlers and `javascript:` links are blocked unless "Run JavaScript in pages" is on. So are frames and objects inside a page (an embedded video, for example), which would load another document whose scripts run, and `<base>`. The plugin's height script still runs, allowed by the hash of its text, so the frame still resizes. The sandbox is unchanged.

## [1.0.0] - 2026-12-01

First release. One migration creates the `html_pages` table: after putting the folder in place run `bundle exec rake redmine:plugins:migrate RAILS_ENV=production` and restart Redmine.

### Added

- An "HTML pages" tab in the project menu: a list of pages, one view per page, and forms to add, edit and delete them. A page has a name, a slug, a status (draft, in review, approved, outdated), the path of an `.html` file in the project's git repository, and optionally a repository, a reference and a source link.
- The page is read through Redmine's own repository and shown in a sandboxed frame that grows to the height of the page. Its scripts run in an origin of their own, away from Redmine's cookies and session.
- `{{html_pages}}` lists the project's pages and `{{html_page(slug)}}` embeds one, in wiki pages, tickets and anywhere else Redmine formats text. Both take another project's identifier: `{{html_page(other-project:slug)}}`.
- The tab and page title can be renamed in the plugin settings ("Menu and page title").
- Two permissions, "View HTML pages" and "Manage HTML pages", and a JSON and XML API for the list and each page.
