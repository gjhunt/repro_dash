#!/bin/bash
set -e

LOG_DIR="${CONTAINER_HOME}/.logs"
STARTUP_DIR="${CONTAINER_HOME}/.startup_files"
NOVNC_DIR="${STARTUP_DIR}/noVNC"

mkdir -p "$LOG_DIR" "$STARTUP_DIR"

# 1. Start virtual framebuffer
nohup Xvfb :1 -screen 0 1920x1080x24 > "${LOG_DIR}/xvfb_error.log" 2>&1 &
export DISPLAY=:1

# 2. Start XFCE desktop
nohup startxfce4 > "${LOG_DIR}/xfce4_error.log" 2>&1 &

# 3. Generate persistent random VNC password
if [[ $USE_PASS == true ]]; then
    VNC_PASS=$(openssl rand -hex 32)

    echo "🔑 Virtual Desktop password: ${VNC_PASS}"
    echo "---"

    # Start x11vnc with password
    nohup x11vnc -display :1 \
        -rfbport 5901 \
        -forever \
        -passwd "$VNC_PASS" \
        > "${LOG_DIR}/x11vnc_error.log" 2>&1 &
else
    # Start x11vnc without password
    nohup x11vnc -display :1 \
        -rfbport 5901 \
        -forever \
        > "${LOG_DIR}/x11vnc_error.log" 2>&1 &
fi

# 5. Start noVNC proxy
nohup "${NOVNC_DIR}/utils/novnc_proxy" \
    --vnc localhost:5901 \
    --listen 8887 \
    --web "${NOVNC_DIR}" \
    > "${LOG_DIR}/novnc_error.log" 2>&1 &
