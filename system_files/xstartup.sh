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

# 3. Generate a random VNC password
#    VNC only uses the first 8 characters of a password, so make exactly 8
#    random characters (48 bits) instead of a longer string that gets cut.
#    x11vnc listens on localhost only; nginx -> noVNC is the only way in.
if [[ $USE_PASS == true ]]; then
    VNC_PASS=$(openssl rand -base64 6)

    echo "🔑 Virtual Desktop password: ${VNC_PASS}"
    echo "---"

    # Store it in a password file so it doesn't show up in `ps`
    mkdir -p "${CONTAINER_HOME}/.vnc"
    chmod 700 "${CONTAINER_HOME}/.vnc"
    x11vnc -storepasswd "$VNC_PASS" "${CONTAINER_HOME}/.vnc/passwd" > /dev/null 2>&1
    chmod 600 "${CONTAINER_HOME}/.vnc/passwd"

    # Start x11vnc with password
    nohup x11vnc -display :1 \
        -localhost \
        -rfbport 5901 \
        -forever \
        -rfbauth "${CONTAINER_HOME}/.vnc/passwd" \
        > "${LOG_DIR}/x11vnc_error.log" 2>&1 &
else
    # Start x11vnc without password
    nohup x11vnc -display :1 \
        -localhost \
        -rfbport 5901 \
        -forever \
        > "${LOG_DIR}/x11vnc_error.log" 2>&1 &
fi

# 5. Start noVNC proxy
nohup "${NOVNC_DIR}/utils/novnc_proxy" \
    --vnc 127.0.0.1:5901 \
    --listen 127.0.0.1:8887 \
    --web "${NOVNC_DIR}" \
    > "${LOG_DIR}/novnc_error.log" 2>&1 &
