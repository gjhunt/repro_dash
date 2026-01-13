#!/bin/bash
set -e

# 1. Handle password setup for RStudio
if [[ $USE_PASS == true ]]; then
    export REP_PASS=$(openssl rand -hex 32)

    # 2. Apply password for rep
    echo "rep:${REP_PASS}" | sudo chpasswd

    # 3. Print password to logs/stdout
    echo "🔒 Passwords:"
    echo "---"
    echo "👤 RStudio user: rep"
    echo "🔑 RStudio password: ${REP_PASS}"
    echo "---"
else
    # Disable authentication in rserver.conf (for dev use only)
    sudo sed -i 's/auth-none=0/auth-none=1/g' /etc/rstudio/rserver.conf
fi

# 4. Start RStudio Server
#    Even though it's installed as root, rep can start it
nohup sudo rstudio-server start > "${CONTAINER_HOME}/rstudio_error.log" 2>&1 &
