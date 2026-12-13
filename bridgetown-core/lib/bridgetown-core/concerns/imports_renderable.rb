# frozen_string_literal: true

module Bridgetown
  module ImportsRenderable
    # Defines a new singleton method on the including instance which will render a partial
    # or component which has been mapped via an imports hash.
    #
    # @param import_key [Symbol, String]
    # @param import_path [Symbol, String, Class]
    # @param context_dir [String]
    # @param view_context [Bridgetown::TemplateView]
    def _define_import_helper_method(import_key, import_path, context_dir, view_context)
      resolved_item = if import_path.is_a?(Class) || %r!^[A-Z]!.match?(import_path)
                        import_path.is_a?(Class) ? import_path : Kernel.const_get(import_path)
                      else
                        File.expand_path(import_path.to_s, context_dir)
                      end
      define_singleton_method import_key do |**options, &block|
        return render(resolved_item.new(**options), &block) if resolved_item.is_a?(Class)

        view_class = view_context.send(:_view_class_for_partial, resolved_item)

        view_class.new(resource).tap do |view|
          view.resource.roda_app = view_context.class.virtual_view.resource.roda_app
        end.partial(resolved_item, **options, &block)
      end
    end
  end
end
