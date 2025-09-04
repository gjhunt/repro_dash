nohup Xvfb :1 -screen 0 1920x1080x24 > /root/.logs/xvfb_error.log 2>&1 & 
export DISPLAY=:1
nohup startxfce4 > /root/.logs/xfce4_error.log 2>&1 & 
nohup x11vnc -display :1 -rfbport 5901 -forever > /root/.logs/x11vnc_error.log 2>&1 & 
nohup /root/.startup_files/noVNC/utils/novnc_proxy \
    --vnc localhost:5901 \
    --listen 8887 \
    --web /root/.startup_files/noVNC \
    > /root/.logs/novnc_error.log 2>&1 & 