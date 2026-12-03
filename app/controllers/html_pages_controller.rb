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

class HtmlPagesController < ApplicationController
  helper :html_pages
  menu_item :html_pages

  before_action :find_project_by_project_id, :authorize
  before_action :find_page, only: %i[show content edit update destroy]

  helper :queries
  include QueriesHelper
  helper :sort
  include SortHelper

  accept_api_auth :index, :show

  def index
    retrieve_query(HtmlPageQuery, !api_request?)
    return render_query_errors unless @query.valid?

    scope = @query.results_scope
    respond_to do |format|
      format.html do
        @page_count = scope.count
        @page_paginator = Paginator.new(@page_count, per_page_option, params['page'])
        if tree_order?
          # A project holds tens of pages, not thousands, so the tree is built from all of them and then paged.
          tree = HtmlPage.in_tree_order(scope.to_a).slice(@page_paginator.offset, @page_paginator.per_page) || []
          @pages = tree.map(&:first)
          @page_depths = tree.to_h { |page, depth| [page.id, depth] }
        else
          @pages = scope.limit(@page_paginator.per_page).offset(@page_paginator.offset).to_a
        end
      end
      format.api { @pages = scope.includes(:parent).to_a }
    end
  end

  def show
    respond_to do |format|
      format.html
      format.api
    end
  end

  def content
    html = @page.page_html
    return render_404 if html.nil?

    response.headers['Content-Security-Policy'] = content_security_policy
    response.headers['X-Content-Type-Options'] = 'nosniff'
    render html: RubylodeHtmlPages.with_frame_script(html).html_safe, layout: false, content_type: 'text/html'
  rescue Redmine::Scm::Adapters::CommandFailed
    render plain: 'The repository could not be read. Try again later.', status: :service_unavailable
  end

  def new
    @page = HtmlPage.new(project: @project)
  end

  def create
    @page = HtmlPage.new(page_params)
    @page.project = @project
    if @page.save
      flash[:notice] = l(:notice_successful_create)
      redirect_to project_html_page_path(@project, @page)
    else
      render :new
    end
  end

  def edit; end

  def update
    if @page.update(page_params)
      flash[:notice] = l(:notice_successful_update)
      redirect_to project_html_page_path(@project, @page)
    else
      render :edit
    end
  end

  def destroy
    @page.destroy
    flash[:notice] = l(:notice_successful_delete)
    redirect_to project_html_pages_path(@project)
  end

  private

  # The list shows the tree only in its default order, by name; any other sort shows the pages flat.
  def tree_order?
    @query.sort_criteria.to_a == @query.default_sort_criteria
  end

  # A filter that does not validate (a bad date, say) shows the list page with the errors, as Issues does.
  def render_query_errors
    respond_to do |format|
      format.html do
        @pages = []
        render :index
      end
      format.api { render_validation_errors(@query) }
    end
  end

  # Scripts off: only the plugin's own frame script may run. The page's scripts, inline handlers and javascript:
  # links are blocked, and so are frames and objects, which would load another document with no such policy, and a
  # <base> that would move where the page's links go. The sandbox is the same in both modes.
  def content_security_policy
    policy = "sandbox #{RubylodeHtmlPages::FRAME_SANDBOX}"
    return policy if RubylodeHtmlPages.page_scripts_enabled?

    "#{policy}; script-src #{RubylodeHtmlPages.frame_script_source}; " \
      "object-src 'none'; frame-src 'none'; base-uri 'none'"
  end

  def find_page
    @page = HtmlPage.find_by(project_id: @project.id, slug: params[:id])
    render_404 if @page.nil?
  end

  def page_params
    params.require(:html_page).permit(:name, :slug, :status, :reference, :source_url, :path, :repository_id,
                                      :exported_on, :parent_id)
  end
end
