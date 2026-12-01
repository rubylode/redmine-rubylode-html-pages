<p><img src="docs/thumbnail.png" alt="Rubylode Shopify Flows plugin" width="160"></p>

# Rubylode Shopify Flows for Redmine

![Redmine](https://img.shields.io/badge/Redmine-7.0-b22222)

Not released yet.

TL;DR: this plugin keeps the documentation of your [Shopify Flow](https://help.shopify.com/en/manual/shopify-flow)
workflows inside [Redmine](https://www.redmine.org). Each project gets a list of flows. Each flow has a status, a document number,
an export date, a link to its PDF on Google Drive, and an explainer page that is read from the project's git repository.

The plugin only reads. Nothing in it talks to Shopify. Version 0.1.0, needs Redmine 7.0 or newer.
`docs/roadmap/ROADMAP.md` lists what is not done.

Contents:

- [What it does](#what-it-does)
- [Install](#install)
- [Repository layout](#repository-layout)
- [Wiki](#wiki)
- [JSON API](#json-api)
- [Tests](#tests)
- [License](#license)

## What it does

- The list of flows is stored in the Redmine database (table `shopify_flows`).
- The explainer page of a flow is an HTML file, `<path>/explainer.html`, read from a git repository that is attached to the Redmine project. Redmine's own repository mirror does the reading.
- The page is shown in a sandboxed iframe. It is served with `Content-Security-Policy: sandbox allow-popups allow-popups-to-escape-sandbox` and `X-Content-Type-Options: nosniff`, so its scripts cannot reach Redmine. A page that is missing gives a 404. A repository that cannot be read gives a 503 with a one-line message.
- A "Flows" tab in the project menu, after Wiki, with the list, one page per flow, and forms to add, edit and delete flows.
- Two wiki macros and a JSON API.

A flow has a name, a slug (lowercase letters, digits and single dashes, unique in the project), a status (`draft`, `in_review`, `approved`, `outdated`), a folder in the repository, and optionally a repository (empty means the project's default one), a document number such as `FLOW-001` (unique in the project), an export date and a Drive URL (only `https://drive.google.com/...` or `https://docs.google.com/...`).

## Install

Needs Redmine 7.0 or newer. The migration is written for Rails 8.1, so it is only tested on Redmine 7.

1. Put the folder in Redmine's `plugins/` as `redmine_rubylode_shopify_flows` (the folder name must match).
2. Run `bundle exec rake redmine:plugins:migrate RAILS_ENV=production`. It creates the `shopify_flows` table.
3. Restart Redmine.
4. In the project, Settings, Modules, tick "Rubylode Shopify Flows".
5. In Administration, Roles and permissions, give the roles "View Shopify flows" and, for the people who edit, "Manage Shopify flows".
6. In the project, Settings, Repositories, attach the git repository that holds the flows. Leave a flow's repository empty to use the project's default one.

To remove it: `bundle exec rake redmine:plugins:migrate NAME=redmine_rubylode_shopify_flows VERSION=0 RAILS_ENV=production`, delete the folder, restart.

## Repository layout

Each flow has a folder, and the folder holds `explainer.html`:

```
flows/order-tags/explainer.html
flows/hold-orders/explainer.html
```

The flow's folder (`flows/order-tags`) is what you type in the form. It may not start with `/` or contain `..`.

## Wiki

The list of the current project's flows:

```
{{shopify_flows}}
```

One flow, by its slug, with a line of facts and the explainer below it:

```
{{shopify_flow(order-tags)}}
```

A user without the "View Shopify flows" permission sees a short note. An unknown slug shows "No flow named ...".

## JSON API

Turn on the REST API in Administration, Settings, API. Then, with an API key:

```
GET /projects/<project>/shopify_flows.json
GET /projects/<project>/shopify_flows/<slug>.json
```

The list is `{"shopify_flows": [...]}`. Each flow has `slug`, `name`, `status`, `document_number`, `exported_on`, `drive_url`, `path`, `created_on` and `updated_on`. `.xml` works too.

## Tests

`bin/test` builds a Redmine 7 image with its test gems, mounts the plugin, migrates a throwaway SQLite database and runs the suite. It never touches a real database. It needs Docker.

```
bin/test
bin/test test/unit/shopify_flow_test.rb
```

To try it by hand, `bin/demo up` starts a throwaway Redmine 7 on http://127.0.0.1:3022 with a project "Demo store", a git repository of explainer pages and three flows. Sign in as admin / admin. `bin/demo reset` wipes it.

From a Redmine checkout with the plugin installed you can also run `bin/rails test plugins/redmine_rubylode_shopify_flows/test`.

## License

GPL v2 or later, the same as Redmine. See `LICENSE`.
