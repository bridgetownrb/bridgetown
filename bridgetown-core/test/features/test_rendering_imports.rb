# frozen_string_literal: true

require "features/feature_helper"

# Render partials and components which have been imported via front matter
class TestRenderingImports < BridgetownFeatureTest
  describe "rendering imports" do
    before do
      create_directory "_layouts"
      create_directory "_pages"
      create_directory "_imports"
      create_directory "_components/shared"
    end

    it "imports the right partials & components and processes accordingly" do
      create_page "_pages/import-things.md", <<~ERB, imports: { father: "../_imports/father.serb", galaxy: "Shared::Galaxy" }, title: "Import All The Things", layout: "simple"
        _Luke_, I am your <%= father %>.

        <%= galaxy who: "father and son" %>
      ERB

      create_file "_layouts/simple.erb", "---\nimports:\n  mother: ../../src/_imports/mother.mkdown\n---\n\n<h1><%= title %></h1> <%= yield %>\nLuke: So whadya do to my <%= safe mother(serbea: true).gsub(/<\\/?p>/, '') %>?!\n<%= mother %>"
      create_file "_imports/father.serb", "fa{%= 't' + 'her' %}"
      create_file "_imports/mother.mkdown", "**mo{%= 'th' %}er**"
      create_file "_components/shared/galaxy.rb", <<~RUBY
        class Shared::Galaxy < Bridgetown::Component
          def initialize(who:)
            @who = who
          end

          def template
            "Join me, and together we can rule the galaxy as \#{@who}."
          end
        end
      RUBY

      run_bridgetown "build"

      assert_file_contains "<p><em>Luke</em>, I am your father.</p>\n\n<p>Join me, and together we can rule the galaxy as father and son.</p>\n\n\nLuke: So whadya do to my <strong>mother</strong>?!", "output/import-things/index.html"
      assert_file_contains "<p><strong>mo{%= ‘th’ %}er</strong></p>", "output/import-things/index.html"
      assert_file_contains "<h1>Import All The Things</h1>", "output/import-things/index.html"
    end
  end
end
