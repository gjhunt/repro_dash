mkdir -p ${CONTAINER_HOME}/.logs/nginx
envsubst '${CONTAINER_HOME} ${CONTAINER_USER}' \
  < ${CONTAINER_HOME}/.startup_files/nginx.conf.template \
  > ${CONTAINER_HOME}/.startup_files/nginx.conf
nohup /usr/sbin/nginx -c ${CONTAINER_HOME}/.startup_files/nginx.conf -g 'daemon off;' > ${CONTAINER_HOME}/.logs/nginx_error.log 2>&1 &