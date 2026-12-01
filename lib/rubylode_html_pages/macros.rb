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
    # The project a macro looks in: the named one, or else the project of the object the macro is written in. An unknown
    # identifier gives nil, the same as a project the user may not see, so the macro does not reveal which projects exist.
    def self.target_project(identifier, object, view_project)
      return Project.find_by(identifier: identifier) if identifier.present?

      object.respond_to?(:project) ? object.project : view_project
    end

    def self.allowed?(project)
      !project.nil? && User.current.allowed_to?(:view_html_pages, project)
    end

    def self.register
      Redmine::WikiFormatting::Macros.register do
        desc "Lists the HTML pages of the current project, or of another one by its identifier.\n\n  {{html_pages}}\n  {{html_pages(project-identifier)}}"
        macro :html_pages do |object, arguments|
          # The view of any controller can run a macro, so it gets the helpers here.
          extend HtmlPagesHelper
          project = RubylodeHtmlPages::Macros.target_project(arguments.first.to_s.strip, object, @project)
          if RubylodeHtmlPages::Macros.allowed?(project)
            pages = HtmlPage.where(project_id: project.id).sorted.to_a
            render(partial: 'html_pages/table', locals: { pages: pages, project: project })
          else
            content_tag('p', l(:text_html_pages_not_allowed), class: 'nodata')
          end
        end

        desc "Shows one HTML page, from the current project or from another one.\n\n  {{html_page(slug)}}\n  {{html_page(project-identifier:slug)}}"
        macro :html_page do |object, arguments|
          identifier, separator, slug = arguments.first.to_s.strip.partition(':')
          identifier, slug = '', identifier if separator.empty?
          # The view of any controller can run a macro, so it gets the helpers here.
          extend HtmlPagesHelper
          project = RubylodeHtmlPages::Macros.target_project(identifier, object, @project)
          if RubylodeHtmlPages::Macros.allowed?(project)
            page = HtmlPage.find_by(project_id: project.id, slug: slug)
            if page
              render(partial: 'html_pages/frame', locals: { page: page, project: project })
            else
              content_tag('p', l(:text_html_page_not_found, name: slug), class: 'nodata')
            end
          else
            content_tag('p', l(:text_html_pages_not_allowed), class: 'nodata')
          end
        end
      end
    end
  end
end
