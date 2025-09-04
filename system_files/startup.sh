bash /root/.startup_files/xstartup.sh
bash /root/.startup_files/nginx_startup.sh
bash /root/.startup_files/jupyter_startup.sh
bash /root/.startup_files/rstudio_startup.sh
bash /root/.startup_files/welcome_message.sh
bash /root/.startup_files/make_message.sh
chmod 755 /root 
chmod 755 /root/analysis # allow listing and reading
chmod 644 /root/analysis/*
su - 