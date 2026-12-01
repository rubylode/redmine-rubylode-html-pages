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

class ShopifyFlow < ApplicationRecord
  STATUSES = %w[draft in_review approved outdated].freeze

  belongs_to :project
  belongs_to :repository, optional: true

  validates :project, :name, :slug, :status, :path, presence: true
  validates :slug, uniqueness: { scope: :project_id },
                   format: { with: /\A[a-z0-9]+(?:-[a-z0-9]+)*\z/, allow_blank: true }
  validates :status, inclusion: { in: STATUSES, allow_blank: true }
  validates :document_number, uniqueness: { scope: :project_id }, length: { maximum: 30 }, allow_nil: true
  validates :path, format: { with: %r{\A[a-z0-9][a-z0-9._/-]*\z}, allow_blank: true }
  validates :drive_url, format: { with: %r{\Ahttps://(?:drive|docs)\.google\.com/\S*\z}, allow_blank: true }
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

  # The explainer page as read from the repository, or nil when the file is missing.
  def explainer_html
    html = effective_repository&.cat("#{path}/explainer.html")
    return nil if html.blank?

    html.dup.force_encoding(Encoding::UTF_8).scrub
  end

  private

  def blank_optional_fields_to_nil
    self.drive_url = nil if drive_url.blank?
    self.document_number = nil if document_number.blank?
  end

  def path_has_no_parent_reference
    errors.add(:path, :invalid) if path.to_s.include?('..')
  end

  def repository_belongs_to_project
    return if repository.nil? || repository.project_id == project_id

    errors.add(:repository_id, :invalid)
  end
end
