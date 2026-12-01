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

class ShopifyFlowsControllerTest < Redmine::ControllerTest
  include ShopifyFlowsTestSupport
  fixtures(*FIXTURE_NAMES)

  include Redmine::I18n

  CSP = 'sandbox allow-popups allow-popups-to-escape-sandbox'

  def setup
    enable_flows
    Role.find(2).add_permission!(:view_shopify_flows)
    @flow = create_flow(document_number: 'FLOW-011', exported_on: Date.new(2026, 11, 29), drive_url: 'https://drive.google.com/file/d/1/view')
    create_flow(name: 'Hold orders', slug: 'hold-orders', path: 'flows/hold-orders', status: 'approved')
    @request.session[:user_id] = 2
  end

  def test_index_lists_flows_for_a_member_with_view_permission
    get :index, params: { project_id: 1 }

    assert_response :success
    assert_select 'table.shopify-flows td.name a', text: 'Order tags'
    assert_select 'table.shopify-flows td.name a', text: 'Hold orders'
    assert_includes css_select('td.exported-on').map { |cell| cell.text.strip }, format_date(Date.new(2026, 11, 29))
    assert_select 'td.drive a[target=_blank][rel=noopener]', text: 'PDF', count: 1
  end

  def test_index_hides_the_pdf_link_without_a_drive_url
    @flow.update!(drive_url: nil)
    get :index, params: { project_id: 1 }

    assert_select 'td.drive a', count: 0
  end

  def test_user_without_the_permission_is_forbidden
    @request.session[:user_id] = 8
    get :index, params: { project_id: 1 }

    assert_response :forbidden
  end

  def test_anonymous_on_a_private_project_is_sent_to_login
    Project.find(1).update!(is_public: false)
    @request.session[:user_id] = nil
    get :index, params: { project_id: 1 }

    assert_response :redirect
  end

  def test_non_member_of_a_private_project_is_forbidden
    Project.find(1).update!(is_public: false)
    @request.session[:user_id] = 8
    get :index, params: { project_id: 1 }

    assert_response :forbidden
  end

  def test_show_has_a_sandboxed_iframe
    get :show, params: { project_id: 1, id: 'order-tags' }

    assert_response :success
    assert_select 'iframe[sandbox="allow-popups allow-popups-to-escape-sandbox"][src=?]',
                  '/projects/ecookbook/shopify_flows/order-tags/explainer'
    assert_select 'a[href*="/repository/"]'
  end

  def test_show_of_an_unknown_slug_is_404
    get :show, params: { project_id: 1, id: 'nope' }

    assert_response :not_found
  end

  def test_explainer_sends_the_html_with_the_sandbox_headers
    ShopifyFlow.any_instance.stubs(:explainer_html).returns('<h1>Order tags</h1>')
    get :explainer, params: { project_id: 1, id: 'order-tags' }

    assert_response :success
    assert_equal CSP, response.headers['Content-Security-Policy']
    assert_equal 'nosniff', response.headers['X-Content-Type-Options']
    assert_equal 'text/html', response.media_type
    assert_equal '<h1>Order tags</h1>', response.body
  end

  def test_explainer_reads_through_the_repository
    repository = create_git_repository
    @flow.update!(repository_id: repository.id)
    Repository::Git.any_instance.stubs(:cat).with('flows/order-tags/explainer.html').returns('<p>From git</p>')
    get :explainer, params: { project_id: 1, id: 'order-tags' }

    assert_response :success
    assert_equal '<p>From git</p>', response.body
  end

  def test_missing_explainer_is_404
    ShopifyFlow.any_instance.stubs(:explainer_html).returns(nil)
    get :explainer, params: { project_id: 1, id: 'order-tags' }

    assert_response :not_found
  end

  def test_repository_failure_is_503_with_a_plain_message
    ShopifyFlow.any_instance.stubs(:explainer_html).raises(Redmine::Scm::Adapters::CommandFailed.new('git failed'))
    get :explainer, params: { project_id: 1, id: 'order-tags' }

    assert_response :service_unavailable
    assert_match(/\A[^\n<]+\z/, response.body)
  end

  def test_create_requires_the_manage_permission
    Role.find(1).remove_permission!(:manage_shopify_flows)

    assert_no_difference 'ShopifyFlow.count' do
      post :create, params: { project_id: 1, shopify_flow: { name: 'New', slug: 'new', path: 'flows/new' } }
    end
    assert_response :forbidden
  end

  def test_new_requires_the_manage_permission
    Role.find(1).remove_permission!(:manage_shopify_flows)
    get :new, params: { project_id: 1 }

    assert_response :forbidden
  end

  def test_create_with_the_manage_permission
    assert_difference 'ShopifyFlow.count', 1 do
      post :create, params: { project_id: 1, shopify_flow: { name: 'New', slug: 'new', path: 'flows/new', status: 'in_review' } }
    end
    assert_redirected_to '/projects/ecookbook/shopify_flows/new'
    assert_equal 1, ShopifyFlow.find_by(slug: 'new').project_id
    assert_not_nil flash[:notice]
  end

  def test_create_ignores_a_project_id_in_the_parameters
    post :create, params: { project_id: 1, shopify_flow: { name: 'New', slug: 'new', path: 'flows/new', project_id: 2 } }

    assert_equal 1, ShopifyFlow.find_by(slug: 'new').project_id
  end

  def test_create_with_invalid_data_shows_the_form_again
    assert_no_difference 'ShopifyFlow.count' do
      post :create, params: { project_id: 1, shopify_flow: { name: 'New', slug: 'New Flow', path: '../x' } }
    end
    assert_response :success
    assert_select '#errorExplanation'
  end

  def test_edit_and_update
    get :edit, params: { project_id: 1, id: 'order-tags' }
    assert_response :success

    put :update, params: { project_id: 1, id: 'order-tags', shopify_flow: { status: 'approved' } }
    assert_equal 'approved', @flow.reload.status
  end

  def test_destroy
    assert_difference 'ShopifyFlow.count', -1 do
      delete :destroy, params: { project_id: 1, id: 'order-tags' }
    end
    assert_redirected_to '/projects/ecookbook/shopify_flows'
  end

  def test_other_projects_flows_are_not_reachable
    create_flow(project_id: 2, slug: 'elsewhere', path: 'flows/elsewhere', name: 'Elsewhere')
    get :show, params: { project_id: 1, id: 'elsewhere' }

    assert_response :not_found
  end
end
