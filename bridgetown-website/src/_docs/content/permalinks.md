---
title: Permalinks
order: 0
top_section: Writing Content
category: resources
imports:
  variables_table: Documentation::VariablesTable
---

A permalink is the determination of what the output URL of your [resource](/docs/resources) will be. Every resource uses a _permalink processor_ to figure out where to save your transformed resource in the output folder tree.

Resources in the **pages** collection are the most straightforward. The filenames and folder structure of your pages will result in matching output URLs. For example, a file saved at `src/_pages/this/is/great.md` would be output to `/this/is/great/`.

For resources in the **posts** collection, Bridgetown ships with few permalink "styles". The posts permalink style is configured by using the `permalink` key in the config file. If the key isn't present, the default is `pretty`.

The available styles are:

* `pretty`: `/[locale]/:categories/:year/:month/:day/:slug/`
* `pretty_ext`: `/[locale]/:categories/:year/:month/:day/:slug.*`
* `simple`: `/[locale]/:categories/:slug/`
* `simple_ext`: `[locale]/:categories/:slug.*`

(Including `.*` at the end means it will output the resource with its own slug and extension. Alternatively, `/` at the end will put the resource in a folder of that slug with `index.html` inside.)

To set a permalink style or template for a **custom collection**, add it to your collection metadata. For example:

{%@ Documentation::Multilang do %}
```ruby
# config/initializers.rb
Bridgetown.configure do
  collections do
    articles do
      permalink "pretty"
    end
  end
end
```
===
```yaml
# bridgetown.config.yml
collections:
  articles:
    permalink: pretty
```
{% end %}

would make your articles collection behave the same as posts. Or you can create your own template:

{%@ Documentation::Multilang do %}
```ruby
# config/initializers.rb
Bridgetown.configure do
  collections do
    articles do
      permalink "/lots-of/:collection/:year/:title/"
    end
  end
end
```
===
```yaml
# bridgetown.config.yml
collections:
  articles:
    permalink: /lots-of/:collection/:year/:title/
```
{% end %}

This would result in URLs such as `/lots-of/articles/2021/super-neato/`.

### Placeholders

All of the segments you see above starting with a colon, such as `:year` or `:slug`, are called **placeholders**. Bridgetown ships with a number of placeholders, but you can also create your own! See the [placeholders plugin page](/docs/plugins/placeholders) for details.

Here's the full list of built-in placeholders available:

{%= variables_table data: site.signals, scope: :permalinks %}
