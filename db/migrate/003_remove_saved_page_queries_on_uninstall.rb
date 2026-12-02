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

# Nothing to do on install. On uninstall (VERSION=0) it deletes the saved page queries: Redmine cannot load a saved
# query whose class is gone, and copying a project would fail on them.
class RemoveSavedPageQueriesOnUninstall < ActiveRecord::Migration[8.1]
  def up; end

  def down
    execute "DELETE FROM #{quote_table_name('queries_roles')} WHERE query_id IN " \
            "(SELECT id FROM #{quote_table_name('queries')} WHERE type = 'HtmlPageQuery')"
    execute "DELETE FROM #{quote_table_name('queries')} WHERE type = 'HtmlPageQuery'"
  end
end
