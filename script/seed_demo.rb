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

# Loads the demo data into the throwaway Redmine of bin/demo: a project "Demo store", a git repository of explainer
# pages attached to it, three flows and a wiki page with the two macros. Running it again changes nothing.
#
#   bin/rails runner plugins/redmine_rubylode_shopify_flows/script/seed_demo.rb
require 'tmpdir'

PROJECT_IDENTIFIER = 'demo-store'
REPOSITORY_PATH = Rails.root.join('files/demo-flows.git').to_s

def run_git(*arguments, directory:)
  system('git', '-c', 'user.name=Demo', '-c', 'user.email=demo@example.com', *arguments,
         chdir: directory, exception: true, out: File::NULL)
end

def explainer_page(title, steps)
  items = steps.map { |step| "<li>#{step}</li>" }.join
  <<~HTML
    <!doctype html>
    <html lang="en">
    <head><meta charset="utf-8"><title>#{title}</title>
    <style>body{font:16px/1.5 system-ui,sans-serif;margin:2rem;max-width:42rem}h1{font-size:1.5rem}ol{padding-left:1.25rem}</style></head>
    <body><h1>#{title}</h1><p>What the flow does, step by step:</p><ol>#{items}</ol></body>
    </html>
  HTML
end

def build_repository
  return if File.directory?(REPOSITORY_PATH)

  Dir.mktmpdir do |working_copy|
    pages = {
      'flows/order-tags' => explainer_page('Order tags', ['An order is created.', 'Its total is over 500.', 'The order gets the tag "large-order".']),
      'flows/hold-orders' => explainer_page('Hold risky orders', ['An order is created.', 'Its fraud risk is high.', 'Fulfilment is put on hold and the team is told.'])
    }
    pages.each do |folder, html|
      FileUtils.mkdir_p(File.join(working_copy, folder))
      File.write(File.join(working_copy, folder, 'explainer.html'), html)
    end
    run_git('init', '-q', '-b', 'main', directory: working_copy)
    run_git('add', '.', directory: working_copy)
    run_git('commit', '-q', '-m', 'Explainer pages', directory: working_copy)
    run_git('clone', '-q', '--bare', working_copy, REPOSITORY_PATH, directory: working_copy)
  end
end

# The image's admin must pick a new password at first sign-in; the demo keeps admin / admin.
User.find_by(login: 'admin').update_columns(must_change_passwd: false)

if Project.exists?(identifier: PROJECT_IDENTIFIER)
  puts 'Demo data already loaded.'
  return
end

build_repository
Setting.enabled_scm = (Setting.enabled_scm + ['Git']).uniq

project = Project.create!(name: 'Demo store', identifier: PROJECT_IDENTIFIER, is_public: true,
                          enabled_module_names: %w[shopify_flows wiki repository])
repository = Repository::Git.create!(project: project, url: REPOSITORY_PATH, is_default: true)
repository.fetch_changesets

project.reload
ShopifyFlow.create!(project: project, name: 'Order tags', slug: 'order-tags', status: 'approved', path: 'flows/order-tags',
                    document_number: 'FLOW-001', exported_on: Date.new(2026, 11, 20),
                    drive_url: 'https://drive.google.com/file/d/demo-order-tags/view')
ShopifyFlow.create!(project: project, name: 'Hold risky orders', slug: 'hold-orders', status: 'in_review',
                    path: 'flows/hold-orders', document_number: 'FLOW-002')
ShopifyFlow.create!(project: project, name: 'Welcome email', slug: 'welcome-email', status: 'draft',
                    path: 'flows/welcome-email')

wiki = project.wiki || Wiki.create!(project: project, start_page: 'Wiki')
page = WikiPage.new(wiki: wiki, title: 'Wiki')
page.content = WikiContent.new(page: page, author: User.find_by(login: 'admin'),
                               text: "h1. Flows\n\n{{shopify_flows}}\n\nh2. One flow\n\n{{shopify_flow(order-tags)}}\n")
page.save!

puts "Demo built: project \"Demo store\" at /projects/#{PROJECT_IDENTIFIER}/shopify_flows (sign in as admin / admin). " \
     '"Welcome email" has no explainer page yet, to show the missing state.'
