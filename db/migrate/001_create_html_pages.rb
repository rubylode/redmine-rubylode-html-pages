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

class CreateHtmlPages < ActiveRecord::Migration[8.1]
  def change
    create_table :html_pages do |table|
      table.references :project, null: false, index: true
      table.integer :repository_id
      table.string :name, null: false
      table.string :slug, null: false
      table.string :status, null: false, default: 'draft'
      table.string :reference
      table.string :source_url
      table.string :path, null: false
      table.timestamps
    end

    add_index :html_pages, %i[project_id slug], unique: true
    add_index :html_pages, %i[project_id reference], unique: true
  end
end
