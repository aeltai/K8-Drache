#!/usr/bin/env bash
set -euo pipefail

GAME_EXE="${GAME_EXE:-DracheIsolationRemastered.exe}"
WINE_BIN="${WINE_BIN:-wine}"

ensure_wine_prefix() {
    if [[ ! -d "${WINEPREFIX}/drive_c" ]]; then
        echo "==> Creating Wine prefix at ${WINEPREFIX}"
        wineboot --init
        wineserver -w
    fi
}

install_runtime_deps() {
    if [[ ! -f "${WINEPREFIX}/.drache-deps-installed" ]]; then
        echo "==> Installing Wine runtime dependencies (first run only)"
        /usr/local/bin/install-deps.sh
        touch "${WINEPREFIX}/.drache-deps-installed"
    fi
}

find_game_exe() {
    if [[ -f "/game/${GAME_EXE}" ]]; then
        echo "/game/${GAME_EXE}"
        return 0
    fi

    local found
    found="$(find /game -maxdepth 3 -iname "${GAME_EXE}" -print -quit || true)"
    if [[ -n "${found}" ]]; then
        echo "${found}"
        return 0
    fi

    return 1
}

cmd="${1:-play}"
shift || true

case "${cmd}" in
    shell)
        exec bash "$@"
        ;;
    setup)
        ensure_wine_prefix
        install_runtime_deps
        echo "==> Setup complete."
        ;;
    play|k8s-play)
        if [[ "${cmd}" == "k8s-play" ]]; then
            # shellcheck source=/dev/null
            source /usr/local/bin/k8s-display.sh
        fi

        ensure_wine_prefix
        install_runtime_deps

        if ! game_path="$(find_game_exe)"; then
            echo "ERROR: Could not find ${GAME_EXE} under /game" >&2
            echo "Copy the extracted game into the game PVC at /game" >&2
            exit 1
        fi

        echo "==> Launching: ${game_path}"
        cd "$(dirname "${game_path}")"
        exec ${WINE_BIN} "./$(basename "${game_path}")" "$@"
        ;;
    *)
        echo "Usage: entrypoint.sh {play|k8s-play|setup|shell}" >&2
        exit 1
        ;;
esac
