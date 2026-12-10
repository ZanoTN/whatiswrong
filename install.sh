#!/usr/bin/env bash
# WhatIsWrong installer.
#
#   curl -fsSL https://raw.githubusercontent.com/ZanoTN/whatiswrong/main/install.sh | bash
#   wget -qO- https://raw.githubusercontent.com/ZanoTN/whatiswrong/main/install.sh | bash
#
# Asks a few questions (or reads them from the environment), downloads the chosen
# docker compose file into a new directory, writes its .env and starts the app.
#
# Non-interactive install: set the answers and WIW_YES=1, e.g.
#   curl -fsSL .../install.sh | WIW_YES=1 WIW_DB=sqlite WIW_PORT=8085 bash
#
# Variables (all optional):
#   WIW_DIR          install directory              (default: ./whatiswrong)
#   WIW_DB           sqlite | postgres | external   (default: postgres)
#   WIW_PORT         host port                      (default: 8085)
#   WIW_APP_HOST     public address, for the links in notifications (default: http://<this machine's IP>:<port>)
#   WIW_AUTO_UPDATE  1 to enable the nightly Watchtower update (default: 0)
#   WIW_DB_HOST, WIW_DB_PORT, WIW_DB_NAME, WIW_DB_USERNAME, WIW_DB_PASSWORD   for WIW_DB=external
#   WIW_REF          git branch or tag to download the files from (default: main)
#   WIW_YES          1 to accept every default without asking

set -euo pipefail

# Everything runs inside main, so a partially downloaded script does nothing.
main() {
  REF="${WIW_REF:-main}"
  BASE_URL="${WIW_BASE_URL:-https://raw.githubusercontent.com/ZanoTN/whatiswrong/$REF/docker_compose_configs}"

  info "WhatIsWrong installer"

  check_requirements

  DIR=$(ask "Install directory" "${WIW_DIR:-./whatiswrong}")
  if [ -e "$DIR/docker-compose.yml" ]; then
    warn "WhatIsWrong is already installed in $DIR."
    warn "To update it: cd \"$DIR\" && $COMPOSE pull && $COMPOSE up -d"
    exit 1
  fi

  DB=$(ask_choice "Database: sqlite (single container, small installations), postgres (bundled PostgreSQL), external (your PostgreSQL server)" \
    "${WIW_DB:-postgres}" sqlite postgres external)
  PORT=$(ask "Port" "${WIW_PORT:-8085}")
  case "$PORT" in
    ''|*[!0-9]*) fail "Invalid port: $PORT" ;;
  esac
  APP_HOST=$(ask "Public address (used for the links in notifications)" "${WIW_APP_HOST:-http://$(local_ip):$PORT}")
  AUTO_UPDATE=$(ask_yes_no "Update automatically every night (Watchtower)" "${WIW_AUTO_UPDATE:-0}")

  case "$DB" in
    sqlite) COMPOSE_FILE="docker-compose.sqlite.app.yml" ;;
    postgres) COMPOSE_FILE="docker-compose.postgres.app-db.yml" ;;
    external) COMPOSE_FILE="docker-compose.postgres.app.yml" ;;
  esac

  if [ "$DB" = "external" ]; then
    DB_HOST=$(ask "PostgreSQL host (host.docker.internal = this machine)" "${WIW_DB_HOST:-host.docker.internal}")
    DB_PORT=$(ask "PostgreSQL port" "${WIW_DB_PORT:-5432}")
    DB_NAME=$(ask "Database name" "${WIW_DB_NAME:-whatiswrong_production}")
    DB_USERNAME=$(ask "Database user" "${WIW_DB_USERNAME:-postgres}")
    DB_PASSWORD=$(ask_secret "Database password" "${WIW_DB_PASSWORD:-}")
    case "$DB_PASSWORD" in
      *"'"*) fail "The password cannot contain a single quote (') in the .env file: change it or edit .env by hand." ;;
    esac
  else
    DB_NAME="whatiswrong_production"
    DB_USERNAME="whatiswrong"
    DB_PASSWORD=$(random_string 'A-Za-z0-9' 32)
  fi

  mkdir -p "$DIR"
  cd "$DIR"

  info "Downloading $COMPOSE_FILE..."
  download "$BASE_URL/$COMPOSE_FILE" docker-compose.yml
  if [ "$AUTO_UPDATE" = "1" ]; then
    enable_auto_update docker-compose.yml
  fi

  write_env

  info "Starting WhatIsWrong (the first start takes a minute)..."
  $COMPOSE pull
  $COMPOSE up -d

  echo
  info "Done! WhatIsWrong is installed in $(pwd)"
  echo "  Open:    $APP_HOST  (the first user to register becomes the admin)"
  echo "  Logs:    cd \"$(pwd)\" && $COMPOSE logs -f web"
  echo "  Update:  cd \"$(pwd)\" && $COMPOSE pull && $COMPOSE up -d"
  echo "  Stop:    cd \"$(pwd)\" && $COMPOSE down"
  echo "  Settings are in $(pwd)/.env: back it up, without its SECRET_KEY_BASE the encrypted data cannot be read."
}

check_requirements() {
  if command -v curl > /dev/null 2>&1; then
    DOWNLOADER="curl"
  elif command -v wget > /dev/null 2>&1; then
    DOWNLOADER="wget"
  else
    fail "curl or wget is required."
  fi

  command -v docker > /dev/null 2>&1 || fail "Docker is required: https://docs.docker.com/engine/install/"

  if docker compose version > /dev/null 2>&1; then
    COMPOSE="docker compose"
  elif command -v docker-compose > /dev/null 2>&1; then
    COMPOSE="docker-compose"
  else
    fail "Docker Compose is required: https://docs.docker.com/compose/install/"
  fi

  docker info > /dev/null 2>&1 || fail "Cannot talk to Docker: is it running? Otherwise run the installer with sudo, or add your user to the docker group."
}

download() {
  local url="$1" dest="$2"
  if [ "$DOWNLOADER" = "curl" ]; then
    curl -fsSL "$url" -o "$dest" || fail "Download failed: $url"
  else
    wget -q "$url" -O "$dest" || fail "Download failed: $url"
  fi
}

# Uncomment the Watchtower service and the watchtower labels of the compose file
enable_auto_update() {
  local file="$1" tmp
  tmp=$(mktemp)
  sed -E \
    -e '/^ *# labels:/,/watchtower\.enable=true/ s/^( *)# /\1/' \
    -e '/^ *# watchtower:/,/^$/ s/^( *)# /\1/' \
    "$file" > "$tmp"
  cat "$tmp" > "$file"
  rm -f "$tmp"
}

write_env() {
  (
    umask 077
    {
      echo "# WhatIsWrong settings, written by install.sh. Apply changes with: $COMPOSE up -d"
      echo "APP_PORT=$PORT"
      echo "APP_HOST=$APP_HOST"
      echo "SECRET_KEY_BASE=$(random_string 'a-f0-9' 128)"
      if [ "$DB" != "sqlite" ]; then
        echo "DB_NAME=$DB_NAME"
        echo "DB_USERNAME=$DB_USERNAME"
        echo "DB_PASSWORD='$DB_PASSWORD'"
      fi
      if [ "$DB" = "external" ]; then
        echo "DB_HOST=$DB_HOST"
        echo "DB_PORT=$DB_PORT"
      fi
      if [ "$AUTO_UPDATE" = "1" ]; then
        echo "TZ=$(local_timezone)"
      fi
    } > .env
  )
}

# --- Questions: read from the terminal even when the script comes from a pipe ---

can_ask() {
  [ "${WIW_YES:-0}" != "1" ] && { : < /dev/tty; } 2> /dev/null
}

ask() {
  local question="$1" default="$2" answer=""
  if can_ask; then
    read -r -p "$question [$default]: " answer < /dev/tty
  fi
  echo "${answer:-$default}"
}

ask_secret() {
  local question="$1" default="$2" answer=""
  if can_ask; then
    read -r -s -p "$question: " answer < /dev/tty
    echo > /dev/tty
  fi
  echo "${answer:-$default}"
}

ask_choice() {
  local question="$1" default="$2" answer
  shift 2
  while true; do
    answer=$(ask "$question" "$default")
    for choice in "$@"; do
      [ "$answer" = "$choice" ] && { echo "$answer"; return; }
    done
    can_ask || fail "Invalid value: $answer (expected: $*)"
    warn "Choose one of: $*"
  done
}

ask_yes_no() {
  local question="$1" default="$2" answer
  [ "$default" = "1" ] && default="y" || default="n"
  answer=$(ask "$question (y/n)" "$default")
  case "$answer" in
    y|Y|yes|s|S|si|1) echo 1 ;;
    *) echo 0 ;;
  esac
}

# --- Helpers ---

# random_string <characters> <length>
random_string() {
  LC_ALL=C tr -dc "$1" < /dev/urandom | head -c "$2" || true
}

local_ip() {
  local ip=""
  if command -v hostname > /dev/null 2>&1; then
    ip=$(hostname -I 2> /dev/null | awk '{print $1}') || true
  fi
  echo "${ip:-localhost}"
}

local_timezone() {
  local tz=""
  if [ -f /etc/timezone ]; then
    tz=$(cat /etc/timezone)
  elif [ -L /etc/localtime ]; then
    tz=$(readlink /etc/localtime | sed 's|.*/zoneinfo/||')
  fi
  echo "${tz:-UTC}"
}

info() { printf '\033[1;32m==>\033[0m %s\n' "$*" >&2; }
warn() { printf '\033[1;33m==>\033[0m %s\n' "$*" >&2; }
fail() { printf '\033[1;31mError:\033[0m %s\n' "$*" >&2; exit 1; }

main "$@"
