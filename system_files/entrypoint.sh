#!/bin/bash
set -e

# --------------------------
# adjust user UID/GID
# --------------------------
bash /root/.startup_files/adj_user.sh

# --------------------------
# https cert
# --------------------------
if [[ $USE_HTTPS == true ]]; then
    bash /root/.startup_files/make_cert.sh
fi

# --------------------------
# rstudio and password setup
# --------------------------
# Passwords are on unless USE_PASS is explicitly turned off
# (anything other than false/0/no/off, including unset, means on).
case "${USE_PASS,,}" in
    false|0|no|off) USE_PASS=false ;;
    *) USE_PASS=true ;;
esac
export USE_PASS

if [[ $USE_PASS == true ]]; then
    export REP_PASS=$(openssl rand -hex 32)

else
    # Disable authentication in rserver.conf (for dev use only)
    #sed -i 's/auth-none=0/auth-none=1/g' /etc/rstudio/rserver.conf
    export REP_PASS=${CONTAINER_USER}
    echo "=========================================="
    echo "🚨🚨🚨 WARNING: PASSWORDS ARE DISABLED (USE_PASS=${USE_PASS}) 🚨🚨🚨"
    echo "Jupyter, RStudio and the virtual desktop are effectively unprotected."
    echo "=========================================="
fi

# 2. Apply password for user
echo "${CONTAINER_USER}:${REP_PASS}" | chpasswd

# 3. Print password to logs/stdout
echo "=========================================="
echo "🔒 Passwords:"
echo "---"
echo "👤 RStudio user: ${CONTAINER_USER}"
echo "🔑 RStudio password: ${REP_PASS}"
echo "---"

# Already root here, so no sudo needed
nohup rstudio-server start > "${CONTAINER_HOME}/.logs/rstudio_error.log" 2>&1 &

# --------------------------
# run user startup and drop into user
# --------------------------

runuser -l ${CONTAINER_USER} -c "export USE_PASS=${USE_PASS};\
    export USE_HTTPS=${USE_HTTPS};\
    export HOST_PORT=${HOST_PORT:-};\
    export CONTAINER_HOME=${CONTAINER_HOME};\
    export CONTAINER_USER=${CONTAINER_USER};\
    bash ${CONTAINER_HOME}/.startup_files/startup.sh"
echo "export USE_PASS=${USE_PASS}" >> ${CONTAINER_HOME}/.bashrc
echo "export USE_HTTPS=${USE_HTTPS}" >> ${CONTAINER_HOME}/.bashrc
echo "export CONTAINER_HOME=${CONTAINER_HOME}" >> ${CONTAINER_HOME}/.bashrc
echo "export CONTAINER_USER=${CONTAINER_USER}" >> ${CONTAINER_HOME}/.bashrc
echo "export CONTAINER_UID=${CONTAINER_UID}" >> ${CONTAINER_HOME}/.bashrc
echo "export CONTAINER_GID=${CONTAINER_GID}" >> ${CONTAINER_HOME}/.bashrc
# --------------------------
# check RStudio actually came up (it starts in the background, so a
# failure would otherwise only show up as a 502 on /rstudio/)
# --------------------------
rstudio_up=false
for _ in $(seq 1 15); do
    if (exec 3<>/dev/tcp/127.0.0.1/8787) 2>/dev/null; then
        rstudio_up=true
        break
    fi
    sleep 1
done
if [[ $rstudio_up != true ]]; then
    echo "=========================================="
    echo "⚠️  WARNING: RStudio Server did not start (nothing listening on port 8787)."
    echo "   See ${CONTAINER_HOME}/.logs/rstudio_error.log for the reason."
    echo "=========================================="
fi

exec su -l ${CONTAINER_USER}
