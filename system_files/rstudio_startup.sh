#!/bin/bash
set -e

mkdir -p /root/.logs /root/.startup_files

# 1. root password
if [[ $USE_PASS == true ]]; then
    export ROOT_PASS=$(openssl rand -hex 32)

    # 2. Apply password inside container
    echo "root:${ROOT_PASS}" | chpasswd

    # 3. Print password
    echo "🔒 Passwords: "
    echo "---"
    echo "🔑 root password: ${ROOT_PASS}"
    echo "---"

    echo "👤 RStudio user: root"
    echo "🔑 RStudio password: ${ROOT_PASS}"
    echo "--"
else
    # fix rserver.conf
    sed -i 's/auth-none=0/auth-none=1/g' /etc/rstudio/rserver.conf
fi

# 4. Start RStudio Server
nohup rstudio-server start > /root/.logs/rstudio_error.log 2>&1 &
