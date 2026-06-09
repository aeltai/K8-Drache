#!/usr/bin/env bash
set -euo pipefail

# Core DirectX / runtime components commonly required by indie Windows games.
export WINEDLLOVERRIDES="winemenubuilder.exe=d"

winetricks -q \
    dxvk \
    vcrun2019 \
    dotnet48 \
    d3dcompiler_47 \
    xact \
    xinput1_3 \
    corefonts

wineserver -w
