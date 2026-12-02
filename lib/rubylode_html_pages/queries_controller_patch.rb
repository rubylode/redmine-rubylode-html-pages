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
  # Redmine's queries controller sends the person back to the list a query belongs to, by the query's class name.
  module QueriesControllerPatch
    private

    # A query for all projects has no project: go back to the page list the person was last on, kept in the session.
    def redirect_to_html_page_query(options)
      project = @project || last_html_page_list_project
      redirect_to project ? project_html_pages_path(project, options) : home_path
    end

    def last_html_page_list_project
      list_state = session[:html_page_query] || {}
      project_id = list_state[:project_id] || list_state['project_id']
      Project.visible.find_by(id: project_id) if project_id
    end
  end
end
