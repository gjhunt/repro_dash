#!/bin/bash
set -e

TARGET_UID=${HOST_UID:-1001}
TARGET_GID=${HOST_GID:-1001}

# --------------------------
# adjust rep UID/GID
# --------------------------
# Only adjust if the UID/GID differ from what's already set
CURRENT_UID=$(id -u rep)
CURRENT_GID=$(id -g rep)

if [ "$CURRENT_UID" != "$TARGET_UID" ] || [ "$CURRENT_GID" != "$TARGET_GID" ]; then
    echo "🔧  Adjusting UID/GID for user 'rep' to ${TARGET_UID}:${TARGET_GID}"
    echo "⚠️  Be careful with re-mapping UID/GID unless you know what you're doing."

    # Change group ID
    groupmod -g "$TARGET_GID" rep

    # Change user ID
    usermod -u "$TARGET_UID" rep

    # Fix ownership of home directory
    find /home/rep \( -uid "$CURRENT_UID" -o -gid "$CURRENT_GID" \) -exec chown -h "$TARGET_UID":"$TARGET_GID" {} \;
fi

# --------------------------
# https cert
# --------------------------
if [[ $USE_HTTPS == true ]]; then
    bash /root/.startup_files/make_cert.sh
fi

# --------------------------
# rstudio and password setup
# --------------------------
if [[ $USE_PASS == true ]]; then
    export REP_PASS=$(openssl rand -hex 32)

    # 2. Apply password for rep
    echo "rep:${REP_PASS}" | chpasswd

    # 3. Print password to logs/stdout
    echo "=========================================="
    echo "🔒 Passwords:"
    echo "---"
    echo "👤 RStudio user: rep"
    echo "🔑 RStudio password: ${REP_PASS}"
    echo "---"
else
    # Disable authentication in rserver.conf (for dev use only)
    sed -i 's/auth-none=0/auth-none=1/g' /etc/rstudio/rserver.conf
fi

nohup sudo rstudio-server start > "/home/rep/.logs/rstudio_error.log" 2>&1 &

# --------------------------
# run rep startup and drop into rep user
# --------------------------

runuser -l rep -c "export USE_PASS=${USE_PASS};export USE_HTTPS=${USE_HTTPS};bash /home/rep/.startup_files/startup.sh"
exec su -l rep