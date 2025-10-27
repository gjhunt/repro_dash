cd ${CONTAINER_HOME}
envsubst '${CONTAINER_HOME}' < html_message.md > html_message_filled.md
pandoc html_message_filled.md -o message.html
mv message.html ${CONTAINER_HOME}/www/html/message.html
rm html_message.md html_message_filled.md