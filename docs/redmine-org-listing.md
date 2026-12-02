# Listing on www.redmine.org

The text to paste at www.redmine.org, Plugins, Rubylode HTML Pages. Redmine's "Check for updates" asks that directory about every installed plugin, so the listing must carry the same name, author and version as the plugin.

| Field | Value |
|---|---|
| Name | Rubylode HTML Pages |
| Short description | HTML pages in Redmine: a list of pages per project, each read from the project's git repository, shown in a sandboxed frame and embeddable in wiki pages and tickets |
| Homepage | https://github.com/rubylode/redmine-rubylode-html-pages |
| Compatible with | Redmine 7.0.x |
| License | GNU General Public License, version 2 or (at your option) any later version |
| Author | Rubylode |

## Description (Textile, paste into the plugin's description)

redmine.org renders Textile and cannot draw the README's Mermaid diagram, so the description shows the same diagram as a PNG
(`docs/how-it-works.png`, rendered from `docs/how-it-works.svg` with `rsvg-convert -z 2`; GitHub's raw address serves the
PNG as an image, but serves the SVG as plain text).

```
Shows HTML pages kept in a project's git repository: a list per project, each page in a sandboxed frame, embeddable in wiki pages and tickets.

!https://raw.githubusercontent.com/rubylode/redmine-rubylode-html-pages/main/docs/how-it-works.png!

p(warning). *Page scripts are off by default. With "Run JavaScript in pages" on, a page runs its own JavaScript in the browser of everyone who opens it.* The sandbox keeps page scripts away from Redmine's cookies, session and tab, but the plugin does not check or clean the HTML. Whoever can push to the repository decides what runs, so guard push access, SSH keys and the branch Redmine reads the way you guard production code. Details under Security in the README.
```

## Notes for this version

Version 1.1.0. The page list works like the issue list: filters, a choice of columns, sortable headers and saved queries. Pages show up in Redmine's search by name and reference. A page can carry an optional "Exported on" date. A new setting, "Run JavaScript in pages", is off by default: with it off, a page's own scripts, frames and objects are blocked, so pages that need their scripts need it turned on after the upgrade from 1.0.0. Two migrations: run `bundle exec rake redmine:plugins:migrate RAILS_ENV=production` and restart Redmine. Needs Redmine 7.0 or newer.

## File to upload

`redmine_rubylode_html_pages-1.1.0.zip`, the file the GitHub release workflow publishes when a `v1.1.0` tag is pushed. Upload the same file that is attached to the GitHub release.

## Checking the result

The name, author and version in the listing must match what the plugin registers (`Rubylode HTML Pages`, `Rubylode`, `1.1.0`). When they do, Administration, Plugins, Check for updates shows:

- a green tick: the installed version is the latest one listed on redmine.org;
- an amber warning: redmine.org lists a newer version than the installed one;
- a grey question mark: the plugin is not found, so the name or the listing needs a look.

The answer comes only from the redmine.org directory. Nothing in the plugin can change it, and it stays grey until the listing exists.
