# frozen_string_literal: true

class NestedSerb < Bridgetown::Component
  imports nested: Nested

  def initialize(level:)
    @level = level
    @site = Bridgetown::Current.site
  end

  def render?
    @level < 5
  end
end
