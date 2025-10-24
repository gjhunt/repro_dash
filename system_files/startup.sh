: "${USE_HTTPS:=false}"
: "${USE_PASS:=false}"

export USE_HTTPS USE_PASS

if [[ $USE_HTTPS == true ]]; then
    cp /home/rep/.startup_files/nginx_https.conf /home/rep/.startup_files/nginx.conf 
else
    sed -i 's/https/http/g' /home/rep/www/html/index.html
fi

bash /home/rep/.startup_files/nginx_startup.sh
bash /home/rep/.startup_files/jupyter_startup.sh
bash /home/rep/.startup_files/xstartup.sh

bash /home/rep/.startup_files/welcome_message.sh
bash /home/rep/.startup_files/make_message.sh