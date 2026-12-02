# Rubylode HTML Pages: HTML pages from the project's git repository, shown in Redmine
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

# Saving, changing and deleting a page query goes through Redmine's own queries controller, which has to send the
# person back to the page list.
class HtmlPageQueriesTest < Redmine::ControllerTest
  include HtmlPagesTestSupport
  fixtures(*FIXTURE_NAMES)
  tests QueriesController

  def setup
    enable_pages(permissions: %i[view_html_pages save_queries])
    @request.session[:user_id] = 2
  end

  def test_saving_a_page_query_returns_to_the_page_list
    post :create, params: { project_id: 'ecookbook', type: 'HtmlPageQuery', query: { name: 'Drafts', visibility: '0' },
                            f: ['status'], op: { status: '=' }, v: { status: ['draft'] } }

    query = HtmlPageQuery.last
    assert_equal 'Drafts', query.name
    assert_equal({ 'status' => { operator: '=', values: ['draft'] } }, query.filters)
    assert_redirected_to "/projects/ecookbook/html_pages?query_id=#{query.id}"
  end

  def test_deleting_a_page_query_returns_to_the_page_list
    query = HtmlPageQuery.create!(name: 'Drafts', project_id: 1, user_id: 2)
    delete :destroy, params: { id: query.id }

    assert_redirected_to '/projects/ecookbook/html_pages?set_filter=1'
  end

  # A query for all projects has no project of its own: go back to the list the person was last on.
  def test_deleting_a_query_for_all_projects_returns_to_the_last_page_list
    query = HtmlPageQuery.create!(name: 'All drafts', project_id: nil, user_id: 2)
    @request.session[:html_page_query] = { project_id: 1 }
    delete :destroy, params: { id: query.id }

    assert_redirected_to '/projects/ecookbook/html_pages?set_filter=1'
  end

  def test_the_new_query_form_renders_the_page_filters
    get :new, params: { project_id: 'ecookbook', type: 'HtmlPageQuery' }

    assert_response :success
    assert_select 'select#add_filter_select option[value=exported_on]'
  end
end
