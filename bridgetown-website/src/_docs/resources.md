---
title: Resources
order: 80
top_section: Writing Content
category: resources
---

The majority of your text-based content and view templates in Bridgetown are processed as **resources**. A resource might be an informational page about you or your company, a blog post, an event, a podcast episode, a product.

Resource files contain [front matter](/docs/front-matter), metadata about the resource which can be used in other layouts and templates. For example, your about page (`src/_pages/about.md`) might be written like this:

```md
---
layout: page
title: About Me
headshot: looking-good.jpg
---

Here's a page all about myself.

Here's what I look like:

![Me, Myself, and I](/images/<%= data.headshot %>)
```

In this example, the [layout](/docs/layouts) of the resource is specified as `page`, the title is "About Me" (which will be used by the layout and related templates), and a headshot filename is given which can then inform the final URL of the image in the body of the content.

You can save resources as files within your source tree, and you can also [generate resources programatically](/docs/plugins/external-apis) via a builder plugin—perhaps based on data from a headless CMS or other third-party APIs. In addition, it's possible to configure the `external_sources` initializer to pull content files in from outside your source tree.

Every resource you create is part of a [collection](/docs/collections). Bridgetown comes with two built-in collections, **posts** and **pages**, as well as a no-output **data** collection. You can easily create custom collections to group related content and facilitate pagination and archiving functionality.

Want to learn more about how to use resources effectively in your website structure and content strategy? Read on!

{{ toc }}

## Technical Architecture

The resource is a 1:1 mapping between a unit of content and a URL (remember the acronym Uniform **Resource** Locator?). A "unit of content" is typically a Markdown or HTML file along with [YAML front matter](/docs/front-matter) saved somewhere in the `src` folder.

While certain resources don't actually get written to URLs such as data files (and other resources and/or collections can be marked to avoid output), the concept is sound. Resources encapsulate the logic for how raw data is transformed into final content within the site rendering pipeline.

Resources come with a merry band of objects to help them along the way. These are called Origins, Models, Transformers, and Destinations. Here's a diagram of how it all works.

![The Resource Rendering Pipeline](/images/resource-pipeline.png)
{:style="margin: 2em 0"}

Let's say you add a new blog post by saving `src/_posts/2021-05-10-super-cool-blog-post.md`. To make the transition from a Markdown file with Liquid or ERB template syntax to a final URL on your website, Bridgetown takes your data through several steps:

1. It finds the appropriate origin class to load the post. The posts collection file reader uses a special **origin ID** to identify the file (in this case: `repo://posts.collection/_posts/2021-05-10-super-cool-blog-post.md`). Other origin classes could handle different protocols to download content from third-party APIs or load in content directly from scripts.
2. Once the origin provides the post's data it is used to create a model object. The model will be a `Bridgetown::Model::Base` object by default, but you can create your own subclasses to alter and enhance data, or for use in a Ruby-based CMS environment. For example, `class Post < Bridgetown::Model::Base; end` will get used automatically for the `posts` collection (because Bridgetown will use its [inflector](/docs/configuration/initializers#inflector) to map `posts` to `Post`). You can save subclasses in your `plugins` folder, or set up a dedicated `models` folder to be [eager-loaded by Zeitwerk](/docs/plugins#zeitwerk-and-autoloading).
3. The model then "emits" a resource object. The resource is provided a clone of the model data which it can then process for use within templates. Resources may also point to other resources through relations, and templates can access resources through various means (looping through collections, referencing resources by source paths, etc.)
4. The resource is transformed by a pipeline to render template code such as ERB or Liquid, convert Markdown to HTML, and any other conversions specified—as well as optionally place the resource output within a converted layout.
5. Finally, a destination object is responsible for determining the resource's "permalink" based on configured criteria or the presence of `permalink` front matter. It will then write out to the output folder using a static file name matching the destination permalink.

## Accessing Resources in Templates

The simplest way to access resources in your templates is to use the `collections` variable, available in both Ruby and Liquid templates.

{%@ Documentation::Multilang do %}
```erb
Title: <%= collections.genre.metadata.title %>

First URL: <%= collections.genre.resources[0].relative_url %>
```
===
{% raw %}
```liquid
Title: {{ collections.genre.title }}

First URL: {{ collections.genre.resources[0].relative_url }}
```
{% endraw %}
{% end %}

### Loops and Pagination

You can easily loop through collection resources by name, e.g., `collections.posts.resources`:

{%@ Documentation::Multilang do %}
```erb
<% collections.posts.each do |post| %>
  <article>
    <a href="<%= post.relative_url %>"><h2><%= post.data.title %></h2></a>

    <p><%= post.data.description %></p>
  </article>
<% end %>
```
===
{% raw %}
```liquid
{% for post in collections.posts.resources %}
  <article>
    <a href="{{ post.relative_url }}"><h2>{{ post.data.title }}</h2></a>

    <p>{{ post.data.description }}</p>
  </article>
{% endfor %}
```
{% endraw %}
{% end %}

Sometimes you'll likely want to use a paginator:

{%@ Documentation::Multilang do %}
```erb
<% paginator.each do |post| %>
  <article>
    <a href="<%= post.relative_url %>"><h2><%= post.data.title %></h2></a>

    <p><%= post.data.description %></p>
  </article>
<% end %>
```
===
{% raw %}
```liquid
{% for post in paginator.resources %}
  <article>
    <a href="{{ post.relative_url }}"><h2>{{ post.data.title }}</h2></a>

    <p>{{ post.data.description }}</p>
  </article>
{% endfor %}
```
{% endraw %}
{% end %}

Read more about [how the paginator works here](/docs/content/pagination). You can also [refer to how collections work](/docs/collections) and how you can also create your own custom collections.

## Taxonomies

Bridgetown comes with two builtin taxonomies: **category** and **tag**.

Categories are usually used to structure resources in a way that affects their output URLs and easily match up with specialized archive pages. It's a good way to "group" like-minded resources together.

Tags are considered more of a flat "folksonomy" that you can apply to resources which are purely useful for display, searching, or viewing related items.

You can use a singular front matter key "category / tag" or a plural "categories / tags". If using the plural form but only providing a string, the categories/tags will be split via a space delimiter. Otherwise provide an array of values, like so:

```yaml
categories:
  - category 1
  - another category 2
tags:
  - blessed
  - super awesome
```

In addition to the built-in taxonomies, you can define your own taxonomies in the config. For example, if you were setting up a website all about music, you could create a "genre" taxonomy:

```yaml
# bridgetown.config.yml

taxonomies:
  genre:
    key: genres
    title: "Musical Genre"
    other_metadata: "can go here!"
```

Then use that front matter key in your resources:

```yaml
genres:
  - Jazz
  - Big Band
```

You can access taxonomies for resources in your templates as:

{%@ Documentation::Multilang do %}
```erb
Title: <%= site.taxonomy_types.genres.metadata.title %>

<% resource.taxonomies.genres.terms.each do |term| %>
  Term: <%= term.label %>
<% end %>
```
===
{% raw %}
```liquid
Title: {{ site.taxonomy_types.genres.metadata.title }}

{% for term in resource.taxonomies.genres.terms %}
  Term: {{ term.label }}
{% endfor %}
```
{% endraw %}
{% end %}

## Resource Relations

You can configure one-to-one, one-to-many, or many-to-many relations between resources in different collections. You can then add the necessary references via front matter or metadata from an API request and access those relations in your templates, plugins, and components.

For example, given a config of:

```yaml
collections:
  actors:
    output: true
    relations:
      has_many: movies
  movies:
    output: true
    relations:
      belongs_to:
        - actors
        - studio
  studios:
    output: true
    relations:
      has_many: movies
```

The following data accessors would be available:

* `actor.relations.movies`
* `movie.relations.actors`
* `movie.relations.studio`
* `studio.relations.movies`

The `belongs_to` type relations are where you add the resource references in front matter—Bridgetown will use a resource's slug to perform the search. `belongs_to` can support solo or multiple relations. For example:

```yaml
# _movies/_1982/blade-runner.md
name: Blade Runner
description: A blade runner must pursue and terminate four replicants who stole a ship in space, and have returned to Earth to find their creator.
year: 1982
actors:
  - harrison-ford # _actors/_h/harrison-ford.md
  - rutger-howard # _actors/_r/rutger-howard.md
  - sean-young # _actors/_s/sean-young.md
studio: warner-brothers # _studios/warner-brothers.md
```

Thus if you were building a layout for the movies collection, it might look something like this:

```erb
<h1><%= resource.data.name %> (<%= resource.data.year %>)</h1>
<h2><%= resource.data.description %></h2>

<p><strong>Starring:</strong></p>

<ul>
  <% resource.relations.actors.each do |actor| %>
    <li><%= link_to actor.name, actor %></li>
  <% end %>
</ul>

<p>Released by <%= link_to resource.relations.studio.name, resource.relations.studio %></p>
```

The three types of relations you can configure are:

* **belongs_to**: a single string or an array of strings which are the slugs of the resources you want to reference
* **has_one**: a single resource you want to reference will define the slug of the current resource in _its_ front matter
* **has_many**: multiple resources you want to reference will define the slug of the current resource in their front matter

The inflections between the various singular and plural relation names are handled by Bridgetown's inflector automatically. If you need to customize the inflector with words it doesn't specifically recognize, you can add additional rules in the [`config/initializers.rb`](/docs/configuration/initializers#inflector) file.

## External Content Sources

You can also load resources for your project, such as Markdown files and associated images, from folders outside of a Bridgetown site project. This is ideal for content authored using third-party applications such as Obsidian. [Read this documentation to learn more.](/docs/content/external-sources)

## Wikilinks

You can add support for `\[[wikilinks]]` style links within your Markdown content. This isn't enabled by default, so you'll need to update your `config/initializers.rb` file and add:

```ruby
init :wikilinks
```

By default, Bridgetown will search all of your resources and find the first matching title. So if you have a resource with `title: I am a Resource` in its front matter, you can write `\[[I am a Resource]]` to link to it.

You can also use a custom display title for your link, for example `\[[I am a Resource|here's a resource]]` would render "here's a resource" as the link text.

If you need to link to a specific section within a resource (aka anchor), use a `#` symbol: `\[[Another Page#the-best-section]]`. You may need to inspect the HTML of a resource to ensure you're linking to the correct anchor within the content.

If you'd like to opt-out any resource from being processed for wikilinks, add `bypass_wikilinks: true` to its front matter. To disable multiple resources at once, you can use [[Front Matter Defaults]].

{%@ Note do %}
  There is also a `wikilinkify` helper provided, if you need to to convert wikilinks to Markdown links in any arbitrary string. This logic is done automatically when using `markdownify` helper if wikilinks has been initialized for the project (regardless of the bypass mentioned above).
{% end %}

## Configuring Permalinks

Bridgetown uses permalink "templates" to determine the default permalink to use for resource destination URLs. You can override a resource permalink on a case-by-case basis by using the `permalink` front matter key. Otherwise, the permalink is determined as follows (unless you change the site config):

* For pages, the permalink matches the path of the file. So `src/_pages/i/am/a/page.md` will output to "/i/am/a/page/".
* For posts, the permalink is derived from the categories, date, and slug (aka filename, but you can change that with a `slug` front matter key).
* For all other collections, the permalink matches the path of the file along with a collection prefix. So `src/_movies/horror/alien.md` will output to `/movies/horror/alien/`
* In addition, if multiple site locales are configured, any content not in the "default" locale will be prefixed by the locale key. So a page offering both English and French variations would be output to `/page-information` and `/fr/page-information`.

Refer to our [permalinks documentation](/docs/content/permalinks) for further details on how to configure and custom generate permalinks.

## Slotted Content

When writing out your resource content and you're using a Ruby-based template language such as ERB, you can provide extra content in the form of "slots" which won't be included in the main body of the resource but will be available within layouts and partials. This is perfect for "out of band" content such as extra HTML for the `<head>` or info to display in a sidebar or footer. [Check out the docs here.](/docs/template-engines/erb-and-beyond#slotted-content)

## Ruby Front Matter and All-Ruby Templates

For advanced use cases where you wish to generate dynamic values for front matter variables, you can use Ruby Front Matter. [Read the documentation here.](/docs/front-matter#the-power-of-ruby-in-front-matter)

In addition, you can add all-Ruby page templates to your site besides the typical Markdown/Liquid/ERB options. Yes, you're reading that right: put `.rb` files directly in your `src` folder! As long as the final statement in your code returns a string or can be converted to a string via `to_s`, you're golden. Ruby templates are evaluated in a `Bridgetown::ERBView` context (even though they aren't actually ERB), so all the usual Ruby template helpers are available.

For example, if we were to convert the out-of-the-box `about.md` page to `about.rb`, it would look something like this:

```ruby
###ruby
front_matter do
  layout :page
  title "About Us"
end
###

output = Array("This is the basic Bridgetown site template. You can find out more info about customizing your Bridgetown site, as well as basic Bridgetown usage documentation at [bridgetownrb.com](https://bridgetownrb.com/)")

output << ""
output << "You can find the source code for Bridgetown at GitHub:"
output << "[bridgetownrb](https://github.com/bridgetownrb) /"
output << "[bridgetown](https://github.com/bridgetownrb/bridgetown)"

markdownify output.join("\n")
```

Now that obviously looks rather cumbersome and error-prone. Wouldn't it be great if there were a more—shall we say—_streamlined_ approach to pure Ruby templating? [Thankfully there is!](/docs/template-engines/erb-and-beyond#streamlined)

## Resource Extensions

This API allows you or a third-party gem to augment resources with new methods (both via the Resource Liquid drop as well as the standard Ruby base class). In addition, the `summary` method is now available for resources. By default the first line of content is returned, but any resource extension can provide a new way to summarize resources by adding `summary_extension_output`. Check out the [resource extension plugin page](/docs/plugins/resource-extensions) for more information.

## Upgrading Legacy Content to Use Resources

Prior to Bridgetown 1.0, a different content engine based on Jekyll was used which you may be familiar with if you have older Bridgetown sites in production or in progress.

* The most obvious differences are what you use in templates (Liquid or ERB). For example, instead of `site.posts` in Liquid or `site.posts.docs` in ERB, you'd use `collections.posts.resources` (in both Liquid and ERB). (`site.collection_name_here` syntax is no longer available.) Pages are just another collection now so you can iterate through them as well via `collections.pages.resources`.
* Front matter data is now accessed in Liquid through the `data` variable just like in ERB and skipping `data` is deprecated. Use {% raw %}`{{ post.data.description }}` instead of `{{ post.description }}`{% endraw %}.
* In addition, instead of referencing the current "page" through `page` (aka `page.data.title`), you can use `resource` instead: `resource.data.title`.
* Resources don't have a `url` variable. Your templates/plugins will need to reference either `relative_url` or `absolute_url`. Also, the site's `base_path` (if configured) is built into both values, so you won't need to prepend it manually.
* Permalink formats have changed somewhat, so please refer to the latest [permalink](/docs/content/permalinks) docs for how to use the new permalink styles and placeholders.
* Whereas the `id` of a document is the relative destination URL, the `id` of a resource is its origin id. You can define an id in front matter separately however, which would be available as `resource.data.id`.
* The paginator items are now accessed via `paginator.resources` instead of `paginator.documents`.
* Instead of `pagination:\n  enabled: true` in your front matter for a paginated page, you'll put the collection name instead. Also you can use the term `paginate` instead of `pagination`. So to paginate through posts, add `paginate:\n  collection: posts` to your front matter.
* Prototype pages no longer assume the `posts` collection by default. Make sure you add a `collection` key to the `prototype` front matter.
* Categories and tags are collated from all collections (even pages!), so if you used category/tag front matter manually before outside of posts, you may get a lot more site-wide category/tag data than expected.
* Since user-authored pages are no longer loaded as `Page` objects and everything formerly loaded as `Document` will now be a `Resource::Base`, plugins will need to be adapted accordingly. The `Page` class has been renamed to `GeneratedPage` to indicate it is only used for specialized content generated by plugins.
* With the legacy engine, any folder starting with an underscore within a collection would be skipped. With the resource engine, folders can start with underscores but they aren't included in the final permalink. (Files starting with an underscore are always skipped however.)
* The `YYYY-MM-DD-slug.ext` filename format will now work for any collection, not just posts.
* The `doc` method in builder plugins has been replaced with `add_resource`. See the [Resource Builder API](/docs/plugins/external-apis) docs for further details.
* The resource content engine doesn't provide a related/similar result set using LSI classification. So there's no direct replacement for the `related_posts` feature of the legacy engine. However, anyone can create a gem-based plugin using the new resource extension API which could restore this type of functionality.
