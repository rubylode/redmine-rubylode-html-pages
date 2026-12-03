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

class FrameScriptTest < ActiveSupport::TestCase
  def test_script_source_is_the_hash_of_the_script_text
    script_text = RubylodeHtmlPages::FRAME_SCRIPT.delete_prefix('<script>').delete_suffix('</script>')

    assert_equal "'sha256-#{Digest::SHA256.base64digest(script_text)}'", RubylodeHtmlPages.frame_script_source
  end

  # A click on <a href="html-page:slug"> is handed to the Redmine page around the frame, which opens that page.
  def test_script_hands_page_links_to_the_redmine_page
    assert_includes RubylodeHtmlPages::FRAME_SCRIPT, 'a[href^="html-page:"]'
    assert_includes RubylodeHtmlPages::FRAME_SCRIPT, 'rubylodeHtmlPageLink'
  end

  def test_page_scripts_are_enabled_only_by_the_setting_value_1
    original = Setting.plugin_redmine_rubylode_html_pages
    {  '1' => true, '' => false, '0' => false, nil => false }.each do |value, expected|
      Setting.plugin_redmine_rubylode_html_pages = { 'run_page_scripts' => value }
      assert_equal expected, RubylodeHtmlPages.page_scripts_enabled?, value.inspect
    end
  ensure
    Setting.plugin_redmine_rubylode_html_pages = original
  end

  def test_goes_before_the_last_closing_body_tag
    html = RubylodeHtmlPages.with_frame_script("<html><body><p>Hi</p></BODY>\n</html>")

    assert_match %r{<p>Hi</p><script>.*rubylodeHtmlPageHeight.*</script></BODY>\n</html>\z}m, html
  end

  def test_is_appended_when_the_page_has_no_closing_body_tag
    html = RubylodeHtmlPages.with_frame_script('<h1>Release process</h1>')

    assert html.start_with?('<h1>Release process</h1><script>')
    assert html.end_with?('</script>')
  end

  def test_a_body_tag_inside_the_page_text_before_the_real_one_is_left_alone
    html = RubylodeHtmlPages.with_frame_script('<pre>&lt;/body&gt;</pre></body>')

    assert html.start_with?('<pre>&lt;/body&gt;</pre><script>')
  end
end
