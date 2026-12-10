# 🛂 WhatIsWrong

WhatIsWrong collects the error messages of all your applications and keeps them in one place.
Each application sends its errors with a single HTTP request; WhatIsWrong stores them, shows them in a web interface and notifies you on the channels you choose.

> Supported architectures: `amd64`, `arm64`

You can find a live demo of the application [here](https://whatiswrong-demo.zanotn.space/), with the following credentials:

- **Username**: `demo_user`
- **Password**: `demo_password`

## ✨ Features

- **One place for every error**: register an application, get its API key, and send `error`, `warning` and `info` messages with a backtrace and a context (plain text or JSON).
- **Message list** with text search and filters by application, level and read state, unread messages per user, syntax-highlighted backtrace and context, and automatic refresh every minute.
- **Notifications** on Telegram, Discord, Slack, email (SMTP) and webhook, per application and per level, with a test button and a log of every delivery (kept for 30 days).
- **Grouping of repeated errors**: the same error is notified at most once every 5 minutes, then a summary reports how many times it happened.
- **Privacy**: backtraces, contexts and notification settings are encrypted in the database; the values of sensitive keys in the context (passwords, tokens, ...) are shown as `[FILTERED]`.
- **Multi-user**: the first user becomes the administrator and creates the other users. All users share the same data; language and theme (light/dark) are per user.
- **11 languages**: English, Chinese (Simplified), Hindi, Spanish, French, Arabic, Bengali, Portuguese, Russian, Urdu, Italian.
- **Built-in API docs** with ready-to-use examples, also available as Markdown for coding assistants (`/docs/api.md`).

## 🐳 Installation (Docker only)

The application requires Docker to be installed on your machine:

- Windows and Mac: install [Docker Desktop](https://www.docker.com/products/docker-desktop).
- Linux: follow the instructions for your distribution [here](https://docs.docker.com/engine/install/).

### Quick install

On Linux or macOS with Docker installed, run one of these and answer the questions (database, port, public address, auto update):

```bash
curl -fsSL https://raw.githubusercontent.com/ZanoTN/whatiswrong/main/install.sh | bash
# or
wget -qO- https://raw.githubusercontent.com/ZanoTN/whatiswrong/main/install.sh | bash
```

The script creates a `whatiswrong` directory with the `docker-compose.yml` and a `.env` (with a random database password and `SECRET_KEY_BASE`), then starts the application.
For an unattended install, pass the answers as variables, e.g. `curl -fsSL .../install.sh | WIW_YES=1 WIW_DB=sqlite bash`: see the top of [install.sh](install.sh) for the full list.

Prefer to do it by hand? Read on.

### Choosing the Docker Compose file

- **PostgreSQL**:
  - App + DB: [docker-compose.postgres.app-db.yml](docker_compose_configs/docker-compose.postgres.app-db.yml)
  - App only (existing PostgreSQL server): [docker-compose.postgres.app.yml](docker_compose_configs/docker-compose.postgres.app.yml)
- **SQLite** (single container, the database is a file in the `storage` volume; good for small installations):
  - App: [docker-compose.sqlite.app.yml](docker_compose_configs/docker-compose.sqlite.app.yml)
- **MySQL**: not supported.

**Auto update (optional)**: every file contains a commented-out [Watchtower](https://github.com/nicholas-fedor/watchtower) service. Uncomment it together with the `labels` of the containers to update, and the app is updated every night at 23:00.

### Running the application

1. Put the chosen `docker-compose` file in a directory and open a terminal there.
2. Copy [.env.example](docker_compose_configs/.env.example) to `.env` in the same directory and set `SECRET_KEY_BASE` (required, generate it with `openssl rand -hex 64`). Also set `DB_PASSWORD` and `APP_HOST`: they have defaults, but you should change them.
3. Start the application:

   ```bash
   docker compose -f <your-chosen-docker-compose-file.yml> up -d
   ```

4. Open `http://localhost:8085` (or the `APP_PORT` you chose) and create the first user: it becomes the administrator. Registration is open only until this first user exists, so do it right after the first start.

On every start the container creates or migrates the database, then starts the web server and the background jobs in a single process.

### Notes

- `SECRET_KEY_BASE` signs sessions and encrypts the backtrace and context of every message and the notification settings. It lives only in `.env`: back up that file and never change the key, otherwise that data can no longer be read.
- The application serves plain HTTP. To expose it on the internet, put it behind a reverse proxy with HTTPS (e.g. Caddy, Traefik, nginx).
- The bundled PostgreSQL is pinned to a major version (`POSTGRES_VERSION`, default `18`): a new major cannot read the existing data, so upgrade it by hand (dump and restore).
- SQLite: back up by copying the `storage` volume while the app is stopped (`docker compose stop web`). There is no automatic migration between SQLite and PostgreSQL.
- The "App only" files connect to `host.docker.internal` (the machine running Docker) by default: set `DB_HOST` for another server.

### Environment variables

| Variable | Description |
| --- | --- |
| `SECRET_KEY_BASE` | Required (generate it with `openssl rand -hex 64`). Signs sessions and encrypts message backtraces, contexts and notification settings: never change it once set. |
| `APP_HOST` | Public address of the application, used for the links in notifications (Telegram, Discord, Slack, webhook, email). A URL like `https://errors.example.com` or a host like `192.168.1.10:8085` (without a scheme, `http` is used). Without it, notifications are sent without the link (email) or fail (Telegram, Discord, Slack, webhook). |
| `DB_*` | Database connection (`DB_ADAPTER`, `DB_HOST`, `DB_PORT`, `DB_NAME`, `DB_USERNAME`, `DB_PASSWORD`). With `DB_ADAPTER=sqlite3` only `DB_PATH` is used (default `storage/production.sqlite3`). |
| `RAILS_MAX_THREADS` | Optional. Puma threads (default `6`), also the database pool size. |
| `RAILS_LOG_LEVEL` | Optional. Default `info`. |

Compose-only variables (in `.env`): `APP_PORT`, `WHATISWRONG_VERSION`, `POSTGRES_VERSION`, `TZ`. See [.env.example](docker_compose_configs/.env.example).

## 📨 Sending errors

1. In WhatIsWrong, open **Applications**, create one and copy its API key.
2. Send each error with a `PUT` request to `/api/v1/message`:

```bash
curl -X PUT https://errors.example.com/api/v1/message \
  -H "Content-Type: application/json" \
  -d '{
    "key": "YOUR_API_KEY",
    "level": "error",
    "message": "Undefined method foo for nil",
    "backtrace": ["app/models/user.rb:12", "app/controllers/users_controller.rb:8"],
    "context": { "url": "/users/1", "user_id": 42 },
    "occurred_at": "2026-12-10T16:12:24+00:00"
  }'
```

| Field | Required | Description |
| --- | --- | --- |
| `key` | yes | API key of the application. Keep it out of source control. |
| `level` | yes | `error`, `warning` or `info`. |
| `message` | yes | Short description of the problem. |
| `backtrace` | no | Plain text or JSON. |
| `context` | no | Plain text or JSON (URL, user id, job name, ...). Never include secrets. |
| `occurred_at` | no | ISO 8601 time. Defaults to the time of arrival. |

Responses: `201` saved, `400` missing or invalid `level`/`message`, `401` missing or invalid API key, `422` not saved.

The full documentation, with examples for several languages, is in the application under **API docs** (`/docs/api`). The Markdown version (`/docs/api.md`) is public: give its URL to a coding assistant to integrate WhatIsWrong into a project.

## 🤝 Contributing

Contributions are welcome! If you have any ideas for improvements or want to report a bug, please open an issue or submit a pull request.

### Start developing locally

1. Clone the repository and open it in VS Code with Dev Containers.
2. Prepare the database and start the development server:

   ```bash
   bin/rails db:prepare
   bin/dev
   ```

3. (Optional) Create demo data with `bin/rails runner "DemoService.run"`. It deletes all existing data.
4. Before opening a pull request, run the local CI pipeline (lint, security scans, tests): `bin/ci`.

Stack: Ruby on Rails 8.1, PostgreSQL or SQLite, Hotwire (Turbo + Stimulus), Solid Queue.
