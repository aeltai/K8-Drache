#!/usr/bin/env bash
set -euo pipefail

# Launcher runs UEPrereqSetup_x64 which crashes under Wine — use Shipping exe directly.
GAME_EXE="${GAME_EXE:-DracheIsolationRemastered-Win64-Shipping.exe}"
WINE_BIN="${WINE_BIN:-wine}"

ensure_wine_prefix() {
    if [[ ! -w "${WINEPREFIX}" ]]; then
        sudo chown -R "$(id -u):$(id -g)" "${WINEPREFIX}" 2>/dev/null || true
    fi

    if [[ ! -d "${WINEPREFIX}/drive_c" ]]; then
        echo "==> Creating Wine prefix at ${WINEPREFIX}"
        ${WINE_BIN} wineboot --init
        wineserver -w
    fi
}

install_runtime_deps() {
    if [[ ! -w "${WINEPREFIX}" ]]; then
        echo "ERROR: Cannot write to ${WINEPREFIX}" >&2
        exit 1
    fi

    if [[ ! -f "${WINEPREFIX}/.drache-deps-installed" ]]; then
        echo "==> Installing Wine runtime dependencies"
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
    found="$(find /game -iname "${GAME_EXE}" -print -quit 2>/dev/null || true)"
    if [[ -n "${found}" ]]; then
        echo "${found}"
        return 0
    fi

    return 1
}

find_game_root() {
    local exe_path="$1"
    local dir
    dir="$(dirname "${exe_path}")"
    while [[ "${dir}" != "/" && "${dir}" != "/game" ]]; do
        if [[ -d "${dir}/Engine" || -f "${dir}/DracheIsolationRemastered.exe" ]]; then
            echo "${dir}"
            return 0
        fi
        dir="$(dirname "${dir}")"
    done
    dirname "${exe_path}"
}

cmd="${1:-play}"
shift || true

case "${cmd}" in
    shell)
        exec bash "$@"
        ;;
    setup)
        # shellcheck source=/dev/null
        source /usr/local/bin/k8s-display.sh
        find "${WINEPREFIX}" -mindepth 1 -maxdepth 1 -exec rm -rf {} +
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

        game_root="$(find_game_root "${game_path}")"
        echo "==> Launching: ${game_path}"
        echo "==> Working directory: ${game_root}"
        cd "${game_root}"
        exec ${WINE_BIN} "${game_path}" "$@"
        ;;
    *)
        echo "Usage: entrypoint.sh {play|k8s-play|setup|shell}" >&2
        exit 1
        ;;
esac
