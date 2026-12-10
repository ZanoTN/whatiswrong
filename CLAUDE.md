# CLAUDE.md

## Project

WhatIsWrong: a Rails 8.1 app that collects error messages from multiple applications and centralizes them in one place.

- Stack: Ruby on Rails 8.1, PostgreSQL, Hotwire (Turbo + Stimulus), importmap, Propshaft.
- Auth: Rails built-in authentication (no Devise). `Authentication` concern (`app/controllers/concerns/authentication.rb`) requires login everywhere; use `allow_unauthenticated_access` to opt out, `Current.user` for the logged-in user. Login by `username` + `has_secure_password`. Multi-user, all users share the same data. Only the first user can register (`RegistrationsController`) and becomes admin (`users.admin`); admins create the other users (`UsersController`). Guard admin-only actions with `before_action :require_admin`. Language and theme are per user (`users.language`/`theme`, `Setting` holds the defaults); message read state is per user (`message_reads`, `Message.unread_by(user)`).
- Pagination: Kaminari.
- Jobs: Solid Queue, always run inside Puma in production (`plugin :solid_queue` in `config/puma/production.rb`). Tables live in the main DB.
- Recurring tasks: `config/recurring.yml` (Solid Queue scheduler). Do not use `whenever`, cron or `delayed_job`.
- Dates and times: format them only with the `ApplicationHelper` helpers (`format_date`, `format_time`, `format_datetime`, `time_ago`, `time_ago_tag`), never with `strftime` or `time_ago_in_words` in views and services. Machine formats (API, `datetime` attributes) stay ISO 8601.
- Service objects live in `app/services/` (notifications in `app/services/notifications_service/`).
- External API that receives messages: `app/controllers/external_api_controller.rb`.
- i18n: `en`, `zh-CN`, `hi`, `es`, `fr`, `ar`, `bn`, `pt`, `ru`, `ur`, `it` in `config/locales/`. Always add new keys in all languages. `ar` and `ur` are right-to-left.
- Deploy is Docker only: `Dockerfile`, `docker_compose_configs/`, single process: `bin/docker-entrypoint` prepares the DB and then `exec`s Puma (with Solid Queue) using `config/puma/production.rb` (2-6 threads, single process).
- The application version is set in the seeds (`db/seeds.rb`).

## Commands

```bash
bin/dev                 # start development server
bin/rails test          # run tests (sign in with `sign_in_as users(:admin)`)
bin/rubocop             # lint
bin/brakeman            # security scan
bin/ci                  # run the local CI pipeline
```

## Using agents

Use subagents (the `Agent` tool) for tasks that warrant them, so Claude Code can pick the most suitable model for each job:

- Code search or exploration across many files: `Explore` agent.
- Planning non-trivial changes: `Plan` agent.
- Multi-step tasks or uncertain searches: `general-purpose` agent.
- Diff or branch review: a dedicated reviewer agent.

Do not force a model in the call (`model`) unless needed: let the agent definition choose it. For small, already-located changes, work directly without agents.

## Conventions

- Follow Rails Omakase style (rubocop-rails-omakase).
- Write only the code that is strictly necessary.
- Use the standard Rails way (built-in conventions and features) before custom solutions.
- Keep code readable.
- Short, descriptive commit messages in English.
- Never commit secrets (`config/master.key`, `.env`).

## UI conventions

Full guide with snippets: [`docs/ui-style.md`](docs/ui-style.md). Read it before creating or restyling a page, and update it when a pattern changes.

Key rules:

- CSS: custom only, no framework: `app/assets/stylesheets/application.css`. Change the look through the tokens (CSS variables) at its top; reuse the existing classes (`.card`, `.btn`, `.field`, `.input`, `.table`, `.badge`, `.segmented`) before adding new ones. Theme via `data-theme` on `<html>` (`light`/`dark`). No animations.
- Layout: sidebar (Messages, Applications, Notification channels, Users for admins, user menu at the bottom). Every page starts with `layouts/breadcrumb` and a `.page-header`.
- Everything inside cards. List pages: filters in a `.card-toolbar`, then the list's Turbo Frame (header with count and actions, table, pagination in the footer); filters apply immediately (`auto-submit` controller) and reload only the frame; links inside that frame to other pages need `data-turbo-frame="_top"`.
- Settings/edit pages (`content_for :page_class, "narrow"`): one card per form, title in the card header, save button in the card footer; irreversible actions last, in a `.card.danger`.
- Modals only for short forms and confirmations. Confirmations always render `layouts/confirm_dialog` (`danger: false` for non-destructive actions). Modal footer order: Cancel (`btn ghost`), destructive (`btn danger`), primary last (`btn primary`).
- Buttons: primary `btn primary`, cancel `btn ghost`, destructive `btn danger`, small `sm`. Colors only where they carry meaning (levels, primary action, errors).
