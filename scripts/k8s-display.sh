#!/usr/bin/env bash
set -euo pipefail

DISPLAY_NUM="${DISPLAY_NUM:-99}"
XVFB_DISPLAY=":${DISPLAY_NUM}"
VNC_PORT="${VNC_PORT:-5900}"
NOVNC_PORT="${NOVNC_PORT:-6080}"

export DISPLAY="${XVFB_DISPLAY}"

echo "==> Starting virtual display ${XVFB_DISPLAY}"
rm -f "/tmp/.X${DISPLAY_NUM}-lock" "/tmp/.X11-unix/X${DISPLAY_NUM}" 2>/dev/null || true
pkill -f "Xvfb ${XVFB_DISPLAY}" 2>/dev/null || true
Xvfb "${XVFB_DISPLAY}" -screen 0 1280x720x24 &
XVFB_PID=$!

for _ in $(seq 1 30); do
    if xdpyinfo -display "${XVFB_DISPLAY}" >/dev/null 2>&1; then
        break
    fi
    sleep 0.2
done

echo "==> Starting VNC on port ${VNC_PORT}"
x11vnc -display "${XVFB_DISPLAY}" -forever -shared -nopw -rfbport "${VNC_PORT}" -bg -o /tmp/x11vnc.log

echo "==> Starting noVNC on port ${NOVNC_PORT}"
websockify --web /usr/share/novnc/ "${NOVNC_PORT}" "localhost:${VNC_PORT}" &
NOVNC_PID=$!

cleanup() {
    kill "${NOVNC_PID}" 2>/dev/null || true
    kill "${XVFB_PID}" 2>/dev/null || true
}
trap cleanup EXIT

export DISPLAY_NUM XVFB_DISPLAY VNC_PORT NOVNC_PORT XVFB_PID NOVNC_PID
