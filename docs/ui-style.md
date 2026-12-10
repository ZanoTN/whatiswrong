# UI style guide

Custom CSS only, no framework: everything is in `app/assets/stylesheets/application.css`.
Compact, readable, light and dark theme, color only where it means something, no animations.

## Tokens

All sizes and colors are CSS variables at the top of `application.css`. Change the look there, not in the rules.

| Variable | Use |
| --- | --- |
| `--font`, `--font-mono`, `--font-size`, `--line-height` | Type |
| `--radius` | Corner radius of cards, buttons, inputs (3px) |
| `--space` | Card padding and gap between blocks |
| `--space-row` | Vertical padding of rows, cells, card headers |
| `--control-h` | Height of buttons and inputs |
| `--sidebar-w`, `--content-w`, `--narrow-w` | Layout widths |
| `--bg`, `--surface`, `--surface-2`, `--border`, `--text`, `--muted` | Neutral palette |
| `--accent`, `--on-accent` | Primary actions, links, current page |
| `--sidebar-*` | Sidebar colors (default: same as the page) |
| `--color-error\|warning\|info\|success` and `-bg` | Semantic colors: badges, alerts, danger zone |
| `--code-keyword\|string\|number\|name\|key\|comment` | Syntax highlighting in `pre.code` |

Theme: `data-theme="light|dark"` on `<html>` (from the saved setting). Dark values override the light ones in `[data-theme="dark"]`.

## Layout

- `layouts/application`: sidebar (`layouts/_navbar`) + `main.page`. Logged-out pages (login, registration) use `main.auth`.
- Sidebar: brand (links to the dashboard), Messages, Applications, Notification channels, Users (admins only); user menu at the bottom is a native `<details class="user-menu">` with a `.dropdown` (settings, API docs, feedback, logout).
- Mobile (< 768px): the sidebar becomes a sticky top bar with the brand and a `.nav-toggle` button (`navbar` Stimulus controller, unread badge included); the button shows `.sidebar-menu` stacked below, with the user menu opening inline. New nav links go inside `.sidebar-menu`.
- Every page starts with the breadcrumb and the page header:

```erb
<% content_for :page_class, "narrow" %> <%# settings/edit pages only %>
<%= render "layouts/breadcrumb", items: [ [ App.model_name.human(count: :many), apps_path ], @app.name ] %>

<div class="page-header">
  <h1><%= @app.name %></h1>
  <%= link_to t("custom.app.new_app"), new_app_path, class: "btn primary" %>
</div>
```

- More than one button in the page header: wrap them in `<div class="actions">` (secondary `btn` first, `btn primary` last).
- Flash messages are rendered by the layout (`layouts/_flash`) as `.alert` at the top of the page.

## Card

Everything (lists and forms) lives in a `.card`.

```erb
<section class="card">
  <div class="card-header"><h2>Title</h2> <%# optional actions on the right %></div>
  <div class="card-body">...</div>          <%# grid with gap: fields, text %>
  <div class="card-row">...</div>           <%# list rows: text left, button right %>
  <div class="card-footer">...</div>        <%# buttons, right aligned %>
</section>
```

Other parts: `.card-toolbar` (filters bar), `.card-empty` (empty state), `.card.danger` (danger zone), `.cards` (responsive grid of cards).

## List pages

Card with filters in a `.card-toolbar` form, then the Turbo Frame with header (count + list actions), table and pagination in the footer.
Filters apply immediately (`auto-submit` controller) and reload only the frame; links inside the frame to other pages need `data-turbo-frame="_top"`.
List pages and the dashboard start with `<% content_for :auto_refresh, "true" %>`: the page reloads silently every minute (Turbo morph refresh, scroll kept, `auto-refresh` controller), skipped while the tab is hidden, a modal or the mobile menu is open, or a text field has focus. Do not use it on edit pages or pages with client-side state; a controller that builds its own DOM (e.g. `root-graph`) must cancel `turbo:before-morph-element` and update itself.

```erb
<section class="card">
  <%= search_form_for @search, html: { class: "card-toolbar", data: { controller: "auto-submit", turbo_frame: "apps_list", turbo_action: "advance" } } do |f| %>
    <div class="search"><%= icon(:search, size: 14) %><%= f.search_field :name_i_cont, class: "input", data: { action: "input->auto-submit#debounced" } %></div>
  <% end %>

  <%= turbo_frame_tag "apps_list", data: { turbo_action: "advance" } do %>
    <div class="card-header"><h2><%= t("custom.app.count", count: @apps.total_count) %></h2></div>
    <div class="table-wrap"><table class="table">...</table></div>
    <% if @apps.total_pages > 1 %><div class="card-footer"><%= paginate @apps %></div><% end %>
  <% end %>
</section>
```

Table cells: `.grow` (takes the free width, truncates), `.shrink` (fits content), `.right`, `.center`, `.hide-mobile`. Every table goes inside `.table-wrap`, dashboard ones included. Unread rows: `tr.unread`.

## Forms

Each form in its own card with its save button in the footer. Irreversible actions last, in a `.card.danger`.

```erb
<div class="field">
  <%= form.label :name %>
  <%= form.text_field :name, class: "input", aria: { invalid: (@app.errors[:name].any? || nil) } %>
  <p class="help">Hint</p>
</div>
```

`.field` is max 420px wide; `.field.wide` fills the card. Checkbox: `<label class="check">`; a group of checkboxes: `<fieldset class="field">` with a `<legend>` and the checks inside `.checks`. Errors: `render "layouts/form_errors", model:`.
Radio groups shown as buttons (and period links): `.segmented` (scrolls horizontally when it does not fit; `.segmented.wrap` wraps onto more lines instead, as separate buttons).
Long text to preview at the bottom of a card (e.g. a prompt to copy): `<details class="disclosure">` with a `<summary>` and a `<pre>`.
Tabs (e.g. code examples per language): one card, a `.segmented` radio strip in a `.card-toolbar`, panels marked `data-tabs-target="panel"` (all but the first `hidden`), radios with `data-action="change->tabs#select"` and the panel index as value. A copy button in the header with the `clipboard` controller copies the visible panel.

## Buttons and badges

- Buttons: `btn primary` (main action), `btn` (secondary), `btn ghost` (cancel), `btn danger` (danger zone), `btn danger solid` (confirm destructive). Small: `sm`.
- Badges: `badge` plus `error | warning | info | success`. Message level: `level_class(message)`.
- Icons: `icon(:name)` helper (`ApplicationHelper::ICONS`).

## Code blocks

Highlighted on the server (no JavaScript, no CDN) by `CodeHelper`, inside a `pre.code`; colors come from the `--code-*` tokens.

```erb
<pre class="code"><code><%= highlight_code(code, :ruby) %></code></pre>   <%# any Rouge language: ruby, javascript, bash, cpp, json... %>
<pre class="code"><code><%= highlight_json(@message.filtered_context) %></code></pre>  <%# pretty-printed if it is JSON, as is otherwise %>
<pre class="code"><code><%= highlight_backtrace(@message.backtrace) %></code></pre>
```

Backtraces: one frame per line (text or JSON array), file name and line number in evidence, method colored, frames from gems/stdlib/`node_modules` muted.

Right-to-left (`ar`, `ur`): use logical CSS properties (`margin-inline-start`, `text-align: start`, ...), never left/right. `code` and `pre` stay left-to-right.

## Modals

Only for short forms and confirmations. Confirmations always render `layouts/confirm_dialog` (`danger: false` for non-destructive actions). Small modals (`.modal.small`, confirmations) are centered vertically; form modals sit near the top.

```erb
<%= turbo_frame_tag "modal" do %>
  <div class="modal" data-controller="modal">
    <div class="modal-backdrop" data-action="click->modal#close"></div>
    <section class="card" role="dialog" aria-modal="true">
      <div class="card-header"><h2>Title</h2></div>
      <%= form_with ... do |form| %>
        <div class="card-body">...</div>
        <div class="card-footer">
          <button type="button" class="btn ghost" data-action="modal#close">Cancel</button>
          <%# destructive: btn danger %>
          <%= form.button "Save", class: "btn primary" %>
        </div>
      <% end %>
    </section>
  </div>
<% end %>
```

Footer order: Cancel (left), destructive, primary last.
