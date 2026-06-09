#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
GAME_DIR="${GAME_DIR:-${ROOT_DIR}/game}"
COMPOSE_FILE="${ROOT_DIR}/compose.yaml"
IMAGE_NAME="k8-drache:latest"

usage() {
    cat <<'EOF'
Drache Isolation Remastered — Linux container launcher

Usage:
  ./run.sh build          Build the Wine container image
  ./run.sh setup          Initialize Wine prefix + install dependencies
  ./run.sh play           Launch the game (opens noVNC at http://127.0.0.1:6080/vnc.html)
  ./run.sh up             Start via docker compose in the background
  ./run.sh shell          Open a shell inside the container

Before first play:
  1. Download DracheIsolationRemastered.rar from itch.io
  2. Extract it into ./game so ./game/DracheIsolationRemastered.exe exists

Environment overrides:
  GAME_DIR=/path/to/extracted/game ./run.sh play
EOF
}

require_linux_host() {
    if [[ "$(uname -s)" != "Linux" ]]; then
        echo "WARNING: This launcher is intended for a Linux host with X11/Wayland + PulseAudio/PipeWire."
        echo "You can still build the image, but graphics/audio passthrough may not work from macOS."
    fi
}

require_game_files() {
    if ! find "${GAME_DIR}" -iname "DracheIsolationRemastered-Win64-Shipping.exe" -print -quit 2>/dev/null | grep -q .; then
        echo "ERROR: Missing game executable."
        echo "Expected: DracheIsolationRemastered-Win64-Shipping.exe under ${GAME_DIR}/"
        echo
        echo "Download from:"
        echo "  https://zyrox1510.itch.io/drache-isolation-remastered"
        echo
        echo "Then extract the .rar into: ${GAME_DIR}"
        exit 1
    fi
}

allow_x11() {
    if command -v xhost >/dev/null 2>&1; then
        xhost +local: >/dev/null 2>&1 || true
    fi
}

export_runtime_env() {
    export HOST_UID="$(id -u)"
    export HOST_GID="$(id -g)"
    if [[ "$(uname -s)" == "Linux" && -d "/run/user/${HOST_UID}" ]]; then
        export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/${HOST_UID}}"
    else
        export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/tmp/xdg-runtime-${HOST_UID}}"
        mkdir -p "${XDG_RUNTIME_DIR}"
    fi
    export DISPLAY="${DISPLAY:-:0}"
    export XAUTHORITY="${XAUTHORITY:-${HOME}/.Xauthority}"
    export GAME_DIR="${GAME_DIR:-${ROOT_DIR}/game}"
}

compose() {
    export_runtime_env
    if command -v docker >/dev/null 2>&1 && docker compose version >/dev/null 2>&1; then
        docker compose -f "${COMPOSE_FILE}" "$@"
    elif command -v podman >/dev/null 2>&1 && podman compose version >/dev/null 2>&1; then
        podman compose -f "${COMPOSE_FILE}" "$@"
    else
        echo "ERROR: Install Docker Compose or Podman Compose." >&2
        exit 1
    fi
}

cmd="${1:-}"
shift || true

case "${cmd}" in
    build)
        require_linux_host
        compose build
        ;;
    setup)
        compose run --rm drache setup
        ;;
    play|up)
        require_game_files
        if [[ "${cmd}" == "up" ]]; then
            compose up --build -d
            echo "==> noVNC: http://127.0.0.1:${NOVNC_PORT:-6080}/vnc.html"
        else
            compose up --build
        fi
        ;;
    shell)
        require_linux_host
        allow_x11
        compose run --rm drache shell
        ;;
    ""|help|-h|--help)
        usage
        ;;
    *)
        echo "Unknown command: ${cmd}" >&2
        usage
        exit 1
        ;;
esac
