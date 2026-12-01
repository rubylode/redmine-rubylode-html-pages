# Changelog

All notable changes to this plugin. The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

## [Unreleased]

## [1.0.0] - 2026-12-01

First release. One migration creates the `html_pages` table: after putting the folder in place run `bundle exec rake redmine:plugins:migrate RAILS_ENV=production` and restart Redmine.

### Added

- An "HTML pages" tab in the project menu: a list of pages, one view per page, and forms to add, edit and delete them. A page has a name, a slug, a status (draft, in review, approved, outdated), the path of an `.html` file in the project's git repository, and optionally a repository, a reference and a source link.
- The page is read through Redmine's own repository and shown in a sandboxed frame that grows to the height of the page. Its scripts run in an origin of their own, away from Redmine's cookies and session.
- `{{html_pages}}` lists the project's pages and `{{html_page(slug)}}` embeds one, in wiki pages, tickets and anywhere else Redmine formats text. Both take another project's identifier: `{{html_page(other-project:slug)}}`.
- The tab and page title can be renamed in the plugin settings ("Menu and page title").
- Two permissions, "View HTML pages" and "Manage HTML pages", and a JSON and XML API for the list and each page.
