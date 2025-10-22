#!/bin/bash
set -e

mkdir -p /root/.logs /root/.startup_files

# 1. Start virtual framebuffer
nohup Xvfb :1 -screen 0 1920x1080x24 > /root/.logs/xvfb_error.log 2>&1 &
export DISPLAY=:1

# 2. Start XFCE desktop
nohup startxfce4 > /root/.logs/xfce4_error.log 2>&1 &

# 3. Generate persistent random VNC password
if [[ $USE_PASS == true ]]; then
    VNC_PASS=$(openssl rand -hex 32)

    echo "🔑 Virtual Desktop password: ${VNC_PASS}"
    echo "---"

    # 4. Start x11vnc with password
    nohup x11vnc -display :1 \
        -rfbport 5901 \
        -forever \
        -passwd "$VNC_PASS" \
        > /root/.logs/x11vnc_error.log 2>&1 &
else
    # 4. Start x11vnc with password (w/o password)
    nohup x11vnc -display :1 \
        -rfbport 5901 \
        -forever \
        > /root/.logs/x11vnc_error.log 2>&1 &
fi

# 5. Start noVNC proxy
nohup /root/.startup_files/noVNC/utils/novnc_proxy \
    --vnc localhost:5901 \
    --listen 8887 \
    --web /root/.startup_files/noVNC \
    > /root/.logs/novnc_error.log 2>&1 &
