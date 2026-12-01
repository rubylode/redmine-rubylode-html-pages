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

module RubylodeHtmlPages
  # Zeitwerk expects this file to define RubylodeHtmlPages::Macros, so the registration lives in a method that init.rb calls.
  module Macros
    def self.register
      Redmine::WikiFormatting::Macros.register do
        desc "Lists the HTML pages of the current project.\n\n  {{html_pages}}"
        macro :html_pages do |object, _arguments|
          # The view of any controller can run a macro, so it gets the helpers here.
          extend HtmlPagesHelper
          project = object.respond_to?(:project) ? object.project : @project
          if project.nil? || !User.current.allowed_to?(:view_html_pages, project)
            content_tag('p', l(:text_html_pages_not_allowed), class: 'nodata')
          else
            pages = HtmlPage.where(project_id: project.id).sorted.to_a
            render(partial: 'html_pages/table', locals: { pages: pages, project: project })
          end
        end

        desc "Shows one HTML page.\n\n  {{html_page(slug)}}"
        macro :html_page do |object, arguments|
          slug = arguments.first.to_s.strip
          # The view of any controller can run a macro, so it gets the helpers here.
          extend HtmlPagesHelper
          project = object.respond_to?(:project) ? object.project : @project
          if project.nil? || !User.current.allowed_to?(:view_html_pages, project)
            content_tag('p', l(:text_html_pages_not_allowed), class: 'nodata')
          else
            page = HtmlPage.find_by(project_id: project.id, slug: slug)
            if page
              render(partial: 'html_pages/frame', locals: { page: page, project: project })
            else
              content_tag('p', l(:text_html_page_not_found, name: slug), class: 'nodata')
            end
          end
        end
      end
    end
  end
end
