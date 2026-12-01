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

# Loads the demo data into the throwaway Redmine of bin/demo: a project "Demo project", a git repository of HTML pages
# attached to it, three pages, a wiki start page with the two macros and an issue that embeds a page.
# Running it again changes nothing.
#
#   bin/rails runner plugins/redmine_rubylode_html_pages/script/seed_demo.rb
require 'tmpdir'

PROJECT_IDENTIFIER = 'demo-project'
REPOSITORY_PATH = Rails.root.join('files/demo-pages.git').to_s

def run_git(*arguments, directory:)
  system('git', '-c', 'user.name=Demo', '-c', 'user.email=demo@example.com', *arguments,
         chdir: directory, exception: true, out: File::NULL)
end

def html_page(title, steps)
  items = steps.map { |step| "<li>#{step}</li>" }.join
  <<~HTML
    <!doctype html>
    <html lang="en">
    <head><meta charset="utf-8"><title>#{title}</title>
    <style>body{font:16px/1.5 system-ui,sans-serif;margin:2rem;max-width:42rem}h1{font-size:1.5rem}ol{padding-left:1.25rem}</style></head>
    <body><h1>#{title}</h1><ol>#{items}</ol></body>
    </html>
  HTML
end

def build_repository
  return if File.directory?(REPOSITORY_PATH)

  Dir.mktmpdir do |working_copy|
    pages = {
      'docs/pages/release-process.html' => html_page('Release process', ['Update the changelog.', 'Tag the release.', 'Publish the package.']),
      'docs/pages/architecture.html' => html_page('Architecture', ['The web app answers requests.', 'The worker runs background jobs.', 'Both read the same database.'])
    }
    pages.each do |file, html|
      FileUtils.mkdir_p(File.dirname(File.join(working_copy, file)))
      File.write(File.join(working_copy, file), html)
    end
    run_git('init', '-q', '-b', 'main', directory: working_copy)
    run_git('add', '.', directory: working_copy)
    run_git('commit', '-q', '-m', 'HTML pages', directory: working_copy)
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

project = Project.create!(name: 'Demo project', identifier: PROJECT_IDENTIFIER, is_public: true,
                          enabled_module_names: %w[html_pages wiki repository issue_tracking])
repository = Repository::Git.create!(project: project, url: REPOSITORY_PATH, is_default: true)
repository.fetch_changesets

project.reload
HtmlPage.create!(project: project, name: 'Release process', slug: 'release-process', status: 'approved',
                 path: 'docs/pages/release-process.html', reference: 'DOC-001',
                 source_url: 'https://example.com/release-process')
HtmlPage.create!(project: project, name: 'Architecture', slug: 'architecture', status: 'in_review',
                 path: 'docs/pages/architecture.html')
HtmlPage.create!(project: project, name: 'Onboarding', slug: 'onboarding', status: 'draft',
                 path: 'docs/pages/onboarding.html')

admin = User.find_by(login: 'admin')
wiki = project.wiki || Wiki.create!(project: project, start_page: 'Wiki')
page = WikiPage.new(wiki: wiki, title: 'Wiki')
page.content = WikiContent.new(page: page, author: admin,
                               text: "h1. Pages\n\n{{html_pages}}\n\nh2. One page\n\n{{html_page(release-process)}}\n")
page.save!

# A fresh Redmine has no workflow data, so the ticket needs a status, a priority and a tracker of its own.
status = IssueStatus.first || IssueStatus.create!(name: 'New')
priority = IssuePriority.first || IssuePriority.create!(name: 'Normal')
tracker = Tracker.first || Tracker.create!(name: 'Task', default_status: status)
project.trackers << tracker unless project.trackers.include?(tracker)
Issue.create!(project: project, tracker: tracker, status: status, priority: priority, author: admin, subject: 'Review the architecture page',
              description: "Please read the page and comment.\n\n{{html_page(architecture)}}\n")

puts "Demo built: project \"Demo project\" at /projects/#{PROJECT_IDENTIFIER}/html_pages (sign in as admin / admin). " \
     '"Onboarding" points at a file that does not exist, to show the missing state.'
