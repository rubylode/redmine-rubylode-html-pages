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

module HtmlPagesHelper
  def html_page_status_label(page)
    l("html_page_status_#{page.status}")
  end

  # A cell of the page list: the name links to the page, the status shows its label, the source link opens outside.
  def html_page_column_content(column, page)
    case column.name
    when :name then link_to page.name, project_html_page_path(page.project, page)
    when :status then html_page_status_label(page)
    when :source_url then html_page_source_link(page)
    else column_content(column, page)
    end
  end

  def html_page_source_link(page)
    return '' if page.source_url.blank?

    link_to l(:label_html_page_source), page.source_url, target: '_blank', rel: 'noopener'
  end

  def html_page_repository_link(page)
    repository = page.effective_repository
    return '' if repository.nil?

    # 'entry' and not 'browse': Redmine's browse view only opens folders and answers 404 for a file.
    link_to page.path, controller: 'repositories', action: 'entry', id: page.project,
                       repository_id: repository.identifier_param, path: page.path, only_path: true
  end

  def html_page_meta_line(page)
    parts = [html_page_status_label(page)]
    parts << "#{l(:field_reference)} #{page.reference}" if page.reference
    parts << "#{l(:field_exported_on)} #{format_date(page.exported_on)}" if page.exported_on
    safe_join(parts + [html_page_source_link(page)].reject(&:blank?), ' · ')
  end
end
