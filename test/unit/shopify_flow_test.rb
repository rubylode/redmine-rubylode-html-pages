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

require_relative '../test_helper'

class ShopifyFlowTest < ActiveSupport::TestCase
  include ShopifyFlowsTestSupport
  fixtures(*FIXTURE_NAMES)

  def test_a_valid_flow_saves_with_draft_as_default_status
    flow = ShopifyFlow.new(project_id: 1, name: 'Order tags', slug: 'order-tags', path: 'flows/order-tags')

    assert flow.save, flow.errors.full_messages.to_sentence
    assert_equal 'draft', flow.status
  end

  def test_name_slug_and_path_are_required
    flow = ShopifyFlow.new(project_id: 1)

    assert_not flow.valid?
    assert_includes flow.errors.attribute_names, :name
    assert_includes flow.errors.attribute_names, :slug
    assert_includes flow.errors.attribute_names, :path
  end

  def test_slug_format
    %w[Order_Tags order--tags -order order- order\ tags].each do |slug|
      assert_not build_flow(slug: slug).valid?, "#{slug.inspect} should be rejected"
    end
    assert build_flow(slug: 'order-tags-2').valid?
  end

  def test_slug_is_unique_per_project
    create_flow
    assert_not build_flow(path: 'flows/other').valid?
    assert build_flow(project_id: 2, path: 'flows/other').valid?
  end

  def test_status_must_be_known
    %w[draft in_review approved outdated].each { |status| assert build_flow(status: status).valid? }
    assert_not build_flow(status: 'done').valid?
  end

  def test_drive_url_only_allows_https_google_hosts
    assert build_flow(drive_url: 'https://drive.google.com/file/d/1/view').valid?
    assert build_flow(drive_url: 'https://docs.google.com/document/d/1').valid?
    assert build_flow(drive_url: '').valid?
    assert_not build_flow(drive_url: 'javascript:alert(1)').valid?
    assert_not build_flow(drive_url: 'http://drive.google.com/file/d/1').valid?
    assert_not build_flow(drive_url: 'https://evil.example.com/drive.google.com/').valid?
  end

  def test_path_rejects_parent_references_and_absolute_paths
    assert_not build_flow(path: '../secrets').valid?
    assert_not build_flow(path: 'flows/../secrets').valid?
    assert_not build_flow(path: '/etc').valid?
    assert_not build_flow(path: 'Flows').valid?
    assert build_flow(path: 'flows/order.tags_1').valid?
  end

  def test_document_number_is_unique_in_the_project_when_present
    create_flow(document_number: 'FLOW-007')
    assert_not build_flow(slug: 'second', path: 'flows/second', document_number: 'FLOW-007').valid?
    assert build_flow(slug: 'second', path: 'flows/second', document_number: nil).valid?
    assert build_flow(slug: 'second', path: 'flows/second', document_number: 'FLOW-007', project: Project.find(2)).valid?
    create_flow(slug: 'third', path: 'flows/third')
    assert build_flow(slug: 'fourth', path: 'flows/fourth').valid?
  end

  def test_repository_must_belong_to_the_project
    other_repository = create_git_repository(project_id: 2)
    assert_not build_flow(repository_id: other_repository.id).valid?
    assert build_flow(repository_id: create_git_repository.id).valid?
  end

  def test_sorted_orders_by_name
    create_flow(name: 'Zebra', slug: 'zebra', path: 'flows/zebra')
    create_flow(name: 'Alpha', slug: 'alpha', path: 'flows/alpha')

    assert_equal %w[Alpha Zebra], ShopifyFlow.where(project_id: 1).sorted.map(&:name)
  end

  def test_explainer_html_reads_from_the_given_repository
    repository = create_git_repository
    repository.expects(:cat).with('flows/order-tags/explainer.html').returns('<h1>Hi</h1>')
    flow = create_flow(repository_id: repository.id)
    flow.stubs(:repository).returns(repository)

    assert_equal '<h1>Hi</h1>', flow.explainer_html
  end

  def test_explainer_html_falls_back_to_the_project_repository
    flow = create_flow
    Project.any_instance.stubs(:repository).returns(repository = mock('repository'))
    repository.expects(:cat).with('flows/order-tags/explainer.html').returns('<p>Default</p>')

    assert_equal '<p>Default</p>', flow.explainer_html
  end

  def test_explainer_html_is_nil_when_missing
    flow = create_flow
    Project.any_instance.stubs(:repository).returns(stub(cat: nil))

    assert_nil flow.explainer_html
  end

  def test_explainer_html_is_nil_without_any_repository
    flow = create_flow
    Project.any_instance.stubs(:repository).returns(nil)

    assert_nil flow.explainer_html
  end
end
