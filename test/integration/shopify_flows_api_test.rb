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

class ShopifyFlowsApiTest < Redmine::ApiTest::Base
  include ShopifyFlowsTestSupport
  fixtures(*FIXTURE_NAMES)

  def setup
    super
    enable_flows
    create_flow(document_number: 'FLOW-011', exported_on: Date.new(2026, 11, 29), status: 'approved',
                drive_url: 'https://drive.google.com/file/d/1/view')
  end

  def test_index_json_with_an_api_key
    get '/projects/1/shopify_flows.json', headers: credentials('jsmith')

    assert_response :success
    flows = JSON.parse(response.body)['shopify_flows']
    assert_equal 1, flows.size
    assert_equal 'order-tags', flows.first['slug']
    assert_equal 'Order tags', flows.first['name']
    assert_equal 'approved', flows.first['status']
    assert_equal 'FLOW-011', flows.first['document_number']
    assert_equal '2026-11-29', flows.first['exported_on']
    assert_equal 'https://drive.google.com/file/d/1/view', flows.first['drive_url']
  end

  def test_index_json_without_credentials_is_refused
    Project.find(1).update!(is_public: false)
    get '/projects/1/shopify_flows.json'

    assert_response :unauthorized
  end

  def test_show_json
    get '/projects/1/shopify_flows/order-tags.json', headers: credentials('jsmith')

    assert_response :success
    assert_equal 'Order tags', JSON.parse(response.body)['shopify_flow']['name']
  end
end
