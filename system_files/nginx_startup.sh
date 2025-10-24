mkdir -p /home/rep/.logs/nginx
nohup /usr/sbin/nginx -c /home/rep/.startup_files/nginx.conf -g 'daemon off;' > /home/rep/.logs/nginx_error.log 2>&1 &