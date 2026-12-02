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

require_relative '../test_helper'
require_relative '../../db/migrate/003_remove_saved_page_queries_on_uninstall'

# Redmine cannot load a saved query whose class is gone (copying a project would fail), so uninstalling removes them.
class UninstallTest < ActiveSupport::TestCase
  fixtures :projects, :users

  def test_rolling_back_removes_saved_page_queries_and_keeps_the_others
    HtmlPageQuery.create!(name: 'Drafts', project_id: 1, user_id: 2)
    issue_query = IssueQuery.create!(name: 'Open issues', project_id: 1, user_id: 2)

    ActiveRecord::Migration.suppress_messages { RemoveSavedPageQueriesOnUninstall.new.migrate(:down) }

    assert_equal 0, Query.where(type: 'HtmlPageQuery').count
    assert Query.exists?(issue_query.id)
  end
end
