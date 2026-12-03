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

class HtmlPagesControllerTest < Redmine::ControllerTest
  include HtmlPagesTestSupport
  fixtures(*FIXTURE_NAMES)

  SANDBOX = 'allow-scripts allow-popups allow-popups-to-escape-sandbox'
  CSP = "sandbox #{SANDBOX}"
  # Scripts off: only the frame script runs, allowed by the hash of its text, and the page cannot load another
  # document (frame, object) or move its links' base.
  SCRIPTS_OFF_CSP = "sandbox #{SANDBOX}; script-src #{RubylodeHtmlPages.frame_script_source}; " \
                    "object-src 'none'; frame-src 'none'; base-uri 'none'"

  def setup
    enable_pages
    Role.find(2).add_permission!(:view_html_pages)
    @page = create_page(reference: 'DOC-011', source_url: 'https://example.com/release-process')
    create_page(name: 'Architecture', slug: 'architecture', path: 'docs/pages/architecture.html', status: 'approved')
    @request.session[:user_id] = 2
  end

  def test_index_lists_pages_for_a_member_with_view_permission
    get :index, params: { project_id: 1 }

    assert_response :success
    assert_select 'table.html-pages td.name a', text: 'Release process'
    assert_select 'table.html-pages td.name a', text: 'Architecture'
    assert_includes css_select('td.reference').map { |cell| cell.text.strip }, 'DOC-011'
    assert_select 'td.source_url a[target=_blank][rel=noopener][href=?]', 'https://example.com/release-process', count: 1
  end

  def test_index_heading_and_title_show_the_default_label_when_the_setting_is_blank
    get :index, params: { project_id: 1 }

    assert_select 'h2', text: 'HTML pages'
    assert_select 'title', text: /HTML pages/
  end

  def test_index_heading_and_title_show_the_label_from_the_setting
    with_menu_label('Runbooks') { get :index, params: { project_id: 1 } }

    assert_select 'h2', text: 'Runbooks'
    assert_select 'title', text: /Runbooks/
  end

  def test_index_hides_the_source_link_without_a_source_url
    @page.update!(source_url: nil)
    get :index, params: { project_id: 1 }

    assert_select 'td.source_url a', count: 0
  end

  # Redmine's browse view only opens folders; a single file opens in the entry view.
  def test_show_links_the_file_to_the_repository_entry_view
    get :show, params: { project_id: 1, id: 'release-process' }

    assert_response :success
    assert_select 'ul.html-page-details a[href*=?]', '/entry/docs/pages/release-process.html'
    assert_select 'ul.html-page-details a[href*=?]', '/browse/', count: 0
  end

  def test_show_leaves_out_the_reference_and_source_link_when_they_are_blank
    get :show, params: { project_id: 1, id: 'architecture' }

    assert_select 'ul.html-page-details li', text: /Reference/, count: 0
    assert_select 'ul.html-page-details li', text: /Source link/, count: 0
  end

  def test_show_lists_the_reference_and_source_link_when_they_are_set
    get :show, params: { project_id: 1, id: 'release-process' }

    assert_select 'ul.html-page-details li', text: /DOC-011/
    assert_select 'ul.html-page-details a[href=?]', 'https://example.com/release-process'
  end

  def test_user_without_the_permission_is_forbidden
    @request.session[:user_id] = 8
    get :index, params: { project_id: 1 }

    assert_response :forbidden
  end

  def test_anonymous_on_a_private_project_is_sent_to_login
    Project.find(1).update!(is_public: false)
    @request.session[:user_id] = nil
    get :index, params: { project_id: 1 }

    assert_response :redirect
  end

  def test_non_member_of_a_private_project_is_forbidden
    Project.find(1).update!(is_public: false)
    @request.session[:user_id] = 8
    get :index, params: { project_id: 1 }

    assert_response :forbidden
  end

  def test_show_has_a_sandboxed_iframe
    get :show, params: { project_id: 1, id: 'release-process' }

    assert_response :success
    assert_select 'iframe.html-page-frame[sandbox=?][src=?]', SANDBOX,
                  '/projects/ecookbook/html_pages/release-process/content'
    assert_select 'a[href*="/repository/"]'
    assert_includes response.body, 'rubylodeHtmlPageHeight'
  end

  # allow-same-origin next to allow-scripts would let a page script lift the sandbox and reach Redmine.
  def test_show_never_gives_the_frame_the_same_origin
    get :show, params: { project_id: 1, id: 'release-process' }

    assert_not_includes css_select('iframe').first['sandbox'], 'allow-same-origin'
  end

  def test_show_of_an_unknown_slug_is_404
    get :show, params: { project_id: 1, id: 'nope' }

    assert_response :not_found
  end

  def test_content_sends_the_html_with_the_sandbox_headers
    HtmlPage.any_instance.stubs(:page_html).returns('<h1>Release process</h1>')
    with_page_scripts('1') { get :content, params: { project_id: 1, id: 'release-process' } }

    assert_response :success
    assert_equal CSP, response.headers['Content-Security-Policy']
    assert_equal 'nosniff', response.headers['X-Content-Type-Options']
    assert_equal 'text/html', response.media_type
    assert response.body.start_with?('<h1>Release process</h1>')
    assert_includes response.body, 'rubylodeHtmlPageHeight'
  end

  def test_content_blocks_page_scripts_frames_and_objects_by_default
    HtmlPage.any_instance.stubs(:page_html).returns('<h1>Release process</h1><script>alert(1)</script>')
    get :content, params: { project_id: 1, id: 'release-process' }

    assert_equal SCRIPTS_OFF_CSP, response.headers['Content-Security-Policy']
    assert_includes response.body, '<script>alert(1)</script>'
  end

  # A page that ends inside an open tag swallows the reporter's opening tag as attributes. With a nonce that would
  # hand the page's own script the key; a hash allows only the reporter's exact text, so there is nothing to take.
  def test_content_gives_a_page_ending_in_an_open_tag_nothing_that_allows_its_script
    HtmlPage.any_instance.stubs(:page_html).returns('<script src="https://scripts.example.com/x.js"')
    get :content, params: { project_id: 1, id: 'release-process' }

    assert_equal SCRIPTS_OFF_CSP, response.headers['Content-Security-Policy']
    assert_not_includes response.body, 'nonce'
  end

  def test_content_with_page_scripts_on_sends_no_script_source_and_no_nonce
    HtmlPage.any_instance.stubs(:page_html).returns('<h1>Release process</h1>')
    with_page_scripts('1') { get :content, params: { project_id: 1, id: 'release-process' } }

    assert_not_includes response.headers['Content-Security-Policy'], 'script-src'
    assert_not_includes response.body, 'nonce'
    assert_includes response.body, '<script>(function ()'
  end

  def test_content_never_allows_the_same_origin_or_forms_in_either_mode
    HtmlPage.any_instance.stubs(:page_html).returns('<h1>Release process</h1>')
    ['', '1'].each do |setting|
      with_page_scripts(setting) { get :content, params: { project_id: 1, id: 'release-process' } }

      header = response.headers['Content-Security-Policy']
      assert_not_includes header, 'allow-same-origin'
      assert_not_includes header, 'allow-forms'
    end
  end

  def test_content_reads_through_the_repository
    repository = create_git_repository
    @page.update!(repository_id: repository.id)
    Repository::Git.any_instance.stubs(:cat).with('docs/pages/release-process.html').returns('<p>From git</p>')
    get :content, params: { project_id: 1, id: 'release-process' }

    assert_response :success
    assert response.body.start_with?('<p>From git</p><script')
  end

  def test_missing_file_is_404
    HtmlPage.any_instance.stubs(:page_html).returns(nil)
    get :content, params: { project_id: 1, id: 'release-process' }

    assert_response :not_found
  end

  def test_repository_failure_is_503_with_a_plain_message
    HtmlPage.any_instance.stubs(:page_html).raises(Redmine::Scm::Adapters::CommandFailed.new('git failed'))
    get :content, params: { project_id: 1, id: 'release-process' }

    assert_response :service_unavailable
    assert_match(/\A[^\n<]+\z/, response.body)
  end

  def test_create_requires_the_manage_permission
    Role.find(1).remove_permission!(:manage_html_pages)

    assert_no_difference 'HtmlPage.count' do
      post :create, params: { project_id: 1, html_page: { name: 'New', slug: 'new', path: 'docs/new.html' } }
    end
    assert_response :forbidden
  end

  def test_new_requires_the_manage_permission
    Role.find(1).remove_permission!(:manage_html_pages)
    get :new, params: { project_id: 1 }

    assert_response :forbidden
  end

  def test_create_with_the_manage_permission
    assert_difference 'HtmlPage.count', 1 do
      post :create, params: { project_id: 1, html_page: { name: 'New', slug: 'new', path: 'docs/new.html', status: 'in_review' } }
    end
    assert_redirected_to '/projects/ecookbook/html_pages/new'
    assert_equal 1, HtmlPage.find_by(slug: 'new').project_id
    assert_not_nil flash[:notice]
  end

  def test_create_ignores_a_project_id_in_the_parameters
    post :create, params: { project_id: 1, html_page: { name: 'New', slug: 'new', path: 'docs/new.html', project_id: 2 } }

    assert_equal 1, HtmlPage.find_by(slug: 'new').project_id
  end

  def test_create_with_invalid_data_shows_the_form_again
    assert_no_difference 'HtmlPage.count' do
      post :create, params: { project_id: 1, html_page: { name: 'New', slug: 'New Page', path: '../x.html' } }
    end
    assert_response :success
    assert_select '#errorExplanation'
  end

  def test_create_stores_the_export_date
    post :create, params: { project_id: 1, html_page: { name: 'New', slug: 'new', path: 'docs/new.html', exported_on: '2026-11-20' } }

    assert_equal Date.new(2026, 11, 20), HtmlPage.find_by(slug: 'new').exported_on
  end

  def test_update_stores_the_export_date
    put :update, params: { project_id: 1, id: 'release-process', html_page: { exported_on: '2026-11-21' } }

    assert_equal Date.new(2026, 11, 21), @page.reload.exported_on
  end

  def test_form_has_a_date_field_for_the_export_date
    get :edit, params: { project_id: 1, id: 'release-process' }

    assert_select 'input[type=date][name=?]', 'html_page[exported_on]'
    assert_select 'label', text: 'Exported on'
  end

  def test_index_shows_the_export_date_and_hides_it_when_blank
    @page.update!(exported_on: '2026-11-20')
    get :index, params: { project_id: 1 }

    assert_select 'table.html-pages th', text: /Exported on/
    assert_equal [format_date(Date.new(2026, 11, 20)), ''], css_select('td.exported_on').map { |cell| cell.text.strip }.sort.reverse
  end

  def test_show_lists_the_export_date_only_when_it_is_set
    get :show, params: { project_id: 1, id: 'release-process' }
    assert_select 'ul.html-page-details li', text: /Exported on/, count: 0

    @page.update!(exported_on: '2026-11-20')
    get :show, params: { project_id: 1, id: 'release-process' }
    assert_select 'ul.html-page-details li', text: /Exported on: #{Regexp.escape(format_date(Date.new(2026, 11, 20)))}/
  end

  def test_index_sorts_by_name_ascending_by_default
    get :index, params: { project_id: 1 }

    assert_equal ['Architecture', 'Release process'], css_select('td.name').map { |cell| cell.text.strip }
  end

  def test_index_sorts_by_the_export_date_descending
    @page.update!(exported_on: '2026-11-20')
    HtmlPage.find_by(slug: 'architecture').update!(exported_on: '2026-11-25')
    create_page(name: 'Undated', slug: 'undated', path: 'docs/undated.html')
    get :index, params: { project_id: 1, sort: 'exported_on:desc' }

    assert_equal ['Architecture', 'Release process', 'Undated'], css_select('td.name').map { |cell| cell.text.strip }
    assert_select 'th a.sort.desc', text: /Exported on/
  end

  def test_index_has_sortable_headers
    get :index, params: { project_id: 1 }

    %w[name status reference exported_on].each do |column|
      assert_select 'table.html-pages th a[href*=?]', "sort=#{column}"
    end
  end

  def test_index_shows_the_status_label_not_its_key
    @page.update!(status: 'in_review')
    get :index, params: { project_id: 1 }

    assert_includes css_select('td.status').map { |cell| cell.text.strip }, 'In review'
  end

  def test_index_has_the_filter_panel_with_the_page_filters
    get :index, params: { project_id: 1 }

    assert_select 'form#query_form fieldset#filters'
    filter_names = css_select('select#add_filter_select option').map { |option| option['value'] }
    assert_equal %w[exported_on name path reference status updated_at], (filter_names - ['']).sort
  end

  def test_index_filters_by_status
    get :index, params: { project_id: 1, set_filter: 1, f: ['status'], op: { status: '=' }, v: { status: ['approved'] } }

    assert_equal ['Architecture'], css_select('td.name').map { |cell| cell.text.strip }
  end

  def test_index_filters_by_name_contains
    get :index, params: { project_id: 1, set_filter: 1, f: ['name'], op: { name: '~' }, v: { name: ['release'] } }

    assert_equal ['Release process'], css_select('td.name').map { |cell| cell.text.strip }
  end

  def test_index_filters_by_reference
    get :index, params: { project_id: 1, set_filter: 1, f: ['reference'], op: { reference: '=' }, v: { reference: ['DOC-011'] } }

    assert_equal ['Release process'], css_select('td.name').map { |cell| cell.text.strip }
  end

  def test_index_shows_only_the_chosen_columns
    get :index, params: { project_id: 1, set_filter: 1, c: %w[name path] }

    assert_equal ['Page', 'File in the repository'], css_select('table.html-pages thead th').map { |cell| cell.text.strip }
    assert_includes css_select('td.path').map { |cell| cell.text.strip }, 'docs/pages/architecture.html'
  end

  def test_index_lists_only_the_projects_own_pages
    enable_pages(project_id: 2)
    create_page(project_id: 2, name: 'Other project page', slug: 'other', path: 'docs/other.html')
    get :index, params: { project_id: 1 }

    assert_not_includes css_select('td.name').map { |cell| cell.text.strip }, 'Other project page'
  end

  def test_index_applies_a_saved_query_and_lists_it_in_the_sidebar
    query = HtmlPageQuery.create!(name: 'Approved pages', project_id: 1, user_id: 2, visibility: Query::VISIBILITY_PUBLIC,
                                  filters: { 'status' => { operator: '=', values: ['approved'] } })
    get :index, params: { project_id: 1, query_id: query.id }

    assert_equal ['Architecture'], css_select('td.name').map { |cell| cell.text.strip }
    assert_select 'h2', text: 'Approved pages'
    assert_select '#sidebar a.query', text: 'Approved pages'
  end

  def test_index_api_applies_the_filters
    with_settings(rest_api_enabled: '1') do
      get :index, params: { project_id: 1, format: 'json', key: User.find(2).api_key, set_filter: 1,
                            f: ['status'], op: { status: '=' }, v: { status: ['approved'] } }
    end

    assert_equal ['architecture'], JSON.parse(response.body)['html_pages'].map { |page| page['slug'] }
  end

  def test_edit_and_update
    get :edit, params: { project_id: 1, id: 'release-process' }
    assert_response :success

    put :update, params: { project_id: 1, id: 'release-process', html_page: { status: 'approved' } }
    assert_equal 'approved', @page.reload.status
  end

  def test_destroy
    assert_difference 'HtmlPage.count', -1 do
      delete :destroy, params: { project_id: 1, id: 'release-process' }
    end
    assert_redirected_to '/projects/ecookbook/html_pages'
  end

  def test_create_with_a_parent
    @request.session[:user_id] = 1
    post :create, params: { project_id: 1, html_page: { name: 'Steps', slug: 'steps', path: 'docs/steps.html',
                                                        parent_id: @page.id } }

    assert_equal @page, HtmlPage.find_by(slug: 'steps').parent
  end

  def test_form_offers_the_projects_other_pages_as_parent_but_not_the_page_or_its_children
    @request.session[:user_id] = 1
    create_page(name: 'Steps', slug: 'steps', path: 'docs/steps.html', parent: @page)
    get :edit, params: { project_id: 1, id: 'release-process' }

    options = css_select('select#html_page_parent_id option').map { |option| option.text.strip }
    assert_includes options, 'Architecture'
    assert_not_includes options, 'Release process'
    assert_not_includes options, 'Steps'
  end

  def test_show_has_the_parents_in_the_heading_and_lists_the_child_pages
    steps = create_page(name: 'Steps', slug: 'steps', path: 'docs/steps.html', parent: @page)
    create_page(name: 'Checklist', slug: 'checklist', path: 'docs/checklist.html', parent: steps)

    get :show, params: { project_id: 1, id: 'steps' }

    assert_select 'h2 a[href=?]', '/projects/ecookbook/html_pages/release-process', text: 'Release process'
    assert_select '#sidebar ul.html-page-children a[href=?]', '/projects/ecookbook/html_pages/checklist'
  end

  def test_index_shows_child_pages_indented_under_their_parent
    create_page(name: 'Steps', slug: 'steps', path: 'docs/steps.html', parent: @page)
    get :index, params: { project_id: 1 }

    names = css_select('table.html-pages td.name').map { |cell| cell.text.strip }
    assert_equal ['Architecture', 'Release process', 'Steps'], names
    assert_select 'table.html-pages tr.html-page-depth-1 td.name', text: 'Steps'
  end

  def test_index_sorted_by_another_column_is_flat
    create_page(name: 'Steps', slug: 'steps', path: 'docs/steps.html', parent: @page)
    get :index, params: { project_id: 1, sort: 'status' }

    assert_select 'table.html-pages tr.html-page-depth-1', count: 0
  end

  def test_show_frame_knows_its_project_and_how_to_build_a_page_address
    get :show, params: { project_id: 1, id: 'release-process' }

    frame = css_select('iframe.html-page-frame').first
    assert_equal 'ecookbook', frame['data-project']
    assert_includes response.body, 'rubylodeHtmlPageLink'
  end

  def test_other_projects_pages_are_not_reachable
    create_page(project_id: 2, slug: 'elsewhere', path: 'docs/elsewhere.html', name: 'Elsewhere')
    get :show, params: { project_id: 1, id: 'elsewhere' }

    assert_response :not_found
  end

  private

  def with_page_scripts(value)
    original = Setting.plugin_redmine_rubylode_html_pages
    Setting.plugin_redmine_rubylode_html_pages = { 'run_page_scripts' => value }
    yield
  ensure
    Setting.plugin_redmine_rubylode_html_pages = original
  end

  def with_menu_label(label)
    original = Setting.plugin_redmine_rubylode_html_pages
    Setting.plugin_redmine_rubylode_html_pages = { 'menu_label' => label }
    yield
  ensure
    Setting.plugin_redmine_rubylode_html_pages = original
  end
end
