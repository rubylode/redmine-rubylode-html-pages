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

module RubylodeShopifyFlows
  # Zeitwerk expects this file to define RubylodeShopifyFlows::Macros, so the registration lives in a method that init.rb calls.
  module Macros
    def self.register
      Redmine::WikiFormatting::Macros.register do
        desc "Lists the Shopify flows of the current project.\n\n  {{shopify_flows}}"
        macro :shopify_flows do |object, _arguments|
          # The view of any controller can run a macro, so it gets the helpers here.
          extend ShopifyFlowsHelper
          project = object.respond_to?(:project) ? object.project : @project
          if project.nil? || !User.current.allowed_to?(:view_shopify_flows, project)
            content_tag('p', l(:text_shopify_flows_not_allowed), class: 'nodata')
          else
            flows = ShopifyFlow.where(project_id: project.id).sorted.to_a
            render(partial: 'shopify_flows/table', locals: { flows: flows, project: project })
          end
        end

        desc "Shows one Shopify flow with its explainer page.\n\n  {{shopify_flow(slug)}}"
        macro :shopify_flow do |object, arguments|
          slug = arguments.first.to_s.strip
          # The view of any controller can run a macro, so it gets the helpers here.
          extend ShopifyFlowsHelper
          project = object.respond_to?(:project) ? object.project : @project
          if project.nil? || !User.current.allowed_to?(:view_shopify_flows, project)
            content_tag('p', l(:text_shopify_flows_not_allowed), class: 'nodata')
          else
            flow = ShopifyFlow.find_by(project_id: project.id, slug: slug)
            if flow
              render(partial: 'shopify_flows/frame', locals: { flow: flow, project: project })
            else
              content_tag('p', l(:text_shopify_flow_not_found, name: slug), class: 'nodata')
            end
          end
        end
      end
    end
  end
end
