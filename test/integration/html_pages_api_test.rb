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

class HtmlPagesApiTest < Redmine::ApiTest::Base
  include HtmlPagesTestSupport
  fixtures(*FIXTURE_NAMES)

  def setup
    super
    enable_pages
    create_page(reference: 'DOC-011', status: 'approved', exported_on: '2026-11-20', source_url: 'https://example.com/release-process')
  end

  def test_index_json_with_an_api_key
    get '/projects/1/html_pages.json', headers: credentials('jsmith')

    assert_response :success
    pages = JSON.parse(response.body)['html_pages']
    assert_equal 1, pages.size
    assert_equal 'release-process', pages.first['slug']
    assert_equal 'Release process', pages.first['name']
    assert_equal 'approved', pages.first['status']
    assert_equal 'DOC-011', pages.first['reference']
    assert_equal 'https://example.com/release-process', pages.first['source_url']
    assert_equal 'docs/pages/release-process.html', pages.first['path']
    assert_equal '2026-11-20', pages.first['exported_on']
  end

  def test_index_json_without_credentials_is_refused
    Project.find(1).update!(is_public: false)
    get '/projects/1/html_pages.json'

    assert_response :unauthorized
  end

  def test_show_json_gives_the_parent_and_index_json_gives_it_too
    create_page(name: 'Steps', slug: 'steps', path: 'docs/steps.html', parent: HtmlPage.find_by(slug: 'release-process'))

    get '/projects/1/html_pages/steps.json', headers: credentials('jsmith')
    assert_equal({ 'slug' => 'release-process', 'name' => 'Release process' }, JSON.parse(response.body)['html_page']['parent'])

    get '/projects/1/html_pages.json', headers: credentials('jsmith')
    parents = JSON.parse(response.body)['html_pages'].to_h { |page| [page['slug'], page['parent']] }
    assert_nil parents['release-process']
    assert_equal 'release-process', parents['steps']['slug']
  end

  def test_show_json
    get '/projects/1/html_pages/release-process.json', headers: credentials('jsmith')

    assert_response :success
    assert_equal 'Release process', JSON.parse(response.body)['html_page']['name']
    assert_equal '2026-11-20', JSON.parse(response.body)['html_page']['exported_on']
  end
end
