message_content=$(cat /root/extra_startup_message.md)
rm /root/extra_startup_message.md

cat <<EOF
==========================================

Welcome to our reproducible container.

You are logged in as the 'root' super user.

You can access the containerized dashboard via:

http://localhost:8080

${message_content}
==========================================
EOF