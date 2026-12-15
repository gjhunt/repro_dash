message_content=$(envsubst '${CONTAINER_HOME}' < ${CONTAINER_HOME}/extra_startup_message.md)
rm ${CONTAINER_HOME}/extra_startup_message.md

if [[ $USE_HTTPS == true ]]; then
    https_content=$(cat ${CONTAINER_HOME}/.startup_files/https_startup_warning.md)
    PROTOCOL="https"
else
    https_content=''
    PROTOCOL="http"    
fi

# The container can't see the host side of -p, so the makefile passes it
# in as HOST_PORT. Fall back to the default if it wasn't given.
if [[ -n ${HOST_PORT:-} ]]; then
    dashboard_url="${PROTOCOL}://localhost:${HOST_PORT}"
    port_text="port ${HOST_PORT}"
else
    dashboard_url="${PROTOCOL}://localhost:8080, or whichever host port you mapped to 8080"
    port_text="the dashboard port"
fi

if [[ $USE_PASS == true ]]; then
    pass_content=$(cat ${CONTAINER_HOME}/.startup_files/password_startup_warning.md)
else
    pass_content=$(cat <<WARN


############################################################
🚨🚨🚨  WARNING: PASSWORDS ARE DISABLED (USE_PASS=${USE_PASS})  🚨🚨🚨
############################################################

- Jupyter has no token and no cross-site (XSRF) protection.
  Any website open in your browser can run code in this
  container through Jupyter.
- The virtual desktop has no password.
- The RStudio password is the username: '${CONTAINER_USER}'.

Only use this for throwaway work, and never publish
${port_text} beyond 127.0.0.1. Restart with USE_PASS=true to fix.
############################################################
WARN
)
fi


cat <<EOF
==========================================

# 🖥️  Welcome to Your Reproducible Container!

👤 You are logged in as '${USER}'.  

Access your containerized dashboard here:  

🌐 ${dashboard_url} ${https_content} ${pass_content}

## 🐍 Python Virtual Environment: 

There is a python virtual environment already configured. 
It can be activated with the command:

jenv

It already has some basic tools installed like jupyter and jupytext. 

---

${message_content}
==========================================
EOF
