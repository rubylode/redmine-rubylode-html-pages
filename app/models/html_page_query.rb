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

# The project's page list as a Redmine query: the same filter panel, column choice and saved queries as Issues.
class HtmlPageQuery < Query
  self.queried_class = HtmlPage
  self.view_permission = :view_html_pages

  self.available_columns = [
    QueryColumn.new(:name, sortable: "#{HtmlPage.table_name}.name", caption: :field_html_page),
    QueryColumn.new(:status, sortable: "#{HtmlPage.table_name}.status"),
    QueryColumn.new(:reference, sortable: "#{HtmlPage.table_name}.reference"),
    QueryColumn.new(:exported_on, sortable: "#{HtmlPage.table_name}.exported_on"),
    QueryColumn.new(:source_url),
    QueryColumn.new(:path, sortable: "#{HtmlPage.table_name}.path"),
    QueryColumn.new(:updated_at, sortable: "#{HtmlPage.table_name}.updated_at", caption: :field_updated_on)
  ]

  def initialize(attributes = nil, *args)
    super(attributes)
    self.filters ||= {}
  end

  def initialize_available_filters
    add_available_filter 'status', type: :list, values: -> { status_values }
    add_available_filter 'name', type: :string, label: :field_html_page
    add_available_filter 'reference', type: :string
    add_available_filter 'exported_on', type: :date
    add_available_filter 'path', type: :string
    add_available_filter 'updated_at', type: :date_past, label: :field_updated_on
  end

  def status_values
    HtmlPage::STATUSES.map { |status| [l("html_page_status_#{status}"), status] }
  end

  def default_columns_names
    %i[name status reference exported_on source_url]
  end

  def default_sort_criteria
    [%w[name asc]]
  end

  # Only this project's pages: Redmine's version also takes in subprojects and needs the projects table joined.
  def project_statement
    "#{HtmlPage.table_name}.project_id = #{project.id.to_i}" if project
  end

  def base_scope
    HtmlPage.where(statement)
  end

  def results_scope(options = {})
    order_option = [group_by_sort_order, options[:order] || sort_clause].flatten.compact_blank
    base_scope.order(order_option)
  end
end
