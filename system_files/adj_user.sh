#!/usr/bin/env bash
set -euo pipefail

# Variables
TARGET_UID=${HOST_UID:-$CONTAINER_UID}
TARGET_GID=${HOST_GID:-$CONTAINER_GID}

# Get current UID/GID
if id -u "${CONTAINER_USER}" &>/dev/null; then
    CURRENT_UID=$(id -u "${CONTAINER_USER}")
    CURRENT_GID=$(id -g "${CONTAINER_USER}") 
else
    echo "❌ User ${CONTAINER_USER} does not exist."
    exit 1
fi

# If no change needed, skip
if [ "$CURRENT_UID" = "$TARGET_UID" ] && [ "$CURRENT_GID" = "$TARGET_GID" ]; then
    echo "✅ UID/GID already set to ${TARGET_UID}:${TARGET_GID} — nothing to do."
    exit 0 # exits here so rest isn't run
fi

# Safety guard: never change UID/GID of root
if [ "${CURRENT_UID}" = "0" ] || [ "${CURRENT_GID}" = "0" ]; then
    echo "🚨 Refusing to modify UID/GID of '${CONTAINER_USER}' (UID 0 / GID 0)."
    echo "Modifying root breaks privilege escalation and system operations."
    exit 1
fi

# Show current vs target UID/GID
echo "Current UID/GID: ${CURRENT_UID}:${CURRENT_GID}"
echo "Proposed UID/GID: ${TARGET_UID}:${TARGET_GID}"
echo "⚠️  Be careful with re-mapping UID/GID unless you know what you're doing."

# Confirm UID/GID change
read -p "Proceed with UID/GID change? (y/n) " yn
case $yn in
    [Yy]* )
        echo "🔧 Updating UID/GID for ${CONTAINER_USER}..."
        groupmod -g "${TARGET_GID}" "${CONTAINER_USER}"
        usermod -u "${TARGET_UID}" "${CONTAINER_USER}"
        ;;
    [Nn]* )
        echo "❎ Skipping UID/GID update."
        exit 0
        ;;
    * )
        echo "Please answer y or n."
        exit 1
        ;;
esac

# Confirm remapping ownership
read -p "Remap ownership in ${CONTAINER_HOME}? Recommended if UID/GID changed. (y/n) " yn
case $yn in
    [Yy]* )
        echo "📂 Remapping ownership..."
        find "${CONTAINER_HOME}" \( -uid "${CURRENT_UID}" -o -gid "${CURRENT_GID}" \) \
            -exec chown -h "${TARGET_UID}:${TARGET_GID}" {} \;
        ;;
    [Nn]* )
        echo "❎ Skipping remapping ownership."
        ;;
    * )
        echo "Please answer y or n."
        exit 1
        ;;
esac
