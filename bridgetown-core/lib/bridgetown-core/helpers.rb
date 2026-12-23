# frozen_string_literal: true

require "streamlined/helpers"

module Bridgetown
  class TemplateView
    class Helpers
      using Bridgetown::Refinements
      include Bridgetown::Refinements::Helper
      include Bridgetown::Filters
      include Bridgetown::Filters::FromLiquid
      include ::Streamlined::Helpers
      include Inclusive

      # @return [Bridgetown::TemplateView, Bridgetown::Component]
      attr_reader :view

      # @return [Bridgetown::Site]
      attr_reader :site

      Context = Data.define(:registers)

      # @return [Bridgetown::Foundation::SafeTranslations]
      packages def translate_package = [Bridgetown::Foundation::Packages::SafeTranslations]

      # @param view [Bridgetown::TemplateView, Bridgetown::Component]
      # @param site [Bridgetown::Site]
      def initialize(view = nil, site = nil)
        @view = view
        @site = site || Bridgetown::Current.site

        # duck typing for Liquid context
        @context = Context.new({ site: self.site })
      end

      def asset_path(asset_type)
        Bridgetown::Utils.parse_frontend_manifest_file(site, asset_type.to_s)
      end

      def webpack_path(*)
        source_file = caller_locations.find { _1.path.start_with?(site.source) }.path
        raise(
          Bridgetown::Errors::FatalException,
          "🚨 Oops, you'll need to change `webpack_path' to `asset_path' in:\n#{source_file}\n"
        )
      end

      def live_reload_dev_js
        Bridgetown::Utils.live_reload_js(site)
      end

      # @param pairs [Hash] A hash of key/value pairs.
      #
      # @return [String] Space-separated keys where the values are truthy.
      def class_map(pairs = {})
        pairs.select { |_key, truthy| truthy }.keys.join(" ")
      end

      # Convert a Markdown string into HTML output.
      #
      # @param input [String] the Markdown to convert, if no block is passed
      # @return [String]
      def markdownify(input = nil, &block)
        content = Bridgetown::Utils.reindent_for_markdown(
          block.nil? ? input.to_s : view.capture(&block)
        )
        # TODO: we need a more ergonomic way of checking if a site initializer has run
        content = wikilinkify(content) if site.config.initializers&.[](:wikilinks)&.completed?
        converter = site.find_converter_instance(Bridgetown::Converters::Markdown)
        safe(converter.convert(content).strip)
      end

      # Parse input string to convert wikilinks to Markdown links.
      #
      # @param input [String] the text to parse, if no block is passed
      # @return [String]
      def wikilinkify(input = nil, &block)
        content = block.nil? ? input.to_s : view.capture(&block)
        resource = if view.respond_to?(:resource)
                     # We're in a resource rendering context
                     view.resource
                   elsif view.respond_to?(:view_context)
                     # We're in a component rendering context, although it's
                     # likely the component's own `slot` method will be called
                     # in this context
                     view.view_context.resource
                   end
        Bridgetown::Utils::Wikilinks.new(resource:).parse_content(content)
      end

      # This helper will generate the correct permalink URL for the file path.
      #
      # @param relative_path [String, Object] source file path, e.g.
      #   "_posts/2020-10-20-my-post.md", or object that responds to either
      #   `url` or `relative_url`
      # @return [String] the permalink URL for the file
      def url_for(relative_path)
        if relative_path.respond_to?(:relative_url)
          return safe(relative_path.relative_url) # new resource engine
        elsif relative_path.respond_to?(:url)
          return safe(relative_url(relative_path.url)) # old legacy engine
        elsif relative_path.to_s.start_with?("/", "http", "#", "mailto:", "tel:")
          return safe(relative_path)
        end

        find_relative_url_for_path(relative_path)
      end
      alias_method :link, :url_for

      # @param relative_path [String] source file path, e.g.
      #   "_posts/2020-10-20-my-post.md"
      # @raise [ArgumentError] if the file cannot be found
      def find_relative_url_for_path(relative_path)
        site.each_site_file do |item|
          if [relative_path, "/#{relative_path}"].include?(item.relative_path.to_s)
            return safe(item.respond_to?(:relative_url) ? item.relative_url : relative_url(item))
          end
        end

        raise ArgumentError, <<~MSG
          Could not find document '#{relative_path}' in 'url_for' helper.

          Make sure the document exists and the path is correct.
        MSG
      end

      # This helper will generate the correct permalink URL for the file path.
      #
      # @param text [String] the content inside the anchor tag
      # @param relative_path [String, Object] source file path, e.g.
      #   "_posts/2020-10-20-my-post.md", or object that responds to `url`
      # @param options [Hash] pass keyword arguments to add HTML attributes
      # @return [String] the anchor tag HTML
      # @raise [ArgumentError] if the file cannot be found
      def link_to(text, relative_path = nil, **options, &)
        if block_given?
          relative_path = text
          text = view.respond_to?(:capture) ? view.capture(&) : yield
        elsif relative_path.nil?
          raise ArgumentError, "You must provide a relative path"
        end
        segments = html_attributes({ href: url_for(relative_path) }.merge(options))

        safe("<a #{segments}>#{text}</a>")
      end

      # Provide backwards compatibility via Streamlined helper
      alias_method :attributes_from_options, :html_attributes

      # Delegates to `I18n#translate` but with some additional smarts.
      #
      # You can scope to the current view. Calling <tt>translate(".foo")</tt> from
      # the <tt>people/index.erb</tt> template is equivalent to calling
      # <tt>translate("people.index.foo")</tt>. This makes it less
      # repetitive to translate many keys within the same view and provides
      # a convention to scope keys consistently.
      #
      # Second, the translation will be marked as <tt>html_safe</tt> if the key
      # has the suffix "_html" or the last element of the key is "html". Calling
      # <tt>translate("footer_html")</tt> or <tt>translate("footer.html")</tt>
      # will return an HTML safe string that won't be escaped by other HTML
      # helper methods. This naming convention helps to identify translations
      # that include HTML tags so that you know what kind of output to expect
      # when you call translate in a template and translators know which keys
      # they can provide HTML values for.
      #
      # @return [String] the translated string
      # @see I18n
      def translate(key, **options)
        return key.map { |k| translate(k, **options) } if key.is_a?(Array)

        key = key&.to_s

        if key&.start_with?(".")
          view_path = Bridgetown::Filters::URLFilters.strip_extname(view.resource.relative_path)
          key = "#{view_path.tr("/", ".").lstrip.delete_prefix("_")}#{key}"
        end

        return I18n.translate(key, **options) unless %r{(?:_|\b)html\z}.match?(key)

        translate_with_html(key, **options)
      end
      alias_method :t, :translate

      def translate_with_html(key, **)
        escaper = ->(input) { input.to_s.encode(xml: :attr).gsub(%r{\A"|"\Z}, "") }
        translate_package.translate(key, escaper, **)
      end

      # Delegates to <tt>I18n.localize</tt> with no additional functionality.
      #
      # @return [String] the localized string
      # @see I18n
      def localize(...)
        I18n.localize(...)
      end
      alias_method :l, :localize

      # In template contexts with output safety, we can ensure a string has been marked safe
      #
      # @param input [Object]
      # @return [String]
      def safe(input)
        input.to_s.html_safe
      end
      alias_method :raw, :safe

      # Define a new content slot
      #
      # @param name [String, Symbol] name of the slot
      # @param input [String] content if not supplying a block
      # @param replace [Boolean] set to true to replace any previously defined slot with same name
      # @param transform [Boolean] set to false to avoid template-based transforms (Markdown, etc.)
      # @return [void]
      def slot(name, input = nil, replace: false, transform: true, &block)
        content = Bridgetown::Utils.reindent_for_markdown(
          block.nil? ? input.to_s : view.capture(&block)
        )

        resource = if view.respond_to?(:resource)
                     # We're in a resource rendering context
                     view.resource
                   elsif view.respond_to?(:view_context)
                     # We're in a component rendering context, although it's
                     # likely the component's own `slot` method will be called
                     # in this context
                     view.view_context.resource
                   end

        name = name.to_s
        resource.slots.reject! { _1.name == name } if replace
        resource.slots << Slot.new(
          name:,
          content:,
          context: resource,
          transform:
        )

        nil
      end

      # Render out a content slot
      #
      # @param name [String, Symbol] name of the slot
      # @param input [String] default content if slot isn't defined and no block provided
      # @return [String]
      def slotted(name, default_input = nil, &default_block) # rubocop:todo Metrics
        resource = if view.respond_to?(:resource)
                     view.resource
                   elsif view.respond_to?(:view_context)
                     view.view_context.resource
                   end

        return unless resource

        name = name.to_s
        filtered_slots = resource.slots.select do |slot|
          slot.name == name
        end

        return filtered_slots.map(&:content).join.html_safe if filtered_slots.length.positive?

        default_block.nil? ? default_input.to_s : view.capture(&default_block)
      end

      # Check if a content slot has been defined
      #
      # @return [Boolean]
      def slotted?(name)
        resource = if view.respond_to?(:resource)
                     view.resource
                   elsif view.respond_to?(:view_context)
                     view.view_context.resource
                   end

        return false unless resource

        name = name.to_s
        resource.slots.any? do |slot|
          slot.name == name
        end
      end

      # Output a declarative shadow DOM tag to wrap the input argument or block
      #
      # @param input [String] content to wrap if block isn't provided
      # @return [String]
      def dsd(input = nil, &block)
        tmpl_content = block.nil? ? input.to_s : view.capture(&block)

        Bridgetown::Utils.dsd_tag(tmpl_content)
      end

      # Load a sidecar CSS file with a .dsd.css extension and output a style tag
      #
      # @return [String]
      def dsd_style
        tmpl_path = caller_locations(1, 2).find do |loc|
                      loc.label.include?("method_missing").!
                    end&.path

        return unless tmpl_path # virtually guaranteed not to happen

        tmpl_basename = File.basename(tmpl_path, ".*")
        style_path = File.join(File.dirname(tmpl_path), "#{tmpl_basename}.dsd.css")

        unless File.file?(style_path)
          raise Bridgetown::Errors::FatalException, "Missing stylesheet at #{style_path}"
        end

        style_tag = site.tmp_cache["dsd_style:#{style_path}"] ||=
          "<style>#{File.read(style_path)}</style>"

        style_tag.html_safe
      end

      # If you need to access signals without creating a tracking dependency, wrap a
      # block of code in this helper
      def bypass_tracking(...) = Signalize.untracked(...)
    end
  end
end
