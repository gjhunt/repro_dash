#!/bin/bash
set -e

mkdir -p /root/.logs /root/.startup_files

# 1. root password
export ROOT_PASS=$(openssl rand -hex 32)

# 2. Apply password inside container
echo "root:${ROOT_PASS}" | chpasswd

# 3. Print password
echo "root password: ${ROOT_PASS}"
echo "---"

echo "RStudio user: root"
echo "RStudio password: ${ROOT_PASS}"
echo "--"

# 4. Start RStudio Server
nohup rstudio-server start > /root/.logs/rstudio_error.log 2>&1 &
