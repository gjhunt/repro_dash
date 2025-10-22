: "${USE_HTTPS:=false}"
: "${USE_PASS:=false}"

export USE_HTTPS USE_PASS

if [[ $USE_HTTPS == true ]]; then
    bash /root/.startup_files/make_cert.sh
    cp /root/.startup_files/default_https /etc/nginx/sites-available/default
else
    cp /root/.startup_files/default_http /etc/nginx/sites-available/default
    sed -i 's/https/http/g' /var/www/html/index.html

fi

bash /root/.startup_files/welcome_message.sh
bash /root/.startup_files/make_message.sh

bash /root/.startup_files/nginx_startup.sh
bash /root/.startup_files/rstudio_startup.sh
bash /root/.startup_files/jupyter_startup.sh
bash /root/.startup_files/xstartup.sh
if [[ $USE_PASS == true ]]; then
    echo "=========================================="
fi
su - 