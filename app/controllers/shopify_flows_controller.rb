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

class ShopifyFlowsController < ApplicationController
  helper :shopify_flows
  menu_item :shopify_flows

  before_action :find_project_by_project_id, :authorize
  before_action :find_flow, only: %i[show explainer edit update destroy]

  accept_api_auth :index, :show

  def index
    @flows = ShopifyFlow.where(project_id: @project.id).sorted.to_a
    respond_to do |format|
      format.html
      format.api
    end
  end

  def show
    respond_to do |format|
      format.html
      format.api
    end
  end

  def explainer
    html = @flow.explainer_html
    return render_404 if html.nil?

    response.headers['Content-Security-Policy'] = 'sandbox allow-popups allow-popups-to-escape-sandbox'
    response.headers['X-Content-Type-Options'] = 'nosniff'
    render html: html.html_safe, layout: false, content_type: 'text/html'
  rescue Redmine::Scm::Adapters::CommandFailed
    render plain: 'The flows repository could not be read. Try again later.', status: :service_unavailable
  end

  def new
    @flow = ShopifyFlow.new(project: @project)
  end

  def create
    @flow = ShopifyFlow.new(flow_params)
    @flow.project = @project
    if @flow.save
      flash[:notice] = l(:notice_successful_create)
      redirect_to project_shopify_flow_path(@project, @flow)
    else
      render :new
    end
  end

  def edit; end

  def update
    if @flow.update(flow_params)
      flash[:notice] = l(:notice_successful_update)
      redirect_to project_shopify_flow_path(@project, @flow)
    else
      render :edit
    end
  end

  def destroy
    @flow.destroy
    flash[:notice] = l(:notice_successful_delete)
    redirect_to project_shopify_flows_path(@project)
  end

  private

  def find_flow
    @flow = ShopifyFlow.find_by(project_id: @project.id, slug: params[:id])
    render_404 if @flow.nil?
  end

  def flow_params
    params.require(:shopify_flow).permit(:name, :slug, :status, :document_number, :exported_on, :drive_url, :path, :repository_id)
  end
end
