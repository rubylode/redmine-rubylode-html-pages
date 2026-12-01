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

require File.expand_path('../../../test/test_helper', __dir__)

module ShopifyFlowsTestSupport
  FIXTURE_NAMES = %i[projects users email_addresses user_preferences roles members member_roles enabled_modules
                     repositories wikis wiki_pages wiki_contents documents].freeze

  def build_flow(attributes = {})
    ShopifyFlow.new({ project_id: 1, name: 'Order tags', slug: 'order-tags', status: 'draft',
                      path: 'flows/order-tags' }.merge(attributes))
  end

  def create_flow(attributes = {})
    build_flow(attributes).tap(&:save!)
  end

  def enable_flows(project_id: 1, permissions: %i[view_shopify_flows manage_shopify_flows], role_id: 1)
    Project.find(project_id).enable_module!(:shopify_flows)
    permissions.each { |permission| Role.find(role_id).add_permission!(permission) }
  end

  def create_git_repository(project_id: 1)
    Repository::Git.create!(project_id: project_id, url: '/nonexistent/flows.git', identifier: 'flows', is_default: false)
  end
end
