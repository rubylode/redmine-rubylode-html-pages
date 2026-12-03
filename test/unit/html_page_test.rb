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

class HtmlPageTest < ActiveSupport::TestCase
  include HtmlPagesTestSupport
  fixtures(*FIXTURE_NAMES)

  def test_a_valid_page_saves_with_draft_as_default_status
    page = HtmlPage.new(project_id: 1, name: 'Release process', slug: 'release-process', path: 'docs/pages/release-process.html')

    assert page.save, page.errors.full_messages.to_sentence
    assert_equal 'draft', page.status
  end

  def test_the_export_date_is_optional
    page = build_page(exported_on: nil)

    assert page.save, page.errors.full_messages.to_sentence
    assert_nil page.reload.exported_on
  end

  def test_the_export_date_is_stored
    page = create_page(exported_on: '2026-11-20')

    assert_equal Date.new(2026, 11, 20), page.reload.exported_on
  end

  def test_name_slug_and_path_are_required
    page = HtmlPage.new(project_id: 1)

    assert_not page.valid?
    assert_includes page.errors.attribute_names, :name
    assert_includes page.errors.attribute_names, :slug
    assert_includes page.errors.attribute_names, :path
  end

  def test_slug_format
    %w[Release_Process release--process -release release- release\ process].each do |slug|
      assert_not build_page(slug: slug).valid?, "#{slug.inspect} should be rejected"
    end
    assert build_page(slug: 'release-process-2').valid?
  end

  def test_slug_is_unique_per_project
    create_page
    assert_not build_page(path: 'docs/pages/other.html').valid?
    assert build_page(project_id: 2, path: 'docs/pages/other.html').valid?
  end

  def test_status_must_be_known
    %w[draft in_review approved outdated].each { |status| assert build_page(status: status).valid? }
    assert_not build_page(status: 'done').valid?
  end

  def test_source_url_only_allows_https
    assert build_page(source_url: 'https://example.com/release-process').valid?
    assert build_page(source_url: '').valid?
    assert_not build_page(source_url: 'javascript:alert(1)').valid?
    assert_not build_page(source_url: 'http://example.com/release-process').valid?
    assert_not build_page(source_url: 'https://example.com/a b').valid?
  end

  def test_path_must_be_an_html_file_inside_the_repository
    assert_not build_page(path: '../secrets.html').valid?
    assert_not build_page(path: 'docs/../secrets.html').valid?
    assert_not build_page(path: '/etc/page.html').valid?
    assert_not build_page(path: 'docs/pages').valid?
    assert_not build_page(path: 'docs/pages/notes.txt').valid?
    assert build_page(path: 'Docs/Pages/Release_process-1.html').valid?
    assert build_page(path: 'page.htm').valid?
  end

  def test_reference_is_unique_in_the_project_when_present
    create_page(reference: 'DOC-007')
    assert_not build_page(slug: 'second', path: 'docs/second.html', reference: 'DOC-007').valid?
    assert build_page(slug: 'second', path: 'docs/second.html', reference: nil).valid?
    assert build_page(slug: 'second', path: 'docs/second.html', reference: 'DOC-007', project: Project.find(2)).valid?
    create_page(slug: 'third', path: 'docs/third.html')
    assert build_page(slug: 'fourth', path: 'docs/fourth.html').valid?
  end

  def test_reference_has_a_maximum_length
    assert_not build_page(reference: 'x' * 256).valid?
    assert build_page(reference: 'x' * 255).valid?
  end

  def test_repository_must_belong_to_the_project
    other_repository = create_git_repository(project_id: 2)
    assert_not build_page(repository_id: other_repository.id).valid?
    assert build_page(repository_id: create_git_repository.id).valid?
  end

  def test_sorted_orders_by_name
    create_page(name: 'Zebra', slug: 'zebra', path: 'docs/zebra.html')
    create_page(name: 'Alpha', slug: 'alpha', path: 'docs/alpha.html')

    assert_equal %w[Alpha Zebra], HtmlPage.where(project_id: 1).sorted.map(&:name)
  end

  def test_page_html_reads_the_file_from_the_given_repository
    repository = create_git_repository
    repository.expects(:cat).with('docs/pages/release-process.html').returns('<h1>Hi</h1>')
    page = create_page(repository_id: repository.id)
    page.stubs(:repository).returns(repository)

    assert_equal '<h1>Hi</h1>', page.page_html
  end

  def test_page_html_falls_back_to_the_project_repository
    page = create_page
    Project.any_instance.stubs(:repository).returns(repository = mock('repository'))
    repository.expects(:cat).with('docs/pages/release-process.html').returns('<p>Default</p>')

    assert_equal '<p>Default</p>', page.page_html
  end

  def test_page_html_is_nil_when_missing
    page = create_page
    Project.any_instance.stubs(:repository).returns(stub(cat: nil))

    assert_nil page.page_html
  end

  def test_page_html_is_nil_without_any_repository
    page = create_page
    Project.any_instance.stubs(:repository).returns(nil)

    assert_nil page.page_html
  end

  def test_a_page_can_have_a_parent_in_the_same_project
    overview = create_page(name: 'Overview', slug: 'overview', path: 'docs/overview.html')
    page = create_page(parent: overview)

    assert_equal [page], overview.children.to_a
  end

  def test_the_parent_must_be_in_the_same_project
    elsewhere = create_page(project_id: 2, slug: 'elsewhere', path: 'docs/elsewhere.html')

    assert_not build_page(parent_id: elsewhere.id).valid?
  end

  def test_a_page_cannot_be_its_own_parent_or_sit_under_its_own_child
    overview = create_page(name: 'Overview', slug: 'overview', path: 'docs/overview.html')
    child = create_page(parent: overview)
    grandchild = create_page(slug: 'grandchild', path: 'docs/grandchild.html', parent: child)

    overview.parent = overview
    assert_not overview.valid?
    overview.parent = grandchild
    assert_not overview.valid?
  end

  def test_ancestors_start_at_the_top
    overview = create_page(name: 'Overview', slug: 'overview', path: 'docs/overview.html')
    child = create_page(parent: overview)
    grandchild = create_page(slug: 'grandchild', path: 'docs/grandchild.html', parent: child)

    assert_equal [overview, child], grandchild.ancestors
    assert_equal [], overview.ancestors
  end

  def test_deleting_a_parent_moves_its_children_to_the_top
    overview = create_page(name: 'Overview', slug: 'overview', path: 'docs/overview.html')
    child = create_page(parent: overview)

    overview.destroy

    assert_nil child.reload.parent_id
  end

  def test_tree_order_puts_children_under_their_parent_with_their_depth
    zebra = create_page(name: 'Zebra', slug: 'zebra', path: 'docs/zebra.html')
    alpha = create_page(name: 'Alpha', slug: 'alpha', path: 'docs/alpha.html')
    child = create_page(name: 'Child', slug: 'child', path: 'docs/child.html', parent: zebra)
    grandchild = create_page(name: 'Grandchild', slug: 'grandchild', path: 'docs/grandchild.html', parent: child)

    order = HtmlPage.in_tree_order([grandchild, alpha, child, zebra])

    assert_equal [[alpha, 0], [zebra, 0], [child, 1], [grandchild, 2]], order
  end

  def test_tree_order_shows_a_page_at_the_top_when_its_parent_is_not_in_the_list
    overview = create_page(name: 'Overview', slug: 'overview', path: 'docs/overview.html')
    child = create_page(parent: overview)

    assert_equal [[child, 0]], HtmlPage.in_tree_order([child])
  end
end
