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

  scope :sorted, -> { order(:name) }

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
end
