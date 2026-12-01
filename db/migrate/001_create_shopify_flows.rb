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

class CreateShopifyFlows < ActiveRecord::Migration[8.1]
  def change
    create_table :shopify_flows do |table|
      table.references :project, null: false, index: true
      table.integer :repository_id
      table.string :name, null: false
      table.string :slug, null: false
      table.string :status, null: false, default: 'draft'
      table.string :document_number
      table.date :exported_on
      table.string :drive_url
      table.string :path, null: false
      table.timestamps
    end

    add_index :shopify_flows, %i[project_id slug], unique: true
    add_index :shopify_flows, %i[project_id document_number], unique: true
  end
end
