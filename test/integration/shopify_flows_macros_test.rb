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

require_relative '../test_helper'

class ShopifyFlowsMacrosTest < Redmine::IntegrationTest
  include ShopifyFlowsTestSupport
  fixtures(*FIXTURE_NAMES)

  def setup
    enable_flows
    Role.find(2).add_permission!(:view_shopify_flows)
    create_flow
    create_flow(name: 'Hold orders', slug: 'hold-orders', path: 'flows/hold-orders')
  end

  def test_list_macro_renders_the_flow_names
    page = wiki_page('{{shopify_flows}}')
    log_user('jsmith', 'jsmith')
    get "/projects/ecookbook/wiki/#{page.title}"

    assert_response :success
    assert_select 'table.shopify-flows td.name a', text: 'Order tags'
    assert_select 'table.shopify-flows td.name a', text: 'Hold orders'
  end

  def test_list_macro_renders_a_note_without_the_permission
    Role.find(1).remove_permission!(:view_shopify_flows)
    page = wiki_page('{{shopify_flows}}')
    log_user('jsmith', 'jsmith')
    get "/projects/ecookbook/wiki/#{page.title}"

    assert_response :success
    assert_select 'table.shopify-flows', count: 0
    assert_select 'p.nodata', text: /not allowed/
  end

  def test_single_flow_macro_renders_meta_and_iframe
    page = wiki_page('{{shopify_flow(order-tags)}}')
    log_user('jsmith', 'jsmith')
    get "/projects/ecookbook/wiki/#{page.title}"

    assert_response :success
    assert_select 'div.shopify-flow iframe[sandbox="allow-popups allow-popups-to-escape-sandbox"]' \
                  '[src="/projects/ecookbook/shopify_flows/order-tags/explainer"]'
    assert_select 'p.shopify-flow-meta', text: /Order tags/
  end

  def test_unknown_slug_renders_the_note
    page = wiki_page('{{shopify_flow(missing-flow)}}')
    log_user('jsmith', 'jsmith')
    get "/projects/ecookbook/wiki/#{page.title}"

    assert_response :success
    assert_select 'p.nodata', text: 'No flow named missing-flow.'
  end

  private

  def wiki_page(text)
    page = WikiPage.new(wiki: Project.find(1).wiki, title: 'Flow_docs')
    page.content = WikiContent.new(text: text, author: User.find(2))
    page.save!
    page
  end
end
