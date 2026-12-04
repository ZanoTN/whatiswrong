# 🛂 WhatIsWrong

WhatIsWrong is a web application designed to help users identify and troubleshoot issues with their applications and systems.
It provides a user-friendly interface for tracking problems by collecting error messages from various applications and grouping them in a single centralized location.

> Supported architectures: `amd64`, `arm64`

You can find a live demo of the application [here](https://whatiswrong-demo.zanotn.space/), with the following credentials:

- **Username**: `demo_user`
- **Password**: `demo_password`

## 🐳 Installation (Docker only)

The application requires Docker to be installed on your machine.
Why Docker? Because it simplifies the setup process and ensures that all dependencies are correctly configured.

How to install Docker:

- For Windows and Mac: Download and install Docker Desktop from [here](https://www.docker.com/products/docker-desktop).
- For Linux: Follow the instructions for your specific distribution from [here](https://docs.docker.com/engine/install/).

### Quick install

On Linux or macOS with Docker installed, run one of these and answer the questions (database, port, public address, auto update):

```bash
curl -fsSL https://raw.githubusercontent.com/ZanoTN/whatiswrong/main/install.sh | bash
# or
wget -qO- https://raw.githubusercontent.com/ZanoTN/whatiswrong/main/install.sh | bash
```

The script creates a `whatiswrong` directory with the `docker-compose.yml` and a `.env` (with a random database password), then starts the application.
For an unattended install, pass the answers as variables, e.g. `curl -fsSL .../install.sh | WIW_YES=1 WIW_DB=sqlite bash`: see the top of [install.sh](install.sh) for the full list.

Prefer to do it by hand? Read on.

### Choosing a the correct docker compose configuration

- **Postgres**:
  - App + DB: [docker-compose.postgres.app-db.yml](https://github.com/ZanoTN/whatiswrong/blob/main/docker_compose_configs/docker-compose.postgres.app-db.yml)
  - App only (existing PostgreSQL server): [docker-compose.postgres.app.yml](https://github.com/ZanoTN/whatiswrong/blob/main/docker_compose_configs/docker-compose.postgres.app.yml)

- **SQLite** (single container, the database is a file in the `storage` volume; good for small installations):
  - App: [docker-compose.sqlite.app.yml](https://github.com/ZanoTN/whatiswrong/blob/main/docker_compose_configs/docker-compose.sqlite.app.yml)

- **MySQL** (Not supported for now)

**Auto update (optional)**: every file contains a commented-out [Watchtower](https://github.com/nicholas-fedor/watchtower) service. Uncomment it together with the `labels` of the containers to update, and the app is updated every night at 23:00.

### Running the application

1. Open a terminal and navigate to the directory where the `docker-compose` file is located.
2. (Recommended) Copy [.env.example](docker_compose_configs/.env.example) to `.env` in the same directory and set at least `DB_PASSWORD` and `APP_HOST`. Every value has a default, so this step is optional.
3. Run the following command to start the application:

```bash
docker compose -f <your-chosen-docker-compose-file.yml> up -d
```

4. The application will be accessible at `http://localhost:8085` (or the `APP_PORT` you chose).

Notes:

- `SECRET_KEY_BASE` signs sessions and encrypts the backtrace and context of every message and the notification settings: without it they can no longer be read. Set it in `.env` (recommended, so backing up `.env` is enough); otherwise it is generated on first start and kept in the `secrets` volume: then do not delete that volume. To move an existing install to `.env`, copy the current key: `docker compose exec web cat /rails/secrets/secret_key_base`.
- The bundled PostgreSQL is pinned to a major version (`POSTGRES_VERSION`, default `18`): a new major cannot read the existing data, so upgrade it by hand (dump and restore).
- SQLite: back up by copying the `storage` volume while the app is stopped (`docker compose stop web`). There is no automatic migration between SQLite and PostgreSQL.
- The "App only" files connect to `host.docker.internal` (the machine running Docker) by default: set `DB_HOST` for another server.

### Environment variables

| Variable | Description |
| --- | --- |
| `APP_HOST` | Public address of the application, used for the links in notifications (Telegram, Discord, email). A URL like `https://errors.example.com` or a host like `192.168.1.10:8085` (without a scheme, `http` is used, or `https` when `force_ssl` is on). Without it, notifications are sent without the link (email) or fail (Telegram, Discord). |
| `DB_*` | Database connection (`DB_ADAPTER`, `DB_HOST`, `DB_PORT`, `DB_NAME`, `DB_USERNAME`, `DB_PASSWORD`). With `DB_ADAPTER=sqlite3` only `DB_PATH` is used (default `storage/production.sqlite3`). |
| `SECRET_KEY_BASE` | Optional, recommended in `.env` (generate it with `openssl rand -hex 64`). Without it, a key is generated on first start and stored in the `secrets` volume. Also encrypts message backtraces, contexts and notification settings: never change it once set. |
| `RAILS_MAX_THREADS` | Optional. Puma threads (default `6`), also the database pool size. |
| `RAILS_LOG_LEVEL` | Optional. Default `info`. |

Compose-only variables (in `.env`): `APP_PORT`, `WHATISWRONG_VERSION`, `POSTGRES_VERSION`, `TZ`. See [.env.example](docker_compose_configs/.env.example).

## 🤝 Contributing

Contributions are welcome! If you have any ideas for improvements or want to report a bug, please open an issue or submit a pull request.

### Start developing locally

1. Clone the repository.
2. Use VS Code Dev Containers to open the project in a containerized development environment.
3. Run migrations and start the application using "rails server" command.
4. (Optional) Some data can be created using the command `rails runner "DemoService.run"`.
