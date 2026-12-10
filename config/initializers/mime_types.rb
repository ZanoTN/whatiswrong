# Markdown (e.g. docs/api.md), rendered from *.md.erb templates without HTML escaping
Mime::Type.register "text/markdown", :md
ActionView::Template::Handlers::ERB.escape_ignore_list += [ "text/markdown" ]
