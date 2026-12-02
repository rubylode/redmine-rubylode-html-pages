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

# Pages show up in Redmine's own search, by name and reference, for people who may view the project's pages.
class HtmlPagesSearchTest < Redmine::ControllerTest
  include HtmlPagesTestSupport
  fixtures(*FIXTURE_NAMES)
  tests SearchController

  def setup
    enable_pages
    create_page(reference: 'DOC-011')
    @request.session[:user_id] = 2
  end

  def test_finds_a_page_by_name
    get :index, params: { id: 'ecookbook', q: 'release', html_pages: 1 }

    assert_select '#search-results dt.html-page a[href=?]', '/projects/ecookbook/html_pages/release-process',
                  text: /Release process/
  end

  def test_finds_a_page_by_reference
    get :index, params: { id: 'ecookbook', q: 'DOC-011', html_pages: 1 }

    assert_select '#search-results dt.html-page a', text: /Release process/
  end

  def test_offers_html_pages_as_a_search_scope
    get :index, params: { id: 'ecookbook', q: 'release' }

    assert_select 'input[type=checkbox][name=html_pages]'
    assert_select 'p#search-types label', text: 'HTML pages'
  end

  def test_finds_nothing_when_the_module_is_off
    Project.find(1).disable_module!(:html_pages)
    get :index, params: { id: 'ecookbook', q: 'release', html_pages: 1 }

    assert_select '#search-results dt.html-page', count: 0
  end

  def test_finds_nothing_without_permission_to_view_pages
    Role.find(1).remove_permission!(:view_html_pages)
    get :index, params: { id: 'ecookbook', q: 'release', html_pages: 1 }

    assert_select '#search-results dt.html-page', count: 0
  end
end
