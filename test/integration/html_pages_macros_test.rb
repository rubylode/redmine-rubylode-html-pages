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

  def test_list_macro_has_plain_headers_and_shows_the_export_date
    HtmlPage.find_by(slug: 'release-process').update!(exported_on: '2026-11-20')
    page = wiki_page('{{html_pages}}')
    log_user('jsmith', 'jsmith')
    get "/projects/ecookbook/wiki/#{page.title}"

    assert_response :success
    assert_select 'table.html-pages th', text: /Exported on/
    assert_select 'table.html-pages th a', count: 0
    assert_select 'table.html-pages td.exported-on', text: format_date(Date.new(2026, 11, 20))
  end

  def test_single_page_macro_shows_the_export_date_when_set
    HtmlPage.find_by(slug: 'release-process').update!(exported_on: '2026-11-20')
    page = wiki_page('{{html_page(release-process)}}')
    log_user('jsmith', 'jsmith')
    get "/projects/ecookbook/wiki/#{page.title}"

    assert_select 'p.html-page-meta', text: /Exported on #{Regexp.escape(format_date(Date.new(2026, 11, 20)))}/
  end

  def test_single_page_macro_leaves_out_a_blank_export_date
    page = wiki_page('{{html_page(release-process)}}')
    log_user('jsmith', 'jsmith')
    get "/projects/ecookbook/wiki/#{page.title}"

    assert_select 'p.html-page-meta', text: /Exported on/, count: 0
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
    assert_select 'div.html-page iframe.html-page-frame[sandbox="allow-scripts allow-popups allow-popups-to-escape-sandbox"]' \
                  '[src="/projects/ecookbook/html_pages/release-process/content"]'
    assert_includes response.body, 'rubylodeHtmlPageHeight'
    assert_select 'p.html-page-meta', text: /Release process/
  end

  def test_unknown_slug_renders_the_note
    page = wiki_page('{{html_page(missing-page)}}')
    log_user('jsmith', 'jsmith')
    get "/projects/ecookbook/wiki/#{page.title}"

    assert_response :success
    assert_select 'p.nodata', text: 'No page named missing-page.'
  end

  def test_single_page_macro_in_an_issue_description
    Issue.find(1).update_columns(description: '{{html_page(release-process)}}')
    log_user('jsmith', 'jsmith')
    get '/issues/1'

    assert_response :success
    assert_select 'div.html-page iframe[src="/projects/ecookbook/html_pages/release-process/content"]'
  end

  def test_page_of_another_project_by_its_identifier
    create_page_in_online_store
    page = wiki_page('{{html_page(onlinestore:shipping-policy)}}')
    log_user('jsmith', 'jsmith')
    get "/projects/ecookbook/wiki/#{page.title}"

    assert_response :success
    assert_select 'div.html-page iframe[src="/projects/onlinestore/html_pages/shipping-policy/content"]'
  end

  def test_list_of_another_project_by_its_identifier
    create_page_in_online_store
    page = wiki_page('{{html_pages(onlinestore)}}')
    log_user('jsmith', 'jsmith')
    get "/projects/ecookbook/wiki/#{page.title}"

    assert_response :success
    assert_select 'table.html-pages td.name a', text: 'Shipping policy'
    assert_select 'table.html-pages td.name a', text: 'Release process', count: 0
  end

  def test_page_of_another_project_without_permission_there
    create_page(project_id: 3, slug: 'secret-page', path: 'docs/secret.html', name: 'Secret page')
    Project.find(3).enable_module!(:html_pages)
    page = wiki_page('{{html_page(subproject1:secret-page)}} {{html_pages(subproject1)}}')
    log_user('jsmith', 'jsmith')
    get "/projects/ecookbook/wiki/#{page.title}"

    assert_response :success
    assert_select 'div.html-page', count: 0
    assert_select 'table.html-pages', count: 0
    assert_select 'p.nodata', text: /not allowed/, count: 2
    assert_no_match(/Secret page/, response.body)
  end

  def test_unknown_project_shows_the_same_note
    page = wiki_page('{{html_page(no-such-project:release-process)}}')
    log_user('jsmith', 'jsmith')
    get "/projects/ecookbook/wiki/#{page.title}"

    assert_response :success
    assert_select 'div.html-page', count: 0
    assert_select 'p.nodata', text: 'You are not allowed to see the HTML pages of this project.'
  end

  private

  def create_page_in_online_store
    Project.find(2).enable_module!(:html_pages)
    create_page(project_id: 2, name: 'Shipping policy', slug: 'shipping-policy', path: 'docs/shipping.html')
  end

  def wiki_page(text)
    page = WikiPage.new(wiki: Project.find(1).wiki, title: 'Page_docs')
    page.content = WikiContent.new(text: text, author: User.find(2))
    page.save!
    page
  end
end
