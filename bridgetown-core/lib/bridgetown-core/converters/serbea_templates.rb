# frozen_string_literal: true

require "serbea"
require "rouge/lexers/serbea"

module Bridgetown
  class SerbeaView < ERBView
    include Serbea::Helpers

    input :serb

    protected

    def _render_partial(partial_path, options)
      site.tmp_cache["partial-tmpl:#{partial_path}"] ||= {
        signal: site.config.fast_refresh ? Signalize.signal(1) : nil,
      }
      tmpl = site.tmp_cache["partial-tmpl:#{partial_path}"]
      tmpl.template ||= Tilt::SerbeaTemplate.new(partial_path)
      tmpl.signal&.value # subscribe so resources are attached to this partial within effect
      tmpl.template.render(self, options)
    end
  end

  class MarkdownView < SerbeaView
    input :md # this is overridden by a site config based on `markdown_ext`

    def partial(partial_name, **options)
      partial_path = nil

      self.class.extname_list.each do |ext|
        next if partial_path

        path = _partial_path(partial_name, ext.delete_prefix("."))
        partial_path = _partial_path_exist?(path) && path
      end

      raise "No Markdown file could be found for #{partial_name}" unless partial_path

      if options.empty?
        markdown_content = File.read(partial_path)
        markdownify(markdown_content)
      else
        markdownify(_render_partial(partial_path, **options))
      end
    end
  end

  module Converters
    class SerbeaTemplates < Converter
      priority :highest
      template_engine :serbea
      input :serb
      helper_delimiters ["{%=", "%}"]

      # Logic to do the Serbea content conversion
      #
      # @param content [String] Content of the file (without front matter)
      # @param convertible [
      #   Bridgetown::GeneratedPage, Bridgetown::Resource::Base, Bridgetown::Layout]
      #   The instantiated object which is processing the file.
      # @return [String] The converted content
      def convert(content, convertible)
        serb_view = Bridgetown::SerbeaView.new(convertible)

        serb_renderer =
          convertible.site.tmp_cache["serb-tmpl:#{convertible.path}:#{content.hash}"] ||=
            Tilt::SerbeaTemplate.new(
              convertible.path,
              line_start(convertible)
            ) { content }

        if convertible.is_a?(Bridgetown::Layout)
          serb_renderer.render(serb_view) do
            convertible.current_document_output
          end
        else
          serb_renderer.render(serb_view)
        end
      end
    end
  end
end
