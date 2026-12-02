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

# Goes through the whole middleware stack, which a controller test does not: Rails' own policy header must not
# replace the one the action sets.
class HtmlPagesContentTest < Redmine::IntegrationTest
  include HtmlPagesTestSupport
  fixtures(*FIXTURE_NAMES)

  def test_the_header_the_action_sets_reaches_the_browser_unchanged
    enable_pages
    Role.find(2).add_permission!(:view_html_pages)
    create_page
    HtmlPage.any_instance.stubs(:page_html).returns('<h1>Release process</h1>')
    log_user('jsmith', 'jsmith')
    get '/projects/ecookbook/html_pages/release-process/content'

    assert_response :success
    nonce = response.headers['Content-Security-Policy'][/script-src 'nonce-([^']+)'/, 1]
    assert_not_nil nonce, response.headers['Content-Security-Policy']
    assert_equal "sandbox allow-scripts allow-popups allow-popups-to-escape-sandbox; script-src 'nonce-#{nonce}'",
                 response.headers['Content-Security-Policy']
    assert_includes response.body, %(<script nonce="#{nonce}">)
  end
end
