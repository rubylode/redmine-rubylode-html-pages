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

class HtmlPage < ApplicationRecord
  STATUSES = %w[draft in_review approved outdated].freeze

  belongs_to :project
  belongs_to :repository, optional: true
  belongs_to :parent, class_name: 'HtmlPage', optional: true, inverse_of: :children
  # A deleted page's children move to the top of the tree rather than going with it.
  has_many :children, -> { order(:name) }, class_name: 'HtmlPage', foreign_key: :parent_id, inverse_of: :parent,
                                            dependent: :nullify

  # Redmine's search finds pages by name and reference; the page itself lives in git and is not searched.
  acts_as_searchable columns: ["#{table_name}.name", "#{table_name}.reference"], date_column: :updated_at,
                     permission: :view_html_pages, preload: :project, scope: proc { joins(:project) }
  acts_as_event title: proc { |page| [page.reference, page.name].compact_blank.join(' ') },
                url: proc { |page| { controller: 'html_pages', action: 'show', project_id: page.project, id: page } },
                datetime: :updated_at, description: :reference

  validates :project, :name, :slug, :status, :path, presence: true
  validates :slug, uniqueness: { scope: :project_id },
                   format: { with: /\A[a-z0-9]+(?:-[a-z0-9]+)*\z/, allow_blank: true }
  validates :status, inclusion: { in: STATUSES, allow_blank: true }
  validates :reference, uniqueness: { scope: :project_id }, length: { maximum: 255 }, allow_nil: true
  validates :path, format: { with: %r{\A[A-Za-z0-9][A-Za-z0-9._/-]*\.html?\z}, allow_blank: true }
  validates :source_url, format: { with: %r{\Ahttps://\S+\z}, allow_blank: true }
  validate :path_has_no_parent_reference
  validate :repository_belongs_to_project
  validate :parent_is_in_the_project_and_not_below_this_page

  scope :sorted, -> { order(:name) }

  # Each page with its depth, every child right under its parent, siblings by name. A page whose parent is not in the
  # list stands at the top, so a filtered list still shows every page it was given.
  def self.in_tree_order(pages)
    listed_ids = pages.to_set(&:id)
    children_by_parent = pages.group_by { |page| listed_ids.include?(page.parent_id) ? page.parent_id : nil }
    ordered = []
    add_branch = lambda do |parent_id, depth|
      children_by_parent.fetch(parent_id, []).sort_by { |page| page.name.to_s.downcase }.each do |page|
        ordered << [page, depth]
        add_branch.call(page.id, depth + 1)
      end
    end
    add_branch.call(nil, 0)
    ordered
  end

  # The pages above this one, the top one first. Stops at a loop, which validation keeps out but old data could hold.
  def ancestors
    found = []
    current = parent
    while current && found.exclude?(current) && current != self
      found.unshift(current)
      current = current.parent
    end
    found
  end

  def descendant_ids
    ids = []
    level = [id].compact
    while level.any?
      level = HtmlPage.where(parent_id: level).where.not(id: ids + [id]).pluck(:id)
      ids.concat(level)
    end
    ids
  end

  before_validation :blank_optional_fields_to_nil

  def to_param
    slug
  end

  def effective_repository
    repository || project&.repository
  end

  # The page as read from the repository, or nil when the file is missing.
  def page_html
    html = effective_repository&.cat(path)
    return nil if html.blank?

    html.dup.force_encoding(Encoding::UTF_8).scrub
  end

  private

  def blank_optional_fields_to_nil
    self.source_url = nil if source_url.blank?
    self.reference = nil if reference.blank?
  end

  def path_has_no_parent_reference
    errors.add(:path, :invalid) if path.to_s.include?('..')
  end

  def repository_belongs_to_project
    return if repository.nil? || repository.project_id == project_id

    errors.add(:repository_id, :invalid)
  end

  def parent_is_in_the_project_and_not_below_this_page
    return if parent.nil?
    return if parent.project_id == project_id && parent != self && descendant_ids.exclude?(parent.id)

    errors.add(:parent_id, :invalid)
  end
end
