# Rubylode Shopify Flows: Shopify Flow documentation pages for Redmine
# Copyright (C) 2026  Nick Gorbikoff
#
# This program is free software; you can redistribute it and/or
# modify it under the terms of the GNU General Public License
# as published by the Free Software Foundation; either version 2
# of the License, or (at your option) any later version.
#
# This program is distributed in the hope that it will be useful,
# but WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
# GNU General Public License for more details.
#
# You should have received a copy of the GNU General Public License
# along with this program; if not, write to the Free Software
# Foundation, Inc., 51 Franklin Street, Fifth Floor, Boston, MA  02110-1301, USA.

# frozen_string_literal: true

require 'redmine'
require_relative 'lib/redmine_rubylode_shopify_flows/macros'
RubylodeShopifyFlows::Macros.register

Redmine::Plugin.register :redmine_rubylode_shopify_flows do
  name 'Rubylode Shopify Flows'
  author 'Rubylode'
  author_url 'https://github.com/rubylode'
  url 'https://github.com/rubylode/redmine-rubylode-shopify-flows'
  description "Shopify Flow documentation in Redmine: a list of flows per project, each with its explainer page read from the project's git repository"
  version '0.1.0'
  requires_redmine version_or_higher: '7.0.0'

  project_module :shopify_flows do
    permission :view_shopify_flows, { shopify_flows: %i[index show explainer] }
    permission :manage_shopify_flows, { shopify_flows: %i[new create edit update destroy] }
  end

  menu :project_menu, :shopify_flows,
       { controller: 'shopify_flows', action: 'index' },
       caption: :label_shopify_flows, after: :wiki, param: :project_id
end
