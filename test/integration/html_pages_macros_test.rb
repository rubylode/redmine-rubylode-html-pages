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

class HtmlPagesMacrosTest < Redmine::IntegrationTest
  include HtmlPagesTestSupport
  fixtures(*FIXTURE_NAMES)

  def setup
    enable_pages
    Role.find(2).add_permission!(:view_html_pages)
    create_page
    create_page(name: 'Architecture', slug: 'architecture', path: 'docs/pages/architecture.html')
  end

  def test_list_macro_renders_the_page_names
    page = wiki_page('{{html_pages}}')
    log_user('jsmith', 'jsmith')
    get "/projects/ecookbook/wiki/#{page.title}"

    assert_response :success
    assert_select 'table.html-pages td.name a', text: 'Release process'
    assert_select 'table.html-pages td.name a', text: 'Architecture'
  end

  def test_list_macro_renders_a_note_without_the_permission
    Role.find(1).remove_permission!(:view_html_pages)
    page = wiki_page('{{html_pages}}')
    log_user('jsmith', 'jsmith')
    get "/projects/ecookbook/wiki/#{page.title}"

    assert_response :success
    assert_select 'table.html-pages', count: 0
    assert_select 'p.nodata', text: /not allowed/
  end

  def test_single_page_macro_renders_meta_and_iframe
    page = wiki_page('{{html_page(release-process)}}')
    log_user('jsmith', 'jsmith')
    get "/projects/ecookbook/wiki/#{page.title}"

    assert_response :success
    assert_select 'div.html-page iframe[sandbox="allow-popups allow-popups-to-escape-sandbox"]' \
                  '[src="/projects/ecookbook/html_pages/release-process/content"]'
    assert_select 'p.html-page-meta', text: /Release process/
  end

  def test_unknown_slug_renders_the_note
    page = wiki_page('{{html_page(missing-page)}}')
    log_user('jsmith', 'jsmith')
    get "/projects/ecookbook/wiki/#{page.title}"

    assert_response :success
    assert_select 'p.nodata', text: 'No page named missing-page.'
  end

  private

  def wiki_page(text)
    page = WikiPage.new(wiki: Project.find(1).wiki, title: 'Page_docs')
    page.content = WikiContent.new(text: text, author: User.find(2))
    page.save!
    page
  end
end
