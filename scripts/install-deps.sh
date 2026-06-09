#!/usr/bin/env bash
set -euo pipefail

# Core DirectX / runtime components commonly required by indie Windows games.
export WINEDLLOVERRIDES="winemenubuilder.exe=d"

export WINE="wine64"

# Use wined3d (builtin) in containers without Vulkan/GPU. Skip VC++ installer (crashes under Wine).
winetricks -q d3dcompiler_47 || true
winetricks -q corefonts || true

wineserver -w
