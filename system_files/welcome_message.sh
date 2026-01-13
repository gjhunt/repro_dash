message_content=$(envsubst '${CONTAINER_HOME}' < ${CONTAINER_HOME}/extra_startup_message.md)
rm ${CONTAINER_HOME}/extra_startup_message.md

if [[ $USE_HTTPS == true ]]; then
    https_content=$(cat ${CONTAINER_HOME}/.startup_files/https_startup_warning.md)
    PROTOCOL="https"
else
    https_content=''
    PROTOCOL="http"    
fi

if [[ $USE_PASS == true ]]; then
    pass_content=$(cat ${CONTAINER_HOME}/.startup_files/password_startup_warning.md)
else
    pass_content=''    
fi


cat <<EOF
==========================================

# 🖥️  Welcome to Your Reproducible Container!

👤 You are logged in as '${USER}'.  

Access your containerized dashboard here:  

🌐 ${PROTOCOL}://localhost:8080 ${https_content} ${pass_content}

## 🐍 Python Virtual Environment: 

There is a python virtual environment already configured. 
It can be activated with the command:

jenv

It already has some basic tools installed like jupyter and jupytext. 

---

${message_content}
==========================================
EOF
