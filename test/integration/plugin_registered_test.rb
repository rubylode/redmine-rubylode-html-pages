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

require_relative "../test_helper"

class RubylodeHtmlPagesPluginRegisteredTest < Redmine::IntegrationTest
  test "the plugin is registered under its id and name" do
    plugin = Redmine::Plugin.find(:redmine_rubylode_html_pages)
    assert_equal "Rubylode HTML Pages", plugin.name
  end

  # Production eager-loads the plugin's lib/, where each file must define the constant its path names.
  test "the plugin's code eager-loads as production does" do
    assert_nothing_raised { Rails.autoloaders.main.eager_load_dir(File.expand_path("../../lib", __dir__)) }
  end
end

class RubylodeHtmlPagesMenuLabelTest < Redmine::IntegrationTest
  fixtures :projects, :users, :email_addresses, :user_preferences, :roles, :members, :member_roles, :enabled_modules

  def setup
    Project.find(1).enable_module!(:html_pages)
    Role.find(1).add_permission!(:view_html_pages)
  end

  def teardown
    Setting.plugin_redmine_rubylode_html_pages = { "menu_label" => "" }
  end

  test "the project menu says HTML pages when the label setting is blank" do
    log_user("jsmith", "jsmith")
    get "/projects/ecookbook"

    assert_response :success
    assert_select "#main-menu a.html-pages", text: "HTML pages"
  end

  test "the project menu shows the label from the setting" do
    Setting.plugin_redmine_rubylode_html_pages = { "menu_label" => "Runbooks" }
    log_user("jsmith", "jsmith")
    get "/projects/ecookbook"

    assert_response :success
    assert_select "#main-menu a.html-pages", text: "Runbooks"
  end
end
