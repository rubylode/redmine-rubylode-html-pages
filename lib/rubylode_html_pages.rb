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

require 'digest'

module RubylodeHtmlPages
  # Scripts run, but in an opaque origin: never add allow-same-origin, which together with allow-scripts lets a page
  # lift its own sandbox and reach Redmine, its cookies and its session.
  FRAME_SANDBOX = 'allow-scripts allow-popups allow-popups-to-escape-sandbox'

  # The page tells the Redmine page around it how tall it is, so the frame can grow to fit instead of scrolling.
  HEIGHT_REPORTER = <<~HTML.delete("\n")
    <script>(function () {
    function report() { parent.postMessage({ rubylodeHtmlPageHeight: Math.ceil(document.documentElement.scrollHeight) }, '*'); }
    addEventListener('load', report);
    if (window.ResizeObserver) { new ResizeObserver(report).observe(document.documentElement); }
    })();</script>
  HTML

  # The policy allows the reporter by the hash of its text, not by a nonce: the reporter is spliced into markup the page
  # controls, and a page that ends inside an open tag would take a nonce for its own script. A hash allows only this text.
  def self.height_reporter_script_source
    script_text = HEIGHT_REPORTER.delete_prefix('<script>').delete_suffix('</script>')
    "'sha256-#{Digest::SHA256.base64digest(script_text)}'"
  end

  def self.with_height_reporter(html)
    closing_body = html.rindex(%r{</body>}i)
    return html + HEIGHT_REPORTER if closing_body.nil?

    html.dup.insert(closing_body, HEIGHT_REPORTER)
  end

  # The name shown in the project menu and as the page title: the administrator's setting, or the locale default.
  def self.label
    settings = Setting.plugin_redmine_rubylode_html_pages || {}
    configured = settings['menu_label'].to_s.strip
    configured.empty? ? I18n.t(:label_html_pages) : configured
  end

  # Whether an administrator turned on "Run JavaScript in pages". Off unless the setting is exactly '1'.
  def self.page_scripts_enabled?
    settings = Setting.plugin_redmine_rubylode_html_pages || {}
    settings['run_page_scripts'].to_s == '1'
  end
end
