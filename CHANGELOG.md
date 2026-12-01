# Changelog

All notable changes to this plugin. The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

## [Unreleased]

### Added

- A list of Shopify flows per project, in a "Flows" tab after Wiki, with forms to add, edit and delete a flow.
- Each flow has a name, slug, status (draft, in review, approved, outdated), folder, optional repository, document number, export date and Drive URL.
- The explainer page of a flow is read from `<folder>/explainer.html` in the project's git repository and shown in a sandboxed iframe.
- The wiki macros `{{shopify_flows}}` and `{{shopify_flow(slug)}}`.
- A JSON and XML API for the list and for one flow.
- The project module "Rubylode Shopify Flows" and the permissions "View Shopify flows" and "Manage Shopify flows".
