# Rubylode Shopify Flows: Shopify Flow documentation pages for Redmine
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

module ShopifyFlowsHelper
  def shopify_flow_status_label(flow)
    l("shopify_flow_status_#{flow.status}")
  end

  def shopify_flow_drive_link(flow)
    return '' if flow.drive_url.blank?

    link_to l(:label_shopify_flow_pdf), flow.drive_url, target: '_blank', rel: 'noopener'
  end

  def shopify_flow_repository_link(flow)
    repository = flow.effective_repository
    return '' if repository.nil?

    link_to flow.path, controller: 'repositories', action: 'browse', id: flow.project,
                       repository_id: repository.identifier_param, path: flow.path, only_path: true
  end

  def shopify_flow_exported(flow)
    flow.exported_on ? format_date(flow.exported_on) : ''
  end

  def shopify_flow_meta_line(flow)
    parts = [shopify_flow_status_label(flow)]
    parts << "#{l(:field_document_number)} #{flow.document_number}" if flow.document_number
    parts << "#{l(:field_exported_on)} #{format_date(flow.exported_on)}" if flow.exported_on
    safe_join(parts + [shopify_flow_drive_link(flow)].reject(&:blank?), ' · ')
  end
end
