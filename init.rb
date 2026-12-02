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

require 'redmine'
require_relative 'lib/rubylode_html_pages'
require_relative 'lib/rubylode_html_pages/macros'
RubylodeHtmlPages::Macros.register
require_relative 'lib/rubylode_html_pages/queries_controller_patch'

# Plugins load after the boot-time prepare callbacks have run, so apply the patch now and again after each code reload.
apply_queries_controller_patch = lambda do
  unless QueriesController.include?(RubylodeHtmlPages::QueriesControllerPatch)
    QueriesController.prepend RubylodeHtmlPages::QueriesControllerPatch
  end
end
apply_queries_controller_patch.call
Rails.configuration.to_prepare(&apply_queries_controller_patch)

Redmine::Plugin.register :redmine_rubylode_html_pages do
  name 'Rubylode HTML Pages'
  author 'Rubylode'
  author_url 'https://github.com/rubylode'
  url 'https://github.com/rubylode/redmine-rubylode-html-pages'
  description "HTML pages in Redmine: a list of pages per project, each read from the project's git repository, shown in a sandboxed frame and embeddable in wiki pages and tickets"
  version '1.0.0'
  requires_redmine version_or_higher: '7.0.0'

  settings default: { 'menu_label' => '', 'run_page_scripts' => '' }, partial: 'settings/rubylode_html_pages'

  project_module :html_pages do
    permission :view_html_pages, { html_pages: %i[index show content] }
    permission :manage_html_pages, { html_pages: %i[new create edit update destroy] }
  end

  Redmine::Search.map { |search| search.register :html_pages }

  menu :project_menu, :html_pages,
       { controller: 'html_pages', action: 'index' },
       caption: proc { |_project| RubylodeHtmlPages.label }, after: :wiki, param: :project_id
end
