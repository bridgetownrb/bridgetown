###ruby
front_matter do
  layout :default
  title "I am Ruby. Here me roar!"
  include_markdown true
end
###

helper :strup do |input|
  input.upcase
end

render html->{ <<~HTML
  <p>Hello #{text "<u>woRld</u>", -> { downcase | strup }}</p>
  #{ render "a_partial", abc: 123 }
  #{ render "an_erb_partial", abc: 456 }
  #{ render "a_serb_partial", abc: 789 }
  #{ text->{ refine(self.class).nested_parents }}
  #{ html-> do
    if data.title.include?("Ruby")
      render RubyHTMLText.new
    else
      nil
    end
  end }
HTML
}

if data.include_markdown
  render do
    str = "interesting <script>alert('bad!')</script>"

    html-> { markdownify <<~MARKDOWN

      > Well, _this_ is quite #{text str}! =)

    MARKDOWN
    }
  end
  # TODO: so, `render { partial("/home/..../bridgetown/bridgetown-core/test/resources/src/_partials/_a_markdown_partial.markdown") }`
  # does not work because it's calling the wrong `partial`. The imports style of doing it
  # resolves to the correct class when it calls `partial`, but that does not.
  render { partial("a_markdown_partial") }
end

render html->{ <<~HTML
  <ul>
  #{html_map 3.times do |i| <<~HTML
    <li>#{text->{ i }}</li>
  HTML
  end}
  </ul>
HTML
}
