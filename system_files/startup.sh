: "${USE_HTTPS:=false}"
: "${USE_PASS:=true}"

export USE_HTTPS USE_PASS

if [[ $USE_HTTPS == true ]]; then
    cp ${CONTAINER_HOME}/.startup_files/nginx_https.conf.template ${CONTAINER_HOME}/.startup_files/nginx.conf.template
fi

bash ${CONTAINER_HOME}/.startup_files/nginx_startup.sh
bash ${CONTAINER_HOME}/.startup_files/jupyter_startup.sh
bash ${CONTAINER_HOME}/.startup_files/xstartup.sh

bash ${CONTAINER_HOME}/.startup_files/welcome_message.sh
bash ${CONTAINER_HOME}/.startup_files/make_message.sh